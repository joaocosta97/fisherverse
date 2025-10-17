import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fisherverse/screens/profile/edit_profile_screen.dart';
import 'package:flutter/material.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Usamos um StreamBuilder principal para ouvir as alterações no perfil de autenticação (nome, foto)
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.userChanges(),
        builder: (context, userSnapshot) {
          // Enquanto espera pelos dados do utilizador, mostra um ecrã de carregamento
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!userSnapshot.hasData) {
            // Isto não deve acontecer se o AuthGate estiver a funcionar, mas é uma segurança
            return const Center(child: Text('Utilizador não encontrado.'));
          }

          final currentUser = userSnapshot.data!;

          // O CustomScrollView permite-nos ter uma AppBar que encolhe e uma lista/grelha que faz scroll
          return CustomScrollView(
            slivers: [
              // A nossa AppBar expansível
              SliverAppBar(
                backgroundColor: Colors.blue[800],
                foregroundColor: Colors.white,
                expandedHeight: 200.0,
                floating: false,
                pinned: true,
                actions: [
                  IconButton(
                    icon: const Icon(Icons.edit),
                    tooltip: 'Editar Perfil',
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const EditProfileScreen(),
                        ),
                      );
                    },
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  title: Text(
                      currentUser.displayName ?? currentUser.email ?? 'Perfil'),
                  centerTitle: true,
                  background: Center(
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.white24,
                      backgroundImage: currentUser.photoURL != null
                          ? NetworkImage(currentUser.photoURL!)
                          : null,
                      child: currentUser.photoURL == null
                          ? const Icon(
                              Icons.person,
                              size: 60,
                              color: Colors.white70,
                            )
                          : null,
                    ),
                  ),
                ),
              ),

              // Um segundo StreamBuilder, aninhado, para ir buscar a 'bio' ao Firestore
              SliverToBoxAdapter(
                child: StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(currentUser.uid)
                      .snapshots(),
                  builder: (context, bioSnapshot) {
                    if (!bioSnapshot.hasData || !bioSnapshot.data!.exists) {
                      return const SizedBox
                          .shrink(); // Se não houver bio, não mostra nada
                    }
                    final userData =
                        bioSnapshot.data!.data() as Map<String, dynamic>;
                    final bio = userData['bio'] as String?;

                    if (bio == null || bio.isEmpty) {
                      return const SizedBox
                          .shrink(); // Não mostra nada se a bio estiver vazia
                    }

                    // Se houver uma bio, mostra-a numa caixa com algum padding
                    return Container(
                      padding: const EdgeInsets.all(16.0),
                      color: Colors.white,
                      width: double.infinity,
                      child: Text(
                        bio,
                        style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[800],
                            fontStyle: FontStyle.italic),
                      ),
                    );
                  },
                ),
              ),

              // O nosso StreamBuilder original para a grelha de posts
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('posts')
                    .where('authorUid', isEqualTo: currentUser.uid)
                    .orderBy('timestamp', descending: true)
                    .snapshots(),
                builder: (context, postSnapshot) {
                  if (postSnapshot.connectionState == ConnectionState.waiting) {
                    return const SliverToBoxAdapter(
                        child: Padding(
                            padding: EdgeInsets.all(40.0),
                            child: Center(child: CircularProgressIndicator())));
                  }
                  if (!postSnapshot.hasData ||
                      postSnapshot.data!.docs.isEmpty) {
                    return const SliverToBoxAdapter(
                        child: Padding(
                            padding: EdgeInsets.all(40.0),
                            child: Center(
                                child: Text(
                                    'Ainda não fez nenhuma publicação.'))));
                  }

                  final posts = postSnapshot.data!.docs;

                  return SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 2,
                      mainAxisSpacing: 2,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final postData =
                            posts[index].data() as Map<String, dynamic>;
                        return Image.network(
                          postData['imageURL'],
                          fit: BoxFit.cover,
                        );
                      },
                      childCount: posts.length,
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
