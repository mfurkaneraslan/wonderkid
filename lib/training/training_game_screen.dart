import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../career/career_profile.dart';
import '../widgets/wk_style.dart';

part 'games/training_painters.dart';
part 'games/training_widgets.dart';

enum TrainingAttribute {
  pace,
  shooting,
  passing,
  dribbling,
  defending,
  physical,
}

extension TrainingAttributeLabel on TrainingAttribute {
  String get turkishLabel => switch (this) {
    TrainingAttribute.pace => 'Hız',
    TrainingAttribute.shooting => 'Şut',
    TrainingAttribute.passing => 'Pas',
    TrainingAttribute.dribbling => 'Top Sürme',
    TrainingAttribute.defending => 'Defans',
    TrainingAttribute.physical => 'Fizik',
  };
}

class TrainingResult {
  const TrainingResult({
    required this.attribute,
    required this.score,
    required this.grade,
    required this.isSuccessful,
    required this.statIncrease,
    this.wasAbandoned = false,
  });

  final TrainingAttribute attribute;
  final int score;
  final String grade;
  final bool isSuccessful;
  final double statIncrease;
  final bool wasAbandoned;
}

class TrainingGameScreen extends StatefulWidget {
  const TrainingGameScreen({
    super.key,
    required this.attribute,
    this.currentStat = 60,
    this.statIncrease = 1,
    this.playerAvatarAsset,
  });

  final TrainingAttribute attribute;
  final double currentStat;
  final double statIncrease;
  final String? playerAvatarAsset;

  @override
  State<TrainingGameScreen> createState() => _TrainingGameScreenState();
}

