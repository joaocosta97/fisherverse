import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isDeleting = false; // Para mostrar indicador ao apagar

  // Função para fazer Logout
  void _logout() {
    FirebaseAuth.instance.signOut();
    // Navega para fora do ecrã de definições E do ecrã de perfil, voltando ao AuthGate
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  // Função para Apagar a Conta
  Future<void> _deleteAccount() async {
    // 1. Mostrar diálogo de confirmação
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Apagar Conta'),
          content: const Text(
              'Tem a certeza que deseja apagar a sua conta permanentemente? Esta ação não pode ser desfeita.'),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancelar'),
              onPressed: () {
                Navigator.of(context).pop(false); // Não confirmado
              },
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Apagar'),
              onPressed: () {
                Navigator.of(context).pop(true); // Confirmado
              },
            ),
          ],
        );
      },
    );

    // 2. Se o utilizador confirmou, apagar a conta
    if (confirmed == true) {
      setState(() {
        _isDeleting = true;
      });
      try {
        await FirebaseAuth.instance.currentUser?.delete();
        // Se chegou aqui, a conta foi apagada. O AuthGate tratará de redirecionar.
        // É boa prática limpar o estado ou navegar para fora, caso o AuthGate demore
        if (mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      } on FirebaseAuthException catch (e) {
        if (mounted) {
          // Mostrar erro (ex: precisa de fazer login recente para apagar)
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erro ao apagar conta: ${e.message}')),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isDeleting = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Definições'),
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
      ),
      body: _isDeleting
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                // Opção de Logout
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Terminar Sessão'),
                  onTap: _logout,
                ),
                const Divider(), // Linha separadora

                // Opção de Apagar Conta
                ListTile(
                  leading: Icon(Icons.delete_forever, color: Colors.red[700]),
                  title: Text('Apagar Conta',
                      style: TextStyle(color: Colors.red[700])),
                  onTap: _deleteAccount,
                ),
                const Divider(),
              ],
            ),
    );
  }
}
