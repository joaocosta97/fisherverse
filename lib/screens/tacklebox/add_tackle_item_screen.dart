import 'dart:io';
// **** ERROR #2 FIXED HERE: Colon instead of dot ****
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class AddTackleItemScreen extends StatefulWidget {
  const AddTackleItemScreen({super.key});

  @override
  State<AddTackleItemScreen> createState() => _AddTackleItemScreenState();
}

class _AddTackleItemScreenState extends State<AddTackleItemScreen> {
  final _nameController = TextEditingController();
  // **** ERROR #1 FIXED: Removed unused _typeController ****
  // final _typeController = TextEditingController(text: 'Outro');
  final _notesController = TextEditingController();
  final _currentUser = FirebaseAuth.instance.currentUser!;

  bool _isLoading = false;
  XFile? _pickedImage;

  final List<String> _itemTypes = ['Cana', 'Carreto', 'Isco', 'Linha', 'Outro'];
  String _selectedType = 'Outro'; // We use this variable for the Dropdown

  Future<void> _pickImage() async {
    final image = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 50);
    if (image != null) {
      setState(() {
        _pickedImage = image;
      });
    }
  }

  Future<void> _saveItem() async {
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
      String? imageUrl;
      if (_pickedImage != null) {
        final ref = FirebaseStorage.instance.ref().child('tacklebox_images').child(
            '${_currentUser.uid}-${DateTime.now().millisecondsSinceEpoch}.jpg');
        if (kIsWeb) {
          await ref.putData(await _pickedImage!.readAsBytes());
        } else {
          await ref.putFile(File(_pickedImage!.path));
        }
        imageUrl = await ref.getDownloadURL();
      }

      // **** ERRORS #3 & #4 FIXED: FirebaseFirestore is now recognized ****
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser.uid)
          .collection('tacklebox')
          .add({
        'name': name,
        'type': _selectedType, // Use the state variable here
        'imageUrl': imageUrl,
        'notes': _notesController.text.trim(),
        'addedTimestamp': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Item adicionado!')));
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Erro ao guardar: $e')));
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
        title: const Text('Adicionar Material'),
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        actions: [
          if (!_isLoading)
            IconButton(icon: const Icon(Icons.save), onPressed: _saveItem)
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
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
                          : null,
                      child: _pickedImage == null
                          ? Icon(Icons.camera_alt,
                              size: 40, color: Colors.grey[600])
                          : null,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text('Foto (opcional)'),
                  const SizedBox(height: 30),
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                        labelText: 'Nome do Item*',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 20),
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
