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
    final activeColor = preview
        ? const Color(0xFF47C8FF)
        : const Color(0xFFC8FF4D);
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
      canvas.drawCircle(
        centers[index],
        radius,
        Paint()
          ..color = isSelected
              ? activeColor.withValues(alpha: 0.15)
              : Colors.white.withValues(alpha: 0.035)
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        centers[index],
        radius,
        Paint()
          ..color = isSelected ? activeColor : Colors.white54
          ..strokeWidth = isSelected ? 3 : 2
          ..style = PaintingStyle.stroke,
      );
      canvas.drawCircle(
        centers[index],
        radius * 0.30,
        Paint()
          ..color = isSelected ? activeColor : Colors.white70
          ..style = PaintingStyle.fill,
      );
      if (isSelected) {
        final textPainter = TextPainter(
          text: TextSpan(
            text: '${selectedOrder + 1}',
            style: const TextStyle(
              color: Color(0xFF092115),
              fontSize: 10,
              fontWeight: FontWeight.w900,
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
        ..color = const Color(0xFF47C8FF).withValues(alpha: 0.20)
        ..strokeWidth = 13
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.90)
        ..strokeWidth = 4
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
        ..color = const Color(0xFFC8FF4D)
        ..strokeWidth = 7
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    for (final t in [0.0, 1.0]) {
      final point = _point(size, t);
      canvas.drawCircle(
        point,
        10,
        Paint()
          ..color = Color.lerp(
            const Color(0xFFFFC46B),
            const Color(0xFFFF5E72),
            difficulty,
          )!,
      );
      canvas.drawCircle(point, 5, Paint()..color = const Color(0xFF071A12));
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
        ..color = const Color(0xFF47C8FF)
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
    final post = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    final net = Paint()
      ..color = Colors.white.withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final goal = Rect.fromLTWH(3, 3, size.width - 6, size.height - 6);
    canvas.drawRect(goal, post);
    for (var column = 1; column < 6; column++) {
      final x = size.width * column / 6;
      canvas.drawLine(Offset(x, 5), Offset(x, size.height - 5), net);
    }
    for (var row = 1; row < 4; row++) {
      final y = size.height * row / 4;
      canvas.drawLine(Offset(5, y), Offset(size.width - 5, y), net);
    }
  }

  @override
  bool shouldRepaint(covariant _GoalPainter oldDelegate) => false;
}

class _ShotFieldPainter extends CustomPainter {
  const _ShotFieldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawLine(
      Offset(0, size.height * 0.72),
      Offset(size.width, size.height * 0.72),
      line,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height * 0.72),
        width: size.width * 0.6,
        height: size.height * 0.3,
      ),
      pi,
      pi,
      false,
      line,
    );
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
    final lanePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.045)
      ..strokeWidth = 1.5;
    for (var x = size.width / 5; x < size.width; x += size.width / 5) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), lanePaint);
    }
    final rainPaint = Paint()
      ..color = const Color(0xFF47C8FF).withValues(alpha: 0.12)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var x = 18.0; x < size.width; x += 34) {
      for (
        var y = 8.0 + ((x ~/ 34).isEven ? 0 : 18);
        y < size.height;
        y += 46
      ) {
        canvas.drawLine(Offset(x, y), Offset(x - 5, y + 12), rainPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DefendingRainPainter oldDelegate) => false;
}

class _DribbleTrackPainter extends CustomPainter {
  const _DribbleTrackPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stripe = Paint()
      ..color = Colors.white.withValues(alpha: 0.045)
      ..strokeWidth = 2;
    for (var x = size.width / 4; x < size.width; x += size.width / 4) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), stripe);
    }
    final dash = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..strokeWidth = 1.5;
    for (var y = 18.0; y < size.height; y += 42) {
      canvas.drawLine(
        Offset(size.width / 2, y),
        Offset(size.width / 2, min(y + 20, size.height)),
        dash,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
