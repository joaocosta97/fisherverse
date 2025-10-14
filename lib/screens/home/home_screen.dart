import 'package:firebase_auth/firebase_auth.dart'; // Precisamos disto para o logout
import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // Função para fazer logout
  void _logout() {
    FirebaseAuth.instance.signOut();
    // E é tudo! O nosso AuthGate vai detetar esta mudança e tratar do resto.
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 1. Adicionar uma AppBar bonita e funcional
      appBar: AppBar(
        title: const Text('FisherVerse Feed'),
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        // 2. Adicionar uma lista de ações (botões) à direita da AppBar
        actions: [
          IconButton(
            icon: const Icon(Icons.logout), // Ícone de logout
            tooltip:
                'Sair', // Texto que aparece se o utilizador pressionar e segurar
            onPressed: _logout, // Chama a nossa função de logout
          ),
        ],
      ),
      // 3. O corpo do ecrã, por agora, continua simples
      body: const Center(
        child: Text(
          'Bem-vindo! O seu feed aparecerá aqui.',
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
