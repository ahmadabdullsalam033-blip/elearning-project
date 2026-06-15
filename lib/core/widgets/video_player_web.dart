import 'package:flutter/material.dart';
import 'dart:ui_web' as ui;
import 'dart:html' as html;

Widget buildWebPlayer(String videoUrl,
    {bool autoplay = false, String userEmail = ''}) {
  return _WebVideoPlayer(
      videoUrl: videoUrl, autoplay: autoplay, userEmail: userEmail);
}

class _WebVideoPlayer extends StatefulWidget {
  final String videoUrl;
  final bool autoplay;
  final String userEmail;
  const _WebVideoPlayer(
      {required this.videoUrl, this.autoplay = false, this.userEmail = ''});

  @override
  State<_WebVideoPlayer> createState() => _WebVideoPlayerState();
}

class _WebVideoPlayerState extends State<_WebVideoPlayer> {
  bool _isCapturing = false;
  html.EventListener? _visibilityListener;
  late String _viewId;
  bool _isFullscreen = false;

  @override
  void initState() {
    super.initState();
    _startCaptureDetection();
    _viewId = 'video-' + DateTime.now().millisecondsSinceEpoch.toString();
    _registerPlayer();
    _setupGlobalProtections();
    html.document.onFullscreenChange.listen((_) {
      if (mounted) {
        setState(() {
          _isFullscreen = html.document.fullscreenElement != null;
        });
      }
    });
  }

  void _setupGlobalProtections() {
    html.document.onKeyDown.listen((e) {
      if (e.keyCode == 123) e.preventDefault();
      if (e.ctrlKey && e.shiftKey && e.keyCode == 73) e.preventDefault();
      if (e.ctrlKey && e.shiftKey && e.keyCode == 74) e.preventDefault();
      if (e.ctrlKey && e.shiftKey && e.keyCode == 67) e.preventDefault();
      if (e.ctrlKey && e.keyCode == 85) e.preventDefault();
      if (e.ctrlKey && e.keyCode == 83) e.preventDefault();
    });
    html.document.onContextMenu.listen((e) => e.preventDefault());

    html.document.onVisibilityChange.listen((_) {
      final videos = html.document.querySelectorAll('video');
      for (final v in videos) {
        if (v is html.VideoElement) {
          if (html.document.hidden == true) v.pause();
        }
      }
    });

    html.window.onBlur.listen((_) {
      final videos = html.document.querySelectorAll('video');
      for (final v in videos) {
        if (v is html.VideoElement) v.pause();
      }
    });
  }

  String? _extractYoutubeId(String url) {
    final patterns = [
      RegExp(r'youtu\.be/([a-zA-Z0-9_-]{11})'),
      RegExp(r'youtube\.com/watch\?v=([a-zA-Z0-9_-]{11})'),
      RegExp(r'youtube\.com/embed/([a-zA-Z0-9_-]{11})'),
      RegExp(r'youtube\.com/shorts/([a-zA-Z0-9_-]{11})'),
    ];
    for (final p in patterns) {
      final m = p.firstMatch(url);
      if (m != null) return m.group(1);
    }
    return null;
  }

