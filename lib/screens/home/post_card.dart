import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PostCard extends StatefulWidget {
  final String postId;
  final String authorName;
  final String imageUrl;
  final String caption;
  final List<String> likes;

  const PostCard({
    super.key,
    required this.postId,
    required this.authorName,
    required this.imageUrl,
    required this.caption,
    required this.likes,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  final currentUser = FirebaseAuth.instance.currentUser!;

  // Função para dar/tirar o gosto
  void toggleLike() {
    // Verifica se o utilizador já gostou do post
    final bool isLiked = widget.likes.contains(currentUser.uid);

    final postRef =
        FirebaseFirestore.instance.collection('posts').doc(widget.postId);

    if (isLiked) {
      // Se já gostou, remove o ID da lista
      postRef.update({
        'likes': FieldValue.arrayRemove([currentUser.uid])
      });
    } else {
      // Se não gostou, adiciona o ID à lista
      postRef.update({
        'likes': FieldValue.arrayUnion([currentUser.uid])
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Verifica se o utilizador atual já gostou do post para decidir o ícone
    final bool isLiked = widget.likes.contains(currentUser.uid);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text(
              widget.authorName,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          Image.network(
            widget.imageUrl,
            fit: BoxFit.cover,
            width: double.infinity,
            height: 350,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return const SizedBox(
                height: 350,
                child: Center(child: CircularProgressIndicator()),
              );
            },
          ),
          if (widget.caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(widget.caption),
            ),

          // **** NOVA SECÇÃO DE GOSTOS ****
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    isLiked
                        ? Icons.favorite
                        : Icons.favorite_border, // Ícone muda se já gostou
                    color: isLiked ? Colors.red : Colors.grey,
                  ),
                  onPressed:
                      toggleLike, // Chama a nossa função ao ser pressionado
                ),
                Text('${widget.likes.length} gostos'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
