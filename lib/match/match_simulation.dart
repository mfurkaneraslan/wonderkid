import 'dart:math';

import '../career/career_profile.dart';
import '../career/fixture_generator.dart';
import '../career/offer_generator.dart';
import '../data/football_repository.dart';

enum PlayerSquadStatus { starting, substitute, out }

enum CareerMatchEventType { goal, shot, pass, dribble, defending, turnover }

extension PlayerSquadStatusLabel on PlayerSquadStatus {
  String get label => switch (this) {
    PlayerSquadStatus.starting => 'İLK 11',
    PlayerSquadStatus.substitute => 'YEDEK',
    PlayerSquadStatus.out => 'KADRO DIŞI',
  };
}

class CareerMatchEvent {
  const CareerMatchEvent({
    required this.minute,
    required this.isHomeGoal,
    required this.scorer,
    this.assist,
  }) : type = CareerMatchEventType.goal,
       description = null;

  const CareerMatchEvent.action({
    required this.minute,
    required this.type,
    required this.description,
  }) : isHomeGoal = false,
       scorer = '',
       assist = null;

  final int minute;
  final bool isHomeGoal;
  final String scorer;
  final String? assist;
  final CareerMatchEventType type;
  final String? description;

  bool get isGoal => type == CareerMatchEventType.goal;
}

class CareerMatchSimulation {
  const CareerMatchSimulation({
    required this.fixture,
    required this.homeClub,
    required this.awayClub,
    required this.homeGoals,
    required this.awayGoals,
    required this.events,
    required this.squadStatus,
    required this.entryMinute,
    required this.exitMinute,
    required this.playerGoals,
    required this.playerAssists,
    required this.playerShots,
    required this.playerShotsOnTarget,
    required this.playerTurnovers,
    required this.playerRating,
    this.decisionMinutes = const <int>[],
    this.playerSaves = 0,
  });

  final CareerFixtureMatch fixture;
  final CareerClub homeClub;
  final CareerClub awayClub;
  final int homeGoals;
  final int awayGoals;
  final List<CareerMatchEvent> events;
  final PlayerSquadStatus squadStatus;
  final int? entryMinute;
  final int? exitMinute;
  final int playerGoals;
  final int playerAssists;
  final int playerShots;
  final int playerShotsOnTarget;
  final int playerTurnovers;
  final double? playerRating;

  /// Oyuncunun sahadayken karar vereceği dakikalar.
  final List<int> decisionMinutes;

  /// Kaleci için kurtarış sayısı.
  final int playerSaves;

  bool get userIsHome => fixture.isHome;
  int get userGoals => fixture.isHome ? homeGoals : awayGoals;
  int get opponentGoals => fixture.isHome ? awayGoals : homeGoals;
  bool get userWon => userGoals > opponentGoals;
  bool get isDraw => userGoals == opponentGoals;

  bool isPlayerOnPitch(int minute) =>
      entryMinute != null &&
      exitMinute != null &&
      minute >= entryMinute! &&
      minute <= exitMinute!;

  CareerMatchSimulation copyWith({
    int? homeGoals,
    int? awayGoals,
    List<CareerMatchEvent>? events,
    int? playerGoals,
    int? playerAssists,
    int? playerShots,
    int? playerShotsOnTarget,
    int? playerTurnovers,
    double? playerRating,
    List<int>? decisionMinutes,
    int? playerSaves,
  }) {
    return CareerMatchSimulation(
      fixture: fixture,
      homeClub: homeClub,
      awayClub: awayClub,
      homeGoals: homeGoals ?? this.homeGoals,
      awayGoals: awayGoals ?? this.awayGoals,
      events: events ?? this.events,
      squadStatus: squadStatus,
      entryMinute: entryMinute,
      exitMinute: exitMinute,
      playerGoals: playerGoals ?? this.playerGoals,
      playerAssists: playerAssists ?? this.playerAssists,
      playerShots: playerShots ?? this.playerShots,
      playerShotsOnTarget: playerShotsOnTarget ?? this.playerShotsOnTarget,
      playerTurnovers: playerTurnovers ?? this.playerTurnovers,
      playerRating: playerRating ?? this.playerRating,
      decisionMinutes: decisionMinutes ?? this.decisionMinutes,
      playerSaves: playerSaves ?? this.playerSaves,
    );
  }

  int get minutesPlayed {
    if (entryMinute == null || exitMinute == null) return 0;
    return max(0, exitMinute! - entryMinute! + 1);
  }
}

