import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'video_player_web.dart'
    if (dart.library.io) 'video_player_mobile.dart';

class VideoPlayerWidget extends StatefulWidget {
  final String videoUrl;
  final bool isNetwork;
  final bool autoplay;
  final String userEmail;
  const VideoPlayerWidget({
    super.key,
    required this.videoUrl,
    this.isNetwork = true,
    this.autoplay = false,
    this.userEmail = '',
  });
  @override
  State<VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<VideoPlayerWidget> 
    with WidgetsBindingObserver {
  bool _isRecording = false;
  bool _appInBackground = false;
  Timer? _pollTimer;
  static const _channel = MethodChannel('com.sheekar/screen_security');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!kIsWeb) _startPolling();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        if (mounted) setState(() => _appInBackground = true);
        break;
      case AppLifecycleState.resumed:
        // Small delay before showing video again
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) setState(() => _appInBackground = false);
        });
        break;
    }
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(milliseconds: 500), (_) async {
      try {
        final capturing = await _channel.invokeMethod<bool>('isCapturing') ?? false;
        if (mounted && capturing != _isRecording) {
          setState(() => _isRecording = capturing);
        }
      } catch (e) {}
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    super.dispose();
  }

  bool get _showOverlay => _isRecording || _appInBackground;

  @override
  Widget build(BuildContext context) {
    if (widget.videoUrl.isEmpty) {
      return Container(color: Colors.black,
        child: const Center(child: Text('ڤیدیۆ نییە',
          style: TextStyle(color: Colors.white54))));
    }

    return Stack(
      children: [
        Directionality(
          textDirection: TextDirection.ltr,
          child: buildWebPlayer(
            widget.videoUrl,
            autoplay: widget.autoplay,
            userEmail: widget.userEmail,
          ),
        ),
        if (_showOverlay)
          Positioned.fill(
            child: Container(
              color: Colors.black,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.videocam_off_rounded, 
                    color: Colors.red, size: 80),
                  const SizedBox(height: 24),
                  const Text(
                    'تۆمارکردنی شاشە بەندکراوە',
                    style: TextStyle(color: Colors.white, 
                      fontSize: 20, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'ڤیدیۆ وەستا بۆ ئەمنیەت - Video paused for security',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7), fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.red, width: 2),
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: const Row(mainAxisSize: MainAxisSize.min, 
                      children: [
                        Icon(Icons.lock_rounded, color: Colors.red, size: 20),
                        SizedBox(width: 8),
                        Text('PROTECTED CONTENT',
                          style: TextStyle(color: Colors.red, 
                            fontWeight: FontWeight.bold, fontSize: 14)),
                      ]),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'بەندی تۆمارکردنەوە بکە بۆ بەردەوامبوون',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.5), fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
