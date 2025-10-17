// **** ESTA É A LINHA QUE FALTAVA ****
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _nameController = TextEditingController();
  final _bioController = TextEditingController();
  final _currentUser = FirebaseAuth.instance.currentUser!;

  bool _isLoading = false;
  XFile? _pickedImage;

  Future<DocumentSnapshot<Map<String, dynamic>>> _getUserData() {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(_currentUser.uid)
        .get();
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

  Future<void> _saveProfile() async {
    FocusScope.of(context).unfocus();
    final newName = _nameController.text.trim();
    final newBio = _bioController.text.trim();

    if (newName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('O nome não pode estar vazio.')));
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      String? photoUrl = _currentUser.photoURL;

      if (_pickedImage != null) {
        final ref = FirebaseStorage.instance
            .ref()
            .child('profile_pics')
            .child('${_currentUser.uid}.jpg');
        if (kIsWeb) {
          await ref.putData(await _pickedImage!.readAsBytes());
        } else {
          // A linha abaixo agora funciona porque importámos o 'dart:io'
          await ref.putFile(File(_pickedImage!.path));
        }
        photoUrl = await ref.getDownloadURL();
      }

      await _currentUser.updateDisplayName(newName);
      if (photoUrl != null) {
        await _currentUser.updatePhotoURL(photoUrl);
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser.uid)
          .set({
        'displayName': newName,
        'bio': newBio,
        'photoURL': photoUrl,
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Perfil atualizado com sucesso!')));
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Ocorreu um erro: $e')));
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
        title: const Text('Editar Perfil'),
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        actions: [
          if (!_isLoading)
            IconButton(icon: const Icon(Icons.save), onPressed: _saveProfile)
        ],
      ),
      body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: _getUserData(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting ||
              _isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          _nameController.text = _currentUser.displayName ?? '';
          if (snapshot.hasData && snapshot.data!.exists) {
            _bioController.text = snapshot.data!.data()?['bio'] ?? '';
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 60,
                      backgroundColor: Colors.grey[300],
                      backgroundImage: _pickedImage != null
                          ? (kIsWeb
                                  ? NetworkImage(_pickedImage!.path)
                                  // A linha abaixo agora funciona
                                  : FileImage(File(_pickedImage!.path)))
                              as ImageProvider
                          : (_currentUser.photoURL != null
                              ? NetworkImage(_currentUser.photoURL!)
                              : null),
                      child:
                          _pickedImage == null && _currentUser.photoURL == null
                              ? Icon(Icons.person,
                                  size: 60, color: Colors.grey[600])
                              : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.blue[800],
                        child: IconButton(
                          icon: const Icon(Icons.camera_alt,
                              color: Colors.white, size: 20),
                          onPressed: _pickImage,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nome',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _bioController,
                  decoration: const InputDecoration(
                    labelText: 'Bio',
                    hintText: 'Fale um pouco sobre si como pescador...',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