class CareerMatchEngine {
  static CareerMatchSimulation generate({
    required CareerProfile profile,
    required ClubOffer offer,
    required CareerFixtureMatch fixture,
    required List<CareerPlayer> userClubPlayers,
    required List<CareerPlayer> opponentPlayers,
    double form = 6.5,
    int season = 1,
  }) {
    final baseSeed = season == 1
        ? profile.seed ^ fixture.seedWeek ^ offer.club.id
        : profile.seed ^ fixture.seedWeek ^ offer.club.id ^ (season * 104729);
    final random = Random(baseSeed);
    final squadStatus = _selectSquadStatus(profile, offer, random, form);
    final entryMinute = switch (squadStatus) {
      PlayerSquadStatus.starting => 1,
      PlayerSquadStatus.substitute => 55 + random.nextInt(21),
      PlayerSquadStatus.out => null,
    };
    final exitMinute = switch (squadStatus) {
      PlayerSquadStatus.starting =>
        random.nextDouble() < 0.32 ? 68 + random.nextInt(18) : 90,
      PlayerSquadStatus.substitute => 90,
      PlayerSquadStatus.out => null,
    };

    final homeClub = fixture.isHome ? offer.club : fixture.opponent;
    final awayClub = fixture.isHome ? fixture.opponent : offer.club;
    final ratingDiff = (homeClub.rating + 2.0) - awayClub.rating.toDouble();
    final minutesShare = entryMinute == null || exitMinute == null
        ? 0.0
        : (exitMinute - entryMinute + 1) / 90;
    final impact = playerImpact(
      profile: profile,
      clubRating: offer.club.rating,
      minutesShare: minutesShare,
    );
    var homeGoals = _generateGoals(
      random,
      1.35 +
          ratingDiff / 13 +
          (fixture.isHome ? impact.attack : -impact.defence),
    );
    var awayGoals = _generateGoals(
      random,
      1.15 -
          ratingDiff / 13 +
          (fixture.isHome ? -impact.defence : impact.attack),
    );
    final events = <CareerMatchEvent>[];
    final occupiedMinutes = <int>{};
    // Oyuncunun dahil olacağı anlar maçta karar anına dönüşür; oyuncu hiçbir
    // zaman kendi kendine şut, pas ya da çalım yapmaz.
    final involvementMinutes = <int>[];
    var userGoalsRemoved = 0;

    bool onPitch(int minute) =>
        entryMinute != null &&
        exitMinute != null &&
        minute >= entryMinute &&
        minute <= exitMinute;

    void addGoals({required bool home, required int count}) {
      final isUserTeam = fixture.isHome == home;
      final roster = isUserTeam ? userClubPlayers : opponentPlayers;
      for (var index = 0; index < count; index++) {
        var minute = 4 + random.nextInt(86);
        while (occupiedMinutes.contains(minute)) {
          minute = 4 + random.nextInt(86);
        }
        occupiedMinutes.add(minute);

        final userInvolved =
            isUserTeam &&
            onPitch(minute) &&
            profile.position != 'GK' &&
            random.nextDouble() <
                _playerGoalShare(profile.position) +
                    _playerAssistShare(profile.position);
        final scorer = _pickScorer(
          roster
              .where((player) => player.shortName != profile.name)
              .toList(growable: false),
          random,
          fallback: home ? homeClub.name : awayClub.name,
        );
        final assist = _pickAssistant(
          roster
              .where((player) => player.shortName != profile.name)
              .toList(growable: false),
          random,
          scorer: scorer,
          fallback: home
              ? '${homeClub.name} takım arkadaşı'
              : '${awayClub.name} takım arkadaşı',
        );
        if (userInvolved) {
          // Bu gol oyuncunun ayağından geçecekti: golü sil, kararı ona bırak.
          involvementMinutes.add(minute);
          userGoalsRemoved++;
          continue;
        }
        events.add(
          CareerMatchEvent(
            minute: minute,
            isHomeGoal: home,
            scorer: scorer,
            assist: assist,
          ),
        );
      }
    }

    addGoals(home: true, count: homeGoals);
    addGoals(home: false, count: awayGoals);
    if (fixture.isHome) {
      homeGoals -= userGoalsRemoved;
    } else {
      awayGoals -= userGoalsRemoved;
    }
    final minutesPlayed = entryMinute == null || exitMinute == null
        ? 0
        : max(0, exitMinute - entryMinute + 1);

    // Takımın geri kalanının aksiyonları maç akışını canlı tutar.
    final teammates = userClubPlayers
        .where((player) => player.shortName != profile.name)
        .toList(growable: false);
    String teammate() => teammates.isEmpty
        ? '${offer.club.name} oyuncusu'
        : teammates[random.nextInt(teammates.length)].shortName;
    String rival() => opponentPlayers.isEmpty
        ? '${fixture.opponent.name} oyuncusu'
        : opponentPlayers[random.nextInt(opponentPlayers.length)].shortName;
    final teamActionCount = 3 + random.nextInt(3);
    for (var index = 0; index < teamActionCount; index++) {
      var minute = 3 + random.nextInt(85);
      var guard = 0;
      while (occupiedMinutes.contains(minute) && guard++ < 30) {
        minute = 3 + random.nextInt(85);
      }
      if (occupiedMinutes.contains(minute)) continue;
      occupiedMinutes.add(minute);
      final (type, text) = switch (random.nextInt(5)) {
        0 => (
          CareerMatchEventType.shot,
          '${teammate()} vurdu, kaleci çıkardı.',
        ),
        1 => (
          CareerMatchEventType.shot,
          '${rival()} uzaktan denedi, top auta gitti.',
        ),
        2 => (
          CareerMatchEventType.defending,
          '${teammate()} son anda araya girdi.',
        ),
        3 => (CareerMatchEventType.pass, '${teammate()} kanattan orta açtı.'),
        _ => (
          CareerMatchEventType.turnover,
          '${rival()} topu kaptı, kontra atak!',
        ),
      };
      events.add(
        CareerMatchEvent.action(minute: minute, type: type, description: text),
      );
    }

    events.sort((a, b) => a.minute.compareTo(b.minute));
    final userGoals = fixture.isHome ? homeGoals : awayGoals;
    final opponentGoals = fixture.isHome ? awayGoals : homeGoals;
    final rating = squadStatus == PlayerSquadStatus.out
        ? null
        : (6.3 +
                  (userGoals > opponentGoals
                      ? 0.3
                      : userGoals == opponentGoals
                      ? 0.05
                      : -0.2) +
                  random.nextDouble() * 0.4)
              .clamp(4.5, 10.0)
              .toDouble();

    // Ek rastgelelikler mevcut sonuçları değiştirmemek için en sonda üretilir.
    final playerSaves = profile.position == 'GK' && minutesPlayed > 0
        ? (opponentGoals * 1.4 +
                  2 +
                  random.nextDouble() * 2.5 * (profile.defending / 70))
              .round()
        : 0;
    final decisionMinutes = <int>[
      for (final minute in involvementMinutes)
        if (minute <= 88) minute,
    ];
    if (entryMinute != null && exitMinute != null) {
      final decisionRandom = Random(baseSeed ^ 0x5bd1e995);
      final firstMinute = max(3, entryMinute + 1);
      final lastMinute = min(88, exitMinute - 1);
      // Oyuncunun maça dahil olduğu bütün anlar karar anıdır: tam maçta
      // pozisyona göre 3-5 an.
      final perNinety = switch (profile.position) {
        'ST' || 'LW' || 'RW' || 'CAM' => 4.5,
        'CM' || 'LM' || 'RM' => 4.0,
        'GK' => 3.0,
        _ => 3.2,
      };
      final count = max(1, min(6, (perNinety * minutesPlayed / 90).round()));
      for (
        var attempt = 0;
        attempt < 80 &&
            decisionMinutes.length < count &&
            lastMinute > firstMinute;
        attempt++
      ) {
        final candidate =
            firstMinute + decisionRandom.nextInt(lastMinute - firstMinute + 1);
        if (occupiedMinutes.contains(candidate) ||
            occupiedMinutes.contains(candidate + 1) ||
            decisionMinutes.any((minute) => (minute - candidate).abs() < 7)) {
          continue;
        }
        decisionMinutes.add(candidate);
      }
      decisionMinutes.sort();
    }

    return CareerMatchSimulation(
      fixture: fixture,
      homeClub: homeClub,
      awayClub: awayClub,
      homeGoals: homeGoals,
      awayGoals: awayGoals,
      events: List.unmodifiable(events),
      squadStatus: squadStatus,
      entryMinute: entryMinute,
      exitMinute: exitMinute,
      playerGoals: 0,
      playerAssists: 0,
      playerShots: 0,
      playerShotsOnTarget: 0,
      playerTurnovers: 0,
      playerRating: rating,
      decisionMinutes: List.unmodifiable(decisionMinutes),
      playerSaves: playerSaves,
    );
  }

