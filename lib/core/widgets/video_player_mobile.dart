import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:url_launcher/url_launcher.dart';

Widget buildWebPlayer(String videoUrl, {bool autoplay = false, String userEmail = ''}) {
  return _MobileVideoPlayer(videoUrl: videoUrl, autoplay: autoplay, userEmail: userEmail);
}

class _MobileVideoPlayer extends StatefulWidget {
  final String videoUrl;
  final bool autoplay;
  final String userEmail;
  const _MobileVideoPlayer({required this.videoUrl, this.autoplay = false, this.userEmail = ''});
  @override
  State<_MobileVideoPlayer> createState() => _MobileVideoPlayerState();
}

class _MobileVideoPlayerState extends State<_MobileVideoPlayer> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _isLoading = true;
  bool _hasError = false;
  String? _errorMsg;
  bool _isYoutube = false;
  bool _isDrive = false;
  String? _youtubeId;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  String? _extractYoutubeId(String url) {
    final patterns = [
      RegExp(r'youtube\.com/watch\?v=([^&]+)'),
      RegExp(r'youtu\.be/([^?]+)'),
      RegExp(r'youtube\.com/embed/([^?]+)'),
    ];
    for (final p in patterns) {
      final m = p.firstMatch(url);
      if (m != null) return m.group(1);
    }
    return null;
  }

  Future<void> _initPlayer() async {
    final url = widget.videoUrl;
    if (url.isEmpty) {
      setState(() { _isLoading = false; _hasError = true; _errorMsg = 'No video URL'; });
      return;
    }

    _youtubeId = _extractYoutubeId(url);
    if (_youtubeId != null) {
      setState(() { _isYoutube = true; _isLoading = false; });
      return;
    }

    if (url.contains('drive.google.com')) {
      setState(() { _isDrive = true; _isLoading = false; });
      return;
    }

    // Direct video URL
    try {
      _videoController = VideoPlayerController.networkUrl(Uri.parse(url));
      await _videoController!.initialize();
      
      _chewieController = ChewieController(
        videoPlayerController: _videoController!,
        autoPlay: widget.autoplay,
        looping: false,
        allowFullScreen: true,
        allowMuting: true,
        showControlsOnInitialize: true,
        placeholder: Container(color: Colors.black),
        materialProgressColors: ChewieProgressColors(
          playedColor: const Color(0xFF0061AF),
          handleColor: const Color(0xFF0061AF),
          bufferedColor: Colors.white30,
          backgroundColor: Colors.white10,
        ),
      );
      
      if (mounted) setState(() => _isLoading = false);
    } catch (e) {
      if (mounted) setState(() {
        _isLoading = false;
        _hasError = true;
        _errorMsg = 'Failed to load video';
      });
    }
  }

  @override
  void dispose() {
    _chewieController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  Widget _buildYoutubePlayer() {
    final thumbnailUrl = 'https://img.youtube.com/vi/$_youtubeId/maxresdefault.jpg';
    final watchUrl = 'https://www.youtube.com/watch?v=$_youtubeId';
    return Stack(
      alignment: Alignment.center,
      children: [
        Image.network(thumbnailUrl, fit: BoxFit.cover, width: double.infinity,
          errorBuilder: (_, __, ___) => Container(color: Colors.black)),
        Container(color: Colors.black.withOpacity(0.4)),
        // Watermark
        Positioned(
          top: 8, right: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(4)),
            child: Text(
              widget.userEmail.isNotEmpty ? '🔒 ${widget.userEmail}' : '🔒 Sheekar Academy',
              style: const TextStyle(color: Colors.white54, fontSize: 10),
            ),
          ),
        ),
        GestureDetector(
          onTap: () async {
            final uri = Uri.parse(watchUrl);
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          },
          child: Container(
            width: 70, height: 70,
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(35),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 20)],
            ),
            child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 40),
          ),
        ),
        Positioned(
          bottom: 8, left: 0, right: 0,
          child: Center(
            child: Text('YouTube • ${widget.userEmail}',
              style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 10)),
          ),
        ),
      ],
    );
  }

  Widget _buildDrivePlayer() {
    final url = widget.videoUrl;
    String fileId = '';
    if (url.contains('/d/')) fileId = url.split('/d/')[1].split('/')[0];
    else if (url.contains('id=')) fileId = url.split('id=')[1].split('&')[0];
    final driveUrl = 'https://drive.google.com/file/d/$fileId/view';

    return Stack(
      alignment: Alignment.center,
      children: [
        Container(color: Colors.black),
        Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.drive_folder_upload_rounded, color: Colors.white54, size: 60),
          const SizedBox(height: 12),
          const Text('Google Drive Video', style: TextStyle(color: Colors.white70, fontSize: 16)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            icon: const Icon(Icons.open_in_new),
            label: const Text('بیکەرەوە'),
            onPressed: () async {
              final uri = Uri.parse(driveUrl);
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0061AF),
              foregroundColor: Colors.white,
            ),
          ),
        ]),
        // Watermark
        Positioned(
          top: 8, right: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(4)),
            child: Text('🔒 ${widget.userEmail}',
              style: const TextStyle(color: Colors.white54, fontSize: 10)),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Container(color: Colors.black,
        child: const Center(child: CircularProgressIndicator(color: Color(0xFF0061AF))));
    }

    if (_isYoutube) return _buildYoutubePlayer();
    if (_isDrive) return _buildDrivePlayer();

    if (_hasError) {
      return Container(color: Colors.black,
        child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 48),
          const SizedBox(height: 8),
          Text(_errorMsg ?? 'Error', style: const TextStyle(color: Colors.white70)),
        ])));
    }

    if (_chewieController == null) {
      return Container(color: Colors.black,
        child: const Center(child: CircularProgressIndicator(color: Color(0xFF0061AF))));
    }

    return Stack(
      children: [
        Chewie(controller: _chewieController!),
        // Moving watermark
        _WatermarkOverlay(email: widget.userEmail),
      ],
    );
  }
}

class _WatermarkOverlay extends StatefulWidget {
  final String email;
  const _WatermarkOverlay({required this.email});
  @override
  State<_WatermarkOverlay> createState() => _WatermarkOverlayState();
}

class _WatermarkOverlayState extends State<_WatermarkOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<Offset> _pos;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 15))..repeat(reverse: true);
    _pos = Tween<Offset>(begin: const Offset(0.05, 0.05), end: const Offset(0.55, 0.7))
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final text = widget.email.isNotEmpty ? '🔒 ${widget.email}' : '🔒 Sheekar Academy';
    return AnimatedBuilder(
      animation: _pos,
      builder: (ctx, _) {
        final size = MediaQuery.of(ctx).size;
        return Positioned(
          left: _pos.value.dx * (size.width - 150),
          top: _pos.value.dy * (size.height - 30),
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(text,
                style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 10)),
            ),
          ),
        );
      },
    );
  }
}
