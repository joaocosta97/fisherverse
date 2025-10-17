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
  // Controladores para todos os campos de texto
  final TextEditingController _captionController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  XFile? _pickedImage;
  bool _isLoading = false;

  Future<void> _pickImage() async {
    final XFile? image =
        await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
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
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("Utilizador não autenticado.");

      final fileName =
          '${user.uid}-${DateTime.now().millisecondsSinceEpoch}.jpg';
      final storageRef =
          FirebaseStorage.instance.ref().child('post_images/$fileName');

      if (kIsWeb) {
        await storageRef.putData(await _pickedImage!.readAsBytes());
      } else {
        await storageRef.putFile(File(_pickedImage!.path));
      }

      final String downloadUrl = await storageRef.getDownloadURL();

      // Guardar os dados do post no Firestore, incluindo os novos campos
      await FirebaseFirestore.instance.collection('posts').add({
        'authorUid': user.uid,
        'authorName': user.displayName ?? 'Pescador Anónimo',
        'imageURL': downloadUrl,
        'caption': _captionController.text.trim(),
        'weight': _weightController.text.trim(), // <--- NOVO
        'location': _locationController.text.trim(), // <--- NOVO
        'timestamp': FieldValue.serverTimestamp(),
        'likes': [],
      });

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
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
          if (!_isLoading)
            TextButton(
              onPressed: _publishPost,
              child: const Text('Publicar',
                  style: TextStyle(color: Colors.white, fontSize: 16)),
            )
        ],
      ),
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
                  const SizedBox(height: 20),
                  // O novo campo para o Peso
                  TextField(
                    controller: _weightController,
                    decoration: const InputDecoration(
                      labelText: 'Peso (opcional)',
                      hintText: 'Ex: 2.5 kg',
                      prefixIcon: Icon(Icons.monitor_weight_outlined),
                      border: OutlineInputBorder(),
                    ),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                  ),
                  const SizedBox(height: 20),
                  // O novo campo para a Localização
                  TextField(
                    controller: _locationController,
                    decoration: const InputDecoration(
                      labelText: 'Localização (opcional)',
                      hintText: 'Ex: Barragem de Alqueva',
                      prefixIcon: Icon(Icons.location_on_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