  /// İlk 11 şansı: OVR farkı ve form (son 5 maç ortalaması) belirler.
  static double startingChance({
    required CareerProfile profile,
    required ClubOffer offer,
    double form = 6.5,
  }) {
    final difference = profile.overall - offer.strongestCompetitorOverall;
    return (0.50 + difference * 0.04 + (form - 6.5) * 0.10)
        .clamp(0.12, 0.90)
        .toDouble();
  }

  /// Oyuncunun takımın gol beklentisine katkısı. Kulüp ratinginin üstündeki
  /// her OVR puanı küçük bir katkı verir; hücum/savunma payı pozisyona göre.
  static ({double attack, double defence}) playerImpact({
    required CareerProfile profile,
    required int clubRating,
    required double minutesShare,
  }) {
    final total = ((profile.overall - clubRating) * 0.025 * minutesShare).clamp(
      -0.2,
      0.5,
    );
    final attackShare = switch (profile.position) {
      'ST' || 'LW' || 'RW' || 'CAM' => 0.8,
      'CM' || 'LM' || 'RM' => 0.55,
      'CDM' => 0.35,
      'LB' || 'RB' => 0.3,
      'CB' => 0.15,
      _ => 0.0,
    };
    return (attack: total * attackShare, defence: total * (1 - attackShare));
  }

  /// Takımın galibiyet / beraberlik / mağlubiyet olasılıkları (kullanıcı
  /// açısından), maç motorundaki gol modeliyle birebir aynı hesapla.
  static ({double win, double draw, double loss}) outcomeOdds({
    required CareerClub userClub,
    required CareerClub opponent,
    required bool isHome,
    double userAttackBonus = 0,
    double userDefenceBonus = 0,
  }) {
    final home = isHome ? userClub : opponent;
    final away = isHome ? opponent : userClub;
    final diff = (home.rating + 2.0) - away.rating;
    final homeExp =
        1.35 + diff / 13 + (isHome ? userAttackBonus : -userDefenceBonus);
    final awayExp =
        1.15 - diff / 13 + (isHome ? -userDefenceBonus : userAttackBonus);
    final homeDist = _goalDistribution(homeExp);
    final awayDist = _goalDistribution(awayExp);
    var homeWin = 0.0, draw = 0.0, awayWin = 0.0;
    for (var h = 0; h < homeDist.length; h++) {
      for (var a = 0; a < awayDist.length; a++) {
        final p = homeDist[h] * awayDist[a];
        if (h > a) {
          homeWin += p;
        } else if (h == a) {
          draw += p;
        } else {
          awayWin += p;
        }
      }
    }
    return isHome
        ? (win: homeWin, draw: draw, loss: awayWin)
        : (win: awayWin, draw: draw, loss: homeWin);
  }

  static List<double> _goalDistribution(double expectation) {
    final p = expectation.clamp(0.25, 3.4) / 6;
    double choose(int n, int k) {
      var result = 1.0;
      for (var i = 1; i <= k; i++) {
        result = result * (n - k + i) / i;
      }
      return result;
    }

    final dist = [
      for (var k = 0; k <= 6; k++)
        choose(6, k) * pow(p, k).toDouble() * pow(1 - p, 6 - k).toDouble(),
    ];
    // Skor 5 ile sınırlı: 6 gol 5 sayılır.
    dist[5] += dist[6];
    return dist.sublist(0, 6);
  }

  static PlayerSquadStatus _selectSquadStatus(
    CareerProfile profile,
    ClubOffer offer,
    Random random,
    double form,
  ) {
    final difference = profile.overall - offer.strongestCompetitorOverall;
    final startingChance = CareerMatchEngine.startingChance(
      profile: profile,
      offer: offer,
      form: form,
    );
    final roll = random.nextDouble();
    if (roll < startingChance) return PlayerSquadStatus.starting;
    final benchChance = (0.78 + difference * 0.018).clamp(0.48, 0.84);
    if (random.nextDouble() < benchChance) return PlayerSquadStatus.substitute;
    return PlayerSquadStatus.out;
  }

