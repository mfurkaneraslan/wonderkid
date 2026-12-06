import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../career/career_profile.dart';
import '../career/career_progression.dart';
import '../data/football_repository.dart';
import '../settings/app_settings.dart';
import '../widgets/wk_style.dart';
import 'match_audio_controller.dart';
import 'match_simulation.dart';

class MatchSimulationScreen extends StatefulWidget {
  const MatchSimulationScreen({
    super.key,
    required this.profile,
    required this.leagueName,
    required this.simulation,
    this.audioController,
    this.userClubPlayers = const [],
    this.opponentPlayers = const [],
    this.impactFor,
  });

  final CareerProfile profile;
  final String leagueName;
  final CareerMatchSimulation simulation;
  final MatchAudioController? audioController;
  final List<CareerPlayer> userClubPlayers;
  final List<CareerPlayer> opponentPlayers;

  /// Maç sonu ekranında "bu maçın etkisi" için önizleme.
  final MatchImpact Function(CareerMatchSimulation simulation)? impactFor;

  @override
  State<MatchSimulationScreen> createState() => _MatchSimulationScreenState();
}

class _MatchSimulationScreenState extends State<MatchSimulationScreen> {
  Timer? _timer;
  Timer? _goalTimer;
  Timer? _substitutionTimer;
  Timer? _decisionTimer;
  int _minute = 0;
  bool _started = false;
  bool _finished = false;
  bool _showSubstitutionBanner = false;
  CareerMatchEvent? _goalBanner;
  late CareerMatchSimulation _simulation;
  late int _speed;
  int? _pendingDecision;
  MatchDecisionResult? _decisionResult;
  DecisionSpot? _decisionSpot;
  final _decisionTrail = <DecisionSpot>[];
  final _resolvedDecisions = <int>{};
  late final MatchAudioController _audioController;

  @override
  void initState() {
    super.initState();
    _simulation = widget.simulation;
    _speed = AppSettings.instance.matchSpeed;
    _audioController = widget.audioController ?? AssetMatchAudioController();
    unawaited(_audioController.enterMatchDay());
  }

  List<CareerMatchEvent> get _visibleEvents => _simulation.events
      .where((event) => event.minute <= _minute)
      .toList(growable: false);

  int get _homeGoals =>
      _visibleEvents.where((event) => event.isGoal && event.isHomeGoal).length;
  int get _awayGoals =>
      _visibleEvents.where((event) => event.isGoal && !event.isHomeGoal).length;

  bool get _userOnPitch => _started && _simulation.isPlayerOnPitch(_minute);

  Future<void> _startMatch() async {
    if (_started) return;
    setState(() => _started = true);
    await _audioController.playKickoff();
    if (!mounted || _finished) return;
    _scheduleTick(_normalTickDuration(1));
  }

  Duration _scaled(Duration duration) =>
      Duration(microseconds: duration.inMicroseconds ~/ _speed);

  void _scheduleTick([Duration delay = const Duration(milliseconds: 70)]) {
    _timer?.cancel();
    _timer = Timer(_scaled(delay), _tick);
  }

  void _tick() {
    if (!mounted || _finished || _pendingDecision != null) return;
    final nextMinute = (_minute + 1).clamp(0, 90);
    final playerEnters =
        _simulation.squadStatus == PlayerSquadStatus.substitute &&
        nextMinute == _simulation.entryMinute;
    final goal = _simulation.events
        .where((event) => event.isGoal && event.minute == nextMinute)
        .firstOrNull;
    final playerAction = _simulation.events
        .where((event) => !event.isGoal && event.minute == nextMinute)
        .firstOrNull;
    final decision =
        _simulation.decisionMinutes.contains(nextMinute) &&
        !_resolvedDecisions.contains(nextMinute) &&
        _simulation.isPlayerOnPitch(nextMinute);
    setState(() {
      _minute = nextMinute;
      if (playerEnters) _showSubstitutionBanner = true;
      if (goal != null) _goalBanner = goal;
      if (decision) {
        _pendingDecision = nextMinute;
        _decisionResult = null;
        _decisionSpot = MatchDecisionEngine.startSpot(
          profile: widget.profile,
          simulation: _simulation,
          minute: nextMinute,
        );
        _decisionTrail.clear();
      }
    });
    if (playerEnters) {
      _substitutionTimer?.cancel();
      _substitutionTimer = Timer(const Duration(milliseconds: 1300), () {
        if (mounted) setState(() => _showSubstitutionBanner = false);
      });
    }
    if (goal != null) _celebrateGoal();
    if (decision) return;
    if (_minute >= 90) {
      _finishMatch();
    } else {
      _scheduleTick(
        goal != null
            ? const Duration(milliseconds: 2200)
            : playerAction != null
            ? const Duration(milliseconds: 650)
            : _normalTickDuration(_minute + 1),
      );
    }
  }

