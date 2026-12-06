part of '../training_game_screen.dart';

enum _ShotStage { aim, power, flying, done }

/// Penaltı tarzı iki aşamalı şut: önce sallanan nişangahı kilitle, sonra
/// güç barını yeşil bölgede durdur. Kalecinin önünü ya da kale dışını
/// seçersen, gücü zayıf ya da fazla verirsen şut kaçar.
class _PenaltyShootingGame extends StatefulWidget {
  const _PenaltyShootingGame({
    super.key,
    required this.tier,
    required this.paused,
    required this.onResult,
  });

  final int tier;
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

  double get _aimSpeed => (1.9 + widget.tier * 0.25).clamp(1.3, 2.8);
  double get _powerSpeed => (1.1 + widget.tier * 0.15).clamp(0.8, 1.7);
  double get _sweetStart => 0.58;
  double get _sweetWidth =>
      (0.26 - widget.tier * 0.025).clamp(0.14, 0.32).toDouble();
  double get _sweetEnd => _sweetStart + _sweetWidth;
  double get _keeperReach =>
      (0.15 + widget.tier * 0.012).clamp(0.12, 0.2).toDouble();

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
      feedback = 'DİREĞİN DIŞI!';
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
                  child: const CustomPaint(painter: _KeeperPainter()),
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
  const _KeeperPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final jersey = Paint()..color = const Color(0xFFFF8A3D);
    final dark = Paint()..color = const Color(0xFF15201A);
    final skin = Paint()..color = const Color(0xFFE0B48A);
    final glove = Paint()..color = Colors.white;
    // Kollar
    final arm = Paint()
      ..color = const Color(0xFFFF8A3D)
      ..strokeWidth = w * 0.14
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.3, h * 0.36), Offset(w * 0.05, h * 0.18), arm);
    canvas.drawLine(Offset(w * 0.7, h * 0.36), Offset(w * 0.95, h * 0.18), arm);
    canvas.drawCircle(Offset(w * 0.05, h * 0.16), w * 0.1, glove);
    canvas.drawCircle(Offset(w * 0.95, h * 0.16), w * 0.1, glove);
    // Gövde, şort, bacaklar
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.25, h * 0.28, w * 0.5, h * 0.36),
        Radius.circular(w * 0.1),
      ),
      jersey,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.27, h * 0.62, w * 0.46, h * 0.13),
      dark,
    );
    final leg = Paint()
      ..color = const Color(0xFF15201A)
      ..strokeWidth = w * 0.13
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.37, h * 0.74), Offset(w * 0.3, h * 0.97), leg);
    canvas.drawLine(Offset(w * 0.63, h * 0.74), Offset(w * 0.7, h * 0.97), leg);
    // Kafa
    canvas.drawCircle(Offset(w * 0.5, h * 0.17), w * 0.14, skin);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(w * 0.5, h * 0.15), radius: w * 0.15),
      pi,
      pi,
      true,
      dark,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