  static int _generateGoals(Random random, double expectation) {
    final probability = expectation.clamp(0.25, 3.4) / 6;
    var goals = 0;
    for (var chance = 0; chance < 6; chance++) {
      if (random.nextDouble() < probability) goals++;
    }
    return goals.clamp(0, 5);
  }

  static String _pickScorer(
    List<CareerPlayer> roster,
    Random random, {
    required String fallback,
  }) {
    final candidates = roster
        .where((player) {
          return player.positions.any(
            const {'ST', 'CF', 'LW', 'RW', 'CAM', 'LM', 'RM', 'CM'}.contains,
          );
        })
        .toList(growable: false);
    final source = candidates.isEmpty ? roster : candidates;
    return source.isEmpty
        ? '$fallback oyuncusu'
        : source[random.nextInt(source.length)].shortName;
  }

  static String _pickAssistant(
    List<CareerPlayer> roster,
    Random random, {
    required String scorer,
    required String fallback,
  }) {
    final candidates = roster
        .where((player) => player.shortName != scorer)
        .toList(growable: false);
    if (candidates.isEmpty) return fallback;
    return candidates[random.nextInt(candidates.length)].shortName;
  }

  static double _playerGoalShare(String position) => switch (position) {
    'ST' => 0.42,
    'LW' || 'RW' => 0.30,
    'CAM' || 'LM' || 'RM' => 0.21,
    'CM' || 'CDM' => 0.12,
    'LB' || 'RB' || 'CB' => 0.05,
    _ => 0.01,
  };

  static double _playerAssistShare(String position) => switch (position) {
    'CAM' || 'CM' || 'LM' || 'RM' => 0.34,
    'LW' || 'RW' => 0.29,
    'ST' => 0.19,
    'CDM' || 'LB' || 'RB' => 0.14,
    _ => 0.04,
  };
}

enum MatchDecisionChoice {
  shoot,
  pass,
  dribble,
  diveLeft,
  stayCentre,
  diveRight,
}

extension MatchDecisionChoiceLabel on MatchDecisionChoice {
  String get label => switch (this) {
    MatchDecisionChoice.shoot => 'Şut çek',
    MatchDecisionChoice.pass => 'Pas ver',
    MatchDecisionChoice.dribble => 'Çalım at',
    MatchDecisionChoice.diveLeft => 'Sola uç',
    MatchDecisionChoice.stayCentre => 'Ortada kal',
    MatchDecisionChoice.diveRight => 'Sağa uç',
  };
}

/// Karar anında oyuncunun sahadaki konumu. x: 0 kendi kale çizgisi,
/// 1 rakip kale çizgisi. y: 0 sol taç, 1 sağ taç.
class DecisionSpot {
  const DecisionSpot({required this.x, required this.y, this.step = 0});

  final double x;
  final double y;
  final int step;

  bool get isWide => y < 0.22 || y > 0.78;
  bool get oneOnOne => x >= 0.91;
  bool get inBox => x >= 0.83 && !isWide;

  String get zoneLabel {
    if (oneOnOne) return 'Kaleciyle karşı karşıya';
    if (inBox) return 'Ceza sahası içi';
    final side = y < 0.5 ? 'Sol' : 'Sağ';
    if (x >= 0.7) return isWide ? '$side kanat, son bölge' : 'Ceza sahası önü';
    if (x >= 0.5) return isWide ? '$side kanat' : 'Rakip yarı saha';
    return isWide ? '$side bek bölgesi' : 'Orta saha';
  }

  /// Başarılı çalımdan sonra oyuncu kaleye doğru ilerler.
  DecisionSpot advance(Random random) {
    if (inBox || x >= 0.8) {
      return DecisionSpot(
        x: 0.93,
        y: 0.44 + random.nextDouble() * 0.12,
        step: step + 1,
      );
    }
    final nextX = (x + 0.14 + random.nextDouble() * 0.06).clamp(0.0, 0.88);
    var nextY = y;
    if (nextX >= 0.72) nextY = y + (0.5 - y) * 0.55;
    return DecisionSpot(x: nextX, y: nextY, step: step + 1);
  }
}

/// Mini sahadaki bir oyuncu (takım arkadaşı ya da rakip).
class PitchPlayer {
  const PitchPlayer(this.x, this.y);

  final double x;
  final double y;

  /// Metre cinsinden mesafe (saha 105 x 68 m).
  double metersTo(double ox, double oy) {
    final dx = (x - ox) * 105;
    final dy = (y - oy) * 68;
    return sqrt(dx * dx + dy * dy);
  }
}

/// Karar anındaki saha dizilişi: pas seçenekleri, rakipler ve kaleci.
class DecisionScene {
  const DecisionScene({
    required this.teammates,
    required this.opponents,
    required this.keeper,
  });

  final List<PitchPlayer> teammates;
  final List<PitchPlayer> opponents;
  final PitchPlayer keeper;

  /// Bir noktanın çevresindeki rakip baskısı (6 m içindekiler).
  double pressureAt(double x, double y) {
    var pressure = 0.0;
    for (final o in opponents) {
      final d = o.metersTo(x, y);
      if (d < 6) pressure += 1 - d / 6;
    }
    return pressure;
  }