  void _celebrateGoal() {
    unawaited(_audioController.playGoal());
    _goalTimer?.cancel();
    _goalTimer = Timer(const Duration(milliseconds: 1850), () {
      if (mounted) setState(() => _goalBanner = null);
    });
  }

  String _pickName(List<CareerPlayer> players, int salt, String fallback) {
    if (players.isEmpty) return fallback;
    final random = Random(widget.profile.seed ^ salt);
    return players[random.nextInt(players.length)].shortName;
  }

  void _decide(MatchDecisionChoice choice) {
    final minute = _pendingDecision;
    if (minute == null || _decisionResult != null) return;
    final teammate = _pickName(
      widget.userClubPlayers
          .where((player) => player.shortName != widget.profile.name)
          .toList(),
      minute,
      'Takım arkadaşın',
    );
    final result = MatchDecisionEngine.resolve(
      profile: widget.profile,
      simulation: _simulation,
      minute: minute,
      choice: choice,
      teammate: teammate,
      spot: _decisionSpot,
    );
    final updated = MatchDecisionEngine.apply(
      simulation: _simulation,
      profile: widget.profile,
      minute: minute,
      result: result,
      teammate: teammate,
      opponentScorer: _pickName(
        widget.opponentPlayers,
        minute * 7,
        '${_simulation.fixture.opponent.name} forveti',
      ),
    );
    setState(() {
      _simulation = updated;
      _decisionResult = result;
      _resolvedDecisions.add(minute);
    });
    _decisionTimer?.cancel();
    final next = result.nextSpot;
    if (next != null) {
      // Çalım başarılı: oyuncu ilerler ve hemen yeni bir karar gelir.
      _decisionTimer = Timer(const Duration(milliseconds: 1300), () {
        if (!mounted) return;
        setState(() {
          final current = _decisionSpot;
          if (current != null) _decisionTrail.add(current);
          _decisionSpot = next;
          _decisionResult = null;
        });
      });
      return;
    }
    _decisionTimer = Timer(const Duration(milliseconds: 1800), _closeDecision);
  }

  void _closeDecision() {
    if (!mounted) return;
    setState(() {
      _pendingDecision = null;
      _decisionResult = null;
      _decisionSpot = null;
      _decisionTrail.clear();
    });
    if (_minute >= 90) {
      _finishMatch();
    } else {
      _scheduleTick(const Duration(milliseconds: 400));
    }
  }

  void _setSpeed(int speed) {
    setState(() => _speed = speed);
    AppSettings.instance.setMatchSpeed(speed);
  }

  /// Sonuca atlanırken çözülmemiş karar anları otomatik oynanır: oyuncu
  /// ceza sahasındaysa şut, değilse pas seçer (kaleci ortada kalır).
  void _autoResolveRemaining() {
    var simulation = _simulation;
    for (final minute in simulation.decisionMinutes) {
      if (_resolvedDecisions.contains(minute) ||
          !simulation.isPlayerOnPitch(minute)) {
        continue;
      }
      final spot = minute == _pendingDecision && _decisionSpot != null
          ? _decisionSpot!
          : MatchDecisionEngine.startSpot(
              profile: widget.profile,
              simulation: simulation,
              minute: minute,
            );
      final choice = MatchDecisionEngine.isGoalkeeper(widget.profile)
          ? MatchDecisionChoice.stayCentre
          : spot.inBox || spot.oneOnOne
          ? MatchDecisionChoice.shoot
          : MatchDecisionChoice.pass;
      final teammate = _pickName(
        widget.userClubPlayers
            .where((player) => player.shortName != widget.profile.name)
            .toList(),
        minute,
        'Takım arkadaşın',
      );
      final result = MatchDecisionEngine.resolve(
        profile: widget.profile,
        simulation: simulation,
        minute: minute,
        choice: choice,
        teammate: teammate,
        spot: spot,
      );
      simulation = MatchDecisionEngine.apply(
        simulation: simulation,
        profile: widget.profile,
        minute: minute,
        result: result,
        teammate: teammate,
        opponentScorer: _pickName(
          widget.opponentPlayers,
          minute * 7,
          '${simulation.fixture.opponent.name} forveti',
        ),
      );
      _resolvedDecisions.add(minute);
    }
    _simulation = simulation;
  }

  void _skipToEnd() {
    _decisionTimer?.cancel();
    _autoResolveRemaining();
    setState(() {
      _pendingDecision = null;
      _decisionResult = null;
      _decisionSpot = null;
      _decisionTrail.clear();
    });
    _finishMatch();
  }

  Duration _normalTickDuration(int minute) {
    return Duration(
      milliseconds: _simulation.isPlayerOnPitch(minute) ? 125 : 70,
    );
  }

