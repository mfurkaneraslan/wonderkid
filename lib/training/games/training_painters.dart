part of '../training_game_screen.dart';

class _PaceTarget {
  _PaceTarget({required this.index, required this.duration});

  final int index;
  final double duration;
  double elapsed = 0;
  bool spawnedNext = false;
}

List<Offset> _passingCenters(Size size) {
  const positions = [0.19, 0.5, 0.81];
  return [
    for (final y in positions)
      for (final x in positions) Offset(size.width * x, size.height * y),
  ];
}

int? _passingMidpoint(int from, int to) {
  final fromRow = from ~/ 3;
  final fromColumn = from % 3;
  final toRow = to ~/ 3;
  final toColumn = to % 3;
  if ((fromRow + toRow).isOdd || (fromColumn + toColumn).isOdd) return null;
  final middleRow = (fromRow + toRow) ~/ 2;
  final middleColumn = (fromColumn + toColumn) ~/ 2;
  final midpoint = (middleRow * 3) + middleColumn;
  return midpoint == from || midpoint == to ? null : midpoint;
}

class _PassingPatternPainter extends CustomPainter {
  const _PassingPatternPainter({
    required this.selectedNodes,
    required this.pointer,
    required this.preview,
  });

  final List<int> selectedNodes;
  final Offset? pointer;
  final bool preview;

  @override
  void paint(Canvas canvas, Size size) {
    final centers = _passingCenters(size);
    final radius = min(size.width, size.height) * 0.075;
    final activeColor = preview ? WK.gold : WK.accent;
    final linePaint = Paint()
      ..color = activeColor.withValues(alpha: 0.9)
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (var index = 1; index < selectedNodes.length; index++) {
      canvas.drawLine(
        centers[selectedNodes[index - 1]],
        centers[selectedNodes[index]],
        linePaint,
      );
    }
    if (pointer != null && selectedNodes.isNotEmpty) {
      canvas.drawLine(
        centers[selectedNodes.last],
        pointer!,
        linePaint..color = activeColor.withValues(alpha: 0.45),
      );
    }

    for (var index = 0; index < centers.length; index++) {
      final selectedOrder = selectedNodes.indexOf(index);
      final isSelected = selectedOrder >= 0;
      if (isSelected) {
        canvas.drawCircle(
          centers[index],
          radius * 1.25,
          Paint()
            ..color = activeColor.withValues(alpha: 0.35)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );
      }
      canvas.drawCircle(
        centers[index],
        radius,
        Paint()
          ..color = isSelected
              ? activeColor
              : Colors.black.withValues(alpha: 0.25)
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        centers[index],
        radius,
        Paint()
          ..color = isSelected ? Colors.white : Colors.white70
          ..strokeWidth = isSelected ? 3 : 2
          ..style = PaintingStyle.stroke,
      );
      if (!isSelected) {
        canvas.drawCircle(
          centers[index],
          radius * 0.26,
          Paint()..color = Colors.white70,
        );
      }
      if (isSelected) {
        final textPainter = TextPainter(
          text: TextSpan(
            text: '${selectedOrder + 1}',
            style: const TextStyle(
              color: Color(0xFF092115),
              fontFamily: WK.displayFont,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        textPainter.paint(
          canvas,
          centers[index] -
              Offset(textPainter.width / 2, textPainter.height / 2),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PassingPatternPainter oldDelegate) =>
      oldDelegate.selectedNodes != selectedNodes ||
      oldDelegate.pointer != pointer ||
      oldDelegate.preview != preview;
}

class _BalanceArcPainter extends CustomPainter {
  const _BalanceArcPainter({required this.difficulty});

  final double difficulty;

  Offset _point(Size size, double t) {
    final start = Offset(size.width * 0.12, size.height * 0.62);
    final control = Offset(size.width * 0.50, size.height * 0.02);
    final end = Offset(size.width * 0.88, size.height * 0.62);
    final inverse = 1 - t;
    return Offset(
      (inverse * inverse * start.dx) +
          (2 * inverse * t * control.dx) +
          (t * t * end.dx),
      (inverse * inverse * start.dy) +
          (2 * inverse * t * control.dy) +
          (t * t * end.dy),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.12, size.height * 0.62)
      ..quadraticBezierTo(
        size.width * 0.50,
        size.height * 0.02,
        size.width * 0.88,
        size.height * 0.62,
      );
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.3)
        ..strokeWidth = 16
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..strokeWidth = 5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    final safePath = Path()
      ..moveTo(_point(size, 0.39).dx, _point(size, 0.39).dy);
    for (var step = 40; step <= 61; step++) {
      final point = _point(size, step / 100);
      safePath.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(
      safePath,
      Paint()
        ..color = WK.accent
        ..strokeWidth = 10
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    for (final t in [0.0, 1.0]) {
      final point = _point(size, t);
      canvas.drawCircle(
        point,
        10,
        Paint()..color = Color.lerp(WK.gold, WK.danger, difficulty)!,
      );
      canvas.drawCircle(point, 5, Paint()..color = WK.bg);
    }
  }

  @override
  bool shouldRepaint(covariant _BalanceArcPainter oldDelegate) =>
      oldDelegate.difficulty != difficulty;
}

class _BalanceMarkerPainter extends CustomPainter {
  const _BalanceMarkerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.5, size.height)
      ..lineTo(2, 2)
      ..lineTo(size.width - 2, 2)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = WK.accent
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _BalanceMarkerPainter oldDelegate) => false;
}

class _GoalPainter extends CustomPainter {
  const _GoalPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final back = Rect.fromLTWH(w * 0.06, h * 0.1, w * 0.88, h * 0.55);
    canvas.drawRect(
      Rect.fromLTWH(4, 4, w - 8, h - 8),
      Paint()..color = Colors.black.withValues(alpha: 0.28),
    );
    final net = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(4, 4, w - 8, h - 6));
    const step = 11.0;
    for (var d = -h; d < w + h; d += step) {
      canvas.drawLine(Offset(d, 0), Offset(d + h, h), net);
      canvas.drawLine(Offset(d + h, 0), Offset(d, h), net);
    }
    canvas.restore();
    final side = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRect(back, side);
    canvas.drawLine(Offset(4, 4), back.topLeft, side);
    canvas.drawLine(Offset(w - 4, 4), back.topRight, side);
    canvas.drawLine(Offset(4, h - 2), back.bottomLeft, side);
    canvas.drawLine(Offset(w - 4, h - 2), back.bottomRight, side);
    final shadow = Paint()
      ..color = Colors.black.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    final frame = Path()
      ..moveTo(4, h)
      ..lineTo(4, 4)
      ..lineTo(w - 4, 4)
      ..lineTo(w - 4, h);
    canvas.drawPath(frame.shift(const Offset(2, 3)), shadow);
    canvas.drawPath(
      frame,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _GoalPainter oldDelegate) => false;
}

class _ShotFieldPainter extends CustomPainter {
  const _ShotFieldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final goalLine = 28 + h * 0.27;
    canvas.drawLine(Offset(0, goalLine), Offset(w, goalLine), line);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.06, goalLine, w * 0.88, h * 0.42),
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.24, goalLine, w * 0.52, h * 0.15),
      line,
    );
    canvas.drawCircle(
      Offset(w / 2, goalLine + h * 0.3),
      3,
      Paint()..color = Colors.white.withValues(alpha: 0.6),
    );
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, goalLine + h * 0.42, w, h));
    canvas.drawCircle(Offset(w / 2, goalLine + h * 0.3), w * 0.2, line);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ShotFieldPainter oldDelegate) => false;
}