  /// İki nokta arasındaki pas/şut koridorunu kesen rakipler.
  double laneBlock(double fx, double fy, double tx, double ty) {
    var block = 0.0;
    final ax = fx * 105, ay = fy * 68, bx = tx * 105, by = ty * 68;
    final vx = bx - ax, vy = by - ay;
    final length2 = vx * vx + vy * vy;
    if (length2 == 0) return 0;
    for (final o in [...opponents, keeper]) {
      final px = o.x * 105 - ax, py = o.y * 68 - ay;
      final t = (px * vx + py * vy) / length2;
      if (t <= 0.08 || t >= 0.94) continue;
      final cx = px - vx * t, cy = py - vy * t;
      final d = sqrt(cx * cx + cy * cy);
      if (d < 2.6) block += 1 - d / 2.6;
    }
    return block;
  }
}

class MatchDecisionResult {
  const MatchDecisionResult({
    required this.choice,
    required this.success,
    required this.description,
    this.userGoal = false,
    this.userAssist = false,
    this.teamGoal = false,
    this.opponentGoal = false,
    this.ratingDelta = 0,
    this.shot = false,
    this.turnover = false,
    this.save = false,
    this.nextSpot,
  });

  final MatchDecisionChoice choice;
  final bool success;
  final String description;
  final bool userGoal;
  final bool userAssist;
  final bool teamGoal;
  final bool opponentGoal;
  final double ratingDelta;
  final bool shot;
  final bool turnover;
  final bool save;

  /// Doluysa hücum devam ediyor: oyuncu bu noktadan yeni bir karar verir.
  final DecisionSpot? nextSpot;

  bool get continues => nextSpot != null;
}

/// Maç içi karar anları. Sonuç kariyer seed'i, dakika, konum ve seçimle
/// deterministik üretilir; aynı seçim aynı sonucu verir.
class MatchDecisionEngine {
  static bool isGoalkeeper(CareerProfile profile) => profile.position == 'GK';

  static List<MatchDecisionChoice> choicesFor(CareerProfile profile) =>
      isGoalkeeper(profile)
      ? const [
          MatchDecisionChoice.diveLeft,
          MatchDecisionChoice.stayCentre,
          MatchDecisionChoice.diveRight,
        ]
      : const [
          MatchDecisionChoice.shoot,
          MatchDecisionChoice.pass,
          MatchDecisionChoice.dribble,
        ];

  /// Karar anının başladığı nokta, oyuncunun mevkisine göre.
  static DecisionSpot startSpot({
    required CareerProfile profile,
    required CareerMatchSimulation simulation,
    required int minute,
  }) {
    final random = Random(
      profile.seed ^ (simulation.fixture.seedWeek * 389) ^ (minute * 53),
    );
    double between(double a, double b) => a + random.nextDouble() * (b - a);
    final side = random.nextBool();
    if (profile.position == 'GK') {
      return DecisionSpot(x: between(0.1, 0.17), y: between(0.36, 0.64));
    }
    // Her mevkinin birkaç olası bölgesi var: karar anları sahanın farklı
    // yerlerinde çıkar. (xMin, xMax, yMin, yMax, ağırlık)
    final left = <List<double>>[];
    void zone(double x0, double x1, double y0, double y1, double weight) =>
        left.add([x0, x1, y0, y1, weight]);
    double mirror(double y) => 1 - y;
    switch (profile.position) {
      case 'ST':
        zone(0.84, 0.9, 0.36, 0.64, 2); // ceza sahası
        zone(0.7, 0.82, 0.3, 0.7, 3); // ceza sahası önü
        zone(0.66, 0.8, 0.12, 0.26, 1.5); // kanala kaçış
        zone(0.55, 0.66, 0.35, 0.65, 1.5); // geriye gelip oyun kurma
      case 'LW' || 'RW' || 'LM' || 'RM':
        final deep = profile.position.endsWith('M') ? 0.06 : 0.0;
        zone(0.62 - deep, 0.76 - deep, 0.05, 0.16, 3); // kanat
        zone(0.78, 0.88, 0.1, 0.22, 2); // çizgiye iniş
        zone(0.7, 0.8, 0.24, 0.38, 2); // içe kat etme
        zone(0.45, 0.58, 0.1, 0.25, 1.5); // geriden başlama
        zone(0.84, 0.89, 0.3, 0.42, 1); // arka direğe sızma
      case 'CAM':
        zone(0.66, 0.76, 0.3, 0.7, 3);
        zone(0.56, 0.65, 0.25, 0.75, 2);
        zone(0.76, 0.84, 0.2, 0.36, 1.5);
        zone(0.84, 0.89, 0.38, 0.62, 1);
      case 'CM' || 'CDM':
        final back = profile.position == 'CDM' ? 0.08 : 0.0;
        zone(0.48 - back, 0.6 - back, 0.3, 0.7, 3);
        zone(0.36 - back, 0.46 - back, 0.25, 0.75, 2);
        zone(0.62 - back, 0.74 - back, 0.25, 0.75, 2);
        zone(0.5 - back, 0.62 - back, 0.12, 0.24, 1);
      case 'LB' || 'RB':
        zone(0.42, 0.56, 0.05, 0.14, 3);
        zone(0.25, 0.38, 0.06, 0.2, 2);
        zone(0.6, 0.74, 0.04, 0.12, 2); // bindirme
        zone(0.76, 0.86, 0.06, 0.16, 1); // son çizgi
      default:
        zone(0.3, 0.42, 0.25, 0.45, 3);
        zone(0.18, 0.3, 0.3, 0.7, 2);
        zone(0.42, 0.55, 0.3, 0.7, 1.5);
        zone(0.8, 0.88, 0.35, 0.65, 0.6); // korner sonrası
    }
    final total = left.fold<double>(0, (sum, z) => sum + z[4]);
    var pick = random.nextDouble() * total;
    var chosen = left.last;
    for (final z in left) {
      pick -= z[4];
      if (pick <= 0) {
        chosen = z;
        break;
      }
    }
    final x = between(chosen[0], chosen[1]);
    var y = between(chosen[2], chosen[3]);
    final rightSide = switch (profile.position) {
      'RW' || 'RM' || 'RB' => true,
      'LW' || 'LM' || 'LB' => false,
      _ => side,
    };
    if (rightSide) y = mirror(y);
    return DecisionSpot(x: x, y: y);
  }

