import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'dart:ui' as ui;
import 'dart:typed_data';

class DrawingPadScreen extends StatefulWidget {
  final Uint8List? existingImage;
  const DrawingPadScreen({super.key, this.existingImage});
  @override
  State<DrawingPadScreen> createState() => _DrawingPadScreenState();
}

class _StrokeData {
  final List<Offset> points;
  final Color color;
  final double width;
  final bool isEraser;
  _StrokeData({required this.points, required this.color, required this.width, required this.isEraser});
}

class _DrawingPadScreenState extends State<DrawingPadScreen> {
  final List<_StrokeData> _strokes = [];
  _StrokeData? _currentStroke;
  Color _color = Colors.black;
  double _strokeWidth = 3.0;
  final GlobalKey _canvasKey = GlobalKey();
  bool _isEraser = false;

  final List<Color> _colors = [
    Colors.black, Colors.red, Colors.blue, Colors.green,
    Colors.orange, Colors.purple, Colors.brown,
  ];

  Future<Uint8List?> _exportImage() async {
    try {
      final boundary = _canvasKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('Export error: \$e');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0061AF),
        foregroundColor: Colors.white,
        title: const Text('خشاندنی پرسیار', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.undo_rounded),
            tooltip: 'یەکەی دواوە',
            onPressed: () { if (_strokes.isNotEmpty) setState(() => _strokes.removeLast()); }),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: 'پاककردنەوە',
            onPressed: () => setState(() { _strokes.clear(); _currentStroke = null; })),
          TextButton.icon(
            icon: const Icon(Icons.check_rounded, color: Colors.white),
            label: const Text('ئەنجامدان', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            onPressed: () async {
              final bytes = await _exportImage();
              if (mounted) Navigator.pop(context, bytes);
            }),
        ],
      ),
      body: Column(children: [
        // Toolbar
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(children: [
            // Colors row
            Row(children: [
              ...List.generate(_colors.length, (i) => GestureDetector(
                onTap: () => setState(() { _color = _colors[i]; _isEraser = false; }),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  width: 30, height: 30,
                  decoration: BoxDecoration(
                    color: _colors[i],
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _color == _colors[i] && !_isEraser ? Colors.black : Colors.transparent,
                      width: 2.5),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 3)],
                  ),
                ),
              )),
              const Spacer(),
              // Eraser button
              GestureDetector(
                onTap: () => setState(() => _isEraser = !_isEraser),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _isEraser ? const Color(0xFF0061AF) : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _isEraser ? const Color(0xFF0061AF) : Colors.grey.shade300),
                  ),
                  child: Row(children: [
                    Icon(Icons.auto_fix_high_rounded, color: _isEraser ? Colors.white : Colors.grey.shade600, size: 18),
                    const SizedBox(width: 4),
                    Text('سڕین', style: TextStyle(color: _isEraser ? Colors.white : Colors.grey.shade600, fontSize: 12)),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            // Stroke width slider
            Row(children: [
              const Icon(Icons.line_weight_rounded, size: 16, color: Colors.grey),
              Expanded(child: Slider(
                value: _strokeWidth,
                min: 1, max: 20,
                activeColor: const Color(0xFF0061AF),
                onChanged: (v) => setState(() => _strokeWidth = v),
              )),
              Container(
                width: _strokeWidth.clamp(8, 20),
                height: _strokeWidth.clamp(8, 20),
                decoration: BoxDecoration(
                  color: _isEraser ? Colors.grey.shade300 : _color,
                  shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
            ]),
          ]),
        ),

        // Canvas
        Expanded(
          child: Container(
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: RepaintBoundary(
                key: _canvasKey,
                child: GestureDetector(
                  onPanStart: (d) {
                    setState(() {
                      _currentStroke = _StrokeData(
                        points: [d.localPosition],
                        color: _isEraser ? Colors.white : _color,
                        width: _isEraser ? _strokeWidth * 3 : _strokeWidth,
                        isEraser: _isEraser,
                      );
                      _strokes.add(_currentStroke!);
                    });
                  },
                  onPanUpdate: (d) {
                    setState(() {
                      _currentStroke?.points.add(d.localPosition);
                    });
                  },
                  onPanEnd: (_) {
                    setState(() => _currentStroke = null);
                  },
                  child: CustomPaint(
                    painter: _DrawingPainter(_strokes),
                    child: Container(color: Colors.white,
                      child: _strokes.isEmpty ? Center(
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(Icons.draw_rounded, size: 48, color: Colors.grey.shade300),
                          const SizedBox(height: 8),
                          Text('لێرە بخشێ...', style: TextStyle(color: Colors.grey.shade400, fontSize: 14)),
                        ]),
                      ) : null),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
      ]),
    );
  }
}

class _DrawingPainter extends CustomPainter {
  final List<_StrokeData> strokes;
  _DrawingPainter(this.strokes);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = Colors.white);

    for (final stroke in strokes) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = stroke.isEraser ? Colors.white : stroke.color
        ..strokeWidth = stroke.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..blendMode = stroke.isEraser ? BlendMode.clear : BlendMode.srcOver;

      if (stroke.points.length == 1) {
        canvas.drawCircle(stroke.points.first, stroke.width / 2, paint..style = PaintingStyle.fill);
        continue;
      }

      final path = Path()..moveTo(stroke.points.first.dx, stroke.points.first.dy);
      for (int i = 1; i < stroke.points.length; i++) {
        path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_DrawingPainter old) => true;
}
