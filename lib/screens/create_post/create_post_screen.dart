import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final TextEditingController _captionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  XFile? _pickedImage;
  bool _isLoading = false; // Para mostrar o indicador de carregamento

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _pickedImage = image;
      });
    }
  }

  Future<void> _publishPost() async {
    if (_pickedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Por favor, escolha uma imagem primeiro.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // 1. Obter o utilizador atual
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception("Utilizador não autenticado.");
      }

      // 2. Criar uma referência única para o ficheiro no Firebase Storage
      final fileName =
          '${user.uid}-${DateTime.now().millisecondsSinceEpoch}.jpg';
      final storageRef =
          FirebaseStorage.instance.ref().child('post_images/$fileName');

      // 3. Fazer o upload do ficheiro
      if (kIsWeb) {
        // Na web, fazemos o upload a partir dos bytes
        await storageRef.putData(await _pickedImage!.readAsBytes());
      } else {
        // Em mobile, fazemos o upload a partir do ficheiro
        await storageRef.putFile(File(_pickedImage!.path));
      }

      // 4. Obter o URL de download da imagem
      final String downloadUrl = await storageRef.getDownloadURL();

      // 5. Guardar os dados do post no Firestore
      await FirebaseFirestore.instance.collection('posts').add({
        'authorUid': user.uid,
        // **** ESTA É A LINHA ATUALIZADA ****
        'authorName': user.displayName ?? 'Pescador Anónimo',
        'imageURL': downloadUrl,
        'caption': _captionController.text.trim(),
        'timestamp': FieldValue.serverTimestamp(), // Usa a hora do servidor
        'likes': [], // Lista vazia de 'gostos'
      });

      // Se chegámos aqui, tudo correu bem!
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      // Tratar de erros
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ocorreu um erro ao publicar: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nova Captura'),
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        actions: [
          // O botão de publicar agora está desativado durante o carregamento
          if (!_isLoading)
            TextButton(
              onPressed: _publishPost,
              child: const Text('Publicar',
                  style: TextStyle(color: Colors.white, fontSize: 16)),
            )
        ],
      ),
      // Mostra um indicador de carregamento em tela cheia se estiver a fazer o upload
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  AspectRatio(
                    aspectRatio: 1,
                    child: GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          border: Border.all(color: Colors.grey[400]!),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: _pickedImage == null
                            ? const Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_a_photo_outlined,
                                        size: 50, color: Colors.grey),
                                    SizedBox(height: 8),
                                    Text('Toque para escolher uma imagem'),
                                  ],
                                ),
                              )
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: kIsWeb
                                    ? Image.network(_pickedImage!.path,
                                        fit: BoxFit.cover)
                                    : Image.file(File(_pickedImage!.path),
                                        fit: BoxFit.cover),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _captionController,
                    decoration: const InputDecoration(
                      hintText: 'Escreva uma legenda...',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 4,
                  ),
                ],
              ),
            ),
    );
  }
}