  /// Karar anındaki diziliş: kararın konumu, dakikası ve adımıyla
  /// deterministik. Takım arkadaşlarından biri hep boşta, biri hep sıkışık.
  static DecisionScene sceneFor({
    required CareerProfile profile,
    required CareerMatchSimulation simulation,
    required int minute,
    required DecisionSpot spot,
  }) {
    final random = Random(
      profile.seed ^
          (simulation.fixture.seedWeek * 2731) ^
          (minute * 613) ^
          (spot.step * 92821),
    );
    double between(double a, double b) => a + random.nextDouble() * (b - a);
    PitchPlayer at(double x, double y) =>
        PitchPlayer(x.clamp(0.04, 0.95), y.clamp(0.05, 0.95));
    final farSide = spot.y < 0.5 ? 1.0 : -1.0;
    final teammates = <PitchPlayer>[
      // Kaleye koşan forvet
      at(
        (spot.x + between(0.1, 0.2)).clamp(0.0, 0.9),
        0.5 + between(-0.16, 0.16),
      ),
      // Uzak kanat
      at(spot.x + between(-0.02, 0.1), 0.5 + farSide * between(0.25, 0.4)),
      // Destek için geride
      at(spot.x - between(0.08, 0.15), spot.y + between(-0.12, 0.12)),
      // Merkezde boşluk arayan orta saha
      at(spot.x + between(-0.03, 0.06), spot.y + farSide * between(0.14, 0.24)),
    ];
    final opponents = <PitchPlayer>[];
    // Topa basan rakip
    final pressAngle = between(-1.0, 1.0);
    final pressDistance = between(2.8, 6.5);
    opponents.add(
      at(
        spot.x + cos(pressAngle) * pressDistance / 105,
        spot.y + sin(pressAngle) * pressDistance / 68,
      ),
    );
    if (random.nextDouble() < 0.4) {
      opponents.add(
        at(
          spot.x + between(-0.04, 0.02),
          spot.y + (random.nextBool() ? 1 : -1) * between(0.05, 0.09),
        ),
      );
    }
    // Takım arkadaşlarını markaj: 0, 1, 1 ve 2 adam rastgele dağıtılır.
    final marking = [0, 1, 1, 2]..shuffle(random);
    for (var i = 0; i < teammates.length; i++) {
      final mate = teammates[i];
      for (var m = 0; m < marking[i]; m++) {
        final angle = between(0, pi * 2);
        final d = between(1.8, 4.5);
        opponents.add(
          at(mate.x + cos(angle) * d / 105, mate.y + sin(angle) * d / 68),
        );
      }
    }
    // Savunma hattı: topun önünde, topa doğru kaymış dörtlü.
    final lineX = (spot.x + between(0.07, 0.12)).clamp(0.3, 0.92);
    for (final base in [0.2, 0.4, 0.6, 0.8]) {
      final y = 0.5 + (base - 0.5) * 0.8 + (spot.y - 0.5) * 0.3;
      final candidate = at(lineX + between(-0.025, 0.025), y);
      final crowded = opponents.any(
        (o) => o.metersTo(candidate.x, candidate.y) < 5,
      );
      if (!crowded && spot.x < 0.9) opponents.add(candidate);
    }
    return DecisionScene(
      teammates: List.unmodifiable(teammates),
      opponents: List.unmodifiable(opponents),
      keeper: PitchPlayer(0.975, 0.5 + (spot.y - 0.5) * 0.12),
    );
  }

  /// Seçilen arkadaşa pasın ulaşma olasılığı: mesafe, koridordaki rakipler
  /// ve alıcının etrafındaki baskıya göre.
  static double passChance({
    required CareerProfile profile,
    required CareerMatchSimulation simulation,
    required DecisionSpot spot,
    required DecisionScene scene,
    required int target,
  }) {
    final mate = scene.teammates[target];
    final distance = mate.metersTo(spot.x, spot.y);
    final pressure = scene.pressureAt(mate.x, mate.y);
    final block = scene.laneBlock(spot.x, spot.y, mate.x, mate.y);
    final difficulty = (simulation.fixture.opponent.rating - 72) * 0.012;
    return (0.88 +
            (profile.passing - 60) / 120 -
            difficulty -
            pressure * 0.24 -
            block * 0.38 -
            max(0, distance - 22) * 0.009)
        .clamp(0.06, 0.95)
        .toDouble();
  }

  /// Otomatik oynanışta en güvenli pas.
  static int bestPassTarget({
    required CareerProfile profile,
    required CareerMatchSimulation simulation,
    required DecisionSpot spot,
    required DecisionScene scene,
  }) {
    var best = 0;
    var bestValue = -1.0;
    for (var i = 0; i < scene.teammates.length; i++) {
      final value = passChance(
        profile: profile,
        simulation: simulation,
        spot: spot,
        scene: scene,
        target: i,
      );
      if (value > bestValue) {
        bestValue = value;
        best = i;
      }
    }
    return best;
  }

  static String prompt(CareerProfile profile, [DecisionSpot? spot]) {
    if (isGoalkeeper(profile)) return 'Rakip forvet karşı karşıya!';
    if (spot == null) return 'Top ayağında. Ne yapacaksın?';
    return spot.step == 0 ? 'Top sana geldi!' : 'Hücum devam ediyor!';
  }