  void _finishMatch() {
    _timer?.cancel();
    if (_finished) return;
    setState(() {
      _minute = 90;
      _finished = true;
      _goalBanner = null;
    });
    unawaited(_audioController.playFulltime());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _goalTimer?.cancel();
    _substitutionTimer?.cancel();
    _decisionTimer?.cancel();
    unawaited(_audioController.dispose());
    super.dispose();
  }

  double? get _liveRating {
    final rating = _simulation.playerRating;
    final entry = _simulation.entryMinute;
    if (rating == null || entry == null || !_started || _minute < entry) {
      return null;
    }
    final played = _simulation.minutesPlayed;
    final share = played == 0
        ? 1.0
        : ((_minute - entry + 1) / played).clamp(0.0, 1.0);
    return 6.0 + (rating - 6.0) * share;
  }

  @override
  Widget build(BuildContext context) {
    final simulation = _simulation;
    if (_finished) {
      return _MatchPerformanceSummary(
        profile: widget.profile,
        leagueName: widget.leagueName,
        simulation: simulation,
        impact: widget.impactFor?.call(simulation),
        onContinue: () => Navigator.of(context).pop(simulation),
      );
    }
    return Scaffold(
      key: const Key('matchSimulationScreen'),
      backgroundColor: WK.bg,
      body: Stack(
        children: [
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.zero,
                        children: [
                          _Scoreboard(
                            simulation: simulation,
                            leagueName: widget.leagueName,
                            started: _started,
                            minute: _minute,
                            homeGoals: _homeGoals,
                            awayGoals: _awayGoals,
                            banner: _buildBanner(simulation),
                            onBack: _started
                                ? null
                                : () => Navigator.pop(context),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                            child: _SquadStatusCard(
                              profile: widget.profile,
                              simulation: simulation,
                              started: _started,
                              minute: _minute,
                              liveRating: _liveRating,
                              onPitch: _userOnPitch,
                            ),
                          ),
                          if (_started)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                              child: _MomentumBars(
                                simulation: simulation,
                                minute: _minute,
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                            child: _EventPanel(
                              events: _visibleEvents.reversed.toList(),
                              userIsHome: simulation.fixture.isHome,
                              playerName: widget.profile.name,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: _started
                          ? Row(
                              children: [
                                _SpeedSelector(
                                  speed: _speed,
                                  onChanged: _setSpeed,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: SizedBox(
                                    height: 54,
                                    child: OutlinedButton(
                                      key: const Key('skipToEndButton'),
                                      onPressed: _skipToEnd,
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: WK.ink,
                                        side: const BorderSide(
                                          color: WK.borderStrong,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        'SONUCA ATLA',
                                        style: WK.display(
                                          18,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: FilledButton.icon(
                                key: const Key('matchPrimaryButton'),
                                onPressed: _startMatch,
                                style: FilledButton.styleFrom(
                                  backgroundColor: WK.accent,
                                  foregroundColor: WK.onAccent,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(17),
                                  ),
                                ),
                                icon: const Icon(Icons.play_arrow_rounded),
                                label: Text(
                                  'MAÇI BAŞLAT',
                                  style: WK.display(20, color: WK.onAccent),
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_pendingDecision != null && _decisionSpot != null)
            Positioned.fill(
              child: _DecisionModal(
                profile: widget.profile,
                minute: _pendingDecision!,
                spot: _decisionSpot!,
                trail: List.unmodifiable(_decisionTrail),
                result: _decisionResult,
                onChoose: _decide,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBanner(CareerMatchSimulation simulation) {
    Widget pill(Key key, String text) => Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      decoration: BoxDecoration(
        color: WK.accent,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x66C8FF4D), blurRadius: 28)],
      ),
      child: Text(text, style: WK.display(22, color: WK.onAccent)),
    );

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: _showSubstitutionBanner
          ? pill(const Key('substitutionBanner'), 'OYUNA GİRDİN!')
          : _goalBanner != null
          ? pill(
              ValueKey(_goalBanner!.minute),
              _goalBanner!.isHomeGoal == simulation.fixture.isHome
                  ? 'GOOOL!'
                  : 'GOL!',
            )
          : Text(
              !_started ? 'Maçı başlatmaya hazırsın.' : 'Maç oynanıyor...',
              key: ValueKey('status_$_started'),
              style: WK.body(13, color: const Color(0xFFB9D6C4)),
            ),
    );
  }
}

class _Scoreboard extends StatelessWidget {
  const _Scoreboard({
    required this.simulation,
    required this.leagueName,
    required this.started,
    required this.minute,
    required this.homeGoals,
    required this.awayGoals,
    required this.banner,
    required this.onBack,
  });

  final CareerMatchSimulation simulation;
  final String leagueName;
  final bool started;
  final int minute;
  final int homeGoals;
  final int awayGoals;
  final Widget banner;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF145234), Color(0xFF0B2B1C)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: CustomPaint(
        painter: const _PitchLinesPainter(),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  key: const Key('backFromMatchButton'),
                  tooltip: 'Geri',
                  onPressed: onBack,
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text('MAÇ GÜNÜ', style: WK.display(18)),
                      Text(
                        '$leagueName • ${simulation.fixture.week}. HAFTA',
                        style: WK.body(12, color: const Color(0xFFB9D6C4)),
                      ),
                    ],
                  ),
                ),
                const _MuteButton(),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _ScoreClub(club: simulation.homeClub)),
                Column(
                  children: [
                    Text(
                      '$homeGoals – $awayGoals',
                      key: const Key('liveScore'),
                      style: WK.display(56, height: 1, letterSpacing: 1),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: started ? WK.accent : Colors.black26,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        started ? "$minute'" : '—',
                        key: const Key('matchMinute'),
                        style: WK.body(
                          14,
                          weight: FontWeight.w900,
                          color: started ? WK.onAccent : WK.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                Expanded(child: _ScoreClub(club: simulation.awayClub)),
              ],
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  minHeight: 4,
                  value: minute / 90,
                  backgroundColor: Colors.black26,
                  color: WK.accent,
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(height: 44, child: Center(child: banner)),
          ],
        ),
      ),
    );
  }
}

class _MuteButton extends StatelessWidget {
  const _MuteButton();

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => IconButton(
        key: const Key('matchMuteButton'),
        tooltip: settings.soundEnabled ? 'Sesi kapat' : 'Sesi aç',
        onPressed: () => settings.setSoundEnabled(!settings.soundEnabled),
        icon: Icon(
          settings.soundEnabled
              ? Icons.volume_up_rounded
              : Icons.volume_off_rounded,
        ),
      ),
    );
  }
}

class _PitchLinesPainter extends CustomPainter {
  const _PitchLinesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawLine(
      Offset(size.width / 2, 0),
      Offset(size.width / 2, size.height),
      paint,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height * 0.52),
      size.height * 0.24,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ScoreClub extends StatelessWidget {
  const _ScoreClub({required this.club});

  final CareerClub club;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        WkClubCrest(clubId: club.id, size: 54),
        const SizedBox(height: 6),
        Text(
          club.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: WK.body(13, weight: FontWeight.w800, height: 1.15),
        ),
      ],
    );
  }
}

class _SquadStatusCard extends StatelessWidget {
  const _SquadStatusCard({
    required this.profile,
    required this.simulation,
    required this.started,
    required this.minute,
    required this.liveRating,
    required this.onPitch,
  });

