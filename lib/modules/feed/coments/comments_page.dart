// Caminho: lib/modules/feed/coments/comments_page.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../modules/auth/models/services/firestore_service.dart';
import '../../../data/models/date_formatter.dart'; // 💡 IMPORT CORRIGIDO

class CommentsPage extends StatefulWidget {
  final String postId;
  const CommentsPage({Key? key, required this.postId}) : super(key: key);

  @override
  _CommentsPageState createState() => _CommentsPageState();
}

class _CommentsPageState extends State<CommentsPage> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _commentController = TextEditingController();
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _checkAdminStatus();
  }

  void _checkAdminStatus() async {
    final isAdmin = await _firestoreService.amIAdmin();
    setState(() {
      _isAdmin = isAdmin;
    });
  }

  void _postComment() async {
    // 💡 Checagem de Banimento
    final isBanned = await _firestoreService.isCurrentUserBanned();
    if (isBanned) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Conta banida. Ação negada.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    if (_commentController.text.trim().isNotEmpty) {
      String commentText = _commentController.text;
      setState(() {
        _commentController.clear();
      });
      await _firestoreService.addComment(widget.postId, commentText);
    }
  }

  void _deleteComment(
    String commentId,
    String commentOwnerId,
    String commentUserName,
  ) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir Comentário'),
        content: Text(
          'Tem certeza que deseja excluir o comentário de $commentUserName?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _firestoreService.deleteComment(
          widget.postId,
          commentId,
          commentOwnerId,
        );
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Comentário deletado.')));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Erro: ${e.toString()}')));
        }
      }
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Comentários')),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('posts')
                  .doc(widget.postId)
                  .collection('comentarios')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text('Seja o primeiro a comentar!'),
                  );
                }

                var docs = snapshot.data!.docs;

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    var commentDoc = docs[index];
                    var commentData = commentDoc.data() as Map<String, dynamic>;
                    String userName = commentData['userName'] ?? 'Usuário';
                    String text = commentData['text'] ?? '';
                    String commentOwnerId = commentData['userId'] ?? '';
                    Timestamp? timestamp = commentData['timestamp'];

                    bool canDelete =
                        commentOwnerId == currentUserId || _isAdmin;

                    String timeAgo = formatTimeAgo(timestamp);

                    return ListTile(
                      title: Text(
                        userName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      // 💡 SUBTÍTULO AGORA MOSTRA O TEXTO E O TEMPO
                      subtitle: Row(
                        children: [
                          Expanded(child: Text(text)),
                          const SizedBox(width: 8),
                          Text(
                            timeAgo,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),

                      trailing: canDelete
                          ? IconButton(
                              icon: const Icon(
                                Icons.delete,
                                color: Colors.grey,
                              ),
                              onPressed: () => _deleteComment(
                                commentDoc.id,
                                commentOwnerId,
                                userName,
                              ),
                            )
                          : null,
                    );
                  },
                );
              },
            ),
          ),

          // 2. Campo de Enviar Comentário
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    decoration: const InputDecoration(
                      hintText: 'Adicionar um comentário...',
                      border: OutlineInputBorder(),
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (value) => _postComment(),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: _postComment,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
