// Caminho: lib/modules/feed/widgets/feed_video_player.dart

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';

class FeedVideoPlayer extends StatefulWidget {
  final String videoUrl;

  const FeedVideoPlayer({super.key, required this.videoUrl});

  @override
  State<FeedVideoPlayer> createState() => _FeedVideoPlayerState();
}

class _FeedVideoPlayerState extends State<FeedVideoPlayer> {
  late VideoPlayerController _videoPlayerController;
  ChewieController? _chewieController;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    initializePlayer();
  }

  Future<void> initializePlayer() async {
    try {
      _videoPlayerController = VideoPlayerController.networkUrl(
        Uri.parse(widget.videoUrl),
      );

      await _videoPlayerController.initialize();

      setState(() {
        _chewieController = ChewieController(
          videoPlayerController: _videoPlayerController,
          autoPlay: false,
          looping: false,
          aspectRatio: _videoPlayerController.value.aspectRatio,
          errorBuilder: (context, errorMessage) {
            return const Center(
              child: Text(
                "Erro ao carregar vídeo",
                style: TextStyle(color: Colors.white),
              ),
            );
          },
        );
      });
    } catch (e) {
      setState(() {
        _isError = true;
      });
      print("Erro no vídeo: $e");
    }
  }

  @override
  void dispose() {
    _videoPlayerController.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isError) {
      return Container(
        height: 200,
        color: Colors.black,
        child: const Center(child: Icon(Icons.error, color: Colors.red)),
      );
    }

    if (_chewieController != null &&
        _videoPlayerController.value.isInitialized) {
      return Container(
        height: 250, // Altura do vídeo no feed
        color: Colors.black,
        child: Chewie(controller: _chewieController!),
      );
    }

    return Container(
      height: 250,
      color: Colors.grey[900],
      child: const Center(
        child: CircularProgressIndicator(color: Colors.white),
      ),
    );
  }
}
