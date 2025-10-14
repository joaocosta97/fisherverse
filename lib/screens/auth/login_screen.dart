import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // Variáveis de estado para controlar a UI
  bool _isLoginMode = true; // Começamos no modo de Login
  bool _isLoading = false; // Para mostrar um indicador de carregamento

  // Função genérica para tratar os erros
  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  // Função para fazer o Login ou Criar Conta
  Future<void> _submit() async {
    // Esconder o teclado
    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true; // Começa o carregamento
    });

    try {
      if (_isLoginMode) {
        // Lógica de Login
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
      } else {
        // Lógica de Criar Conta
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
      }
      // Se chegarmos aqui, correu tudo bem. O AuthGate trata do resto.
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? 'Ocorreu um erro desconhecido.');
    } finally {
      // Este bloco corre sempre, quer haja sucesso ou erro
      if (mounted) {
        setState(() {
          _isLoading = false; // Para o carregamento
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Fundo subtil para dar mais profundidade
      backgroundColor: Colors.grey[100],
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            // Permite fazer scroll se o teclado aparecer
            padding: const EdgeInsets.all(30.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Logótipo e Título
                Icon(
                  Icons.phishing, // Ícone de peixe/pesca como placeholder
                  size: 80,
                  color: Colors.blue[800],
                ),
                const SizedBox(height: 20),
                Text(
                  _isLoginMode ? 'Bem-vindo de volta!' : 'Crie a sua conta',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
                const SizedBox(height: 40),

                // 2. Campos de Texto
                TextField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passwordController,
                  decoration: const InputDecoration(
                    labelText: 'Palavra-passe',
                    prefixIcon: Icon(Icons.lock_outline),
                    border: OutlineInputBorder(),
                  ),
                  obscureText: true,
                ),
                const SizedBox(height: 30),

                // 3. Botão Principal e Indicador de Carregamento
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
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(_isLoginMode ? 'Entrar' : 'Criar Conta',
                        style: const TextStyle(fontSize: 16)),
                  ),
                const SizedBox(height: 16),

                // 4. Botão para alternar entre Login e Criar Conta
                TextButton(
                  onPressed: () {
                    setState(() {
                      _isLoginMode = !_isLoginMode;
                    });
                  },
                  child: Text(
                    _isLoginMode
                        ? 'Não tem uma conta? Crie uma aqui.'
                        : 'Já tem uma conta? Entre aqui.',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
