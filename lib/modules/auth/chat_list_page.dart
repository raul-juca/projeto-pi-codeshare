import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'chat_page.dart';

class ChatListPage extends StatefulWidget {
  const ChatListPage({super.key});

  @override
  State<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends State<ChatListPage> {
  @override
  void initState() {
    super.initState();
    _clearUnreadCount();
  }

  void _clearUnreadCount() {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      FirebaseFirestore.instance
          .collection('usuarios')
          .doc(currentUser.uid)
          .update({'unreadMessageCount': 0});
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Conversas")),
        body: const Center(child: Text("Faça login para ver suas conversas")),
      );
    }

    final String currentUserId = currentUser.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Suas conversas"),
        backgroundColor: Colors.deepPurple,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('chats')
            .where('participants', arrayContains: currentUserId)
            .orderBy('lastMessageTimestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            print("Erro do Firestore: ${snapshot.error}");
            return Center(child: Text("Erro: ${snapshot.error}"));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Nenhuma conversa encontrada."));
          }

          final chats = snapshot.data!.docs;

          return ListView.builder(
            itemCount: chats.length,
            itemBuilder: (context, index) {
              final chatDoc = chats[index];
              final chatData = chatDoc.data() as Map<String, dynamic>;
              final chatId = chatDoc.id;

              final otherUserId = (chatData['participants'] as List).firstWhere(
                (id) => id != currentUserId,
                orElse: () => null,
              );

              if (otherUserId == null) {
                return const SizedBox.shrink();
              }

              bool isUnread = chatData['lastMessageSenderId'] != currentUserId;

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('usuarios')
                    .doc(otherUserId)
                    .get(),
                builder: (context, userSnapshot) {
                  if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
                    return const ListTile(title: Text("Carregando usuário..."));
                  }

                  final userData =
                      userSnapshot.data!.data() as Map<String, dynamic>?;

                  final userName = userData?['nome'] ?? 'Usuário';
                  final userPhoto = userData?['fotoUrl'] ?? '';

                  return ListTile(
                    leading: CircleAvatar(
                      backgroundImage:
                          (userPhoto != null && userPhoto.isNotEmpty)
                          ? NetworkImage(userPhoto)
                          : null,
                      child: (userPhoto == null || userPhoto.isEmpty)
                          ? Text(userName[0].toUpperCase())
                          : null,
                    ),
                    title: Text(
                      userName,
                      style: TextStyle(
                        fontWeight: isUnread
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    subtitle: Text(
                      chatData['lastMessage'] ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: isUnread
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isUnread
                            ? Theme.of(context).textTheme.bodyLarge?.color
                            : Colors.grey[600],
                      ),
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChatPage(
                            chatId: chatId,
                            targetUserId: otherUserId,
                            targetUserName: userName,
                            targetUserPhotoUrl: userPhoto,
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