  void _registerPlayer() {
    final url = widget.videoUrl;
    final youtubeId = _extractYoutubeId(url);
    final email = widget.userEmail.isNotEmpty ? widget.userEmail : 'Sheekar Academy';
    final viewId = _viewId;
    
    final now = DateTime.now();
    final dateStr = now.day.toString() + '/' + now.month.toString() + '/' + now.year.toString();
    final timeStr = now.hour.toString().padLeft(2, '0') + ':' + now.minute.toString().padLeft(2, '0');
    final watermarkText = '🔒 ' + email + ' | ' + dateStr + ' ' + timeStr;

    ui.platformViewRegistry.registerViewFactory(viewId, (int id) {
      if (youtubeId != null) {
        final autoplayParam = widget.autoplay ? '&autoplay=1&mute=1' : '';
        final src = 'https://www.youtube.com/embed/' + youtubeId + '?controls=1&rel=0&fs=1&modestbranding=1' + autoplayParam;
        return html.IFrameElement()
          ..src = src
          ..style.border = 'none'
          ..style.width = '100%'
          ..style.height = '100%'
          ..allowFullscreen = true
          ..setAttribute('allow', 'accelerometer; autoplay; encrypted-media; fullscreen');
      } else if (url.contains('drive.google.com')) {
        String fileId = '';
        if (url.contains('/d/')) fileId = url.split('/d/')[1].split('/')[0];
        else if (url.contains('id=')) fileId = url.split('id=')[1].split('&')[0];
        final src = 'https://drive.google.com/file/d/' + fileId + '/preview';
        return html.IFrameElement()
          ..src = src
          ..style.border = 'none'
          ..style.width = '100%'
          ..style.height = '100%'
          ..allowFullscreen = true;
      } else {
        final wmClass = 'wm-' + viewId;
        // Multiple watermarks at different positions
        final css = '''
          @keyframes moveWm1 { 0%{top:8px;left:8px;} 50%{top:8px;left:55%;} 100%{top:8px;left:8px;} }
          @keyframes moveWm2 { 0%{top:55%;left:55%;} 50%{top:55%;left:8px;} 100%{top:55%;left:55%;} }
          @keyframes moveWm3 { 0%{top:30%;left:30%;opacity:0.2;} 50%{top:30%;left:30%;opacity:0.5;} 100%{top:30%;left:30%;opacity:0.2;} }
          .''' + wmClass + '''-1 { position:absolute; animation:moveWm1 15s infinite; color:rgba(255,255,255,0.5); font-size:12px; font-weight:bold; pointer-events:none; z-index:9999; user-select:none; background:rgba(0,0,0,0.4); padding:4px 10px; border-radius:4px; white-space:nowrap; }
          .''' + wmClass + '''-2 { position:absolute; animation:moveWm2 18s infinite; color:rgba(255,255,255,0.4); font-size:11px; font-weight:bold; pointer-events:none; z-index:9999; user-select:none; background:rgba(0,0,0,0.3); padding:3px 8px; border-radius:4px; white-space:nowrap; }
          .''' + wmClass + '''-3 { position:absolute; animation:moveWm3 3s infinite; color:rgba(255,255,255,0.15); font-size:28px; font-weight:bold; pointer-events:none; z-index:9998; user-select:none; white-space:nowrap; transform:rotate(-30deg); width:100%; text-align:center; }
        ''';
        
        final styleEl = html.StyleElement()..text = css;
        html.document.head!.append(styleEl);

        final container = html.DivElement()
          ..id = 'container-' + viewId
          ..style.width = '100%'
          ..style.height = '100%'
          ..style.backgroundColor = '#000'
          ..style.position = 'relative'
          ..style.overflow = 'hidden';

        final blackOverlay = html.DivElement()
          ..style.position = 'absolute'
          ..style.top = '0'
          ..style.left = '0'
          ..style.width = '100%'
          ..style.height = '100%'
          ..style.backgroundColor = '#000'
          ..style.zIndex = '9997'
          ..style.display = 'none'
          ..style.flexDirection = 'column'
          ..style.alignItems = 'center'
          ..style.justifyContent = 'center';

        final pauseIcon = html.DivElement()
          ..style.fontSize = '48px'
          ..text = '⏸';
        final pauseMsg = html.DivElement()
          ..style.color = 'white'
          ..style.fontSize = '16px'
          ..style.marginTop = '12px'
          ..style.textAlign = 'center'
          ..text = 'ڤیدیۆ وەستا - بۆ بینینی دووبارە بگەڕێوە';

        blackOverlay.append(pauseIcon);
        blackOverlay.append(pauseMsg);

        final video = html.VideoElement()
          ..controls = true
          ..style.width = '100%'
          ..style.height = '100%'
          ..style.backgroundColor = '#000'
          ..setAttribute('playsinline', 'true')
          ..setAttribute('preload', 'auto')
          ..setAttribute('controlsList', 'nodownload noremoteplayback')
          ..setAttribute('disablePictureInPicture', 'true');

        if (widget.autoplay) {
          video.autoplay = true;
          video.muted = true;
        }

        html.document.onVisibilityChange.listen((_) {
          if (html.document.hidden == true) {
            video.pause();
            blackOverlay.style.display = 'flex';
          } else {
            blackOverlay.style.display = 'none';
          }
        });

        html.window.onBlur.listen((_) {
          video.pause();
          blackOverlay.style.display = 'flex';
        });

        html.window.onFocus.listen((_) {
          blackOverlay.style.display = 'none';
        });

        final source = html.SourceElement()
          ..src = url
          ..type = url.contains('.webm') ? 'video/webm' : 'video/mp4';
        video.append(source);

        container.onContextMenu.listen((e) => e.preventDefault());
        video.onContextMenu.listen((e) => e.preventDefault());

        // 3 watermarks: top-left moving, bottom-right moving, center diagonal
        final wm1 = html.DivElement()
          ..className = wmClass + '-1'
          ..text = watermarkText;
        final wm2 = html.DivElement()
          ..className = wmClass + '-2'
          ..text = watermarkText;
        final wm3 = html.DivElement()
          ..className = wmClass + '-3'
          ..text = email;

        container.append(video);
        container.append(blackOverlay);
        container.append(wm1);
        container.append(wm2);
        container.append(wm3);
        return container;
      }
    });
  }

