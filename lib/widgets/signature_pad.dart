import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

class SignatureStroke {
  SignatureStroke({
    required this.points,
    required this.color,
    required this.strokeWidth,
  });

  final List<Offset> points;
  final Color color;
  final double strokeWidth;
}

class SignaturePadController extends ChangeNotifier {
  final List<SignatureStroke> _strokes = [];
  Color _penColor = const Color(0xFF0F172A);
  double _strokeWidth = 3.5;

  bool get isEmpty => _strokes.isEmpty;
  Color get penColor => _penColor;
  double get strokeWidth => _strokeWidth;
  List<SignatureStroke> get strokes => List.unmodifiable(_strokes);

  void setPenColor(Color color) {
    _penColor = color;
    notifyListeners();
  }

  void setStrokeWidth(double width) {
    _strokeWidth = width;
    notifyListeners();
  }

  void startStroke(Offset point) {
    _strokes.add(
      SignatureStroke(
        points: [point],
        color: _penColor,
        strokeWidth: _strokeWidth,
      ),
    );
    notifyListeners();
  }

  void appendPoint(Offset point) {
    if (_strokes.isEmpty) return;
    _strokes.last.points.add(point);
    notifyListeners();
  }

  void undo() {
    if (_strokes.isNotEmpty) {
      _strokes.removeLast();
      notifyListeners();
    }
  }

  void clear() {
    _strokes.clear();
    notifyListeners();
  }

  /// Renders the drawn strokes onto a transparent PNG image buffer.
  Future<Uint8List?> toPngBytes(Size canvasSize, {double pixelRatio = 3.0}) async {
    if (_strokes.isEmpty || canvasSize.isEmpty) return null;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(pixelRatio, pixelRatio);

    final painter = _SignaturePainter(_strokes);
    painter.paint(canvas, canvasSize);

    final picture = recorder.endRecording();
    final image = await picture.toImage(
      (canvasSize.width * pixelRatio).round(),
      (canvasSize.height * pixelRatio).round(),
    );
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }
}

class SignaturePadWidget extends StatefulWidget {
  const SignaturePadWidget({
    super.key,
    required this.controller,
    this.height = 220,
    this.onSizeChanged,
  });

  final SignaturePadController controller;
  final double height;
  final ValueChanged<Size>? onSizeChanged;

  @override
  State<SignaturePadWidget> createState() => _SignaturePadWidgetState();
}

class _SignaturePadWidgetState extends State<SignaturePadWidget> {
  Size _lastSize = Size.zero;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, widget.height);
        if (size != _lastSize) {
          _lastSize = size;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            widget.onSizeChanged?.call(size);
          });
        }

        return Container(
          height: widget.height,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
              width: 1.5,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: GestureDetector(
              onPanStart: (details) =>
                  widget.controller.startStroke(details.localPosition),
              onPanUpdate: (details) =>
                  widget.controller.appendPoint(details.localPosition),
              child: ListenableBuilder(
                listenable: widget.controller,
                builder: (context, _) {
                  return Stack(
                    children: [
                      if (widget.controller.isEmpty)
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.draw_outlined,
                                size: 36,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'ارسم توقيعك هنا بإصبعك',
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      CustomPaint(
                        size: size,
                        painter: _SignaturePainter(widget.controller.strokes),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SignaturePainter extends CustomPainter {
  _SignaturePainter(this.strokes);

  final List<SignatureStroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = stroke.strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (stroke.points.length == 1) {
        canvas.drawCircle(
          stroke.points.first,
          stroke.strokeWidth / 2,
          paint..style = PaintingStyle.fill,
        );
        continue;
      }

      final path = Path()
        ..moveTo(stroke.points.first.dx, stroke.points.first.dy);
      for (var i = 1; i < stroke.points.length; i++) {
        final prev = stroke.points[i - 1];
        final curr = stroke.points[i];
        final mid = Offset((prev.dx + curr.dx) / 2, (prev.dy + curr.dy) / 2);
        path.quadraticBezierTo(prev.dx, prev.dy, mid.dx, mid.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) => true;
}
