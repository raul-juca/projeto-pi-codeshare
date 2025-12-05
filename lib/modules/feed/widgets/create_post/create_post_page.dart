import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import '../../../auth/models/services/firestore_service.dart';

class CreatePostPage extends StatefulWidget {
  final String? initialMediaType;

  const CreatePostPage({Key? key, this.initialMediaType}) : super(key: key);

  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage> {
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _languageController = TextEditingController();

  File? _pickedMediaFile;
  String? _mediaType;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirestoreService _firestoreService = FirestoreService();

  bool _isLoading = false;
  static const String BUCKET_URL = 'gs://piflutter-3fb3c.firebasestorage.app';

  @override
  void initState() {
    super.initState();
    _mediaType = widget.initialMediaType;

    if (_mediaType != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _pickMedia();
      });
    }
  }

  Future<void> _pickMedia() async {
    final ImagePicker picker = ImagePicker();
    XFile? media;

    await Future.delayed(const Duration(milliseconds: 100));

    try {
      if (_mediaType == 'image') {
        media = await picker.pickImage(source: ImageSource.gallery);
      } else if (_mediaType == 'video') {
        media = await picker.pickVideo(source: ImageSource.gallery);
      } else {
        media = await picker.pickImage(source: ImageSource.gallery);
      }
    } catch (e) {
      print("Erro ao abrir galeria: $e");
    }

    if (media != null) {
      setState(() {
        _pickedMediaFile = File(media!.path);

        String? mime = media.mimeType;
        String path = media.path.toLowerCase();

        if (mime != null && mime.startsWith('video')) {
          _mediaType = 'video';
        } else if (path.endsWith('.mp4') ||
            path.endsWith('.mov') ||
            path.endsWith('.avi')) {
          _mediaType = 'video';
        } else {
          _mediaType = 'image';
        }

        print("Mídia selecionada: $_mediaType");
      });
    } else {
      if (_pickedMediaFile == null) {
        setState(() {
          _mediaType = null;
        });
      }
    }
  }

  String _capitalize(String s) {
    if (s.isEmpty) return "";
    return s[0].toUpperCase() + s.substring(1);
  }

  Future<void> _submitPost() async {
    if (await _firestoreService.isCurrentUserBanned()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sua conta está banida.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_descriptionController.text.isEmpty &&
        _codeController.text.isEmpty &&
        _pickedMediaFile == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Adicione conteúdo.')));
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final String currentUserId = _auth.currentUser!.uid;
      final explicitStorage = FirebaseStorage.instance.refFromURL(BUCKET_URL);
      String finalMediaUrl = '';

      if (_pickedMediaFile != null) {
        final String fileExtension = _mediaType == 'video' ? 'mp4' : 'jpg';
        final String fileName =
            '${currentUserId}_${DateTime.now().millisecondsSinceEpoch}.$fileExtension';

        final Uint8List bytes = await _pickedMediaFile!.readAsBytes();
        final ref = explicitStorage.child('posts_media').child(fileName);

        final metadata = SettableMetadata(
          contentType: _mediaType == 'video' ? 'video/mp4' : 'image/jpeg',
        );

        await ref.putData(bytes, metadata);
        finalMediaUrl = await ref.getDownloadURL();
      }

      final userDoc = await _db.collection('usuarios').doc(currentUserId).get();
      final String userName = userDoc.data()?['nome'] ?? 'Usuário';
      final String userPhotoUrl = userDoc.data()?['fotoUrl'] ?? '';

      final String description = _descriptionController.text;
      final String codeSnippet = _pickedMediaFile == null
          ? _codeController.text
          : '';
      String language = _pickedMediaFile == null
          ? _languageController.text.trim()
          : '';

      String languageCapitalized = _capitalize(language);
      String languageSearch = language.toLowerCase();

      final Map<String, dynamic> postData = {
        'idAutor': currentUserId,
        'userName': userName,
        'userPhotoUrl': userPhotoUrl,

        'description': description,
        'codeSnippet': codeSnippet,
        'language': languageCapitalized,
        'language_search': languageSearch,

        'mediaUrl': finalMediaUrl,
        'mediaType': _mediaType,

        'timestamp': FieldValue.serverTimestamp(),
        'likes': [],
      };

      await _db.collection('posts').add(postData);

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      String errorMsg = e.toString().contains('403')
          ? 'ERRO DE PERMISSÃO (403): Verifique as regras do Storage.'
          : 'Erro ao postar: $e';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(errorMsg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    bool hasMedia = _pickedMediaFile != null;
    bool showCodeInputs = _pickedMediaFile == null && _mediaType == null;
    bool isWaitingForMedia = _pickedMediaFile == null && _mediaType != null;

    bool canPost =
        hasMedia ||
        _descriptionController.text.isNotEmpty ||
        _codeController.text.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Criar Novo Post'),
        actions: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: ElevatedButton(
              onPressed: _isLoading || !canPost ? null : _submitPost,
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: Colors.white),
                    )
                  : const Text('Postar'),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _descriptionController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: hasMedia || isWaitingForMedia
                      ? 'Escreva uma legenda...'
                      : 'O que esse código faz?',
                  border: const OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),

              if (isWaitingForMedia)
                Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: Colors.grey[900],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 10),
                        Text(
                          "Selecionando mídia...",
                          style: TextStyle(color: Colors.white54),
                        ),
                      ],
                    ),
                  ),
                ),

              if (_pickedMediaFile != null)
                Column(
                  children: [
                    Container(
                      height: 200,
                      decoration: BoxDecoration(
                        color: Colors.grey[900],
                        borderRadius: BorderRadius.circular(12),
                        image: DecorationImage(
                          image: FileImage(_pickedMediaFile!),
                          fit: BoxFit.cover,
                        ),
                      ),
                      child: Center(
                        child: _mediaType == 'video'
                            ? const Icon(
                                Icons.play_circle_fill,
                                size: 50,
                                color: Colors.white70,
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextButton.icon(
                      onPressed: _pickMedia,
                      icon: const Icon(Icons.change_circle_outlined),
                      label: const Text('Trocar Mídia'),
                    ),
                    TextButton.icon(
                      onPressed: () => setState(() {
                        _pickedMediaFile = null;
                        _mediaType = null;
                      }),
                      icon: const Icon(Icons.close),
                      label: const Text('Remover Mídia/Voltar para Código'),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),

              if (showCodeInputs) ...[
                TextField(
                  controller: _languageController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Linguagem',
                    hintText: 'Ex: Dart, Python...',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 1,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _codeController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Snippet de Código',
                    hintText: 'Cole seu código aqui...',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 10,
                  style: const TextStyle(fontFamily: 'monospace'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