  static double _shotBase(DecisionSpot spot) {
    if (spot.oneOnOne) return 0.46;
    if (spot.inBox) return 0.26;
    if (spot.x >= 0.7) return spot.isWide ? 0.07 : 0.13;
    return 0.03;
  }

  static MatchDecisionResult resolve({
    required CareerProfile profile,
    required CareerMatchSimulation simulation,
    required int minute,
    required MatchDecisionChoice choice,
    required String teammate,
    DecisionSpot? spot,
    int? passTarget,
  }) {
    final at =
        spot ??
        startSpot(profile: profile, simulation: simulation, minute: minute);
    final scene = sceneFor(
      profile: profile,
      simulation: simulation,
      minute: minute,
      spot: at,
    );
    final target =
        passTarget ??
        bestPassTarget(
          profile: profile,
          simulation: simulation,
          spot: at,
          scene: scene,
        );
    final random = Random(
      profile.seed ^
          (simulation.fixture.seedWeek * 977) ^
          (minute * 131) ^
          (at.step * 7919) ^
          choice.index ^
          (choice == MatchDecisionChoice.pass ? target * 104729 : 0),
    );
    final pressureOnPlayer = scene.pressureAt(at.x, at.y);
    final opponent = simulation.fixture.opponent.rating;
    final difficulty = (opponent - 72) * 0.012;
    final name = profile.name;
    switch (choice) {
      case MatchDecisionChoice.shoot:
        final blockers = scene.laneBlock(at.x, at.y, 0.995, 0.5);
        final chance =
            (_shotBase(at) +
                    (profile.shooting - 60) / 100 -
                    difficulty -
                    blockers * 0.06 -
                    pressureOnPlayer * 0.03)
                .clamp(0.02, 0.75);
        if (random.nextDouble() < chance) {
          return MatchDecisionResult(
            choice: choice,
            success: true,
            userGoal: true,
            teamGoal: true,
            shot: true,
            description: at.x < 0.7
                ? '$name uzaktan denedi... İnanılmaz bir gol!'
                : '$name sert vurdu ve ağları havalandırdı!',
          );
        }
        return MatchDecisionResult(
          choice: choice,
          success: false,
          shot: true,
          ratingDelta: at.x < 0.7 ? -0.12 : -0.05,
          description: at.x < 0.7
              ? '$name çok uzaktan vurdu, top auta gitti.'
              : '$name vurdu, kaleci son anda çeldi.',
        );
      case MatchDecisionChoice.pass:
        final chance = passChance(
          profile: profile,
          simulation: simulation,
          spot: at,
          scene: scene,
          target: target,
        );
        final mate = scene.teammates[target];
        if (random.nextDouble() < chance) {
          final receiverPressure = scene.pressureAt(mate.x, mate.y);
          final marked = 1 - min(0.6, receiverPressure * 0.35);
          final central = (mate.y - 0.5).abs() < 0.22;
          // Top sana daha ileride geri döner (ver-kaç).
          DecisionSpot giveAndGo() => DecisionSpot(
            x: (max(at.x, mate.x) + 0.04 + random.nextDouble() * 0.07).clamp(
              0.0,
              0.9,
            ),
            y: (at.y + (mate.y - at.y) * 0.4 + (0.5 - at.y) * 0.25).clamp(
              0.08,
              0.92,
            ),
            step: at.step + 1,
          );
          MatchDecisionResult assist(String text) => MatchDecisionResult(
            choice: choice,
            success: true,
            userAssist: true,
            teamGoal: true,
            description: text,
          );
          if (mate.x >= 0.8 && central) {
            // Kale önündeki arkadaş bitirir.
            final goalChance =
                ((mate.x >= 0.9 ? 0.64 : 0.5) * marked - difficulty).clamp(
                  0.12,
                  0.8,
                );
            if (random.nextDouble() < goalChance) {
              return assist(
                '$name kale önüne mükemmel pası çıkardı, $teammate golü attı!',
              );
            }
            return MatchDecisionResult(
              choice: choice,
              success: true,
              ratingDelta: 0.15,
              description: random.nextBool()
                  ? '$name pası $teammate için çıkardı, kaleci son anda kurtardı!'
                  : '$name kale önüne pası verdi, $teammate az farkla auta vurdu.',
            );
          }
          if (mate.x >= 0.62) {
            final roll = random.nextDouble();
            if (roll < 0.35) {
              final goalChance = (0.22 * marked - difficulty).clamp(0.06, 0.4);
              if (random.nextDouble() < goalChance) {
                return assist(
                  '$name pası verdi, $teammate ceza sahası dışından golü attı!',
                );
              }
              return MatchDecisionResult(
                choice: choice,
                success: true,
                ratingDelta: 0.08,
                description:
                    '$name pası verdi, $teammate vurdu ama kaleci tuttu.',
              );
            }
            if (roll < 0.85) {
              return MatchDecisionResult(
                choice: choice,
                success: true,
                ratingDelta: 0.12,
                nextSpot: giveAndGo(),
                description: '$name ve $teammate ver-kaç yaptı, top sende!',
              );
            }
            return MatchDecisionResult(
              choice: choice,
              success: true,
              ratingDelta: 0.05,
              description:
                  '$teammate topu aldı ama savunma son anda uzaklaştırdı.',
            );
          }
          if (random.nextDouble() < 0.7) {
            return MatchDecisionResult(
              choice: choice,
              success: true,
              ratingDelta: 0.1,
              nextSpot: giveAndGo(),
              description: '$name $teammate ile paslaştı, top yine sende!',
            );
          }
          return MatchDecisionResult(
            choice: choice,
            success: true,
            ratingDelta: 0.05,
            description: '$teammate topu aldı, takım oyunu sakin kurdu.',
          );
        }
        final crowded = scene.pressureAt(mate.x, mate.y) > 0.9;
        return MatchDecisionResult(
          choice: choice,
          success: false,
          turnover: true,
          ratingDelta: -0.15,
          description: crowded
              ? '$teammate rakiplerin arasında sıkışıktı, pas kesildi.'
              : '$name pas atmak istedi ama rakip araya girdi.',
        );
      case MatchDecisionChoice.dribble:
        final keeperBonus = at.oneOnOne ? -0.08 : 0.0;
        final crowd = (pressureOnPlayer - 0.6).clamp(0.0, 2.0);
        final chance =
            (0.5 +
                    keeperBonus +
                    (profile.dribbling - 60) / 80 -
                    difficulty -
                    crowd * 0.08)
                .clamp(0.15, 0.88);
        if (random.nextDouble() < chance) {
          if (at.oneOnOne) {
            return MatchDecisionResult(
              choice: choice,
              success: true,
              userGoal: true,
              teamGoal: true,
              shot: true,
              ratingDelta: 0.2,
              description: '$name kaleciyi de geçti, boş kaleye gol!',
            );
          }
          if (at.inBox && random.nextDouble() < 0.2) {
            return MatchDecisionResult(
              choice: choice,
              success: true,
              userGoal: true,
              teamGoal: true,
              shot: true,
              ratingDelta: 0.1,
              description: '$name ceza sahasında düşürüldü, penaltıyı attı!',
            );
          }
          final next = at.advance(random);
          return MatchDecisionResult(
            choice: choice,
            success: true,
            ratingDelta: 0.2,
            nextSpot: next,
            description: next.oneOnOne
                ? '$name son adamı da geçti, kaleciyle karşı karşıya!'
                : '$name rakibini geçti, kaleye doğru ilerliyor!',
          );
        }
        return MatchDecisionResult(
          choice: choice,
          success: false,
          turnover: true,
          ratingDelta: -0.2,
          description: at.oneOnOne
              ? '$name kaleciyi geçmek istedi, kaleci topu kaptı.'
              : '$name çalım denedi ama topu kaptırdı.',
        );
      case MatchDecisionChoice.diveLeft:
      case MatchDecisionChoice.stayCentre:
      case MatchDecisionChoice.diveRight:
        final shotDirection = random.nextInt(3);
        final guessed = shotDirection == choice.index - 3;
        final reflex =
            (profile.pace - 50) / 200 + (profile.defending - 60) / 200;
        final saveChance = guessed ? 0.85 : (0.2 + reflex).clamp(0.1, 0.45);
        if (random.nextDouble() < saveChance) {
          return MatchDecisionResult(
            choice: choice,
            success: true,
            save: true,
            ratingDelta: 0.5,
            description: '$name müthiş bir kurtarış yaptı!',
          );
        }
        final scored = random.nextDouble() < 0.6;
        return MatchDecisionResult(
          choice: choice,
          success: false,
          opponentGoal: scored,
          ratingDelta: scored ? -0.3 : 0,
          description: scored
              ? 'Rakip forvet $name\'ı ters köşeye yatırdı. Gol.'
              : 'Şut direkten döndü, $name şanslıydı.',
        );
    }
  }

