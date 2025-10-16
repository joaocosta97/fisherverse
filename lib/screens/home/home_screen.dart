import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fisherverse/screens/home/post_card.dart'; // O nosso widget para cada post
import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // Função para fazer logout
  void _logout() {
    FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FisherVerse Feed'),
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sair',
            onPressed: _logout,
          ),
        ],
      ),
      // O nosso "Ouvinte" da base de dados
      body: StreamBuilder<QuerySnapshot>(
        // A nossa "Pergunta" ao Firestore
        stream: FirebaseFirestore.instance
            .collection('posts')
            .orderBy('timestamp',
                descending: true) // Ordenar do mais recente para o mais antigo
            .snapshots(), // .snapshots() é o que torna isto tempo-real
        builder: (context, snapshot) {
          // Gerir os diferentes estados da ligação
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator()); // A carregar...
          }
          if (snapshot.hasError) {
            return const Center(
                child: Text('Ocorreu um erro ao carregar o feed.')); // Erro
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
                child: Text(
                    'Ainda não há publicações. Sê o primeiro!')); // Feed vazio
          }

          // Se temos dados, construímos a nossa lista!
          final posts = snapshot.data!.docs;

          return ListView.builder(
            itemCount: posts.length,
            itemBuilder: (context, index) {
              // Extrair os dados de cada documento de post
              final postData = posts[index].data() as Map<String, dynamic>;
              // **** ALTERAÇÃO 1: Obter o ID único do documento ****
              final postId = posts[index].id;

              // Passamos todos os dados necessários para o nosso widget PostCard
              return PostCard(
                // **** ALTERAÇÃO 2: Passar os novos dados para o PostCard ****
                postId: postId,
                likes: List<String>.from(postData['likes'] ??
                    []), // Converte a lista de 'gostos' de forma segura
                authorName: postData['authorName'] ?? 'Anónimo',
                imageUrl: postData['imageURL'],
                caption: postData['caption'],
              );
            },
          );
        },
      ),
    );
  }
}
