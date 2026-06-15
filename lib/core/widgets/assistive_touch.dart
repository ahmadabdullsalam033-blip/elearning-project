import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;
import '../localization/locale_provider.dart';
import '../router/app_router.dart';

class AssistiveTouch extends StatefulWidget {
  const AssistiveTouch({super.key});

  @override
  State<AssistiveTouch> createState() => _AssistiveTouchState();
}

class _AssistiveTouchState extends State<AssistiveTouch>
    with TickerProviderStateMixin {
  late AnimationController _menuCtrl;
  late AnimationController _pulseCtrl;
  late AnimationController _rotateCtrl;
  late Animation<double> _menuAnim;
  late Animation<double> _pulseAnim;
  late Animation<double> _rotateAnim;

  bool _isOpen = false;
  Offset _position = const Offset(30, 400);

  @override
  void initState() {
    super.initState();
    _menuCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500))
      ..repeat(reverse: true);
    _rotateCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));

    _menuAnim = CurvedAnimation(parent: _menuCtrl, curve: Curves.elasticOut);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.12).animate(
        CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _rotateAnim = Tween<double>(begin: 0.0, end: 0.25).animate(
        CurvedAnimation(parent: _rotateCtrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _menuCtrl.dispose();
    _pulseCtrl.dispose();
    _rotateCtrl.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _isOpen = !_isOpen);
    if (_isOpen) {
      _menuCtrl.forward();
      _rotateCtrl.forward();
      _pulseCtrl.stop();
    } else {
      _menuCtrl.reverse();
      _rotateCtrl.reverse();
      _pulseCtrl.repeat(reverse: true);
    }
  }

  void _close() {
    setState(() => _isOpen = false);
    _menuCtrl.reverse();
    _rotateCtrl.reverse();
    _pulseCtrl.repeat(reverse: true);
  }

  void _navigate(BuildContext context, String path) {
    debugPrint('Navigating to: ' + path);
    _close();
    Future.microtask(() => AppRouter.router.go(path));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnap) {
        final user = authSnap.data;
        if (user == null) return const SizedBox();

        final locale = context.watch<LocaleProvider>();

        final items = [
          _RadialItem(icon: Icons.home_rounded,
              label: locale.isKurdish ? 'ماڵەوە' : locale.isArabic ? 'الرئيسية' : 'Home',
              color: const Color(0xFF0061AF),
              angle: -90,
              onTap: () => _navigate(context, '/home')),
          _RadialItem(icon: Icons.search_rounded,
              label: locale.isKurdish ? 'گەڕان' : locale.isArabic ? 'بحث' : 'Search',
              color: const Color(0xFF1A71B7),
              angle: -30,
              onTap: () => _navigate(context, '/search')),
          _RadialItem(icon: Icons.person_rounded,
              label: locale.isKurdish ? 'پرۆفایل' : locale.isArabic ? 'الملف' : 'Profile',
              color: const Color(0xFF0061AF),
              angle: 30,
              onTap: () => _navigate(context, '/profile')),
          _RadialItem(icon: Icons.book_rounded,
              label: locale.isKurdish ? 'فێربوون' : locale.isArabic ? 'تعلمي' : 'Learn',
              color: const Color(0xFF1A71B7),
              angle: 90,
              onTap: () => _navigate(context, '/my-learning')),
          _RadialItem(icon: Icons.bookmark_rounded,
              label: locale.isKurdish ? 'پاراستوو' : locale.isArabic ? 'محفوظات' : 'Saved',
              color: const Color(0xFF0061AF),
              angle: 150,
              onTap: () => _navigate(context, '/bookmarks')),
          _RadialItem(icon: Icons.refresh_rounded,
              label: locale.isKurdish ? 'نوێکردنەوە' : locale.isArabic ? 'تحديث' : 'Refresh',
              color: const Color(0xFF1A71B7),
              angle: 210,
              onTap: () {
                _close();
                final loc = AppRouter.router.routeInformationProvider.value.uri.path;
                AppRouter.router.go('/home');
                Future.delayed(const Duration(milliseconds: 100), () {
                  AppRouter.router.go(loc.isEmpty ? '/home' : loc);
                });
              }),
        ];

        const double radius = 90;
        const double btnSize = 56;
        const double itemSize = 48;
        const double totalSize = (radius + itemSize) * 2 + 20;

        return Stack(
          children: [
            // Tap outside to close
            if (_isOpen)
              Positioned.fill(
                child: GestureDetector(
                  onTap: _close,
                  child: Container(color: Colors.black.withOpacity(0.01)),
                ),
              ),

            // Main widget
            Positioned(
              left: _position.dx - totalSize / 2 + btnSize / 2,
              top: _position.dy - totalSize / 2 + btnSize / 2,
              child: GestureDetector(
                onPanUpdate: (d) {
                  if (!_isOpen) {
                    setState(() {
                      _position = Offset(
                        (_position.dx + d.delta.dx).clamp(30,
                            MediaQuery.of(context).size.width - 30),
                        (_position.dy + d.delta.dy).clamp(30,
                            MediaQuery.of(context).size.height - 80),
                      );
                    });
                  }
                },
                child: SizedBox(
                  width: totalSize,
                  height: totalSize,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Radial items
                      ...items.map((item) {
                        final rad = item.angle * math.pi / 180;
                        final x = math.cos(rad) * radius;
                        final y = math.sin(rad) * radius;

                        return AnimatedBuilder(
                          animation: _menuAnim,
                          builder: (ctx, child) {
                            final progress = _menuAnim.value;
                            final delay = (items.indexOf(item) / items.length) * 0.3;
                            final itemProgress = ((progress - delay) / (1 - delay)).clamp(0.0, 1.0);
                            final eased = Curves.elasticOut.transform(itemProgress);

                            return Transform.translate(
                              offset: Offset(x * eased, y * eased),
                              child: Opacity(
                                opacity: itemProgress.clamp(0.0, 1.0),
                                child: Transform.scale(
                                  scale: eased,
                                  child: child,
                                ),
                              ),
                            );
                          },
                          child: GestureDetector(
                            onTap: item.onTap,
                            behavior: HitTestBehavior.opaque,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Gold ring + colored icon
                                Container(
                                  width: itemSize,
                                  height: itemSize,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: item.color,
                                    border: Border.all(
                                        color: const Color(0xFFFFD700),
                                        width: 2.5),
                                    boxShadow: [
                                      BoxShadow(
                                        color: item.color.withOpacity(0.5),
                                        blurRadius: 10,
                                        spreadRadius: 1,
                                      ),
                                      BoxShadow(
                                        color: const Color(0xFF1A71B7).withOpacity(0.2),
                                        blurRadius: 6,
                                      ),
                                    ],
                                  ),
                                  child: Icon(item.icon,
                                      color: Colors.white, size: 22),
                                ),
                                const SizedBox(height: 4),
                                // Label
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.75),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(item.label,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),

                      // Connecting lines animation
                      AnimatedBuilder(
                        animation: _menuAnim,
                        builder: (ctx, _) {
                          if (_menuAnim.value < 0.1) return const SizedBox();
                          return CustomPaint(
                            size: Size(totalSize, totalSize),
                            painter: _RadialLinePainter(
                              items: items,
                              radius: radius,
                              progress: _menuAnim.value,
                            ),
                          );
                        },
                      ),

                      // Center main button
                      AnimatedBuilder(
                        animation:
                            Listenable.merge([_pulseAnim, _rotateAnim]),
                        builder: (ctx, child) => Transform.scale(
                          scale: _isOpen ? 1.0 : _pulseAnim.value,
                          child: Transform.rotate(
                            angle: _rotateAnim.value * math.pi * 2,
                            child: child,
                          ),
                        ),
                        child: GestureDetector(
                          onTap: _toggle,
                          child: Container(
                            width: btnSize,
                            height: btnSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _isOpen
                                  ? const Color(0xFF0061AF)
                                  : const Color(0xFF0061AF),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.9),
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF1A71B7).withOpacity(0.6),
                                  blurRadius: 16,
                                  spreadRadius: 3,
                                ),
                              ],
                            ),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              transitionBuilder: (child, anim) =>
                                  ScaleTransition(
                                      scale: anim, child: child),
                              child: Icon(
                                _isOpen
                                    ? Icons.close_rounded
                                    : Icons.touch_app_rounded,
                                key: ValueKey(_isOpen),
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _RadialItem {
  final IconData icon;
  final String label;
  final Color color;
  final double angle;
  final VoidCallback onTap;
  _RadialItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.angle,
    required this.onTap,
  });
}

class _RadialLinePainter extends CustomPainter {
  final List<_RadialItem> items;
  final double radius;
  final double progress;

  _RadialLinePainter({
    required this.items,
    required this.radius,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = const Color(0xFF1A71B7).withOpacity(0.3 * progress)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    for (final item in items) {
      final rad = item.angle * math.pi / 180;
      final x = center.dx + math.cos(rad) * radius * progress;
      final y = center.dy + math.sin(rad) * radius * progress;
      canvas.drawLine(center, Offset(x, y), paint);
    }
  }

  @override
  bool shouldRepaint(_RadialLinePainter old) => old.progress != progress;
}