  final CareerProfile profile;
  final CareerMatchSimulation simulation;
  final bool started;
  final int minute;
  final double? liveRating;
  final bool onPitch;

  @override
  Widget build(BuildContext context) {
    final enteredMatch =
        simulation.squadStatus == PlayerSquadStatus.substitute &&
        started &&
        minute >= (simulation.entryMinute ?? 91);
    final substitutedOff =
        started &&
        simulation.exitMinute != null &&
        simulation.exitMinute! < 90 &&
        minute > simulation.exitMinute!;
    final detail = switch (simulation.squadStatus) {
      PlayerSquadStatus.starting =>
        substitutedOff
            ? '${profile.position} • ${simulation.exitMinute}. dakikada oyundan çıktın'
            : '${profile.position} • İlk düdükle sahadasın',
      PlayerSquadStatus.substitute =>
        enteredMatch
            ? '${profile.position} • Şu anda sahadasın'
            : '${profile.position} • Maça yedek başlayacaksın',
      PlayerSquadStatus.out => '${profile.position} • Bu maçta forma şansı yok',
    };
    final rating = liveRating;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: WK.card(
        radius: 18,
        borderColor: onPitch ? WK.accent : WK.border,
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [WK.gold, Color(0xFFC99A2E)],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              '${profile.shirtNumber}',
              style: WK.display(22, color: WK.goldInk),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  enteredMatch ? 'OYUNDA' : simulation.squadStatus.label,
                  key: const Key('squadStatus'),
                  style: WK.body(13, color: WK.accent, weight: FontWeight.w900),
                ),
                const SizedBox(height: 2),
                Text(detail, style: WK.body(13, color: WK.muted)),
              ],
            ),
          ),
          if (rating != null)
            Column(
              children: [
                Text(
                  formatRating(rating),
                  key: const Key('liveRating'),
                  style: WK.display(26, color: WK.ratingColor(rating)),
                ),
                Text('canlı puan', style: WK.body(11, color: WK.muted)),
              ],
            ),
        ],
      ),
    );
  }
}

class _DecisionModal extends StatelessWidget {
  const _DecisionModal({
    required this.profile,
    required this.minute,
    required this.spot,
    required this.trail,
    required this.result,
    required this.onChoose,
  });

  final CareerProfile profile;
  final int minute;
  final DecisionSpot spot;
  final List<DecisionSpot> trail;
  final MatchDecisionResult? result;
  final ValueChanged<MatchDecisionChoice> onChoose;

