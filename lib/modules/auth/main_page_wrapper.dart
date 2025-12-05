import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:badges/badges.dart' as badges;
import 'package:cloud_firestore/cloud_firestore.dart';

import '../feed/feed_screen.dart';
import 'perfil_page.dart';
import '../feed/widgets/create_post/create_post_page.dart';
import 'search_page.dart';
import '../auth/notifications_page.dart';

class MainPageWrapper extends StatefulWidget {
  const MainPageWrapper({super.key});

  @override
  State<MainPageWrapper> createState() => _MainPageWrapperState();
}

class _MainPageWrapperState extends State<MainPageWrapper> {
  int _pageIndex = 0;
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();

    _pages = [
      FeedScreen(),
      const SearchPage(),
      const NotificationsPage(),
      PerfilPage(userId: currentUserId),
    ];
  }

  Stream<QuerySnapshot> getUnreadNotificationsStream() {
    return FirebaseFirestore.instance
        .collection('usuarios')
        .doc(currentUserId)
        .collection('notifications')
        .where('read', isEqualTo: false)
        .snapshots();
  }

  int _getPageIndexFromIconIndex(int iconIndex) {
    if (iconIndex == 0) return 0;
    if (iconIndex == 1) return 1;
    if (iconIndex == 3) return 2;
    if (iconIndex == 4) return 3;

    return 0;
  }

  void _showFloatingMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.edit, color: Colors.deepPurple),
                title: const Text('Nova Publicação (Texto/Código)'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CreatePostPage(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.image, color: Colors.green),
                title: const Text('Fotos/Imagens'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          const CreatePostPage(initialMediaType: 'image'),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.videocam, color: Colors.red),
                title: const Text('Vídeos'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          const CreatePostPage(initialMediaType: 'video'),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,

      body: _pages[_pageIndex],

      floatingActionButton: FloatingActionButton(
        onPressed: () => _showFloatingMenu(context),
        backgroundColor: const Color(0xFF5E60CE),
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

      bottomNavigationBar: CurvedNavigationBar(
        index: _pageIndex > 1 ? _pageIndex + 1 : _pageIndex,
        backgroundColor: Colors.transparent,
        color: const Color(0xFF5E60CE),
        animationDuration: const Duration(milliseconds: 300),
        onTap: (int iconIndex) {
          setState(() {
            _pageIndex = _getPageIndexFromIconIndex(iconIndex);
          });
        },
        items: [
          const Icon(Icons.home, color: Colors.white),
          const Icon(Icons.search, color: Colors.white),
          const SizedBox(width: 40),

          StreamBuilder<QuerySnapshot>(
            stream: getUnreadNotificationsStream(),
            builder: (context, snapshot) {
              int unreadCount =
                  snapshot.hasData && snapshot.data!.docs.isNotEmpty
                  ? snapshot.data!.docs.length
                  : 0;
              return badges.Badge(
                showBadge: unreadCount > 0,
                badgeContent: Text(
                  unreadCount.toString(),
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
                position: badges.BadgePosition.topEnd(top: -12, end: -12),
                child: const Icon(Icons.favorite_border, color: Colors.white),
              );
            },
          ),
          const Icon(Icons.person, color: Colors.white),
        ],
      ),
    );
  }
}
