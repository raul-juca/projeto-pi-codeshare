import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';

class EditProfilePage extends StatefulWidget {
  final Map<String, dynamic> userData;
  const EditProfilePage({Key? key, required this.userData}) : super(key: key);

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  final TextEditingController _colorController = TextEditingController();

  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  bool _isLoading = false;

  File? _pickedImage;
  String _currentPhotoUrl = '';
  File? _pickedBanner;
  String _currentBannerUrl = '';

  static const String BUCKET_URL = 'gs://piflutter-3fb3c.firebasestorage.app';
  static const String BUCKET_ID_GCS = 'piflutter-3fb3c.appspot.com';

  final Map<String, Color> colorOptions = {
    '#42A5F5': Colors.blueAccent,
    '#28A745': Colors.green,
    '#DC3545': Colors.redAccent,
    '#6F42C1': Colors.deepPurpleAccent,
    '#FFC107': Colors.amber,
    '#FFFFFF': Colors.white,
    '#000000': Colors.black,
  };
  late Color _selectedColor;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.userData['nome'] ?? '';
    _bioController.text = widget.userData['bio'] ?? '';
    _currentPhotoUrl = widget.userData['fotoUrl'] ?? '';
    _currentBannerUrl = widget.userData['bannerUrl'] ?? '';
    _selectedColor = _hexToColor(widget.userData['nameColor'] ?? '#42A5F5');
  }

  String _capitalize(String s) {
    if (s.isEmpty) return "";
    return s[0].toUpperCase() + s.substring(1);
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

  String _colorToHex(Color color) {
    return '#${color.value.toRadixString(16).substring(2).toUpperCase()}';
  }

  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 50,
      );
      if (image != null) {
        setState(() => _pickedImage = File(image.path));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto de perfil selecionada!')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao escolher imagem: $e')));
    }
  }

  Future<void> _pickBanner() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? banner = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 30,
      );
      if (banner != null) {
        setState(() => _pickedBanner = File(banner.path));
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Banner selecionado!')));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao escolher banner: $e')));
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _isLoading = true);

    String newPhotoUrl = _currentPhotoUrl;
    String newBannerUrl = _currentBannerUrl;
    String newNameColor = _colorToHex(_selectedColor);
    String newName = _nameController.text.trim();
    String newBio = _bioController.text.trim();
    String nomeCapitalizado = _capitalize(newName);
    String nomeSearch = newName.toLowerCase();

    try {
      final explicitStorage = FirebaseStorage.instance.refFromURL(BUCKET_URL);

      if (_pickedImage != null) {
        final Uint8List bytes = await _pickedImage!.readAsBytes();
        final ref = explicitStorage
            .child('profile_pics')
            .child('${currentUserId}.jpg');
        await ref.putData(bytes);
        newPhotoUrl = await ref.getDownloadURL();
      }

      if (_pickedBanner != null) {
        final Uint8List bytes = await _pickedBanner!.readAsBytes();
        final ref = explicitStorage
            .child('banner_pics')
            .child('${currentUserId}_banner.jpg');
        await ref.putData(bytes);
        newBannerUrl = await ref.getDownloadURL();
      }

      await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(currentUserId)
          .update({
            'nome': nomeCapitalizado,
            'nome_search': nomeSearch,
            'bio': newBio,
            'fotoUrl': newPhotoUrl,
            'bannerUrl': newBannerUrl,
            'nameColor': newNameColor,
          });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perfil atualizado com sucesso!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => _isLoading = false);

      String errorMessage = 'Erro desconhecido ao atualizar perfil.';

      if (e.toString().contains('403')) {
        errorMessage =
            'ERRO DE PERMISSÃO (403): Verifique se suas regras de Storage estão publicadas e corretas.';
      } else if (e.toString().contains('404')) {
        errorMessage =
            'ERRO DE COMUNICAÇÃO (404): Por favor, tente selecionar novas fotos/banner.';
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$errorMessage Detalhe: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    ImageProvider? bannerImage;
    if (_pickedBanner != null) {
      bannerImage = FileImage(_pickedBanner!);
    } else if (_currentBannerUrl.isNotEmpty) {
      bannerImage = NetworkImage(_currentBannerUrl);
    }

    String hexPreview = _colorToHex(_selectedColor);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar Perfil'),
        actions: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: ElevatedButton(
              onPressed: _isLoading ? null : _saveProfile,
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: Colors.white),
                    )
                  : const Text('Salvar'),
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
              const Text(
                'Foto de Capa (Banner)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                height: 120,
                decoration: BoxDecoration(
                  color: Colors.deepPurple,
                  borderRadius: BorderRadius.circular(12),
                  image: bannerImage != null
                      ? DecorationImage(
                          fit: BoxFit.cover,
                          image: bannerImage,
                          opacity: 0.7,
                        )
                      : null,
                ),
                child: Center(
                  child: IconButton(
                    icon: const Icon(
                      Icons.camera_alt,
                      color: Colors.white,
                      size: 30,
                    ),
                    onPressed: _pickBanner,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              const Text(
                'Foto de Perfil',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Center(
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 60,
                      backgroundImage: _pickedImage != null
                          ? FileImage(_pickedImage!)
                          : (_currentPhotoUrl.isNotEmpty
                                    ? NetworkImage(_currentPhotoUrl)
                                    : null)
                                as ImageProvider?,
                      child: (_pickedImage == null && _currentPhotoUrl.isEmpty)
                          ? const Icon(Icons.person, size: 60)
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: CircleAvatar(
                        backgroundColor: Colors.blue,
                        radius: 20,
                        child: IconButton(
                          icon: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 20,
                          ),
                          onPressed: _pickImage,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nome',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _bioController,
                decoration: const InputDecoration(
                  labelText: 'Bio',
                  hintText: 'Fale um pouco sobre você...',
                  border: OutlineInputBorder(),
                ),
                maxLines: 4,
              ),
              const SizedBox(height: 16),

              const Text(
                'Cor do Nome (Prévia: Selecionado)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  CircleAvatar(radius: 10, backgroundColor: _selectedColor),
                  const SizedBox(width: 8),
                  Text(
                    'Seu Nome',
                    style: TextStyle(
                      color: _selectedColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '($hexPreview)',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              SizedBox(
                height: 45,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: colorOptions.entries.map((entry) {
                    bool isSelected = entry.value == _selectedColor;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedColor = entry.value;
                        });
                      },
                      child: Container(
                        width: 45,
                        height: 45,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: entry.value,
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(color: Colors.white, width: 3)
                              : Border.all(
                                  color: Colors.grey.shade700,
                                  width: 1,
                                ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: Colors.black45,
                                    blurRadius: 4,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
