import 'package:flutter/material.dart';
import '../../../core/data/muscles.dart';
import '../../../core/theme/app_theme.dart';

export '../../../core/data/muscles.dart';

/// Diagrama del cuerpo de frente y de espalda con los músculos trabajados.
class MuscleMap extends StatelessWidget {
  final Set<Mus> primary;
  final Set<Mus> secondary;
  final double height;
  const MuscleMap(
      {super.key, required this.primary, this.secondary = const {}, this.height = 230});

  @override
  Widget build(BuildContext context) {
    Widget view(bool front, String label) => Expanded(
          child: Column(
            children: [
              SizedBox(
                height: height,
                child: CustomPaint(
                  painter: _BodyPainter(front: front, primary: primary, secondary: secondary),
                  size: Size.infinite,
                ),
              ),
              const SizedBox(height: 4),
              Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.darkMuted)),
            ],
          ),
        );
    return Row(children: [view(true, 'Frente'), view(false, 'Espalda')]);
  }
}

class _BodyPainter extends CustomPainter {
  final bool front;
  final Set<Mus> primary;
  final Set<Mus> secondary;
  _BodyPainter({required this.front, required this.primary, required this.secondary});

  static const _w = 120.0, _h = 240.0;

  @override
  void paint(Canvas canvas, Size size) {
    final s = (size.width / _w) < (size.height / _h) ? size.width / _w : size.height / _h;
    canvas.save();
    canvas.translate((size.width - _w * s) / 2, (size.height - _h * s) / 2);
    canvas.scale(s);

    final body = Paint()..color = const Color(0xFF2A2A40);
    final idle = Paint()..color = const Color(0xFF3A3A56);

    // Silueta (simétrica)
    canvas.drawCircle(const Offset(60, 17), 12, body);
    canvas.drawRRect(RRect.fromLTRBR(54, 26, 66, 38, const Radius.circular(3)), body);
    final torso = Path()
      ..moveTo(34, 38)
      ..quadraticBezierTo(60, 33, 86, 38)
      ..lineTo(80, 112)
      ..lineTo(82, 126)
      ..lineTo(38, 126)
      ..lineTo(40, 112)
      ..close();
    canvas.drawPath(torso, body);
    _mirror(canvas, (c) {
      _limb(c, const Offset(32, 44), const Offset(24, 92), 13, body);
      _limb(c, const Offset(24, 94), const Offset(19, 138), 10, body);
      c.drawCircle(const Offset(18, 146), 6, body);
      _limb(c, const Offset(50, 128), const Offset(47, 190), 19, body);
      _limb(c, const Offset(47, 194), const Offset(47, 230), 12, body);
      c.drawRRect(RRect.fromLTRBR(40, 228, 53, 236, const Radius.circular(3)), body);
    });

    // Músculos
    void region(Mus m, void Function(Canvas c, Paint p) draw) {
      final p = primary.contains(m)
          ? (Paint()..color = AppTheme.gymColor)
          : secondary.contains(m)
              ? (Paint()..color = AppTheme.gymColor.withValues(alpha: 0.42))
              : idle;
      _mirror(canvas, (c) => draw(c, p));
    }

    if (front) {
      region(Mus.frontDelt, (c, p) => c.drawCircle(const Offset(36, 46), 6.5, p));
      region(Mus.sideDelt, (c, p) => c.drawOval(Rect.fromCenter(center: const Offset(29.5, 48), width: 7, height: 13), p));
      region(Mus.chest, (c, p) => c.drawRRect(RRect.fromLTRBAndCorners(41, 45, 59, 66,
          topLeft: const Radius.circular(4), bottomLeft: const Radius.circular(10),
          bottomRight: const Radius.circular(3), topRight: const Radius.circular(2)), p));
      region(Mus.biceps, (c, p) => _limb(c, const Offset(28.5, 58), const Offset(25, 86), 8, p));
      region(Mus.forearms, (c, p) => _limb(c, const Offset(23, 98), const Offset(20, 128), 7, p));
      region(Mus.abs, (c, p) {
        for (var i = 0; i < 4; i++) {
          c.drawRRect(RRect.fromLTRBR(51.5, 70 + i * 10.5, 59.3, 79 + i * 10.5, const Radius.circular(2)), p);
        }
      });
      region(Mus.obliques, (c, p) => c.drawRRect(RRect.fromLTRBR(42.5, 72, 49.5, 108, const Radius.circular(4)), p));
      region(Mus.quads, (c, p) => _limb(c, const Offset(49, 136), const Offset(47, 184), 12, p));
      region(Mus.adductors, (c, p) => _limb(c, const Offset(57.5, 132), const Offset(55, 160), 4.5, p));
      region(Mus.tibialis, (c, p) => _limb(c, const Offset(45, 200), const Offset(45.5, 224), 4.5, p));
      region(Mus.calves, (c, p) => _limb(c, const Offset(50.5, 202), const Offset(50, 218), 3.5, p));
    } else {
      region(Mus.traps, (c, p) => c.drawPath(
          Path()
            ..moveTo(60, 30)
            ..lineTo(47, 40)
            ..lineTo(40, 42)
            ..lineTo(52, 47)
            ..lineTo(60, 72)
            ..close(),
          p));
      region(Mus.rearDelt, (c, p) => c.drawCircle(const Offset(35, 46), 6.5, p));
      region(Mus.sideDelt, (c, p) => c.drawOval(Rect.fromCenter(center: const Offset(29.5, 48), width: 6, height: 12), p));
      region(Mus.midBack, (c, p) => c.drawPath(
          Path()
            ..moveTo(53, 49)
            ..lineTo(59, 72)
            ..lineTo(59, 84)
            ..lineTo(48, 70)
            ..close(),
          p));
      region(Mus.lats, (c, p) => c.drawPath(
          Path()
            ..moveTo(40, 54)
            ..quadraticBezierTo(45, 52, 47, 68)
            ..lineTo(57, 92)
            ..lineTo(50, 104)
            ..quadraticBezierTo(42, 86, 40, 54)
            ..close(),
          p));
      region(Mus.lowerBack, (c, p) => c.drawRRect(RRect.fromLTRBR(52, 92, 59.3, 114, const Radius.circular(3)), p));
      region(Mus.triceps, (c, p) => _limb(c, const Offset(28.5, 56), const Offset(25, 86), 8, p));
      region(Mus.forearms, (c, p) => _limb(c, const Offset(23, 98), const Offset(20, 128), 7, p));
      region(Mus.gluteMed, (c, p) => c.drawOval(Rect.fromCenter(center: const Offset(45, 117), width: 11, height: 9), p));
      region(Mus.glutes, (c, p) => c.drawOval(Rect.fromLTRB(42, 118, 59.4, 142), p));
      region(Mus.hams, (c, p) => _limb(c, const Offset(50, 148), const Offset(47.5, 186), 12, p));
      region(Mus.adductors, (c, p) => _limb(c, const Offset(57, 140), const Offset(55, 160), 4, p));
      region(Mus.calves, (c, p) => _limb(c, const Offset(47, 200), const Offset(47, 218), 9, p));
    }
    canvas.restore();
  }

  /// Dibuja en el lado izquierdo y lo refleja al derecho.
  void _mirror(Canvas c, void Function(Canvas) draw) {
    draw(c);
    c.save();
    c.translate(_w, 0);
    c.scale(-1, 1);
    draw(c);
    c.restore();
  }

  void _limb(Canvas c, Offset a, Offset b, double width, Paint p) {
    c.drawLine(a, b, Paint()
      ..color = p.color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant _BodyPainter old) =>
      old.front != front || old.primary != primary || old.secondary != secondary;
}
