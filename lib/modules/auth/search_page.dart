// Caminho: lib/modules/auth/search_page.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:piprojeto/modules/auth/perfil_page.dart';
import 'package:piprojeto/modules/feed/widgets/post_card.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({Key? key}) : super(key: key);

  @override
  _SearchPageState createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Busca de Usuários
  Widget _buildUserSearch() {
    if (_query.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    Stream<QuerySnapshot> stream = FirebaseFirestore.instance
        .collection('usuarios')
        .where('nome_search', isGreaterThanOrEqualTo: _query)
        .where('nome_search', isLessThan: _query + '\uf8ff')
        .limit(10)
        .snapshots();

    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const SliverToBoxAdapter(
            child: Center(child: CircularProgressIndicator()),
          );
        if (snapshot.data!.docs.isEmpty) {
          return const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Text("Nenhum usuário encontrado."),
            ),
          );
        }

        return SliverList(
          delegate: SliverChildBuilderDelegate((context, index) {
            var data =
                snapshot.data!.docs[index].data() as Map<String, dynamic>;
            String fotoUrl = data['fotoUrl'] ?? '';

            return ListTile(
              leading: CircleAvatar(
                backgroundImage: fotoUrl.isNotEmpty
                    ? NetworkImage(fotoUrl)
                    : null,
                child: fotoUrl.isEmpty ? const Icon(Icons.person) : null,
              ),
              title: Text(data['nome'] ?? 'Usuário'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PerfilPage(userId: data['uid']),
                  ),
                );
              },
            );
          }, childCount: snapshot.data!.docs.length),
        );
      },
    );
  }

  // Busca de Posts
  Widget _buildPostSearch() {
    if (_query.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    Stream<QuerySnapshot> stream = FirebaseFirestore.instance
        .collection('posts')
        .where('language_search', isGreaterThanOrEqualTo: _query)
        .where('language_search', isLessThan: _query + '\uf8ff')
        .limit(10)
        .snapshots();

    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const SliverToBoxAdapter(
            child: Center(child: CircularProgressIndicator()),
          );
        if (snapshot.data!.docs.isEmpty) {
          return const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Text("Nenhum post encontrado para esta linguagem."),
            ),
          );
        }

        return SliverList(
          delegate: SliverChildBuilderDelegate((context, index) {
            var doc = snapshot.data!.docs[index];
            return PostCardWidget(doc: doc);
          }, childCount: snapshot.data!.docs.length),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // 🎨 ESTILO APLICADO AQUI
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        automaticallyImplyLeading: false,
        title: const Text(
          'Buscar', // <--- MUDADO AQUI
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
            color: Color(0xFF5E60CE), // Roxo
          ),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          // A Barra de Busca (Fica abaixo do título)
          SliverAppBar(
            pinned: true,
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            automaticallyImplyLeading: false,
            title: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Buscar usuários ou linguagens...',
                border: InputBorder.none,
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) {
                setState(() {
                  _query = value.toLowerCase();
                });
              },
            ),
          ),

          if (_query.isNotEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  "Usuários",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),

          _buildUserSearch(),

          if (_query.isNotEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  "Posts por Linguagem",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),

          _buildPostSearch(),
        ],
      ),
    );
  }
}
