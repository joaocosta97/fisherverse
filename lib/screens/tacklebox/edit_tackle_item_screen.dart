import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class EditTackleItemScreen extends StatefulWidget {
  // Recebe o ID e os dados do item a editar
  final String itemId;
  final Map<String, dynamic> initialData;

  const EditTackleItemScreen({
    super.key,
    required this.itemId,
    required this.initialData,
  });

  @override
  State<EditTackleItemScreen> createState() => _EditTackleItemScreenState();
}

class _EditTackleItemScreenState extends State<EditTackleItemScreen> {
  // Controladores para os campos
  late TextEditingController _nameController;
  late TextEditingController _notesController;
  final _currentUser = FirebaseAuth.instance.currentUser!;

  bool _isLoading = false;
  XFile? _pickedImage; // Para a nova imagem escolhida
  String? _existingImageUrl; // Para guardar o URL da imagem atual

  final List<String> _itemTypes = ['Cana', 'Carreto', 'Isco', 'Linha', 'Outro'];
  late String _selectedType; // Tipo selecionado

  @override
  void initState() {
    super.initState();
    // Preenche os controladores com os dados iniciais recebidos
    _nameController =
        TextEditingController(text: widget.initialData['name'] ?? '');
    _notesController =
        TextEditingController(text: widget.initialData['notes'] ?? '');
    _selectedType = widget.initialData['type'] ?? 'Outro';
    _existingImageUrl = widget.initialData['imageUrl'];
  }

  Future<void> _pickImage() async {
    final image = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 50);
    if (image != null) {
      setState(() {
        _pickedImage = image;
      });
    }
  }

  // Função para ATUALIZAR o item
  Future<void> _updateItem() async {
    FocusScope.of(context).unfocus();
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('O nome do item é obrigatório.')));
      return;
    }
    setState(() {
      _isLoading = true;
    });

    try {
      String? imageUrl = _existingImageUrl; // Começa com o URL existente

      // 1. Se uma NOVA imagem foi escolhida
      if (_pickedImage != null) {
        // Apaga a imagem antiga do Storage, se existir
        if (_existingImageUrl != null) {
          try {
            await FirebaseStorage.instance
                .refFromURL(_existingImageUrl!)
                .delete();
          } catch (e) {
            print("Erro (ignorável) ao apagar imagem antiga: $e");
          }
        }
        // Faz upload da nova imagem
        final ref = FirebaseStorage.instance.ref().child('tacklebox_images').child(
            '${_currentUser.uid}-${DateTime.now().millisecondsSinceEpoch}.jpg');
        if (kIsWeb) {
          await ref.putData(await _pickedImage!.readAsBytes());
        } else {
          await ref.putFile(File(_pickedImage!.path));
        }
        imageUrl = await ref.getDownloadURL(); // Atualiza o URL para o novo
      }

      // 2. ATUALIZA o documento na sub-coleção 'tacklebox'
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser.uid)
          .collection('tacklebox')
          .doc(widget.itemId) // Usa o ID do item para o encontrar
          .update({
        // Usa .update() em vez de .add() ou .set()
        'name': name,
        'type': _selectedType,
        'imageUrl':
            imageUrl, // Guarda o URL novo ou o antigo (ou null se removido no futuro)
        'notes': _notesController.text.trim(),
        // Não atualizamos o 'addedTimestamp'
      });

      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Item atualizado!')));
        Navigator.of(context).pop(); // Volta ao modal de detalhes (ou à lista)
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Erro ao atualizar: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar Material'),
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        actions: [
          // Botão Guardar chama _updateItem
          if (!_isLoading)
            IconButton(icon: const Icon(Icons.save), onPressed: _updateItem)
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // Seletor de Imagem (mostra a nova ou a existente)
                  GestureDetector(
                    onTap: _pickImage,
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.grey[300],
                      backgroundImage: _pickedImage != null
                          ? (kIsWeb
                                  ? NetworkImage(_pickedImage!.path)
                                  : FileImage(File(_pickedImage!.path)))
                              as ImageProvider
                          : (_existingImageUrl != null
                              ? NetworkImage(_existingImageUrl!)
                              : null),
                      child: _pickedImage == null && _existingImageUrl == null
                          ? Icon(Icons.camera_alt,
                              size: 40, color: Colors.grey[600])
                          : null,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text('Alterar foto (opcional)'),
                  const SizedBox(height: 30),

                  // Campo Nome (pré-preenchido)
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                        labelText: 'Nome do Item*',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 20),

                  // Seletor de Tipo (pré-preenchido)
                  DropdownButtonFormField<String>(
                    value: _selectedType,
                    decoration: const InputDecoration(
                        labelText: 'Tipo*', border: OutlineInputBorder()),
                    items: _itemTypes.map((String type) {
                      return DropdownMenuItem<String>(
                          value: type, child: Text(type));
                    }).toList(),
                    onChanged: (String? newValue) {
                      setState(() {
                        _selectedType = newValue!;
                      });
                    },
                  ),
                  const SizedBox(height: 20),

                  // Campo Notas (pré-preenchido)
                  TextField(
                    controller: _notesController,
                    decoration: const InputDecoration(
                        labelText: 'Notas (opcional)',
                        border: OutlineInputBorder()),
                    maxLines: 3,
                  ),
                ],
              ),
            ),
    );
  }
}