  /// Karar sonucunu maça işler: skor, olaylar ve oyuncu istatistikleri.
  static CareerMatchSimulation apply({
    required CareerMatchSimulation simulation,
    required CareerProfile profile,
    required int minute,
    required MatchDecisionResult result,
    required String teammate,
    required String opponentScorer,
  }) {
    final userHome = simulation.fixture.isHome;
    final events = [...simulation.events];
    var homeGoals = simulation.homeGoals;
    var awayGoals = simulation.awayGoals;
    final eventMinute = minute + 1;
    if (result.teamGoal) {
      if (userHome) {
        homeGoals++;
      } else {
        awayGoals++;
      }
      events.add(
        CareerMatchEvent(
          minute: eventMinute,
          isHomeGoal: userHome,
          scorer: result.userGoal ? profile.name : teammate,
          assist: result.userAssist
              ? profile.name
              : result.userGoal
              ? teammate
              : null,
        ),
      );
    } else if (result.opponentGoal) {
      if (userHome) {
        awayGoals++;
      } else {
        homeGoals++;
      }
      events.add(
        CareerMatchEvent(
          minute: eventMinute,
          isHomeGoal: !userHome,
          scorer: opponentScorer,
        ),
      );
    } else {
      events.add(
        CareerMatchEvent.action(
          minute: eventMinute,
          type: result.save
              ? CareerMatchEventType.defending
              : result.turnover
              ? CareerMatchEventType.turnover
              : result.shot
              ? CareerMatchEventType.shot
              : CareerMatchEventType.dribble,
          description: result.description,
        ),
      );
    }
    events.sort((a, b) => a.minute.compareTo(b.minute));
    final ratingDelta =
        result.ratingDelta +
        (result.userGoal ? 1.05 : 0) +
        (result.userAssist ? 0.65 : 0);
    final rating = simulation.playerRating == null
        ? null
        : (simulation.playerRating! + ratingDelta).clamp(4.5, 10.0).toDouble();
    return simulation.copyWith(
      homeGoals: homeGoals,
      awayGoals: awayGoals,
      events: List.unmodifiable(events),
      playerGoals: simulation.playerGoals + (result.userGoal ? 1 : 0),
      playerAssists: simulation.playerAssists + (result.userAssist ? 1 : 0),
      playerShots: simulation.playerShots + (result.shot ? 1 : 0),
      playerShotsOnTarget:
          simulation.playerShotsOnTarget + (result.shot ? 1 : 0),
      playerTurnovers: simulation.playerTurnovers + (result.turnover ? 1 : 0),
      playerSaves: simulation.playerSaves + (result.save ? 1 : 0),
      playerRating: rating,
    );
  }
}
