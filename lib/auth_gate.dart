import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'screens/auth/login_screen.dart'; // Importa o ecrã de login
import 'screens/home/home_screen.dart'; // Importa o ecrã principal

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      // Aqui está a magia: estamos a "ouvir" em tempo real as mudanças no estado de autenticação
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Se ainda não temos uma resposta do Firebase, mostramos um ecrã de carregamento
        if (!snapshot.hasData) {
          return const LoginScreen();
        }

        // Se temos uma resposta (um "snapshot" com dados), significa que há um utilizador logado!
        // Então, mostramos o ecrã principal da app.
        return const HomeScreen();
      },
    );
  }
}
