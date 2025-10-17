import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fisherverse/screens/home/post_card.dart';
import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // A função de logout foi movida para a página de Definições,
  // mas podemos mantê-la aqui por enquanto, se preferir.
  // Para uma melhor organização, vamos movê-la no futuro.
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
      // O "Ouvinte" da base de dados que se atualiza em tempo real
      body: StreamBuilder<QuerySnapshot>(
        // A "pergunta" que fazemos ao Firestore
        stream: FirebaseFirestore.instance
            .collection('posts')
            .orderBy('timestamp',
                descending: true) // Ordenar do mais recente para o mais antigo
            .snapshots(),
        builder: (context, snapshot) {
          // Gerir os diferentes estados da ligação
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(
                child: Text('Ocorreu um erro ao carregar o feed.'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
                child: Text('Ainda não há publicações. Sê o primeiro!'));
          }

          // Se temos dados, guardamo-los numa variável
          final posts = snapshot.data!.docs;

          // Construímos a lista visual
          return ListView.builder(
            itemCount: posts.length,
            itemBuilder: (context, index) {
              // Para cada item na lista, extraímos os dados
              final postData = posts[index].data() as Map<String, dynamic>;
              final postId = posts[index].id;

              // E passamos esses dados para o widget PostCard
              return PostCard(
                postId: postId,
                authorName: postData['authorName'] ?? 'Anónimo',
                imageUrl: postData['imageURL'],
                caption: postData['caption'] ?? '',
                likes: List<String>.from(postData['likes'] ?? []),
                // **** ESTAS SÃO AS LINHAS ATUALIZADAS ****
                weight: postData['weight'] ?? '',
                location: postData['location'] ?? '',
                // *****************************************
              );
            },
          );
        },
      ),
    );
  }
}