class _DribbleCone {
  _DribbleCone({required this.x, required this.y, required this.speed});

  double x;
  double y;
  double speed;
}

class _DefendingBall {
  _DefendingBall({required this.x, required this.y, required this.speed});

  double x;
  double y;
  double speed;
}

class _DefendingRainPainter extends CustomPainter {
  const _DefendingRainPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    // Kale önü: savunulacak bölge alt kısımda.
    final w = size.width;
    final h = size.height;
    canvas.drawLine(Offset(0, h - 6), Offset(w, h - 6), line);
    canvas.drawRect(Rect.fromLTWH(w * 0.12, h * 0.7, w * 0.76, h * 0.3), line);
    canvas.drawRect(Rect.fromLTWH(w * 0.3, h * 0.86, w * 0.4, h * 0.14), line);
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, w, h * 0.7));
    canvas.drawCircle(Offset(w / 2, h * 0.78), w * 0.18, line);
    canvas.restore();
    canvas.drawLine(Offset(0, h * 0.12), Offset(w, h * 0.12), line);
  }

  @override
  bool shouldRepaint(covariant _DefendingRainPainter oldDelegate) => false;
}

class _DribbleTrackPainter extends CustomPainter {
  const _DribbleTrackPainter({this.offset = 0});

  final double offset;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final edge = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(10, 0), Offset(10, h), edge);
    canvas.drawLine(Offset(w - 10, 0), Offset(w - 10, h), edge);
    final dash = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    // Koşu hissi için kesikli şerit çizgileri aşağı akar.
    final shift = (offset * 140) % 44;
    for (final x in [w / 3, w * 2 / 3]) {
      for (var y = -44.0 + shift; y < h; y += 44) {
        canvas.drawLine(Offset(x, y), Offset(x, y + 18), dash);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DribbleTrackPainter oldDelegate) =>
      oldDelegate.offset != offset;
}

/// Antrenman sahalarının ortak zemini: biçilmiş çim şeritleri ve vinyet.
class _TurfPainter extends CustomPainter {
  const _TurfPainter({this.stripes = 8});

  final int stripes;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = const Color(0xFF125833));
    final light = Paint()..color = const Color(0xFF166B3D);
    for (var i = 0; i < stripes; i += 2) {
      final h = size.height / stripes;
      canvas.drawRect(Rect.fromLTWH(0, h * i, size.width, h), light);
    }
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: 0.9,
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.38)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _TurfPainter oldDelegate) =>
      oldDelegate.stripes != stripes;
}

