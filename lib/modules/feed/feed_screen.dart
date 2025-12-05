// Caminho: lib/modules/feed/feed_screen.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:piprojeto/modules/auth/chat_list_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:piprojeto/modules/feed/widgets/post_card.dart';
import 'package:badges/badges.dart' as badges;

class FeedScreen extends StatefulWidget {
  const FeedScreen({Key? key}) : super(key: key);

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  // STREAM PARA O BADGE (GLOBAL)
  Stream<DocumentSnapshot> _getUnreadStream() {
    final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (currentUserId.isEmpty) {
      return Stream.empty();
    }
    return FirebaseFirestore.instance
        .collection('usuarios')
        .doc(currentUserId)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // 🎨 AJUSTES DE ESTILO:
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true, // Centralizado!
        title: const Text(
          'CodeShare', // Apenas o nome limpo
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
            color: Color(0xFF5E60CE), // Cor roxa mantida
          ),
        ),
        actions: [
          // ÍCONE DE MENSAGEM COM BADGE
          StreamBuilder<DocumentSnapshot>(
            stream: _getUnreadStream(),
            builder: (context, snapshot) {
              int unreadCount = 0;
              if (snapshot.hasData && snapshot.data!.exists) {
                unreadCount =
                    (snapshot.data!.data() as Map<String, dynamic>).containsKey(
                      'unreadMessageCount',
                    )
                    ? snapshot.data!['unreadMessageCount']
                    : 0;
              }
              bool hasUnread = unreadCount > 0;

              return Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: badges.Badge(
                  showBadge: hasUnread,
                  badgeContent: null,
                  badgeStyle: const badges.BadgeStyle(badgeColor: Colors.red),
                  position: badges.BadgePosition.topEnd(top: 0, end: 0),
                  child: IconButton(
                    icon: const Icon(Icons.send_outlined, size: 28),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ChatListPage(),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('posts')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text("Erro ao carregar os posts."));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Nenhum post encontrado."));
          }

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var doc = snapshot.data!.docs[index];
              return PostCardWidget(doc: doc);
            },
          );
        },
      ),
    );
  }
}