class _TrainingGameScreenState extends State<TrainingGameScreen>
    with TickerProviderStateMixin {
  static const _accent = Color(0xFFC8FF4D);
  static const _duration = 20;
  final Random _random = Random();
  late final AnimationController _shotController;
  Timer? _timer;
  Timer? _countdownTimer;
  Timer? _lifeLossTimer;
  Timer? _paceTickTimer;
  Timer? _shootingTargetTimer;
  Timer? _shotMoveTimer;
  static const _shootingGoal = 8;
  Timer? _dribbleTimer;
  Timer? _passingPreviewTimer;
  Timer? _physicalTimer;
  Timer? _defendingTimer;
  DateTime? _lastDribbleTick;
  DateTime? _lastDefendingTick;
  int _secondsLeft = _duration;
  int _lives = 3;
  int _score = 0;
  int _target = 0;
  bool _finished = false;
  bool _hasStarted = false;
  int? _countdownValue;
  bool _lifeLossPaused = false;
  int _lifeLossSequence = 0;
  bool _exitPromptOpen = false;
  bool _allowPop = false;
  bool? _lastSuccess;
  final List<_PaceTarget> _paceTargets = [];
  double _shotFieldWidth = 0;
  double _shotFieldHeight = 0;
  bool _shotAnimating = false;
  bool? _shotHitTarget;
  bool _shotStartedFromBall = false;
  bool _shotTargetVisible = false;
  Offset _shotTarget = const Offset(0.5, 0.5);
  double _shotPhase = 0;
  bool _shotBullseye = false;
  Offset? _shotDragEnd;
  Offset _shotDestination = Offset.zero;
  String? _shotFeedback;
  double _dribblePlayerX = 0.5;
  double _dribbleTrackWidth = 0;
  double _dribbleTrackHeight = 0;
  double _dribbleElapsed = 0;
  double _dribbleSpawnElapsed = 0;
  double _dribbleInvulnerability = 0;
  int _dribbleWave = 0;
  final List<_DribbleCone> _dribbleCones = [];
  List<int> _passingPattern = [];
  final List<int> _passingInput = [];
  int _passingRevealStep = 0;
  bool _passingShowingPattern = false;
  bool _passingLocked = false;
  Offset? _passingPointer;
  double _physicalPosition = 0;
  double _physicalVelocity = 0;
  double _physicalDrift = 0;
  double _physicalDriftElapsed = 0;
  bool _physicalLeftHeld = false;
  bool _physicalRightHeld = false;
  double _defendingPlayerX = 0.5;
  double _defendingTrackWidth = 0;
  double _defendingTrackHeight = 0;
  double _defendingElapsed = 0;
  double _defendingSpawnElapsed = 0;
  int _defendingWave = 0;
  final List<_DefendingBall> _defendingBalls = [];

  int get _statDifficultyTier =>
      ((widget.currentStat - 60) / 10).floor().clamp(-2, 3);

  double get _statDifficultyMultiplier => 1 + (_statDifficultyTier * 0.10);

  bool get _gamePaused => _lifeLossPaused || _exitPromptOpen;

  bool get _trainingInProgress =>
      !_finished && (_hasStarted || _countdownValue != null);

  @override
  void initState() {
    super.initState();
    _shotController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 720),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed) _completeShot();
        });
    _nextChallenge(initial: true);
  }

  void _beginCountdown() {
    if (_hasStarted || _countdownValue != null) return;
    setState(() => _countdownValue = 3);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_exitPromptOpen) return;
      if (_countdownValue! > 1) {
        setState(() => _countdownValue = _countdownValue! - 1);
        return;
      }
      timer.cancel();
      setState(() {
        _countdownValue = null;
        _hasStarted = true;
      });
      _launchTraining();
    });
  }

  void _launchTraining() {
    _startTimer();
    _startPaceChallenge();
    _startShootingTarget(initial: true);
    _startDribblePhysics();
    _startPassingPattern(initial: true);
    _startPhysicalBalance(initial: true);
    _startDefendingCatch(initial: true);
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.attribute == TrainingAttribute.passing) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _finished || _gamePaused) return;
      if (_secondsLeft <= 1) {
        setState(() => _secondsLeft = 0);
        _finish();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _startPassingPattern({bool initial = false}) {
    if (widget.attribute != TrainingAttribute.passing || _finished) return;
    _passingPreviewTimer?.cancel();
    final patternLength = 6 + _score.clamp(0, 3);
    final pattern = _generatePassingPattern(patternLength);

    void resetPattern() {
      _passingPattern = pattern;
      _passingInput.clear();
      _passingPointer = null;
      _passingRevealStep = 1;
      _passingShowingPattern = true;
      _passingLocked = true;
    }

    if (initial) {
      resetPattern();
    } else {
      setState(resetPattern);
    }

    final previewDuration = (2800 - (_statDifficultyTier * 250)).clamp(
      2200,
      3400,
    );
    final stepDuration = Duration(
      milliseconds: (previewDuration / pattern.length).round(),
    );
    _passingPreviewTimer = Timer.periodic(stepDuration, (timer) {
      if (!mounted || _finished) {
        timer.cancel();
        return;
      }
      if (_gamePaused) return;
      if (_passingRevealStep >= _passingPattern.length) {
        timer.cancel();
        setState(() {
          _passingShowingPattern = false;
          _passingLocked = false;
          _passingRevealStep = 0;
        });
      } else {
        setState(() => _passingRevealStep++);
      }
    });
  }

  void _recordPassingPoint(Offset position, Size size) {
    if (_finished || _gamePaused || _passingLocked || _passingShowingPattern) {
      return;
    }
    final node = _passingNodeAt(position, size);
    setState(() {
      _passingPointer = position;
      if (node != null && !_passingInput.contains(node)) {
        if (_passingInput.isNotEmpty) {
          final midpoint = _passingMidpoint(_passingInput.last, node);
          if (midpoint != null && !_passingInput.contains(midpoint)) {
            _passingInput.add(midpoint);
          }
        }
        _passingInput.add(node);
      }
    });
  }

  List<int> _generatePassingPattern(int targetLength) {
    final pattern = <int>[_random.nextInt(9)];
    while (pattern.length < targetLength) {
      final candidates = List<int>.generate(9, (index) => index)
        ..removeWhere(pattern.contains)
        ..shuffle(_random);
      var added = false;
      for (final candidate in candidates) {
        final midpoint = _passingMidpoint(pattern.last, candidate);
        final needsMidpoint = midpoint != null && !pattern.contains(midpoint);
        final requiredSlots = needsMidpoint ? 2 : 1;
        if (pattern.length + requiredSlots > targetLength) continue;
        if (needsMidpoint) pattern.add(midpoint);
        pattern.add(candidate);
        added = true;
        break;
      }
      if (!added) {
        return _generatePassingPattern(targetLength);
      }
    }
    return pattern;
  }

  void _submitPassingPattern() {
    if (_finished || _gamePaused || _passingLocked || _passingInput.isEmpty) {
      return;
    }
    final success =
        _passingInput.length == _passingPattern.length &&
        List.generate(
          _passingPattern.length,
          (index) => _passingInput[index] == _passingPattern[index],
        ).every((matches) => matches);
    setState(() {
      _passingLocked = true;
      _passingPointer = null;
      if (success) {
        _lastSuccess = true;
        _score++;
      }
    });

    if (!success) {
      _loseLife(onResume: _startPassingPattern);
    } else if (_score >= 4) {
      _finish();
    } else {
      _startPassingPattern();
    }
  }

  int? _passingNodeAt(Offset position, Size size) {
    final centers = _passingCenters(size);
    final hitRadiusFactor = (0.11 - (_statDifficultyTier * 0.007)).clamp(
      0.085,
      0.125,
    );
    final hitRadius = min(size.width, size.height) * hitRadiusFactor;
    for (var index = 0; index < centers.length; index++) {
      if ((position - centers[index]).distance <= hitRadius) return index;
    }
    return null;
  }

  void _startPhysicalBalance({bool initial = false}) {
    if (widget.attribute != TrainingAttribute.physical || _finished) return;
    _physicalTimer?.cancel();

    void resetBalance() {
      _physicalPosition = 0;
      _physicalVelocity = 0;
      _physicalDrift = _random.nextBool() ? 0.78 : -0.78;
      _physicalDriftElapsed = 0;
      _physicalLeftHeld = false;
      _physicalRightHeld = false;
    }

    if (initial) {
      resetBalance();
    } else {
      setState(resetBalance);
    }
    _physicalTimer = Timer.periodic(
      const Duration(milliseconds: 16),
      (_) => _updatePhysicalBalance(),
    );
  }

  void _updatePhysicalBalance() {
    if (!mounted ||
        _finished ||
        _gamePaused ||
        widget.attribute != TrainingAttribute.physical) {
      return;
    }
    const deltaSeconds = 0.016;
    final elapsedRatio = ((_duration - _secondsLeft) / _duration).clamp(
      0.0,
      1.0,
    );
    final difficulty =
        (0.90 + (elapsedRatio * 1.30)) * _statDifficultyMultiplier;
    final driftInterval =
        (0.70 - (elapsedRatio * 0.25) - (_statDifficultyTier * 0.025)).clamp(
          0.18,
          0.62,
        );
    var fell = false;

    setState(() {
      _physicalDriftElapsed += deltaSeconds;
      if (_physicalDriftElapsed >= driftInterval) {
        _physicalDriftElapsed = 0;
        var nextDrift = (_random.nextDouble() * 2) - 1;
        if (nextDrift.abs() < 0.48) {
          nextDrift = nextDrift.isNegative ? -0.48 : 0.48;
        }
        _physicalDrift = nextDrift;
        _physicalVelocity += _physicalDrift * 0.060 * difficulty;
      }

      final control =
          (_physicalRightHeld ? 1.0 : 0.0) - (_physicalLeftHeld ? 1.0 : 0.0);
      final outwardPull = _physicalPosition * 0.90 * difficulty;
      final randomPull = _physicalDrift * 0.50 * difficulty;
      _physicalVelocity +=
          (outwardPull + randomPull + (control * 3.0)) * deltaSeconds;
      _physicalVelocity *= 0.985;
      _physicalPosition += _physicalVelocity * deltaSeconds;

      if (_physicalPosition.abs() >= 1.0) {
        fell = true;
        _physicalPosition = 0;
        _physicalVelocity = 0;
        _physicalDrift = _random.nextBool() ? 0.78 : -0.78;
        _physicalDriftElapsed = 0;
      }
    });

    if (fell) _loseLife();
  }

  void _setPhysicalControl(int direction, bool pressed) {
    if (_finished ||
        _gamePaused ||
        widget.attribute != TrainingAttribute.physical) {
      return;
    }
    setState(() {
      if (direction < 0) {
        _physicalLeftHeld = pressed;
      } else {
        _physicalRightHeld = pressed;
      }
      if (pressed) {
        _physicalVelocity += direction * 0.045;
      }
    });
  }

  void _startDribblePhysics() {
    if (widget.attribute != TrainingAttribute.dribbling) return;
    _dribbleTimer?.cancel();
    _dribblePlayerX = 0.5;
    _dribbleElapsed = 0;
    _dribbleSpawnElapsed = 0;
    _dribbleInvulnerability = 0;
    _dribbleWave = 0;
    _dribbleCones.clear();
    _spawnDribbleWave(initial: true);
    _lastDribbleTick = DateTime.now();
    _dribbleTimer = Timer.periodic(
      const Duration(milliseconds: 16),
      (_) => _updateDribblePhysics(),
    );
  }

  void _startPaceChallenge() {
    if (widget.attribute != TrainingAttribute.pace || _finished) return;
    _paceTickTimer?.cancel();
    _paceTargets.clear();
    _spawnPaceTarget();
    _paceTickTimer = Timer.periodic(
      const Duration(milliseconds: 20),
      (_) => _updatePaceTargets(),
    );
  }

  Duration get _paceResponseWindow {
    final elapsedRatio = ((_duration - _secondsLeft) / _duration).clamp(
      0.0,
      1.0,
    );
    final startMilliseconds = 1200 - (_statDifficultyTier * 100);
    final endMilliseconds = 650 - (_statDifficultyTier * 50);
    final responseMilliseconds =
        startMilliseconds -
        ((startMilliseconds - endMilliseconds) * elapsedRatio);
    return Duration(
      milliseconds: responseMilliseconds.round().clamp(400, 1500),
    );
  }

  void _spawnPaceTarget() {
    final occupied = _paceTargets.map((target) => target.index).toSet();
    final available = [
      for (var index = 0; index < 9; index++)
        if (!occupied.contains(index)) index,
    ];
    if (available.isEmpty) return;
    _paceTargets.add(
      _PaceTarget(
        index: available[_random.nextInt(available.length)],
        duration: _paceResponseWindow.inMilliseconds / 1000,
      ),
    );
  }

  void _updatePaceTargets() {
    if (!mounted || _finished || _gamePaused) return;
    var targetsToSpawn = 0;
    var lostLife = false;
    setState(() {
      final expiredTargets = <_PaceTarget>[];
      for (final target in _paceTargets) {
        target.elapsed += 0.02;
        if (!target.spawnedNext && target.elapsed >= target.duration / 2) {
          target.spawnedNext = true;
          targetsToSpawn++;
        }
        if (target.elapsed >= target.duration) {
          expiredTargets.add(target);
          lostLife = true;
        }
      }
      _paceTargets.removeWhere(expiredTargets.contains);
      for (var index = 0; index < targetsToSpawn; index++) {
        _spawnPaceTarget();
      }
      if (_paceTargets.isEmpty && !lostLife) _spawnPaceTarget();
    });
    if (lostLife) {
      _loseLife(
        onResume: () {
          if (_paceTargets.isEmpty) setState(_spawnPaceTarget);
        },
      );
    }
  }

  void _answerPace(int selectedTarget) {
    if (_finished || _gamePaused) return;
    var success = false;
    setState(() {
      final targetIndex = _paceTargets.indexWhere(
        (target) => target.index == selectedTarget,
      );
      success = targetIndex >= 0;
      if (success) {
        _lastSuccess = true;
        _paceTargets.removeAt(targetIndex);
        _score++;
      }
      if (success && _paceTargets.isEmpty) _spawnPaceTarget();
    });
    if (!success) _loseLife();
  }

  void _startShootingTarget({bool initial = false}) {
    if (widget.attribute != TrainingAttribute.shooting || _finished) return;
    _shootingTargetTimer?.cancel();

    void showTarget() {
      _shotTarget = Offset(
        0.3 + (_random.nextDouble() * 0.4),
        0.5 + (_random.nextDouble() * 0.3),
      );
      _shotPhase = _random.nextDouble() * pi * 2;
      _shotTargetVisible = true;
      _shotHitTarget = null;
      _shotDragEnd = null;
    }

    if (initial) {
      showTarget();
    } else {
      setState(showTarget);
    }

    // Hedef yavaşça sağa sola kayar; şut değeri arttıkça hızlanır.
    _shotMoveTimer?.cancel();
    _shotMoveTimer = Timer.periodic(const Duration(milliseconds: 33), (_) {
      if (!mounted || _finished || _gamePaused || !_shotTargetVisible) return;
      if (_shotAnimating) return;
      setState(() => _shotPhase += 0.033 * _shotDriftSpeed);
    });

    final targetMilliseconds = (4500 - (_statDifficultyTier * 400)).clamp(
      3000,
      5500,
    );
    _shootingTargetTimer = Timer(
      Duration(milliseconds: targetMilliseconds),
      () {
        if (!mounted ||
            _finished ||
            _exitPromptOpen ||
            !_shotTargetVisible ||
            _shotAnimating) {
          return;
        }
        setState(() {
          _shotTargetVisible = false;
          _shotFeedback = 'SÜRE DOLDU';
        });
        _loseLife(onResume: _startShootingTarget);
      },
    );
  }

  double get _shotDriftSpeed =>
      (0.9 + _statDifficultyTier * 0.3).clamp(0.4, 2.0).toDouble();

  /// Hedef halkasının yarıçapı: büyük ve affedici, yüksek değerde küçülür.
  double get _shotTargetRadius =>
      ((_shotFieldWidth * 0.19) - (_statDifficultyTier * 4))
          .clamp(46.0, 84.0)
          .toDouble();

  Offset get _shotBallCenter =>
      Offset(_shotFieldWidth / 2, _shotFieldHeight - 59);

  Offset get _shotTargetCenter {
    final radius = _shotTargetRadius;
    final sway = sin(_shotPhase) * 0.22;
    final x = (_shotTarget.dx + sway).clamp(0.0, 1.0);
    return Offset(
      radius + 8 + (_shotFieldWidth - 2 * radius - 16) * x,
      28 + (_shotFieldHeight * 0.36 * _shotTarget.dy),
    );
  }

  void _beginShot(DragStartDetails details) {
    if (_finished || _gamePaused || _shotAnimating || !_shotTargetVisible) {
      return;
    }
    _shotStartedFromBall =
        (details.localPosition - _shotBallCenter).distance <= 56;
    _shotDragEnd = details.localPosition;
  }

  void _updateShot(DragUpdateDetails details) {
    if (!_shotStartedFromBall || _finished || _gamePaused || _shotAnimating) {
      return;
    }
    setState(() => _shotDragEnd = details.localPosition);
  }

  void _releaseShot(DragEndDetails details) {
    if (_finished ||
        _gamePaused ||
        _shotAnimating ||
        !_shotTargetVisible ||
        !_shotStartedFromBall ||
        _shotDragEnd == null ||
        _shotFieldHeight <= 0) {
      _shotStartedFromBall = false;
      return;
    }

    final minimumSwipeSpeed = 300 + (_statDifficultyTier * 40);
    final swipeSpeed = details.velocity.pixelsPerSecond.distance;
    if (swipeSpeed < minimumSwipeSpeed) {
      setState(() {
        _shotStartedFromBall = false;
        _shotDragEnd = null;
        _shotFeedback = 'DAHA HIZLI SWIPE YAP';
      });
      return;
    }

    _shootingTargetTimer?.cancel();
    // Sadece yön önemli: top, kaydırma doğrultusunda hedefin hizasına uçar.
    final ball = _shotBallCenter;
    final target = _shotTargetCenter;
    final direction = _shotDragEnd! - ball;
    Offset destination;
    var distance = double.infinity;
    if (direction.dy < -8) {
      final t = (target.dy - ball.dy) / direction.dy;
      destination = ball + direction * t;
      distance = (destination - target).distance;
    } else {
      destination = Offset(ball.dx + direction.dx * 3, ball.dy - 40);
    }
    destination = Offset(
      destination.dx.clamp(-20.0, _shotFieldWidth + 20),
      destination.dy,
    );
    final radius = _shotTargetRadius;
    final hitTarget = distance <= radius;
    final bullseye = distance <= radius * 0.34;
    setState(() {
      _shotDestination = destination;
      _shotHitTarget = hitTarget;
      _shotBullseye = bullseye;
      _shotTargetVisible = false;
      _shotAnimating = true;
      _shotStartedFromBall = false;
      _shotFeedback = !hitTarget
          ? 'KAÇTI'
          : bullseye
          ? 'TAM ORTA!'
          : 'İSABET!';
    });
    _shotController.forward(from: 0);
  }

  void _completeShot() {
    if (!mounted || _finished || _gamePaused || !_shotAnimating) return;
    final success = _shotHitTarget == true;
    setState(() => _shotAnimating = false);
    if (success) {
      setState(() {
        _lastSuccess = true;
        _score++;
      });
      if (_score >= _shootingGoal) {
        _finish();
      } else {
        _startShootingTarget();
      }
    } else {
      _loseLife(onResume: _startShootingTarget);
    }
  }

  void _spawnDribbleWave({bool initial = false}) {
    final difficultyElapsed = max(
      0.0,
      _dribbleElapsed + (_statDifficultyTier * 1.5),
    );
    final count = initial
        ? 1
        : switch (difficultyElapsed) {
            < 6 => 1,
            < 10 => _dribbleWave.isEven ? 2 : 1,
            _ => 2 + (_dribbleWave % 3),
          };
    final positions = switch (count) {
      1 => [0.08 + (_random.nextDouble() * 0.84)],
      2 => [
        0.14 + (_random.nextDouble() * 0.12),
        0.74 + (_random.nextDouble() * 0.12),
      ],
      _ => [
        if (count == 3) ...[
          0.08 + (_random.nextDouble() * 0.05),
          0.47 + (_random.nextDouble() * 0.06),
          0.87 + (_random.nextDouble() * 0.05),
        ] else ...[
          0.07 + (_random.nextDouble() * 0.03),
          0.34 + (_random.nextDouble() * 0.03),
          0.63 + (_random.nextDouble() * 0.03),
          0.90 + (_random.nextDouble() * 0.03),
        ],
      ],
    };
    for (final x in positions) {
      _dribbleCones.add(
        _DribbleCone(
          x: x,
          y: -0.12,
          speed: 0.75 + (_random.nextDouble() * 0.15),
        ),
      );
    }
    _dribbleWave++;
  }

  void _updateDribblePhysics() {
    if (!mounted || _finished || _gamePaused) return;
    final now = DateTime.now();
    final previous = _lastDribbleTick ?? now;
    _lastDribbleTick = now;
    final deltaSeconds = (now.difference(previous).inMicroseconds / 1000000)
        .clamp(0.0, 0.05);
    _dribbleElapsed += deltaSeconds;
    _dribbleSpawnElapsed += deltaSeconds;
    _dribbleInvulnerability = max(0, _dribbleInvulnerability - deltaSeconds);
    final progress = (_dribbleElapsed / _duration).clamp(0.0, 1.0);
    final speedMultiplier = _statDifficultyMultiplier + (progress * 1.1);
    final spawnInterval =
        (0.85 - (progress * 0.4) - (_statDifficultyTier * 0.05)).clamp(
          0.32,
          0.98,
        );
    var collision = false;
    final removedCones = <_DribbleCone>[];

    setState(() {
      for (final cone in _dribbleCones) {
        cone.y += cone.speed * speedMultiplier * deltaSeconds;
        final hitsPlayer =
            !collision &&
            _dribbleInvulnerability <= 0 &&
            _coneTouchesPlayer(cone);
        if (hitsPlayer) {
          collision = true;
          _dribbleInvulnerability = 0.45;
          removedCones.add(cone);
        } else if (cone.y > 1.08) {
          _score++;
          _lastSuccess = true;
          removedCones.add(cone);
        }
      }
      _dribbleCones.removeWhere(removedCones.contains);
      if (_dribbleSpawnElapsed >= spawnInterval) {
        _dribbleSpawnElapsed = 0;
        _spawnDribbleWave();
      }
    });

    if (collision) _loseLife();
  }

  bool _coneTouchesPlayer(_DribbleCone cone) {
    if (_dribbleTrackWidth <= 0 || _dribbleTrackHeight <= 0) return false;
    const playerSize = 58.0;
    const coneSize = 42.0;
    final playerCenter = Offset(
      (_dribblePlayerX * (_dribbleTrackWidth - playerSize)) + (playerSize / 2),
      _dribbleTrackHeight - 30 - (playerSize / 2),
    );
    final coneCenter = Offset(
      (cone.x * (_dribbleTrackWidth - coneSize)) + (coneSize / 2),
      (cone.y * (_dribbleTrackHeight - coneSize)) + (coneSize / 2),
    );
    const contactDistance = 38.0;
    return (coneCenter - playerCenter).distanceSquared <=
        contactDistance * contactDistance;
  }

  void _startDefendingCatch({bool initial = false}) {
    if (widget.attribute != TrainingAttribute.defending || _finished) return;
    _defendingTimer?.cancel();

    void resetGame() {
      _defendingPlayerX = 0.5;
      _defendingElapsed = 0;
      _defendingSpawnElapsed = 0;
      _defendingWave = 0;
      _defendingBalls.clear();
      _spawnDefendingWave(initial: true);
      _lastDefendingTick = DateTime.now();
    }

    if (initial) {
      resetGame();
    } else {
      setState(resetGame);
    }
    _defendingTimer = Timer.periodic(
      const Duration(milliseconds: 16),
      (_) => _updateDefendingCatch(),
    );
  }

  void _spawnDefendingWave({bool initial = false}) {
    final difficultyElapsed = max(
      0.0,
      _defendingElapsed + (_statDifficultyTier * 1.5),
    );
    final count = initial
        ? 1
        : switch (difficultyElapsed) {
            < 7 => 1,
            < 13 => _defendingWave.isEven ? 2 : 1,
            _ => 2 + (_defendingWave % 3 == 0 ? 1 : 0),
          };
    final positions = <double>[];
    while (positions.length < count) {
      final candidate = 0.06 + (_random.nextDouble() * 0.88);
      if (positions.every((position) => (position - candidate).abs() > 0.22)) {
        positions.add(candidate);
      }
    }
    for (final x in positions) {
      _defendingBalls.add(
        _DefendingBall(
          x: x,
          y: -0.10 - (_random.nextDouble() * 0.10),
          speed: 0.50 + (_random.nextDouble() * 0.15),
        ),
      );
    }
    _defendingWave++;
  }

  void _updateDefendingCatch() {
    if (!mounted ||
        _finished ||
        _gamePaused ||
        widget.attribute != TrainingAttribute.defending) {
      return;
    }
    final now = DateTime.now();
    final previous = _lastDefendingTick ?? now;
    _lastDefendingTick = now;
    final deltaSeconds = (now.difference(previous).inMicroseconds / 1000000)
        .clamp(0.016, 0.05);
    _defendingElapsed += deltaSeconds;
    _defendingSpawnElapsed += deltaSeconds;
    final progress = (_defendingElapsed / _duration).clamp(0.0, 1.0);
    final speedMultiplier = _statDifficultyMultiplier + (progress * 1.15);
    final spawnInterval =
        (1.05 - (progress * 0.48) - (_statDifficultyTier * 0.06)).clamp(
          0.42,
          1.18,
        );
    final removedBalls = <_DefendingBall>[];
    var lostLife = false;

    setState(() {
      for (final ball in _defendingBalls) {
        ball.y += ball.speed * speedMultiplier * deltaSeconds;
        if (_ballTouchesDefendingCard(ball)) {
          _score++;
          _lastSuccess = true;
          removedBalls.add(ball);
        } else if (ball.y > 1.08) {
          lostLife = true;
          removedBalls.add(ball);
        }
      }
      _defendingBalls.removeWhere(removedBalls.contains);
      if (_defendingSpawnElapsed >= spawnInterval) {
        _defendingSpawnElapsed = 0;
        _spawnDefendingWave();
      }
    });

    if (lostLife) _loseLife();
  }

  bool _ballTouchesDefendingCard(_DefendingBall ball) {
    if (_defendingTrackWidth <= 0 || _defendingTrackHeight <= 0) return false;
    const cardWidth = 72.0;
    const cardHeight = 96.0;
    const ballSize = 38.0;
    final cardLeft = _defendingPlayerX * (_defendingTrackWidth - cardWidth);
    final cardRect = Rect.fromLTWH(
      cardLeft,
      _defendingTrackHeight - cardHeight - 24,
      cardWidth,
      cardHeight,
    );
    final ballCenter = Offset(
      (ball.x * (_defendingTrackWidth - ballSize)) + (ballSize / 2),
      (ball.y * (_defendingTrackHeight - ballSize)) + (ballSize / 2),
    );
    final closestX = ballCenter.dx.clamp(cardRect.left, cardRect.right);
    final closestY = ballCenter.dy.clamp(cardRect.top, cardRect.bottom);
    return (ballCenter - Offset(closestX, closestY)).distanceSquared <=
        pow(ballSize / 2, 2);
  }

  void _nextChallenge({bool initial = false}) {
    switch (widget.attribute) {
      case TrainingAttribute.pace:
        break;
      case TrainingAttribute.shooting:
        break;
      case TrainingAttribute.passing:
        _target = _differentRandom(4, initial ? -1 : _target);
        break;
      case TrainingAttribute.dribbling:
        _target = _differentRandom(3, initial ? -1 : _target);
        break;
      case TrainingAttribute.defending:
        break;
      case TrainingAttribute.physical:
        break;
    }
  }

  int _differentRandom(int max, int previous) {
    var next = _random.nextInt(max);
    if (max > 1 && next == previous) next = (next + 1) % max;
    return next;
  }

  void _loseLife({VoidCallback? onResume}) {
    if (_finished || _lifeLossPaused) return;
    _lifeLossTimer?.cancel();
    setState(() {
      _lives--;
      _lastSuccess = false;
      _lifeLossPaused = true;
      _lifeLossSequence++;
    });
    _lifeLossTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted || _finished) return;
      if (_lives <= 0) {
        _finish();
        return;
      }
      setState(() => _lifeLossPaused = false);
      _lastDribbleTick = DateTime.now();
      _lastDefendingTick = DateTime.now();
      onResume?.call();
    });
  }

  Future<void> _handleBack(bool didPop, TrainingResult? result) async {
    if (didPop || _allowPop || _exitPromptOpen) return;
    if (_finished) {
      _exitTraining(_result);
      return;
    }
    if (!_trainingInProgress) {
      _exitTraining(null);
      return;
    }

    final shotWasAnimating = _shotAnimating && _shotController.isAnimating;
    setState(() => _exitPromptOpen = true);
    if (shotWasAnimating) _shotController.stop();
    final shouldLeave = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        key: const Key('leaveTrainingDialog'),
        backgroundColor: const Color(0xFF102A1D),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0x33C8FF4D)),
        ),
        icon: const Icon(
          Icons.warning_amber_rounded,
          color: Color(0xFFFFC46B),
          size: 34,
        ),
        title: const Text(
          'ANTRENMANI BIRAK?',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
        ),
        content: const Text(
          'Geri dönersen bu antrenman hakkını kaybedeceksin.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70, fontSize: 13),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            key: const Key('continueTrainingButton'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('DEVAM ET'),
          ),
          FilledButton(
            key: const Key('leaveTrainingButton'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFFC46B),
              foregroundColor: const Color(0xFF241504),
            ),
            child: const Text('ANTRENMANI BIRAK'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (shouldLeave == true) {
      _exitTraining(
        TrainingResult(
          attribute: widget.attribute,
          score: _score,
          grade: 'D',
          isSuccessful: false,
          statIncrease: 0,
          wasAbandoned: true,
        ),
      );
      return;
    }

    setState(() => _exitPromptOpen = false);
    _lastDribbleTick = DateTime.now();
    _lastDefendingTick = DateTime.now();
    if (shotWasAnimating) {
      _shotController.forward();
    } else if (widget.attribute == TrainingAttribute.shooting &&
        _shotTargetVisible) {
      _startShootingTarget();
    }
  }

  void _exitTraining(TrainingResult? result) {
    if (!mounted) return;
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(result);
    });
  }

  void _finish() {
    if (_finished) return;
    _timer?.cancel();
    _countdownTimer?.cancel();
    _lifeLossTimer?.cancel();
    _paceTickTimer?.cancel();
    _shootingTargetTimer?.cancel();
    _shotMoveTimer?.cancel();
    _dribbleTimer?.cancel();
    _passingPreviewTimer?.cancel();
    _physicalTimer?.cancel();
    _defendingTimer?.cancel();
    _physicalLeftHeld = false;
    _physicalRightHeld = false;
    _shotController.stop();
    setState(() => _finished = true);
  }

  void _restart() {
    setState(() {
      _secondsLeft = _duration;
      _lives = 3;
      _score = 0;
      _finished = false;
      _hasStarted = false;
      _countdownValue = null;
      _lifeLossPaused = false;
      _exitPromptOpen = false;
      _allowPop = false;
      _lastSuccess = null;
      _shotAnimating = false;
      _shotHitTarget = null;
      _shotStartedFromBall = false;
      _shotTargetVisible = false;
      _shotDragEnd = null;
      _shotDestination = Offset.zero;
      _shotFeedback = null;
      _passingPattern = [];
      _passingInput.clear();
      _passingRevealStep = 0;
      _passingShowingPattern = false;
      _passingLocked = false;
      _passingPointer = null;
      _physicalPosition = 0;
      _physicalVelocity = 0;
      _physicalDrift = 0;
      _physicalDriftElapsed = 0;
      _physicalLeftHeld = false;
      _physicalRightHeld = false;
      _defendingPlayerX = 0.5;
      _defendingElapsed = 0;
      _defendingSpawnElapsed = 0;
      _defendingWave = 0;
      _defendingBalls.clear();
      _nextChallenge(initial: true);
    });
    _shotController.reset();
  }

  TrainingResult get _result {
    final grade = switch (widget.attribute) {
      TrainingAttribute.passing => _score >= 4 ? 'A' : 'D',
      TrainingAttribute.shooting => _score >= _shootingGoal ? 'A' : 'D',
      _ => switch (_score) {
        >= 18 => 'S',
        >= 14 => 'A',
        >= 10 => 'B',
        >= 5 => 'C',
        _ => 'D',
      },
    };
    return TrainingResult(
      attribute: widget.attribute,
      score: _score,
      grade: grade,
      isSuccessful: switch (widget.attribute) {
        TrainingAttribute.passing => _score >= 4 && _lives > 0,
        TrainingAttribute.shooting => _score >= _shootingGoal && _lives > 0,
        _ => _secondsLeft == 0 && _lives > 0,
      },
      statIncrease: widget.statIncrease,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _countdownTimer?.cancel();
    _lifeLossTimer?.cancel();
    _paceTickTimer?.cancel();
    _shootingTargetTimer?.cancel();
    _shotMoveTimer?.cancel();
    _dribbleTimer?.cancel();
    _passingPreviewTimer?.cancel();
    _physicalTimer?.cancel();
    _defendingTimer?.cancel();
    _shotController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final info = _trainingInfo(widget.attribute);
    return PopScope<TrainingResult>(
      canPop: _allowPop,
      onPopInvokedWithResult: _handleBack,
      child: Scaffold(
        key: const Key('trainingGameScreen'),
        backgroundColor: WK.bg,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          title: Text(
            '${info.title.toUpperCase()} ANTRENMANI',
            style: WK.display(19, letterSpacing: 0.8),
          ),
          centerTitle: true,
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
                child: _finished
                    ? _ResultView(
                        result: _result,
                        onRetry: _restart,
                        onFinish: () => _exitTraining(_result),
                      )
                    : !_hasStarted
                    ? _TrainingStartView(
                        info: info,
                        attribute: widget.attribute,
                        currentStat: widget.currentStat,
                        countdownValue: _countdownValue,
                        onStart: _beginCountdown,
                      )
                    : Stack(
                        children: [
                          _playView(info),
                          if (_lifeLossPaused)
                            Positioned.fill(
                              child: _LifeLostOverlay(
                                key: ValueKey(
                                  'lifeLossOverlay$_lifeLossSequence',
                                ),
                                livesLeft: _lives,
                              ),
                            ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _playView(_TrainingInfo info) {
    return Column(
      children: [
        Row(
          children: [
            if (widget.attribute == TrainingAttribute.passing)
              _CounterPill(
                key: const Key('passingStatus'),
                icon: _passingShowingPattern
                    ? Icons.visibility_rounded
                    : Icons.gesture_rounded,
                text: _passingShowingPattern ? 'DESENİ İZLE' : 'SIRA SENDE',
              )
            else
              _CounterPill(
                key: const Key('trainingTimer'),
                icon: Icons.timer_outlined,
                text: '$_secondsLeft sn',
              ),
            const Spacer(),
            Row(
              key: const Key('trainingLives'),
              children: List.generate(
                3,
                (index) => Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Icon(
                    index < _lives
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: index < _lives
                        ? const Color(0xFFFF5E72)
                        : Colors.white24,
                    size: 22,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            _CounterPill(
              key: const Key('trainingScore'),
              icon: Icons.stars_rounded,
              text: switch (widget.attribute) {
                TrainingAttribute.passing => '$_score/4',
                TrainingAttribute.shooting => '$_score/$_shootingGoal',
                _ => '$_score',
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
          decoration: WK.card(radius: 16),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(info.icon, color: _accent, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  info.instruction,
                  style: WK.body(13, weight: FontWeight.w700),
                ),
              ),
              if (_lastSuccess != null) ...[
                const SizedBox(width: 8),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  child: Container(
                    key: ValueKey('feedback_${_lastSuccess}_$_score'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: (_lastSuccess! ? _accent : WK.danger).withValues(
                        alpha: 0.16,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _lastSuccess! ? 'SÜPER!' : '-1 CAN',
                      style: WK.display(
                        13,
                        color: _lastSuccess! ? _accent : WK.danger,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(child: _gameBody()),
      ],
    );
  }

  Widget _gameBody() => switch (widget.attribute) {
    TrainingAttribute.pace => _paceGame(),
    TrainingAttribute.shooting => _shootingGame(),
    TrainingAttribute.passing => _passingGame(),
    TrainingAttribute.dribbling => _dribblingGame(),
    TrainingAttribute.defending => _defendingGame(),
    TrainingAttribute.physical => _physicalGame(),
  };

  Widget _paceGame() {
    return Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: _Arena(
          radius: 24,
          stripes: 6,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 9,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemBuilder: (_, index) {
                final targetPosition = _paceTargets.indexWhere(
                  (target) => target.index == index,
                );
                final active = targetPosition >= 0;
                final target = active ? _paceTargets[targetPosition] : null;
                final brightness = target == null
                    ? 0.0
                    : (1 - (target.elapsed / target.duration)).clamp(0.0, 1.0);
                final activeOpacity = 0.25 + (brightness * 0.75);
                return InkWell(
                  key: Key('paceTarget$index'),
                  onTap: () => _answerPace(index),
                  customBorder: const CircleBorder(),
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Container(
                        key: active ? Key('paceActiveTarget$index') : null,
                        margin: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: active
                              ? _accent.withValues(alpha: activeOpacity)
                              : Colors.black.withValues(alpha: 0.18),
                          border: Border.all(
                            color: active
                                ? Colors.white.withValues(
                                    alpha: 0.4 + brightness * 0.6,
                                  )
                                : Colors.white.withValues(alpha: 0.28),
                            width: active ? 3 : 2,
                          ),
                          boxShadow: active
                              ? [
                                  BoxShadow(
                                    color: _accent.withValues(
                                      alpha: brightness * 0.6,
                                    ),
                                    blurRadius: 24 * brightness,
                                    spreadRadius: 3 * brightness,
                                  ),
                                ]
                              : null,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            if (active)
                              Positioned.fill(
                                child: Padding(
                                  padding: const EdgeInsets.all(5),
                                  child: CircularProgressIndicator(
                                    value: brightness,
                                    strokeWidth: 4,
                                    color: WK.onAccent.withValues(alpha: 0.7),
                                    backgroundColor: Colors.transparent,
                                  ),
                                ),
                              ),
                            active
                                ? Icon(
                                    Icons.bolt_rounded,
                                    size: 40,
                                    color: WK.onAccent.withValues(
                                      alpha: 0.45 + brightness * 0.55,
                                    ),
                                  )
                                : Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white.withValues(
                                        alpha: 0.4,
                                      ),
                                    ),
                                  ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _shootingGame() {
    return LayoutBuilder(
      builder: (context, constraints) {
        _shotFieldWidth = constraints.maxWidth;
        _shotFieldHeight = constraints.maxHeight;
        return GestureDetector(
          key: const Key('shootingSwipeArea'),
          behavior: HitTestBehavior.opaque,
          onPanStart: _beginShot,
          onPanUpdate: _updateShot,
          onPanEnd: _releaseShot,
          child: _Arena(
            stripes: 10,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: const _ShotFieldPainter()),
                ),
                Positioned(
                  key: const Key('shootingGoal'),
                  top: 28,
                  left: constraints.maxWidth * 0.17,
                  width: constraints.maxWidth * 0.66,
                  height: constraints.maxHeight * 0.27,
                  child: CustomPaint(painter: const _GoalPainter()),
                ),
                if (_shotTargetVisible)
                  Positioned(
                    left: _shotTargetCenter.dx - _shotTargetRadius,
                    top: _shotTargetCenter.dy - _shotTargetRadius,
                    width: _shotTargetRadius * 2,
                    height: _shotTargetRadius * 2,
                    child: TweenAnimationBuilder<double>(
                      key: const Key('shootingTarget'),
                      tween: Tween(begin: 0.4, end: 1),
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      builder: (context, scale, child) =>
                          Transform.scale(scale: scale, child: child),
                      child: const CustomPaint(painter: _DartTargetPainter()),
                    ),
                  ),
                if (_shotTargetVisible &&
                    _shotStartedFromBall &&
                    _shotDragEnd != null)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _AimLinePainter(
                          from: _shotBallCenter,
                          to: _shotDragEnd!,
                        ),
                      ),
                    ),
                  ),
                if (_shotFeedback != null)
                  Positioned(
                    top: constraints.maxHeight * 0.38,
                    left: 0,
                    right: 0,
                    child: Text(
                      _shotFeedback!,
                      key: const Key('shotFeedback'),
                      textAlign: TextAlign.center,
                      style: WK
                          .display(
                            26,
                            color: _shotHitTarget == true
                                ? (_shotBullseye ? WK.gold : _accent)
                                : WK.danger,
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
                  animation: _shotController,
                  builder: (context, child) {
                    final position = _shotBallPosition(
                      Size(constraints.maxWidth, constraints.maxHeight),
                    );
                    return Positioned(
                      key: const Key('shootingBall'),
                      left: position.dx,
                      top: position.dy,
                      child: child!,
                    );
                  },
                  child: const _FootballBall(size: 46),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 10,
                  child: _ArenaHint('TOPTAN HEDEFE KAYDIR'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Offset _shotBallPosition(Size size) {
    const ballSize = 46.0;
    final start = Offset((size.width - ballSize) / 2, size.height - 82);
    if (!_shotAnimating) return start;
    final t = Curves.easeOut.transform(_shotController.value);
    final end = _shotDestination - const Offset(ballSize / 2, ballSize / 2);
    final position = Offset.lerp(start, end, t)!;
    return position.translate(0, -sin(pi * t) * 28);
  }

  Widget _passingGame() {
    return Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            final centers = _passingCenters(size);
            final activePattern = _passingShowingPattern
                ? _passingPattern.take(_passingRevealStep).toList()
                : List<int>.from(_passingInput);
            final markerSize = min(size.width, size.height) * 0.20;
            return GestureDetector(
              key: const Key('passingPatternBoard'),
              behavior: HitTestBehavior.opaque,
              onPanStart: (details) =>
                  _recordPassingPoint(details.localPosition, size),
              onPanUpdate: (details) =>
                  _recordPassingPoint(details.localPosition, size),
              onPanEnd: (_) => _submitPassingPattern(),
              onPanCancel: () {
                if (mounted) setState(() => _passingPointer = null);
              },
              child: _Arena(
                radius: 24,
                stripes: 6,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _PassingPatternPainter(
                          selectedNodes: activePattern,
                          pointer: _passingShowingPattern
                              ? null
                              : _passingPointer,
                          preview: _passingShowingPattern,
                        ),
                      ),
                    ),
                    for (var index = 0; index < centers.length; index++)
                      Positioned(
                        key: _passingPattern.contains(index)
                            ? Key(
                                'passingPatternStep${_passingPattern.indexOf(index)}',
                              )
                            : Key('passingNode$index'),
                        left: centers[index].dx - (markerSize / 2),
                        top: centers[index].dy - (markerSize / 2),
                        width: markerSize,
                        height: markerSize,
                        child: const IgnorePointer(child: SizedBox.expand()),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _dribblingGame() {
    return LayoutBuilder(
      builder: (context, constraints) {
        const playerSize = 58.0;
        const coneSize = 42.0;
        _dribbleTrackWidth = constraints.maxWidth;
        _dribbleTrackHeight = constraints.maxHeight;
        final playableWidth = max(1.0, constraints.maxWidth - playerSize);
        final coneWidth = max(1.0, constraints.maxWidth - coneSize);
        final playableHeight = max(1.0, constraints.maxHeight - coneSize);
        return GestureDetector(
          key: const Key('dribblingDragArea'),
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (details) {
            setState(() {
              _dribblePlayerX =
                  (_dribblePlayerX + (details.delta.dx / constraints.maxWidth))
                      .clamp(0.0, 1.0);
            });
          },
          child: _Arena(
            stripes: 12,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _DribbleTrackPainter(offset: _dribbleElapsed),
                  ),
                ),
                for (var index = 0; index < _dribbleCones.length; index++)
                  Positioned(
                    key: Key('dribblingCone$index'),
                    left: _dribbleCones[index].x * coneWidth,
                    top: _dribbleCones[index].y * playableHeight,
                    child: const _ConeMarker(size: coneSize),
                  ),
                Positioned(
                  key: const Key('dribblingPlayer'),
                  left: _dribblePlayerX * playableWidth,
                  bottom: 30,
                  child: _DribblePlayer(
                    size: playerSize,
                    avatarAsset: widget.playerAvatarAsset,
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 8,
                  child: _ArenaHint('PARMAĞINI SAĞA • SOLA SÜRÜKLE'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _defendingGame() {
    return LayoutBuilder(
      builder: (context, constraints) {
        const cardWidth = 72.0;
        const cardHeight = 96.0;
        const ballSize = 38.0;
        _defendingTrackWidth = constraints.maxWidth;
        _defendingTrackHeight = constraints.maxHeight;
        final playableWidth = max(1.0, constraints.maxWidth - cardWidth);
        final ballWidth = max(1.0, constraints.maxWidth - ballSize);
        final ballHeight = max(1.0, constraints.maxHeight - ballSize);
        return GestureDetector(
          key: const Key('defendingDragArea'),
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (details) {
            setState(() {
              _defendingPlayerX =
                  (_defendingPlayerX +
                          (details.delta.dx / constraints.maxWidth))
                      .clamp(0.0, 1.0);
            });
          },
          child: _Arena(
            stripes: 12,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: const _DefendingRainPainter()),
                ),
                for (var index = 0; index < _defendingBalls.length; index++)
                  Positioned(
                    key: Key('defendingBall$index'),
                    left: _defendingBalls[index].x * ballWidth,
                    top: _defendingBalls[index].y * ballHeight,
                    child: const _FallingBall(size: ballSize),
                  ),
                Positioned(
                  key: const Key('defendingPlayerCard'),
                  left: _defendingPlayerX * playableWidth,
                  bottom: 24,
                  child: _DefendingPlayerCard(
                    width: cardWidth,
                    height: cardHeight,
                    avatarAsset: widget.playerAvatarAsset,
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 8,
                  child: _ArenaHint('KARTINI SAĞA • SOLA SÜRÜKLE'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _physicalGame() {
    final elapsedRatio = ((_duration - _secondsLeft) / _duration).clamp(
      0.0,
      1.0,
    );
    return Column(
      children: [
        Expanded(
          child: Center(
            child: SizedBox(
              height: 290,
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final height = constraints.maxHeight;
                  final markerX =
                      (width * 0.5) + (_physicalPosition * width * 0.38);
                  final markerY =
                      (height * 0.22) +
                      (_physicalPosition.abs() *
                          _physicalPosition.abs() *
                          height *
                          0.40);
                  return Container(
                    key: const Key('physicalBalanceBoard'),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [WK.surfaceHigh, WK.surface],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: WK.borderStrong),
                    ),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _BalanceArcPainter(
                              difficulty: elapsedRatio,
                            ),
                          ),
                        ),
                        Positioned(
                          key: const Key('physicalIndicator'),
                          left: markerX - 17,
                          top: markerY - 38,
                          width: 34,
                          height: 34,
                          child: const CustomPaint(
                            painter: _BalanceMarkerPainter(),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 24,
                          child: Column(
                            children: [
                              Text(
                                'ZORLUK %${(35 + (elapsedRatio * 65)).round()}',
                                style: WK.display(
                                  14,
                                  color: Color.lerp(
                                    WK.gold,
                                    WK.danger,
                                    elapsedRatio,
                                  )!,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'İbreyi yeşil bölgede tut',
                                style: WK.body(12, color: WK.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _BalanceControlButton(
                key: const Key('physicalLeftButton'),
                icon: Icons.chevron_left_rounded,
                label: 'SOLA DENGELE',
                active: _physicalLeftHeld,
                onChanged: (pressed) => _setPhysicalControl(-1, pressed),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _BalanceControlButton(
                key: const Key('physicalRightButton'),
                icon: Icons.chevron_right_rounded,
                label: 'SAĞA DENGELE',
                active: _physicalRightHeld,
                onChanged: (pressed) => _setPhysicalControl(1, pressed),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TrainingInfo {
  const _TrainingInfo({
    required this.title,
    required this.instruction,
    required this.icon,
  });

  final String title;
  final String instruction;
  final IconData icon;
}

_TrainingInfo _trainingInfo(TrainingAttribute attribute) => switch (attribute) {
  TrainingAttribute.pace => const _TrainingInfo(
    title: 'Hız',
    instruction: 'Parlayan hedef sönmeden dokun.',
    icon: Icons.speed_rounded,
  ),
  TrainingAttribute.shooting => const _TrainingInfo(
    title: 'Şut',
    instruction: 'Topu hedefe doğru kaydır. Halkaya 8 kez isabet ettir.',
    icon: Icons.sports_soccer_rounded,
  ),
  TrainingAttribute.passing => const _TrainingInfo(
    title: 'Pas',
    instruction: 'Deseni izle, sonra aynı sırayla çiz. 4 deseni tamamla.',
    icon: Icons.route_rounded,
  ),
  TrainingAttribute.dribbling => const _TrainingInfo(
    title: 'Top Sürme',
    instruction: 'Oyuncunu sürükle, akan konilerden kaç.',
    icon: Icons.multiple_stop_rounded,
  ),
  TrainingAttribute.defending => const _TrainingInfo(
    title: 'Defans',
    instruction: 'Kartını sürükle, yağan topları yere düşmeden yakala.',
    icon: Icons.shield_outlined,
  ),
  TrainingAttribute.physical => const _TrainingInfo(
    title: 'Fizik',
    instruction: 'Sağ-sol tuşlarını basılı tut, 20 saniye dengede kal.',
    icon: Icons.fitness_center_rounded,
  ),
};
