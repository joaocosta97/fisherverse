import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart'; // Import necessário para apagar imagens
// Importar todos os ecrãs para onde podemos navegar
import 'package:fisherverse/screens/profile/edit_profile_screen.dart';
import 'package:fisherverse/screens/settings/settings_screen.dart';
import 'package:fisherverse/screens/tacklebox/add_tackle_item_screen.dart';
import 'package:fisherverse/screens/tacklebox/edit_tackle_item_screen.dart'; // Import do ecrã de edição
import 'package:flutter/material.dart';

// --- Widget TackleBoxTab ---
// Este widget lê e mostra a lista de material, incluindo o modal e a lógica de apagar/editar
class TackleBoxTab extends StatelessWidget {
  const TackleBoxTab({super.key});

  // Função para mostrar o modal com os detalhes do item
  void _showItemDetailsDialog(
      BuildContext context, String itemId, Map<String, dynamic> itemData) {
    final currentUser = FirebaseAuth.instance.currentUser!;
    final imageUrl = itemData['imageUrl'] as String?;
    final notes = itemData['notes'] as String?;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          contentPadding: EdgeInsets.zero,
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (imageUrl != null)
                  Image.network(imageUrl,
                      fit: BoxFit.cover, width: double.infinity, height: 200),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(itemData['name'] ?? 'Sem nome',
                          style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 8),
                      Text('Tipo: ${itemData['type'] ?? 'N/A'}',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 16),
                      if (notes != null && notes.isNotEmpty) ...[
                        Text('Notas:',
                            style: Theme.of(context).textTheme.titleSmall),
                        const SizedBox(height: 4),
                        Text(notes),
                      ]
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Apagar'),
              onPressed: () {
                Navigator.of(context).pop();
                _confirmDeleteItem(context, currentUser.uid, itemId, imageUrl);
              },
            ),
            // Botão Editar AGORA NAVEGA PARA EditTackleItemScreen
            TextButton(
              child: const Text('Editar'),
              onPressed: () {
                Navigator.of(context).pop(); // Fecha o modal
                Navigator.of(context).push(
                  // Navega para o ecrã de edição
                  MaterialPageRoute(
                    builder: (context) => EditTackleItemScreen(
                      itemId: itemId, // Passa o ID
                      initialData: itemData, // Passa os dados
                    ),
                  ),
                );
              },
            ),
            TextButton(
              child: const Text('Fechar'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  // Função para confirmar e apagar o item (incluindo imagem no Storage)
  Future<void> _confirmDeleteItem(BuildContext context, String userId,
      String itemId, String? imageUrl) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Apagar Item'),
          content: const Text(
              'Tem a certeza que deseja apagar este item do seu material?'),
          actions: <Widget>[
            TextButton(
                child: const Text('Cancelar'),
                onPressed: () => Navigator.of(context).pop(false)),
            TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Apagar'),
                onPressed: () => Navigator.of(context).pop(true)),
          ],
        );
      },
    );

    if (confirmed == true) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('tacklebox')
            .doc(itemId)
            .delete();
        if (imageUrl != null && imageUrl.isNotEmpty) {
          try {
            final storageRef = FirebaseStorage.instance.refFromURL(imageUrl);
            await storageRef.delete();
          } catch (e) {
            print("Erro (ignorável) ao apagar imagem do Storage: $e");
          }
        }
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Item apagado.')));
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Erro ao apagar item: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null)
      return const Center(child: Text('Erro: Utilizador não encontrado.'));

    return Scaffold(
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .collection('tacklebox')
            .orderBy('addedTimestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            // Adicionar tratamento de erro
            return const Center(child: Text('Erro ao carregar o material.'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('Ainda não adicionou material.'));
          }
          final items = snapshot.data!.docs;

          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) {
              final itemData = items[index].data() as Map<String, dynamic>;
              final itemId = items[index].id;
              final imageUrl = itemData['imageUrl'] as String?;

              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.grey[200],
                  backgroundImage:
                      imageUrl != null ? NetworkImage(imageUrl) : null,
                  child: imageUrl == null
                      ? const Icon(Icons.inventory_2_outlined)
                      : null,
                ),
                title: Text(itemData['name'] ?? 'Sem nome'),
                subtitle: Text(itemData['type'] ?? 'Sem tipo'),
                onTap: () {
                  _showItemDetailsDialog(context, itemId, itemData);
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(MaterialPageRoute(
              builder: (context) => const AddTackleItemScreen()));
        },
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
        tooltip: 'Adicionar Material',
      ),
    );
  }
}
// --- FIM do Widget TackleBoxTab ---