  void _goFullscreen() {
    try {
      // Find the video container and request fullscreen on it
      // This keeps watermarks inside the fullscreen element
      final el = html.document.getElementById('container-' + _viewId);
      if (el != null) {
        el.requestFullscreen();
      } else {
        html.document.documentElement?.requestFullscreen();
      }
    } catch (e) {}
  }

  void _exitFullscreen() { html.document.exitFullscreen(); }

  void _startCaptureDetection() {
    // Listen for visibility change (tab hidden = possibly recording or switched)
    _visibilityListener = (html.Event event) {
      if (mounted) {
        final hidden = html.document.hidden ?? false;
        setState(() => _isCapturing = hidden);
        if (!hidden) {
          // When tab becomes visible again, pause for 1 sec then check
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) setState(() => _isCapturing = false);
          });
        }
      }
    };
    html.document.addEventListener('visibilitychange', _visibilityListener!);
    
    // Re-inject watermark when fullscreen changes
    html.document.addEventListener('fullscreenchange', (e) {
      if (mounted) setState(() {}); // Rebuild to show Flutter watermark
    });
    html.document.addEventListener('webkitfullscreenchange', (e) {
      if (mounted) setState(() {});
    });

    // Detect getDisplayMedia - screen capture API
    html.document.addEventListener('getdisplaymedia', (e) {
      if (mounted) setState(() => _isCapturing = true);
    });

    // Check window focus - screen recorder often causes focus loss
    html.window.addEventListener('blur', (e) {
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) setState(() => _isCapturing = html.document.activeElement == null);
      });
    });
    html.window.addEventListener('focus', (e) {
      if (mounted) setState(() => _isCapturing = false);
    });
  }

  Widget _captureOverlay() {
    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.screen_lock_portrait_rounded, color: Colors.red, size: 64),
            const SizedBox(height: 16),
            const Text('تۆمارکردنی شاشە بەندکراوە',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('Video paused for security',
              style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 14),
              textAlign: TextAlign.center),
            const SizedBox(height: 24),
            const Icon(Icons.lock_rounded, color: Colors.red, size: 40),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        SizedBox.expand(
          child: Container(
            color: Colors.black,
            child: HtmlElementView(viewType: _viewId),
          ),
        ),
        Positioned(
          bottom: 8, right: 8,
          child: GestureDetector(
            onTap: _isFullscreen ? _exitFullscreen : _goFullscreen,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen,
                color: Colors.white, size: 24,
              ),
            ),
          ),
        ),
        // Always visible watermark overlay on ALL videos
        Positioned.fill(
          child: IgnorePointer(
            child: _FloatingWatermark(email: widget.userEmail),
          ),
        ),
        // Screen capture overlay
        if (_isCapturing)
          Positioned.fill(
            child: Container(
              color: Colors.black,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.screen_lock_portrait_rounded, color: Colors.red, size: 64),
                  const SizedBox(height: 16),
                  const Text(
                    'تۆمارکردنی شاشە بەندکراوە',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Screen recording detected! Video paused for security.',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  const Icon(Icons.lock_rounded, color: Colors.red, size: 40),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _FloatingWatermark extends StatefulWidget {
  final String email;
  const _FloatingWatermark({required this.email});
  @override
  State<_FloatingWatermark> createState() => _FloatingWatermarkState();
}

class _FloatingWatermarkState extends State<_FloatingWatermark>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<Offset> _pos1;
  late Animation<Offset> _pos2;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 20))..repeat(reverse: true);
    _pos1 = Tween<Offset>(begin: const Offset(0.05, 0.05), end: const Offset(0.55, 0.6))
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    _pos2 = Tween<Offset>(begin: const Offset(0.55, 0.55), end: const Offset(0.05, 0.1))
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  String get _label {
    final now = DateTime.now();
    final email = widget.email.isNotEmpty ? widget.email : 'Sheekar Academy';
    return '🔒 $email | \${now.day}/\${now.month}/\${now.year}';
  }

  Widget _wm(Animation<Offset> pos, double opacity, double fontSize) {
    return AnimatedBuilder(
      animation: pos,
      builder: (ctx, child) => Positioned(
        left: pos.value.dx * (MediaQuery.of(ctx).size.width - 200),
        top: pos.value.dy * (MediaQuery.of(ctx).size.height - 40),
        child: child!,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.35),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(_label,
          style: TextStyle(
            color: Colors.white.withOpacity(opacity),
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      _wm(_pos1, 0.5, 11),
      _wm(_pos2, 0.4, 10),
      // Center diagonal watermark
      Center(
        child: Transform.rotate(
          angle: -0.5,
          child: Text(_label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.08),
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    ]);
  }
}