  @override
  Widget build(BuildContext context) {
    final outcome = result;
    final isGoalkeeper = MatchDecisionEngine.isGoalkeeper(profile);
    final choices = MatchDecisionEngine.choicesFor(profile);
    return ColoredBox(
      color: const Color(0xB3030C08),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Container(
                key: const Key('decisionPanel'),
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                decoration: BoxDecoration(
                  color: WK.surfaceHigh,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: WK.accent, width: 1.4),
                  boxShadow: const [
                    BoxShadow(color: Color(0x55C8FF4D), blurRadius: 30),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          'KARAR ANI',
                          style: WK.display(18, color: WK.accent),
                        ),
                        if (spot.step > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: WK.accent.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'ATAK ${spot.step + 1}',
                              key: const Key('decisionStep'),
                              style: WK.display(12, color: WK.accent),
                            ),
                          ),
                        ],
                        const Spacer(),
                        Text(
                          "$minute'",
                          style: WK.display(18, color: WK.muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _MiniPitch(
                      spot: spot,
                      trail: trail,
                      goalkeeper: isGoalkeeper,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          isGoalkeeper
                              ? Icons.sports_handball_rounded
                              : Icons.place_rounded,
                          color: WK.accent,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            isGoalkeeper
                                ? MatchDecisionEngine.prompt(profile, spot)
                                : spot.zoneLabel,
                            key: const Key('decisionZone'),
                            style: WK.body(15, weight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: outcome == null
                          ? Row(
                              key: ValueKey('choices_${spot.step}'),
                              children: [
                                for (final choice in choices) ...[
                                  if (choice != choices.first)
                                    const SizedBox(width: 8),
                                  Expanded(
                                    child: SizedBox(
                                      height: 50,
                                      child: FilledButton(
                                        key: Key('decision_${choice.name}'),
                                        onPressed: () => onChoose(choice),
                                        style: FilledButton.styleFrom(
                                          backgroundColor: WK.accent,
                                          foregroundColor: WK.onAccent,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          choice.label,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            )
                          : Container(
                              key: ValueKey('result_${spot.step}'),
                              constraints: const BoxConstraints(minHeight: 50),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: (outcome.success ? WK.accent : WK.danger)
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    outcome.continues
                                        ? Icons.fast_forward_rounded
                                        : outcome.success
                                        ? Icons.check_circle_rounded
                                        : Icons.cancel_rounded,
                                    color: outcome.success
                                        ? WK.accent
                                        : WK.danger,
                                    size: 26,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      outcome.description,
                                      key: const Key('decisionResult'),
                                      style: WK.body(
                                        14,
                                        weight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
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
}

/// Karar anında sahanın küçük bir görünümü; hücum yönü sağa doğru.
class _MiniPitch extends StatelessWidget {
  const _MiniPitch({
    required this.spot,
    required this.trail,
    required this.goalkeeper,
  });

  final DecisionSpot spot;
  final List<DecisionSpot> trail;
  final bool goalkeeper;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      key: const Key('decisionPitch'),
      aspectRatio: 1.6,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            const marker = 22.0;
            Offset at(DecisionSpot s) => Offset(s.x * width, s.y * height);
            final position = at(spot);
            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _MiniPitchPainter(
                      trail: [for (final s in trail) at(s), position],
                      goalkeeper: goalkeeper,
                    ),
                  ),
                ),
                Positioned(
                  right: 8,
                  bottom: 5,
                  child: Text(
                    goalkeeper ? '◀ RAKİP HÜCUMU' : 'HÜCUM ▶',
                    style: WK.display(
                      11,
                      color: Colors.white.withValues(alpha: 0.55),
                    ),
                  ),
                ),
                if (goalkeeper)
                  Positioned(
                    left: width * 0.025 - 9,
                    top: height * 0.5 - 9,
                    child: const _PitchMarker(
                      size: 18,
                      color: WK.accent,
                      label: 'SEN',
                    ),
                  ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 650),
                  curve: Curves.easeOutCubic,
                  left: position.dx - marker / 2,
                  top: position.dy - marker / 2,
                  child: goalkeeper
                      ? const _PitchMarker(
                          size: marker,
                          color: WK.danger,
                          label: '',
                        )
                      : const _PitchMarker(
                          key: Key('decisionPlayerMarker'),
                          size: marker,
                          color: WK.accent,
                          label: 'SEN',
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PitchMarker extends StatelessWidget {
  const _PitchMarker({
    super.key,
    required this.size,
    required this.color,
    required this.label,
  });

  final double size;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.7), blurRadius: 14),
        ],
      ),
      child: label.isEmpty
          ? null
          : FittedBox(
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: Text(
                  label,
                  style: const TextStyle(
                    color: WK.onAccent,
                    fontWeight: FontWeight.w900,
                    fontSize: 8,
                  ),
                ),
              ),
            ),
    );
  }
}

class _MiniPitchPainter extends CustomPainter {
  const _MiniPitchPainter({required this.trail, required this.goalkeeper});

  final List<Offset> trail;
  final bool goalkeeper;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const stripes = 8;
    for (var i = 0; i < stripes; i++) {
      canvas.drawRect(
        Rect.fromLTWH(w / stripes * i, 0, w / stripes, h),
        Paint()
          ..color = i.isEven
              ? const Color(0xFF15633A)
              : const Color(0xFF125833),
      );
    }
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawRect(Rect.fromLTWH(3, 3, w - 6, h - 6), line);
    canvas.drawLine(Offset(w / 2, 3), Offset(w / 2, h - 3), line);
    canvas.drawCircle(Offset(w / 2, h / 2), h * 0.16, line);
    final boxDepth = w * 0.17;
    final boxTop = h * 0.22;
    final sixDepth = w * 0.06;
    final sixTop = h * 0.37;
    canvas.drawRect(Rect.fromLTWH(3, boxTop, boxDepth, h - boxTop * 2), line);
    canvas.drawRect(
      Rect.fromLTWH(w - 3 - boxDepth, boxTop, boxDepth, h - boxTop * 2),
      line,
    );
    canvas.drawRect(Rect.fromLTWH(3, sixTop, sixDepth, h - sixTop * 2), line);
    canvas.drawRect(
      Rect.fromLTWH(w - 3 - sixDepth, sixTop, sixDepth, h - sixTop * 2),
      line,
    );
    final goal = Paint()..color = Colors.white.withValues(alpha: 0.85);
    canvas.drawRect(Rect.fromLTWH(0, h * 0.43, 3, h * 0.14), goal);
    canvas.drawRect(Rect.fromLTWH(w - 3, h * 0.43, 3, h * 0.14), goal);

    if (!goalkeeper && trail.isNotEmpty) {
      // Hedef kaleye doğru kesikli bir hücum çizgisi.
      final target = Offset(w - 3, h / 2);
      final from = trail.last;
      final dash = Paint()
        ..color = const Color(0x88C8FF4D)
        ..strokeWidth = 1.6;
      final distance = (target - from).distance;
      final direction = (target - from) / distance;
      for (var d = 16.0; d < distance - 4; d += 9) {
        canvas.drawLine(
          from + direction * d,
          from + direction * min(d + 4, distance),
          dash,
        );
      }
    }
    if (trail.length > 1) {
      final path = Path()..moveTo(trail.first.dx, trail.first.dy);
      for (final point in trail.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = WK.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
      for (final point in trail.take(trail.length - 1)) {
        canvas.drawCircle(point, 3.5, Paint()..color = WK.accent);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MiniPitchPainter oldDelegate) =>
      oldDelegate.trail.length != trail.length ||
      oldDelegate.goalkeeper != goalkeeper;
}

class _SpeedSelector extends StatelessWidget {
  const _SpeedSelector({required this.speed, required this.onChanged});

  final int speed;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: WK.card(radius: 16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final value in const [1, 2, 4])
            Semantics(
              selected: value == speed,
              child: SizedBox(
                width: 48,
                height: 44,
                child: TextButton(
                  key: Key('speed_$value'),
                  onPressed: () => onChanged(value),
                  style: TextButton.styleFrom(
                    backgroundColor: value == speed
                        ? const Color(0xFF1F5239)
                        : Colors.transparent,
                    foregroundColor: value == speed ? WK.ink : WK.muted,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    '${value}x',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Son 10 dakikanın baskı grafiği. Deterministik: maç seed'i, dakika ve
/// o anki olaylar belirler.
class _MomentumBars extends StatelessWidget {
  const _MomentumBars({required this.simulation, required this.minute});

  final CareerMatchSimulation simulation;
  final int minute;

  double _pressure(int value) {
    final random = Random(
      simulation.homeClub.id * 31 ^ simulation.awayClub.id ^ value * 7919,
    );
    final userRating = simulation.fixture.isHome
        ? simulation.homeClub.rating
        : simulation.awayClub.rating;
    final bias = (userRating - simulation.fixture.opponent.rating) * 0.04;
    var pressure = random.nextDouble() * 2 - 1 + bias;
    for (final event in simulation.events) {
      final distance = (event.minute - value).abs();
      if (distance > 2 || event.minute > minute) continue;
      final userEvent = event.isGoal
          ? event.isHomeGoal == simulation.fixture.isHome
          : event.type != CareerMatchEventType.turnover;
      pressure +=
          (userEvent ? 1 : -1) * (event.isGoal ? 1.2 : 0.5) / (1 + distance);
    }
    return pressure.clamp(-1.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final first = max(1, minute - 9);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Baskı', style: WK.body(12, color: WK.muted)),
            const Spacer(),
            Text('Son 10 dk', style: WK.body(12, color: WK.muted)),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          key: const Key('momentumBars'),
          height: 44,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var value = first; value < first + 10; value++) ...[
                if (value > first) const SizedBox(width: 3),
                Expanded(
                  child: value > minute
                      ? const SizedBox()
                      : FractionallySizedBox(
                          heightFactor: max(0.12, _pressure(value).abs()),
                          child: Container(
                            decoration: BoxDecoration(
                              color: _pressure(value) >= 0
                                  ? WK.accent
                                  : WK.danger,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _EventPanel extends StatelessWidget {
  const _EventPanel({
    required this.events,
    required this.userIsHome,
    required this.playerName,
  });

  final List<CareerMatchEvent> events;
  final bool userIsHome;
  final String playerName;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Maç akışı', style: WK.body(12, color: WK.muted)),
        const SizedBox(height: 8),
        if (events.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: WK.card(radius: 16),
            child: Text(
              'Henüz önemli bir pozisyon olmadı.',
              style: WK.body(13, color: WK.muted),
            ),
          ),
        for (final event in events.take(6))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _EventRow(
              event: event,
              userGoal: event.isGoal && event.isHomeGoal == userIsHome,
              involvesPlayer:
                  event.scorer == playerName || event.assist == playerName,
            ),
          ),
      ],
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({
    required this.event,
    required this.userGoal,
    required this.involvesPlayer,
  });

  final CareerMatchEvent event;
  final bool userGoal;
  final bool involvesPlayer;

  IconData get _icon => switch (event.type) {
    CareerMatchEventType.goal => Icons.sports_soccer_rounded,
    CareerMatchEventType.shot => Icons.adjust_rounded,
    CareerMatchEventType.pass => Icons.trending_flat_rounded,
    CareerMatchEventType.dribble => Icons.directions_run_rounded,
    CareerMatchEventType.defending => Icons.shield_rounded,
    CareerMatchEventType.turnover => Icons.sync_problem_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final highlight = event.isGoal && userGoal;
    final opponentGoal = event.isGoal && !userGoal;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        gradient: highlight
            ? LinearGradient(
                colors: [
                  WK.accent.withValues(alpha: 0.18),
                  WK.accent.withValues(alpha: 0.04),
                ],
              )
            : null,
        color: highlight
            ? null
            : opponentGoal
            ? WK.danger.withValues(alpha: 0.1)
            : WK.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlight
              ? WK.accent.withValues(alpha: 0.4)
              : opponentGoal
              ? WK.danger.withValues(alpha: 0.35)
              : Colors.transparent,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 36,
            child: Text(
              "${event.minute}'",
              style: WK.display(
                18,
                color: highlight ? WK.accent : WK.muted,
                weight: FontWeight.w700,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2, right: 8),
            child: Icon(
              _icon,
              size: 16,
              color: involvesPlayer ? WK.accent : WK.muted,
            ),
          ),
          Expanded(
            child: event.isGoal
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'GOL • ${event.scorer}',
                        style: WK.body(
                          14,
                          weight: FontWeight.w900,
                          color: highlight ? WK.accent : WK.ink,
                        ),
                      ),
                      if (event.assist != null)
                        Text(
                          'Asist: ${event.assist}',
                          style: WK.body(13, color: WK.muted),
                        ),
                    ],
                  )
                : Text(
                    event.description!,
                    key: ValueKey('action_${event.minute}'),
                    style: WK.body(14, height: 1.3),
                  ),
          ),
        ],
      ),
    );
  }
}

class _MatchPerformanceSummary extends StatelessWidget {
  const _MatchPerformanceSummary({
    required this.profile,
    required this.leagueName,
    required this.simulation,
    required this.impact,
    required this.onContinue,
  });

  final CareerProfile profile;
  final String leagueName;
  final CareerMatchSimulation simulation;
  final MatchImpact? impact;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final rating = simulation.playerRating;
    final played = simulation.minutesPlayed > 0;
    final resultLabel = simulation.userWon
        ? (simulation.fixture.isHome ? 'Galibiyet' : 'Deplasman galibiyeti')
        : simulation.isDraw
        ? 'Beraberlik'
        : 'Mağlubiyet';
    final effect = impact;
    return Scaffold(
      key: const Key('matchPerformanceSummary'),
      backgroundColor: WK.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
              children: [
                Text(
                  'Maç sonu • $resultLabel',
                  textAlign: TextAlign.center,
                  style: WK.body(13, color: const Color(0xFFB9D6C4)),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        simulation.homeClub.name,
                        textAlign: TextAlign.right,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: WK.body(15, weight: FontWeight.w700),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        '${simulation.homeGoals} – ${simulation.awayGoals}',
                        key: const Key('finalScore'),
                        style: WK.display(40, height: 1),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        simulation.awayClub.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: WK.body(15, weight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Center(
                  key: const Key('playerMatchResult'),
                  child: SizedBox(
                    width: 220,
                    height: 168,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 160,
                          height: 160,
                          child: CircularProgressIndicator(
                            value: rating == null ? 0 : rating / 10,
                            strokeWidth: 12,
                            strokeCap: StrokeCap.round,
                            backgroundColor: const Color(0xFF123326),
                            color: rating == null
                                ? WK.neutral
                                : WK.ratingColor(rating),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              rating == null ? '—' : formatRating(rating),
                              key: const Key('playerMatchRating'),
                              style: WK.display(
                                54,
                                height: 1,
                                color: rating == null
                                    ? WK.muted
                                    : WK.ratingColor(rating),
                              ),
                            ),
                            Text(
                              played ? 'maç puanın' : 'kadroda yoktun',
                              style: WK.body(13, color: WK.muted),
                            ),
                          ],
                        ),
                        if (rating != null && rating >= 8.5)
                          Positioned(
                            right: 0,
                            top: 6,
                            child: Transform.rotate(
                              angle: 0.1,
                              child: Container(
                                key: const Key('manOfTheMatch'),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: WK.gold,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'MAÇIN ADAMI',
                                  style: WK.display(14, color: WK.goldInk),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  childAspectRatio: 1.5,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  children: [
                    _ResultValue(
                      label: 'GOL',
                      value: '${simulation.playerGoals}',
                    ),
                    _ResultValue(
                      label: 'ASİST',
                      value: '${simulation.playerAssists}',
                    ),
                    if (profile.isGoalkeeper)
                      _ResultValue(
                        label: 'KURTARIŞ',
                        value: '${simulation.playerSaves}',
                      )
                    else
                      _ResultValue(
                        label: 'ŞUT',
                        value: '${simulation.playerShots}',
                      ),
                    _ResultValue(
                      label: 'İSABETLİ ŞUT',
                      value: '${simulation.playerShotsOnTarget}',
                    ),
                    _ResultValue(
                      label: 'TOP KAYBI',
                      value: '${simulation.playerTurnovers}',
                    ),
                    _ResultValue(
                      label: 'OYNANAN DK',
                      value: '${simulation.minutesPlayed}',
                    ),
                  ],
                ),
                if (effect != null) ...[
                  const SizedBox(height: 14),
                  _ImpactPanel(impact: effect),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: FilledButton.icon(
                    key: const Key('continueAfterMatchButton'),
                    onPressed: onContinue,
                    style: FilledButton.styleFrom(
                      backgroundColor: WK.accent,
                      foregroundColor: WK.onAccent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    label: Text(
                      'DEVAM ET',
                      style: WK.display(20, color: WK.onAccent),
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded),
                    iconAlignment: IconAlignment.end,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ImpactPanel extends StatelessWidget {
  const _ImpactPanel({required this.impact});

  final MatchImpact impact;

  @override
  Widget build(BuildContext context) {
    final formUp = impact.formAfter >= impact.formBefore;
    final earnings = impact.earnings;
    Widget row(String label, Widget value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label, style: WK.body(15))),
          value,
        ],
      ),
    );
    TextStyle strong([Color color = WK.ink]) =>
        WK.body(15, weight: FontWeight.w800, color: color);
    return Container(
      key: const Key('matchImpactPanel'),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: WK.card(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Bu maçın etkisi', style: WK.body(13, color: WK.muted)),
          row(
            'Form',
            Text(
              '${formUp ? '▲' : '▼'} ${formatRating(impact.formAfter)}',
              style: strong(formUp ? WK.accent : WK.danger),
            ),
          ),
          row(
            'İlk 11 şansı',
            Text(
              '%${(impact.startChanceBefore * 100).round()} → %${(impact.startChanceAfter * 100).round()}',
              style: strong(
                impact.startChanceAfter >= impact.startChanceBefore
                    ? WK.accent
                    : WK.danger,
              ),
            ),
          ),
          row(
            'Lig sırası',
            Text(
              '${impact.positionBefore}. → ${impact.positionAfter}.',
              style: strong(
                impact.positionAfter <= impact.positionBefore
                    ? WK.accent
                    : WK.danger,
              ),
            ),
          ),
          row(
            earnings.bonus > 0 ? 'Maaş + primler' : 'Maaş',
            Text(
              earnings.bonus > 0
                  ? '+${formatEuro(earnings.salary)}  +${formatEuro(earnings.bonus)}'
                  : '+${formatEuro(earnings.salary)}',
              style: strong(),
            ),
          ),
          if (earnings.sponsor > 0)
            row(
              'Sponsor',
              Text('+${formatEuro(earnings.sponsor)}', style: strong()),
            ),
          if (impact.unlocked.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Başarım: ${impact.unlocked.map((item) => item.title).join(', ')}',
                style: WK.body(14, color: WK.gold, weight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }
}

class _ResultValue extends StatelessWidget {
  const _ResultValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: WK.card(radius: 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(value, style: WK.display(26, height: 1.1)),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: WK.body(11, color: WK.muted, weight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
