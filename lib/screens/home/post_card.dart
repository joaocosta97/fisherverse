import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PostCard extends StatefulWidget {
  // Adicionamos os novos campos que vêm do home_screen
  final String postId;
  final String authorName;
  final String imageUrl;
  final String caption;
  final List<String> likes;
  final String weight;
  final String location;

  const PostCard({
    super.key,
    required this.postId,
    required this.authorName,
    required this.imageUrl,
    required this.caption,
    required this.likes,
    required this.weight,
    required this.location,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  final currentUser = FirebaseAuth.instance.currentUser!;

  // A lógica para dar/tirar o gosto permanece a mesma
  void toggleLike() {
    final bool isLiked = widget.likes.contains(currentUser.uid);
    final postRef =
        FirebaseFirestore.instance.collection('posts').doc(widget.postId);

    if (isLiked) {
      postRef.update({
        'likes': FieldValue.arrayRemove([currentUser.uid])
      });
    } else {
      postRef.update({
        'likes': FieldValue.arrayUnion([currentUser.uid])
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isLiked = widget.likes.contains(currentUser.uid);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cabeçalho com o nome do autor
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text(
              widget.authorName,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),

          // Imagem da captura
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

          // **** ESTA É A NOVA SECÇÃO PARA MOSTRAR OS DETALHES ****
          // Só aparece se o peso OU a localização tiverem sido preenchidos
          if (widget.weight.isNotEmpty || widget.location.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  if (widget.weight.isNotEmpty) ...[
                    Icon(Icons.monitor_weight_outlined,
                        size: 18, color: Colors.grey[700]),
                    const SizedBox(width: 4),
                    Text(widget.weight,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(width: 16),
                  ],
                  if (widget.location.isNotEmpty) ...[
                    Icon(Icons.location_on_outlined,
                        size: 18, color: Colors.grey[700]),
                    const SizedBox(width: 4),
                    // O Expanded garante que o texto da localização não quebra a linha
                    Expanded(
                        child: Text(widget.location,
                            overflow: TextOverflow.ellipsis)),
                  ],
                ],
              ),
            ),
          // **********************************************************

          // Legenda da publicação
          if (widget.caption.isNotEmpty)
            Padding(
              // Padding ajustado para ficar bem com a nova secção
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(widget.caption),
            ),

          // Secção de gostos
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    isLiked ? Icons.favorite : Icons.favorite_border,
                    color: isLiked ? Colors.red : Colors.grey,
                  ),
                  onPressed: toggleLike,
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
