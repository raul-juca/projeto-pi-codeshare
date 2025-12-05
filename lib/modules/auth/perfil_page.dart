// Caminho: lib/modules/auth/perfil_page.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../auth/models/services/firestore_service.dart';
import '../auth/edit_profile_page.dart';
import '../auth/chat_page.dart';
import '../feed/widgets/post_card.dart';

class PerfilPage extends StatefulWidget {
  final String userId;
  const PerfilPage({Key? key, required this.userId}) : super(key: key);

  @override
  State<PerfilPage> createState() => _PerfilPageState();
}

class _PerfilPageState extends State<PerfilPage> {
  final FirestoreService _firestoreService = FirestoreService();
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

  Color _hexToColor(String hexCode) {
    try {
      String hex = hexCode.replaceAll('#', '');
      if (hex.length == 6) hex = 'FF$hex';
      return Color(int.parse(hex, radix: 16));
    } catch (e) {
      return Colors.blueAccent;
    }
  }

  String _generateChatId(String userA, String userB) {
    return userA.hashCode <= userB.hashCode
        ? '${userA}_$userB'
        : '${userB}_$userA';
  }

  Future<void> _toggleVerified(String targetUserId, bool isVerified) async {
    try {
      await _firestoreService.setVerifiedStatus(targetUserId, !isVerified);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Usuário ${!isVerified ? 'VERIFICADO' : 'DESVERIFICADO'} com sucesso!',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ERRO: Permissão negada ou falha ao verificar.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isMyProfile = widget.userId == currentUserId;

    return Scaffold(
      appBar: AppBar(
        // 🎨 ESTILO FINAL DO TOPO
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        automaticallyImplyLeading: !isMyProfile,
        title: const Text(
          'Perfil',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
            color: Color(0xFF5E60CE), // Roxo
          ),
        ),
        actions: [
          if (isMyProfile)
            IconButton(
              icon: const Icon(Icons.logout, color: Colors.red),
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                if (mounted) {
                  Navigator.of(
                    context,
                  ).pushNamedAndRemoveUntil('/login', (route) => false);
                }
              },
            ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('usuarios')
            .doc(widget.userId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text("Usuário não encontrado."));
          }

          Map<String, dynamic> userData =
              snapshot.data!.data() as Map<String, dynamic>;

          int numSeguidores = (userData['seguidores'] ?? []).length;
          int numSeguindo = (userData['seguindo'] ?? []).length;
          String nomeUsuario = userData['nome'] ?? 'Usuário';
          String bio = userData['bio'] ?? '';
          String fotoUrl = userData['fotoUrl'] ?? '';
          String bannerUrl = userData['bannerUrl'] ?? '';
          String nameColorHex = userData['nameColor'] ?? '#42A5F5';
          bool isBanned = userData['isBanned'] ?? false;
          bool isVerified = userData['isVerified'] ?? false;

          Color userNameColor = _hexToColor(nameColorHex);

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          height: 160,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.deepPurple,
                            image: bannerUrl.isNotEmpty
                                ? DecorationImage(
                                    image: NetworkImage(bannerUrl),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                        ),
                        Positioned(
                          bottom: -50,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                CircleAvatar(
                                  radius: 58,
                                  backgroundColor: Theme.of(context).cardColor,
                                  child: CircleAvatar(
                                    radius: 52,
                                    backgroundImage: fotoUrl.isNotEmpty
                                        ? NetworkImage(fotoUrl)
                                        : null,
                                    child: fotoUrl.isEmpty
                                        ? Icon(
                                            Icons.person,
                                            size: 55,
                                            color: Theme.of(
                                              context,
                                            ).textTheme.bodyLarge?.color,
                                          )
                                        : null,
                                  ),
                                ),
                                if (isBanned)
                                  Positioned(
                                    bottom: 0,
                                    right: 5,
                                    child: Chip(
                                      label: const Text(
                                        'BANIDO',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                        ),
                                      ),
                                      backgroundColor: Colors.red,
                                      padding: EdgeInsets.zero,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 60),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          nomeUsuario,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: isBanned ? Colors.red : userNameColor,
                          ),
                        ),
                        const SizedBox(width: 4),
                        if (isVerified)
                          const Icon(
                            Icons.verified,
                            color: Colors.lightBlue,
                            size: 20,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Text(bio, style: const TextStyle(fontSize: 16)),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Text("$numSeguidores Seguidores"),
                        Text("$numSeguindo Seguindo"),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildButtons(context, userData, isBanned, isVerified),
                    const Divider(),
                  ],
                ),
              ),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('posts')
                    .where('idAutor', isEqualTo: widget.userId)
                    .snapshots(),
                builder: (context, postSnapshot) {
                  if (postSnapshot.connectionState == ConnectionState.waiting) {
                    return const SliverToBoxAdapter(
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (!postSnapshot.hasData ||
                      postSnapshot.data!.docs.isEmpty) {
                    return const SliverToBoxAdapter(
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.all(32.0),
                          child: Text("Este usuário ainda não postou."),
                        ),
                      ),
                    );
                  }

                  return SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      var doc = postSnapshot.data!.docs[index];
                      return PostCardWidget(doc: doc);
                    }, childCount: postSnapshot.data!.docs.length),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildButtons(
    BuildContext context,
    Map<String, dynamic> userData,
    bool isBanned,
    bool isVerified,
  ) {
    bool isCurrentUser = widget.userId == currentUserId;

    if (isCurrentUser) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          OutlinedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => EditProfilePage(userData: userData),
                ),
              );
            },
            child: const Text("Editar Perfil"),
          ),
        ],
      );
    }

    List seguidores = userData['seguidores'] ?? [];
    bool isFollowing = seguidores.contains(currentUserId);

    List<Widget> buttons = [];

    if (!_isAdmin) {
      buttons.add(
        ElevatedButton(
          onPressed: () {
            if (isFollowing) {
              _firestoreService.unfollowUser(widget.userId);
            } else {
              _firestoreService.followUser(widget.userId);
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: isFollowing ? Colors.grey : Colors.blueAccent,
          ),
          child: Text(isFollowing ? "Seguindo" : "Seguir"),
        ),
      );
      buttons.add(const SizedBox(width: 8));
    }

    buttons.add(
      OutlinedButton.icon(
        icon: const Icon(Icons.chat_bubble_outline, size: 16),
        label: const Text("Chat"),
        onPressed: () {
          String chatId = _generateChatId(currentUserId, widget.userId);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatPage(
                chatId: chatId,
                targetUserId: widget.userId,
                targetUserName: userData['nome'] ?? 'Usuário',
                targetUserPhotoUrl:
                    userData['fotoUrl'] ?? '', // 🟢 CORRIGIDO AQUI
              ),
            ),
          );
        },
      ),
    );

    if (_isAdmin) {
      buttons.add(const SizedBox(width: 8));
      buttons.add(
        ElevatedButton.icon(
          onPressed: () => _toggleVerified(widget.userId, isVerified),
          icon: Icon(isVerified ? Icons.close : Icons.verified_user, size: 18),
          label: Text(isVerified ? "Desverificar" : "Verificar"),
          style: ElevatedButton.styleFrom(
            backgroundColor: isVerified ? Colors.amber[700] : Colors.blueGrey,
            foregroundColor: Colors.white,
          ),
        ),
      );

      buttons.add(const SizedBox(width: 8));
      buttons.add(
        ElevatedButton.icon(
          onPressed: () async {
            try {
              await _firestoreService.banUser(widget.userId, !isBanned);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Usuário ${isBanned ? 'DESBANIDO' : 'BANIDO'} com sucesso!',
                    ),
                  ),
                );
              }
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('ERRO: Permissão negada ou falha.'),
                  ),
                );
              }
            }
          },
          icon: Icon(isBanned ? Icons.check_circle : Icons.block, size: 18),
          label: Text(isBanned ? "Desbanir" : "Banir"),
          style: ElevatedButton.styleFrom(
            backgroundColor: isBanned ? Colors.green : Colors.red,
            foregroundColor: Colors.white,
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: buttons,
      ),
    );
  }
}