/// Klasik siyah-beyaz futbol topu.
class _FootballPainter extends CustomPainter {
  const _FootballPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final c = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
      c.translate(0, r * 0.18),
      r,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    final ball = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.4),
          colors: [Colors.white, Color(0xFFD9E2DC)],
        ).createShader(ball),
    );
    final dark = Paint()..color = const Color(0xFF15201A);
    Path pentagon(Offset center, double radius, double rotation) {
      final path = Path();
      for (var i = 0; i < 5; i++) {
        final angle = rotation + i * 2 * pi / 5 - pi / 2;
        final point = center + Offset(cos(angle), sin(angle)) * radius;
        i == 0
            ? path.moveTo(point.dx, point.dy)
            : path.lineTo(point.dx, point.dy);
      }
      return path..close();
    }

    canvas.save();
    canvas.clipPath(Path()..addOval(ball));
    canvas.drawPath(pentagon(c, r * 0.34, 0), dark);
    final seam = Paint()
      ..color = const Color(0xFF15201A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1, r * 0.07);
    for (var i = 0; i < 5; i++) {
      final angle = i * 2 * pi / 5 - pi / 2;
      final inner = c + Offset(cos(angle), sin(angle)) * r * 0.34;
      final outer = c + Offset(cos(angle), sin(angle)) * r * 0.82;
      canvas.drawLine(inner, outer, seam);
      canvas.drawPath(
        pentagon(
          outer + Offset(cos(angle), sin(angle)) * r * 0.22,
          r * 0.3,
          angle + pi,
        ),
        dark,
      );
    }
    canvas.restore();
    canvas.drawCircle(
      c,
      r - 0.5,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Turuncu antrenman konisi (yukarıdan hafif perspektif).
class _ConePainter extends CustomPainter {
  const _ConePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, h * 0.9),
        width: w * 0.95,
        height: h * 0.2,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    final base = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.06, h * 0.78, w * 0.88, h * 0.12),
      Radius.circular(h * 0.04),
    );
    canvas.drawRRect(base, Paint()..color = const Color(0xFFE0641E));
    final body = Path()
      ..moveTo(w * 0.44, h * 0.06)
      ..lineTo(w * 0.56, h * 0.06)
      ..lineTo(w * 0.82, h * 0.8)
      ..lineTo(w * 0.18, h * 0.8)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFF7A2E), Color(0xFFFFA24D), Color(0xFFE65F17)],
          stops: [0, 0.45, 1],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    final band = Path()
      ..moveTo(w * 0.33, h * 0.38)
      ..lineTo(w * 0.67, h * 0.38)
      ..lineTo(w * 0.73, h * 0.55)
      ..lineTo(w * 0.27, h * 0.55)
      ..close();
    canvas.drawPath(
      band,
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FootballBall extends StatelessWidget {
  const _FootballBall({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: const CustomPaint(painter: _FootballPainter()),
  );
}

/// Bütün mini oyunların ortak saha çerçevesi.
class _Arena extends StatelessWidget {
  const _Arena({required this.child, this.stripes = 8, this.radius = 22});

  final Widget child;
  final int stripes;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: WK.borderStrong),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius - 1),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _TurfPainter(stripes: stripes)),
            ),
            Positioned.fill(child: child),
          ],
        ),
      ),
    );
  }
}

class _ArenaHint extends StatelessWidget {
  const _ArenaHint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.32),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          text,
          style: WK.display(12, color: Colors.white.withValues(alpha: 0.8)),
        ),
      ),
    );
  }
}

/// Bölmeli yuvarlak şut hedefi: halkalar ve sektör çizgileri.
class _DartTargetPainter extends CustomPainter {
  const _DartTargetPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = WK.accent.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    final rings = [
      (1.0, const Color(0xFF0B2A1C)),
      (0.84, WK.accent.withValues(alpha: 0.55)),
      (0.66, const Color(0xFF0B2A1C)),
      (0.5, WK.accent.withValues(alpha: 0.85)),
      (0.34, const Color(0xFF0B2A1C)),
      (0.18, WK.gold),
    ];
    for (final (factor, color) in rings) {
      canvas.drawCircle(c, r * factor, Paint()..color = color);
    }
    final sector = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 1.2;
    for (var i = 0; i < 8; i++) {
      final angle = i * pi / 4;
      final dir = Offset(cos(angle), sin(angle));
      canvas.drawLine(c + dir * r * 0.18, c + dir * r, sector);
    }
    canvas.drawCircle(
      c,
      r - 1,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Kaydırırken topun gideceği doğrultuyu gösteren kesikli nişan çizgisi.
class _AimLinePainter extends CustomPainter {
  const _AimLinePainter({required this.from, required this.to});

  final Offset from;
  final Offset to;

  @override
  void paint(Canvas canvas, Size size) {
    final delta = to - from;
    if (delta.distance < 12 || delta.dy > -4) return;
    final direction = delta / delta.distance;
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (var d = 30.0; d < size.height * 1.4; d += 16) {
      final a = from + direction * d;
      if (a.dy < 0 || a.dx < 0 || a.dx > size.width) break;
      canvas.drawLine(a, from + direction * (d + 7), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AimLinePainter oldDelegate) =>
      oldDelegate.to != to || oldDelegate.from != from;
}
