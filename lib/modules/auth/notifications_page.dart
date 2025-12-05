import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'models/services/firestore_service.dart';
import 'perfil_page.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({Key? key}) : super(key: key);

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  final FirestoreService _firestoreService = FirestoreService();

  @override
  void initState() {
    super.initState();
    _markAllNotificationsAsRead();
  }

  Future<void> _markAllNotificationsAsRead() async {
    try {
      QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(currentUserId)
          .collection('notifications')
          .where('read', isEqualTo: false)
          .get();

      WriteBatch batch = FirebaseFirestore.instance.batch();

      for (DocumentSnapshot doc in querySnapshot.docs) {
        batch.update(doc.reference, {'read': true});
      }
      await batch.commit();
      print("Notificações marcadas como lidas!");
    } catch (e) {
      print("Erro ao marcar notificações como lidas: $e");
    }
  }

  Widget _buildNotificationTile(
    Map<String, dynamic> data,
    List<dynamic> myFollowingList,
  ) {
    String type = data['type'] ?? '';
    String fromUserName = data['fromUserName'] ?? 'Alguém';
    String fromUserPhotoUrl = data['fromUserPhotoUrl'] ?? '';
    String fromUserId = data['fromUserId'] ?? '';
    String postId = data['postId'] ?? '';

    String title;
    String subtitle = '';
    IconData iconData;
    Color iconColor;
    Widget? trailingButton;

    if (type == 'like') {
      title = '$fromUserName curtiu seu post.';
      iconData = Icons.favorite;
      iconColor = Colors.red;
    } else if (type == 'comment') {
      title = '$fromUserName comentou no seu post.';
      subtitle = data['commentText'] ?? '';
      iconData = Icons.comment;
      iconColor = Colors.blue;
    } else if (type == 'follow') {
      title = '$fromUserName começou a te seguir.';
      iconData = Icons.person_add;
      iconColor = Colors.green;
      subtitle = '@$fromUserName';

      if (fromUserId.isNotEmpty) {
        bool isFollowingBack = myFollowingList.contains(fromUserId);

        if (isFollowingBack) {
          trailingButton = ElevatedButton(
            onPressed: () {
              _firestoreService.unfollowUser(fromUserId);
            },
            child: Text("Seguindo"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey[300],
              foregroundColor: Colors.black,
            ),
          );
        } else {
          trailingButton = ElevatedButton(
            onPressed: () {
              _firestoreService.followUser(fromUserId);
            },
            child: Text("Seguir de volta"),
          );
        }
      }
    } else {
      title = 'Nova notificação';
      iconData = Icons.notifications;
      iconColor = Colors.grey;
    }

    return ListTile(
      leading: CircleAvatar(
        radius: 25,
        backgroundColor: Colors.grey.shade200,
        backgroundImage: fromUserPhotoUrl.isNotEmpty
            ? NetworkImage(fromUserPhotoUrl)
            : null,
        child: fromUserPhotoUrl.isEmpty
            ? Icon(iconData, color: iconColor, size: 20)
            : null,
      ),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.bold)),
      subtitle: subtitle.isNotEmpty
          ? Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis)
          : null,
      trailing: trailingButton,
      onTap: () {
        if (type == 'like' || type == 'comment') {
          print("Clicou na notificação do post: $postId");
        } else if (type == 'follow') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PerfilPage(userId: fromUserId),
            ),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        automaticallyImplyLeading: false,
        title: const Text(
          'Atividade',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
            color: Color(0xFF5E60CE),
          ),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('usuarios')
            .doc(currentUserId)
            .snapshots(),
        builder: (context, userSnapshot) {
          if (!userSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final userData = userSnapshot.data!.data() as Map<String, dynamic>;
          final List<dynamic> myFollowingList = userData['seguindo'] ?? [];

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('usuarios')
                .doc(currentUserId)
                .collection('notifications')
                .orderBy('timestamp', descending: true)
                .limit(50)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(
                  child: Text(
                    'Nenhuma atividade ainda.',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                );
              }

              var docs = snapshot.data!.docs;

              return ListView.builder(
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  var data = docs[index].data() as Map<String, dynamic>;
                  return _buildNotificationTile(data, myFollowingList);
                },
              );
            },
          );
        },
      ),
    );
  }
}
