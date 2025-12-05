// Caminho: lib/modules/feed/widgets/post_card.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:piprojeto/modules/auth/models/services/firestore_service.dart';
import 'package:piprojeto/modules/auth/perfil_page.dart';
import 'package:piprojeto/modules/feed/coments/comments_page.dart';
import 'package:flutter_highlight/flutter_highlight.dart';
import 'package:flutter_highlight/themes/atom-one-dark.dart';
import '../../../../data/models/date_formatter.dart';
import 'feed_video_player.dart';

class PostCardWidget extends StatefulWidget {
  final DocumentSnapshot doc;
  const PostCardWidget({Key? key, required this.doc}) : super(key: key);

  @override
  _PostCardWidgetState createState() => _PostCardWidgetState();
}

class _PostCardWidgetState extends State<PostCardWidget> {
  final FirestoreService _firestoreService = FirestoreService();
  final String _currentUserId = FirebaseAuth.instance.currentUser!.uid;

  Map<String, dynamic> postData = {};
  String postId = '';

  late bool isLiked;
  late int likeCount;
  late List<dynamic> likes;

  @override
  void initState() {
    super.initState();
    postData = widget.doc.data() as Map<String, dynamic>;
    postId = widget.doc.id;

    likes = postData['likes'] ?? [];
    isLiked = likes.contains(_currentUserId);
    likeCount = likes.length;
  }

  Color _hexToColor(String hexCode) {
    try {
      String hex = hexCode.replaceAll('#', '');
      if (hex.length == 6) {
        hex = 'FF$hex';
      }
      return Color(int.parse(hex, radix: 16));
    } catch (e) {
      return Colors.blueAccent;
    }
  }

  // Detecta se é vídeo pelo tipo no banco ou pela extensão na URL
  bool _isVideo(String url, String type) {
    if (type == 'video') return true;
    String cleanUrl = url.split('?').first.toLowerCase();
    if (cleanUrl.endsWith('.mp4') ||
        cleanUrl.endsWith('.mov') ||
        cleanUrl.endsWith('.avi') ||
        cleanUrl.endsWith('.mkv')) {
      return true;
    }
    return false;
  }

