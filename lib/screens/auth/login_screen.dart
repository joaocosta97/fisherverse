import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Novos controladores para os novos campos
  final _usernameController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoginMode = true;
  bool _isLoading = false;

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
    });

    try {
      if (_isLoginMode) {
        // ---- LÓGICA DE LOGIN (COM EMAIL OU USERNAME) ----
        String identifier = _emailController.text.trim();
        String password = _passwordController.text.trim();
        String emailToLogin = identifier;

        // Se não for um email, assumimos que é um username
        if (!identifier.contains('@')) {
          final userQuery = await FirebaseFirestore.instance
              .collection('users')
              .where('username', isEqualTo: identifier.toLowerCase())
              .limit(1)
              .get();

          if (userQuery.docs.isEmpty) {
            throw FirebaseAuthException(code: 'user-not-found');
          }
          emailToLogin = userQuery.docs.first.data()['email'];
        }

        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: emailToLogin,
          password: password,
        );
      } else {
        // ---- LÓGICA DE CRIAR CONTA (COM VERIFICAÇÃO DE USERNAME) ----
        String username = _usernameController.text.trim();
        String fullName = _fullNameController.text.trim();
        String email = _emailController.text.trim();
        String password = _passwordController.text.trim();

        if (username.isEmpty ||
            fullName.isEmpty ||
            email.isEmpty ||
            password.isEmpty) {
          throw Exception('Por favor, preencha todos os campos.');
        }

        // Verificar se o username já existe
        final usernameQuery = await FirebaseFirestore.instance
            .collection('users')
            .where('username', isEqualTo: username.toLowerCase())
            .get();

        if (usernameQuery.docs.isNotEmpty) {
          throw Exception('Este nome de utilizador já está a ser utilizado.');
        }

        // Se o username for único, cria o utilizador
        UserCredential userCredential =
            await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        // Atualiza o nome no perfil de autenticação
        await userCredential.user?.updateDisplayName(fullName);

        // Guarda toda a informação no documento do Firestore
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userCredential.user!.uid)
            .set({
          'uid': userCredential.user!.uid,
          'username': username.toLowerCase(),
          'displayName': fullName,
          'email': email,
          'photoURL': null,
          'bio': '',
        });
      }
    } on FirebaseAuthException catch (e) {
      // Mapear erros do Firebase para mensagens amigáveis
      String message = 'Ocorreu um erro.';
      if (e.code == 'user-not-found' ||
          e.code == 'wrong-password' ||
          e.code == 'invalid-credential') {
        message = 'Email/Username ou palavra-passe incorretos.';
      } else if (e.code == 'email-already-in-use') {
        message = 'Este email já está associado a uma conta.';
      } else if (e.code == 'weak-password') {
        message = 'A palavra-passe deve ter pelo menos 6 caracteres.';
      }
      _showError(message);
    } catch (e) {
      _showError(e.toString().replaceAll('Exception: ', ''));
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
      backgroundColor: Colors.grey[100],
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(30.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(Icons.phishing, size: 80, color: Colors.blue[800]),
                const SizedBox(height: 20),
                Text(
                  _isLoginMode ? 'Bem-vindo de volta!' : 'Crie a sua conta',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800]),
                ),
                const SizedBox(height: 40),

                // Campos que só aparecem no modo de "Criar Conta"
                if (!_isLoginMode) ...[
                  TextField(
                    controller: _usernameController,
                    decoration: const InputDecoration(
                        labelText: 'Username',
                        prefixIcon: Icon(Icons.alternate_email),
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _fullNameController,
                    decoration: const InputDecoration(
                        labelText: 'Nome Completo',
                        prefixIcon: Icon(Icons.badge_outlined),
                        border: OutlineInputBorder()),
                    keyboardType: TextInputType.name,
                  ),
                  const SizedBox(height: 16),
                ],

                // Campos comuns
                TextField(
                  controller: _emailController,
                  decoration: InputDecoration(
                    labelText: _isLoginMode ? 'Email ou Username' : 'Email',
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: const OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passwordController,
                  decoration: const InputDecoration(
                      labelText: 'Palavra-passe',
                      prefixIcon: Icon(Icons.lock_outline),
                      border: OutlineInputBorder()),
                  obscureText: true,
                ),
                const SizedBox(height: 30),

                if (_isLoading)
                  const Center(child: CircularProgressIndicator())
                else
                  ElevatedButton(
                    onPressed: _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue[800],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(_isLoginMode ? 'Entrar' : 'Criar Conta',
                        style: const TextStyle(fontSize: 16)),
                  ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _isLoginMode = !_isLoginMode;
                    });
                  },
                  child: Text(_isLoginMode
                      ? 'Não tem uma conta? Crie uma aqui.'
                      : 'Já tem uma conta? Entre aqui.'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