// --- Widget ProfileScreen ---
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.userChanges(),
        builder: (context, userSnapshot) {
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!userSnapshot.hasData) {
            return const Center(child: Text('Utilizador não encontrado.'));
          }

          final currentUser = userSnapshot.data!;

          return NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return <Widget>[
                // AppBar Expansível com Foto, Nome e Botões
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
                        Navigator.of(context).push(MaterialPageRoute(
                            builder: (context) => const EditProfileScreen()));
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.settings),
                      tooltip: 'Definições',
                      onPressed: () {
                        Navigator.of(context).push(MaterialPageRoute(
                            builder: (context) => const SettingsScreen()));
                      },
                    ),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    title: Text(currentUser.displayName ??
                        currentUser.email ??
                        'Perfil'),
                    centerTitle: true,
                    background: Center(
                      child: CircleAvatar(
                        radius: 50,
                        backgroundColor: Colors.white24,
                        backgroundImage: currentUser.photoURL != null
                            ? NetworkImage(currentUser.photoURL!)
                            : null,
                        child: currentUser.photoURL == null
                            ? const Icon(Icons.person,
                                size: 60, color: Colors.white70)
                            : null,
                      ),
                    ),
                  ),
                ),
                // Barra de Separadores
                SliverPersistentHeader(
                  delegate: _SliverAppBarDelegate(
                    TabBar(
                      controller: _tabController,
                      labelColor: Colors.blue[800],
                      unselectedLabelColor: Colors.grey,
                      indicatorColor: Colors.blue[800],
                      tabs: const [
                        Tab(icon: Icon(Icons.grid_on), text: "Publicações"),
                        Tab(
                            icon: Icon(Icons.inventory_2_outlined),
                            text: "Material"),
                      ],
                    ),
                  ),
                  pinned: true,
                ),
              ];
            },
            // Conteúdo dos Separadores
            body: TabBarView(
              controller: _tabController,
              children: [
                // Separador 1: Grelha de Posts
                _buildPostsGrid(currentUser.uid),
                // Separador 2: Tackle Box (usa o widget definido acima)
                const TackleBoxTab(),
              ],
            ),
          );
        },
      ),
    );
  }

  // Função auxiliar para construir a grelha de posts
  Widget _buildPostsGrid(String userId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('posts')
          .where('authorUid', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, postSnapshot) {
        if (postSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (postSnapshot.hasError) {
          return const Center(child: Text('Erro ao carregar publicações.'));
        }
        if (!postSnapshot.hasData || postSnapshot.data!.docs.isEmpty) {
          return const Center(child: Text('Ainda não fez nenhuma publicação.'));
        }
        final posts = postSnapshot.data!.docs;

        return GridView.builder(
          padding: const EdgeInsets.all(2.0),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, crossAxisSpacing: 2, mainAxisSpacing: 2),
          itemCount: posts.length,
          itemBuilder: (context, index) {
            final postData = posts[index].data() as Map<String, dynamic>;
            final imageUrl = postData['imageURL'];
            if (imageUrl == null) {
              return Container(
                  color: Colors.grey[300],
                  child: const Icon(Icons.image_not_supported));
            }
            return Image.network(imageUrl, fit: BoxFit.cover);
          },
        );
      },
    );
  }
}
// --- FIM do Widget ProfileScreen ---

// --- Classe Auxiliar _SliverAppBarDelegate ---
class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate(this._tabBar);
  final TabBar _tabBar;

  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(color: Colors.white, child: _tabBar);
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}
// --- FIM da Classe Auxiliar ---