  void _showDeleteDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          title: const Text('Confirmar Exclusão'),
          content: const Text(
            'Você tem certeza que quer deletar este post? Esta ação não pode ser desfeita.',
          ),
          actions: [
            TextButton(
              child: const Text('Cancelar'),
              onPressed: () {
                Navigator.of(ctx).pop();
              },
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Deletar'),
              onPressed: () async {
                try {
                  await _firestoreService.deletePost(postId);
                  Navigator.of(ctx).pop();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Post deletado com sucesso!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } catch (e) {
                  Navigator.of(ctx).pop();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Erro ao deletar: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    String idAutor = postData['idAutor'] ?? '';
    String nomeAutor = postData['userName'] ?? 'Usuário';
    String descricao = postData['description'] ?? '';
    String codigo = postData['codeSnippet'] ?? '';
    String linguagem = postData['language'] ?? '...';
    Timestamp? timestamp = postData['timestamp'];
    String mediaUrl = postData['mediaUrl'] ?? '';
    String mediaType = postData['mediaType'] ?? '';

    bool isPostOwner = idAutor == _currentUserId;
    String languageForHighlight = linguagem.toLowerCase();
    if (languageForHighlight == 'flutter') {
      languageForHighlight = 'dart';
    }

    String timeAgo = formatTimeAgo(timestamp);

    bool isVideoContent = false;
    if (mediaUrl.isNotEmpty) {
      isVideoContent = _isVideo(mediaUrl, mediaType);
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- HEADER ---
            Row(
              children: [
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PerfilPage(userId: idAutor),
                      ),
                    );
                  },
                  child: StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('usuarios')
                        .doc(idAutor)
                        .snapshots(),
                    builder: (context, userSnap) {
                      final Map<String, dynamic>? userData =
                          userSnap.data?.data() as Map<String, dynamic>?;
                      final String currentFotoUrl = userData?['fotoUrl'] ?? '';
                      final String colorHex =
                          userData?['nameColor'] ?? '#42A5F5';
                      final bool isVerified = userData?['isVerified'] ?? false;

                      Color nameColor = _hexToColor(colorHex);

                      return Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundImage: currentFotoUrl.isNotEmpty
                                ? NetworkImage(currentFotoUrl)
                                : null,
                            child: currentFotoUrl.isEmpty
                                ? const Icon(Icons.person, size: 18)
                                : null,
                          ),
                          const SizedBox(width: 10),
                          Row(
                            children: [
                              Text(
                                nomeAutor,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: nameColor,
                                ),
                              ),
                              const SizedBox(width: 4),
                              if (isVerified)
                                const Icon(
                                  Icons.verified,
                                  color: Colors.lightBlue,
                                  size: 18,
                                ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const Spacer(),
                if (isPostOwner)
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'delete') {
                        _showDeleteDialog(context);
                      }
                    },
                    itemBuilder: (BuildContext context) => [
                      const PopupMenuItem<String>(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, color: Colors.red),
                            SizedBox(width: 8),
                            Text(
                              'Deletar Post',
                              style: TextStyle(color: Colors.red),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),

            const SizedBox(height: 12),
            Text(descricao, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 10),

            // 🟢 MÍDIA (VÍDEO OU IMAGEM)
            if (mediaUrl.isNotEmpty) ...[
              if (isVideoContent)
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: FeedVideoPlayer(videoUrl: mediaUrl),
                )
              else
                Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[900],
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: Image.network(
                      mediaUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const Center(
                          child: Icon(
                            Icons.broken_image,
                            color: Colors.white24,
                            size: 40,
                          ),
                        );
                      },
                    ),
                  ),
                ),
            ] else if (codigo.isNotEmpty) ...[
              // 🟢 CÓDIGO
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color:
                      atomOneDarkTheme['root']?.backgroundColor ??
                      Colors.grey[900],
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Stack(
                  children: [
                    HighlightView(
                      codigo,
                      language: languageForHighlight,
                      theme: atomOneDarkTheme,
                      padding: const EdgeInsets.all(8),
                      textStyle: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                        color: Color(0xffABB2BF),
                      ),
                    ),
                    Positioned(
                      top: 5,
                      right: 5,
                      child: Chip(
                        label: Text(linguagem),
                        labelStyle: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                        ),
                        padding: EdgeInsets.zero,
                        backgroundColor: Colors.white24,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 8),

            // --- AÇÕES ---
            Row(
              children: [
                IconButton(
                  padding: const EdgeInsets.all(0),
                  constraints: const BoxConstraints(),
                  icon: Icon(
                    isLiked ? Icons.favorite : Icons.favorite_border,
                    color: isLiked ? Colors.red : Colors.grey,
                  ),
                  onPressed: () {
                    setState(() {
                      if (isLiked) {
                        isLiked = false;
                        likeCount -= 1;
                      } else {
                        isLiked = true;
                        likeCount += 1;
                      }
                    });
                    _firestoreService.toggleLikePost(postId);
                  },
                ),
                const SizedBox(width: 4),
                Text(
                  '$likeCount',
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
                const SizedBox(width: 16),
                IconButton(
                  padding: const EdgeInsets.all(0),
                  constraints: const BoxConstraints(),
                  icon: const Icon(
                    Icons.mode_comment_outlined,
                    color: Colors.grey,
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CommentsPage(postId: postId),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 4),
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('posts')
                      .doc(postId)
                      .collection('comentarios')
                      .snapshots(),
                  builder: (context, commentSnapshot) {
                    final commentCount = commentSnapshot.data?.docs.length ?? 0;
                    return Text(
                      '$commentCount',
                      style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                    );
                  },
                ),
                const Spacer(),
                Text(
                  timeAgo,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
