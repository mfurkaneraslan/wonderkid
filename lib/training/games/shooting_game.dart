part of '../training_game_screen.dart';

enum _ShotStage { aim, power, flying, done }

/// Penaltı tarzı iki aşamalı şut: önce sallanan nişangahı kilitle, sonra
/// güç barını yeşil bölgede durdur. Kalecinin önünü ya da kale dışını
/// seçersen, gücü zayıf ya da fazla verirsen şut kaçar.
class _PenaltyShootingGame extends StatefulWidget {
  const _PenaltyShootingGame({
    super.key,
    required this.tier,
    required this.goals,
    required this.paused,
    required this.onResult,
  });

  final int tier;

  /// Atılan gol sayısı: her golde nişangah ve güç barı hızlanır.
  final int goals;
  final bool paused;
  final ValueChanged<bool> onResult;

  @override
  State<_PenaltyShootingGame> createState() => _PenaltyShootingGameState();
}

class _PenaltyShootingGameState extends State<_PenaltyShootingGame>
    with SingleTickerProviderStateMixin {
  static const _tick = Duration(milliseconds: 16);
  final _random = Random();
  late final AnimationController _flight;
  Timer? _ticker;
  Timer? _resultTimer;
  _ShotStage _stage = _ShotStage.aim;
  late double _aimPhase;
  double _aimX = 0.5;
  double _aimY = 0.5;
  double _power = 0;
  double _powerDirection = 1;
  bool? _goal;
  String? _feedback;
  double _keeperX = 0.5;
  Offset _shotPoint = const Offset(0.5, 0.5);

  double get _ramp => widget.goals.clamp(0, 5).toDouble();
  double get _aimSpeed =>
      (1.9 + widget.tier * 0.25).clamp(1.3, 2.8) * (1 + _ramp * 0.12);
  double get _powerSpeed =>
      (1.1 + widget.tier * 0.15).clamp(0.8, 1.7) * (1 + _ramp * 0.1);
  double get _sweetStart => 0.58;
  double get _sweetWidth =>
      (0.26 - widget.tier * 0.025).clamp(0.14, 0.32) * (1 - _ramp * 0.05);
  double get _sweetEnd => _sweetStart + _sweetWidth;
  double get _keeperReach =>
      (0.15 + widget.tier * 0.012).clamp(0.12, 0.2) + _ramp * 0.008;

  @override
  void initState() {
    super.initState();
    _aimPhase = _random.nextDouble() * pi * 2;
    _updateAim();
    _flight =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 650),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed) _landed();
        });
    _ticker = Timer.periodic(_tick, (_) => _step());
  }

  void _updateAim() {
    _aimX = 0.5 + 0.56 * sin(_aimPhase);
    _aimY = 0.5 + 0.38 * sin(_aimPhase * 1.63 + 1);
  }

  void _step() {
    if (!mounted || widget.paused) return;
    const dt = 0.016;
    if (_stage == _ShotStage.aim) {
      setState(() {
        _aimPhase += dt * _aimSpeed;
        _updateAim();
      });
    } else if (_stage == _ShotStage.power) {
      setState(() {
        _power += _powerDirection * dt * _powerSpeed;
        if (_power >= 1) {
          _power = 1;
          _powerDirection = -1;
        } else if (_power <= 0) {
          _power = 0;
          _powerDirection = 1;
        }
      });
    }
  }

  void _onTap() {
    if (widget.paused) return;
    if (_stage == _ShotStage.aim) {
      setState(() {
        _stage = _ShotStage.power;
        _power = 0;
        _powerDirection = 1;
      });
    } else if (_stage == _ShotStage.power) {
      _shoot();
    }
  }

  void _shoot() {
    final wide = _aimX < 0 || _aimX > 1;
    final overBar = _power > _sweetEnd;
    final weak = _power < _sweetStart;
    final atKeeper = (_aimX - 0.5).abs() < _keeperReach;
    String feedback;
    var goal = false;
    var keeperX = _aimX < 0.5 ? 0.66 : 0.34;
    var point = Offset(_aimX, _aimY);
    if (weak) {
      feedback = 'ZAYIF ŞUT, KALECİ TUTTU';
      keeperX = _aimX.clamp(0.15, 0.85);
      point = Offset(_aimX.clamp(0.1, 0.9), _aimY.clamp(0.2, 0.9));
    } else if (wide) {
      feedback = 'DIŞARI!';
      point = Offset(_aimX < 0 ? -0.18 : 1.18, _aimY);
    } else if (overBar) {
      feedback = 'ÜSTTEN AUT!';
      point = Offset(_aimX, -0.45);
    } else if (atKeeper) {
      feedback = 'KALECİ KURTARDI!';
      keeperX = _aimX.clamp(0.15, 0.85);
    } else {
      goal = true;
      feedback = _aimY < 0.35 ? 'KÖŞEYE GOL!' : 'GOL!';
    }
    setState(() {
      _stage = _ShotStage.flying;
      _goal = goal;
      _shotPoint = point;
      _keeperX = keeperX;
      _feedback = feedback;
    });
    _flight.forward(from: 0);
  }

  void _landed() {
    if (!mounted) return;
    setState(() => _stage = _ShotStage.done);
    _resultTimer = Timer(const Duration(milliseconds: 750), () {
      if (mounted) widget.onResult(_goal == true);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _resultTimer?.cancel();
    _flight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final goalRect = Rect.fromLTWH(w * 0.1, 28, w * 0.8, h * 0.27);
        Offset inGoal(Offset rel) => Offset(
          goalRect.left + goalRect.width * rel.dx,
          goalRect.top + goalRect.height * rel.dy,
        );
        const ballSize = 46.0;
        final ballStart = Offset(w / 2, h - 82);
        final keeperW = goalRect.width * 0.2;
        final keeperH = goalRect.height * 0.86;
        final aim = inGoal(Offset(_aimX, _aimY));
        return GestureDetector(
          key: const Key('shootingSwipeArea'),
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _onTap(),
          child: _Arena(
            stripes: 10,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned.fill(
                  child: CustomPaint(painter: _ShotFieldPainter()),
                ),
                Positioned.fromRect(
                  key: const Key('shootingGoal'),
                  rect: goalRect,
                  child: const CustomPaint(painter: _GoalPainter()),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutCubic,
                  left:
                      goalRect.left +
                      goalRect.width *
                          (_stage.index >= _ShotStage.flying.index
                              ? _keeperX
                              : 0.5) -
                      keeperW / 2,
                  top: goalRect.bottom - keeperH,
                  width: keeperW,
                  height: keeperH,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(
                      end: _stage.index >= _ShotStage.flying.index
                          ? ((_keeperX - 0.5) * 2.4).clamp(-1.0, 1.0)
                          : 0,
                    ),
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOutCubic,
                    builder: (context, dive, _) => Transform.rotate(
                      angle: dive * 0.95,
                      alignment: Alignment.bottomCenter,
                      child: CustomPaint(painter: _KeeperPainter(dive: dive)),
                    ),
                  ),
                ),
                if (_stage == _ShotStage.aim || _stage == _ShotStage.power)
                  Positioned(
                    key: const Key('shootingAim'),
                    left: aim.dx - 20,
                    top: aim.dy - 20,
                    width: 40,
                    height: 40,
                    child: CustomPaint(
                      painter: _CrosshairPainter(
                        locked: _stage == _ShotStage.power,
                      ),
                    ),
                  ),
                if (_stage == _ShotStage.power)
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: 120,
                    height: 26,
                    child: _PowerBar(
                      power: _power,
                      sweetStart: _sweetStart,
                      sweetEnd: _sweetEnd,
                    ),
                  ),
                if (_feedback != null && _stage == _ShotStage.done)
                  Positioned(
                    top: h * 0.42,
                    left: 0,
                    right: 0,
                    child: Text(
                      _feedback!,
                      key: const Key('shotFeedback'),
                      textAlign: TextAlign.center,
                      style: WK
                          .display(
                            30,
                            color: _goal == true ? WK.accent : WK.danger,
                            letterSpacing: 1,
                          )
                          .copyWith(
                            shadows: const [
                              Shadow(color: Colors.black54, blurRadius: 8),
                            ],
                          ),
                    ),
                  ),
                AnimatedBuilder(
                  animation: _flight,
                  builder: (context, child) {
                    final t = Curves.easeOut.transform(_flight.value);
                    final end = inGoal(_shotPoint);
                    final position = Offset.lerp(ballStart, end, t)!;
                    final size = ballSize * (1 - 0.45 * t);
                    return Positioned(
                      key: const Key('shootingBall'),
                      left: position.dx - size / 2,
                      top: position.dy - size / 2 - sin(pi * t) * 30,
                      child: _FootballBall(size: size),
                    );
                  },
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 10,
                  child: _ArenaHint(switch (_stage) {
                    _ShotStage.aim => 'NİŞANGAH KÖŞEDEYKEN DOKUN',
                    _ShotStage.power => 'GÜCÜ YEŞİLDE DURDUR',
                    _ => 'ŞUT!',
                  }),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PowerBar extends StatelessWidget {
  const _PowerBar({
    required this.power,
    required this.sweetStart,
    required this.sweetEnd,
  });

  final double power;
  final double sweetStart;
  final double sweetEnd;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      key: const Key('shootingPowerBar'),
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1C4A33), WK.gold, WK.danger],
                  ),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: Colors.white70, width: 2),
                ),
              ),
            ),
            Positioned(
              key: const Key('shootingPowerSweetSpot'),
              left: w * sweetStart,
              width: w * (sweetEnd - sweetStart),
              top: 2,
              bottom: 2,
              child: Container(
                decoration: BoxDecoration(
                  color: WK.accent,
                  boxShadow: [
                    BoxShadow(
                      color: WK.accent.withValues(alpha: 0.6),
                      blurRadius: 10,
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              key: const Key('shootingPowerMarker'),
              left: (w * power - 3).clamp(0.0, w - 6),
              top: -6,
              bottom: -6,
              width: 6,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(3),
                  boxShadow: const [
                    BoxShadow(color: Colors.black54, blurRadius: 4),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CrosshairPainter extends CustomPainter {
  const _CrosshairPainter({required this.locked});

  final bool locked;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2 - 2;
    final color = locked ? WK.gold : WK.accent;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = color.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(c, r, stroke);
    canvas.drawCircle(c, r * 0.35, stroke..strokeWidth = 2);
    for (final dir in const [
      Offset(1, 0),
      Offset(-1, 0),
      Offset(0, 1),
      Offset(0, -1),
    ]) {
      canvas.drawLine(c + dir * r * 0.55, c + dir * (r + 4), stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _CrosshairPainter oldDelegate) =>
      oldDelegate.locked != locked;
}

/// Basit, önden görünüşlü kaleci.
class _KeeperPainter extends CustomPainter {
  const _KeeperPainter({this.dive = 0});

  /// -1 sola, 1 sağa tam uzanış; 0 hazır duruş.
  final double dive;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final reach = dive.abs();
    const jerseyA = Color(0xFFFFB13D);
    const jerseyB = Color(0xFFFF6A2B);
    const shorts = Color(0xFF14231B);
    const skin = Color(0xFFE2B48C);
    const hair = Color(0xFF2A1C14);
    final outline = Paint()
      ..color = Colors.black.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.025;

    // Gölge
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.985),
        width: w * 0.9,
        height: h * 0.05,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.28),
    );

    // Bacaklar: dizler hafif bükük hazır duruş
    final legPaint = Paint()
      ..color = shorts
      ..strokeWidth = w * 0.15
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final sock = Paint()
      ..color = const Color(0xFFFF8A3D)
      ..strokeWidth = w * 0.13
      ..strokeCap = StrokeCap.round;
    for (final side in [-1.0, 1.0]) {
      final hip = Offset(w * (0.5 + side * 0.11), h * 0.66);
      final knee = Offset(w * (0.5 + side * 0.2), h * 0.78);
      final ankle = Offset(w * (0.5 + side * 0.17), h * 0.93);
      final leg = Path()
        ..moveTo(hip.dx, hip.dy)
        ..lineTo(knee.dx, knee.dy);
      canvas.drawPath(leg, legPaint..color = skin);
      canvas.drawLine(knee, ankle, sock);
      // Krampon
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(ankle.dx + side * w * 0.04, h * 0.955),
            width: w * 0.2,
            height: h * 0.04,
          ),
          Radius.circular(w * 0.04),
        ),
        Paint()..color = const Color(0xFF0B0F0D),
      );
    }

    // Şort
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(w * 0.27, h * 0.58, w * 0.46, h * 0.13),
        bottomLeft: Radius.circular(w * 0.06),
        bottomRight: Radius.circular(w * 0.06),
      ),
      Paint()..color = shorts,
    );

    // Kollar: hazırda yana açık, uzanışta başın üstüne
    final armPaint = Paint()
      ..shader = const LinearGradient(colors: [jerseyA, jerseyB])
          .createShader(Rect.fromLTWH(0, 0, w, h))
      ..strokeWidth = w * 0.13
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final side in [-1.0, 1.0]) {
      final shoulder = Offset(w * (0.5 + side * 0.22), h * 0.33);
      final lift = side == dive.sign ? reach : reach * 0.6;
      final elbow = Offset(
        w * (0.5 + side * (0.4 - lift * 0.12)),
        h * (0.36 - lift * 0.2),
      );
      final hand = Offset(
        w * (0.5 + side * (0.46 - lift * 0.14)),
        h * (0.22 - lift * 0.18),
      );
      final arm = Path()
        ..moveTo(shoulder.dx, shoulder.dy)
        ..quadraticBezierTo(elbow.dx, elbow.dy, hand.dx, hand.dy);
      canvas.drawPath(arm, armPaint);
      // Eldiven
      final glove = RRect.fromRectAndRadius(
        Rect.fromCenter(center: hand, width: w * 0.2, height: w * 0.22),
        Radius.circular(w * 0.07),
      );
      canvas.drawRRect(glove, Paint()..color = Colors.white);
      canvas.drawRRect(glove, outline);
      canvas.drawLine(
        Offset(hand.dx - w * 0.09, hand.dy + w * 0.07),
        Offset(hand.dx + w * 0.09, hand.dy + w * 0.07),
        Paint()
          ..color = WK.accent
          ..strokeWidth = w * 0.04,
      );
    }

    // Gövde
    final torso = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.24, h * 0.27, w * 0.52, h * 0.34),
      topLeft: Radius.circular(w * 0.16),
      topRight: Radius.circular(w * 0.16),
      bottomLeft: Radius.circular(w * 0.06),
      bottomRight: Radius.circular(w * 0.06),
    );
    canvas.drawRRect(
      torso,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [jerseyA, jerseyB],
        ).createShader(torso.outerRect),
    );
    // Omuz şeridi ve yaka
    canvas.drawLine(
      Offset(w * 0.3, h * 0.31),
      Offset(w * 0.7, h * 0.31),
      Paint()
        ..color = shorts.withValues(alpha: 0.75)
        ..strokeWidth = h * 0.018,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.27),
        width: w * 0.22,
        height: h * 0.06,
      ),
      0,
      pi,
      false,
      Paint()
        ..color = shorts
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.035,
    );
    // Sırt numarası
    final number = TextPainter(
      text: TextSpan(
        text: '1',
        style: TextStyle(
          color: shorts,
          fontSize: h * 0.14,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    number.paint(
      canvas,
      Offset(w * 0.5 - number.width / 2, h * 0.42 - number.height / 2),
    );

    // Boyun ve kafa
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.25),
        width: w * 0.12,
        height: h * 0.05,
      ),
      Paint()..color = skin,
    );
    final head = Offset(w * 0.5, h * 0.165);
    final r = w * 0.135;
    canvas.drawCircle(head, r, Paint()..color = skin);
    canvas.drawArc(
      Rect.fromCircle(center: head.translate(0, -r * 0.12), radius: r * 1.02),
      pi * 1.02,
      pi * 0.96,
      true,
      Paint()..color = hair,
    );
    final eye = Paint()..color = const Color(0xFF1B1B1B);
    canvas.drawCircle(head.translate(-r * 0.38, r * 0.2), r * 0.11, eye);
    canvas.drawCircle(head.translate(r * 0.38, r * 0.2), r * 0.11, eye);
  }

  @override
  bool shouldRepaint(covariant _KeeperPainter oldDelegate) =>
      oldDelegate.dive != dive;
}
