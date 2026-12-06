import 'dart:math';

import '../data/football_repository.dart';
import 'fixture_generator.dart';
import 'league_progress.dart';

/// Türkçe büyük harf (i → İ, ı → I).
String trUpper(String text) =>
    text.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();

/// Avrupa kupaları.
enum EuroCup {
  ucl('ucl', 'Şampiyonlar Ligi', 'ŞL'),
  uel('uel', 'Avrupa Ligi', 'AL'),
  uecl('uecl', 'Konferans Ligi', 'KL');

  const EuroCup(this.code, this.title, this.short);

  final String code;
  final String title;
  final String short;

  static EuroCup? fromCode(String? code) {
    for (final cup in values) {
      if (cup.code == code) return cup;
    }
    return null;
  }
}

/// Turlar: 1-8 lig aşaması, 9 play-off, 10 son 16, 11 çeyrek final,
/// 12 yarı final, 13 final.
class EuroRound {
  static const leaguePhase = 8;
  static const playoff = 9;
  static const roundOf16 = 10;
  static const quarterFinal = 11;
  static const semiFinal = 12;
  static const finalRound = 13;

  static bool isKnockout(int round) => round > leaguePhase;

  static String label(int round) => switch (round) {
    <= leaguePhase => 'Lig aşaması $round/$leaguePhase',
    playoff => 'Play-off',
    roundOf16 => 'Son 16',
    quarterFinal => 'Çeyrek final',
    semiFinal => 'Yarı final',
    _ => 'Final',
  };

  static String shortLabel(int round) => switch (round) {
    <= leaguePhase => '$round. MAÇ',
    playoff => 'PLAY-OFF',
    roundOf16 => 'SON 16',
    quarterFinal => 'ÇEYREK',
    semiFinal => 'YARI F.',
    _ => 'FİNAL',
  };

  /// Sezonda kupanın ulaşılan aşaması (en yüksek oynanan tur).
  static String stageReached(int round, {required bool won}) {
    if (won) return 'Şampiyon';
    return switch (round) {
      <= leaguePhase => 'Lig aşaması',
      playoff => 'Play-off',
      roundOf16 => 'Son 16',
      quarterFinal => 'Çeyrek final',
      semiFinal => 'Yarı final',
      _ => 'Final',
    };
  }

  /// Lig turunun yüzdesine göre Avrupa maçının hangi lig haftasından sonra
  /// oynanacağı.
  static const _anchors = [
    0.10,
    0.16,
    0.22,
    0.28,
    0.36,
    0.43,
    0.50,
    0.56,
    0.63,
    0.71,
    0.79,
    0.87,
    1.0,
  ];

  static int anchorWeek(int round, int leagueRounds) =>
      (_anchors[round - 1] * leagueRounds).round().clamp(1, leagueRounds);
}

/// Kullanıcının oynadığı bir Avrupa maçının sonucu.
class EuroMatchResult {
  const EuroMatchResult({
    required this.round,
    required this.homeClubId,
    required this.awayClubId,
    required this.homeGoals,
    required this.awayGoals,
    this.penaltyWinnerId,
    this.penaltyScore,
  });

  factory EuroMatchResult.fromJson(Map<String, dynamic> json) =>
      EuroMatchResult(
        round: json['round'] as int,
        homeClubId: json['homeClubId'] as int,
        awayClubId: json['awayClubId'] as int,
        homeGoals: json['homeGoals'] as int,
        awayGoals: json['awayGoals'] as int,
        penaltyWinnerId: json['penaltyWinnerId'] as int?,
        penaltyScore: json['penaltyScore'] as String?,
      );

  final int round;
  final int homeClubId;
  final int awayClubId;
  final int homeGoals;
  final int awayGoals;
  final int? penaltyWinnerId;

  /// Kazananın skoru önde, örn. "5-4".
  final String? penaltyScore;

  int? get winnerId {
    if (homeGoals > awayGoals) return homeClubId;
    if (awayGoals > homeGoals) return awayClubId;
    return penaltyWinnerId;
  }

  bool involves(int clubId) => homeClubId == clubId || awayClubId == clubId;

  CareerLeagueMatchResult toLeagueResult() => CareerLeagueMatchResult(
    week: round,
    homeClubId: homeClubId,
    awayClubId: awayClubId,
    homeGoals: homeGoals,
    awayGoals: awayGoals,
  );

  Map<String, dynamic> toJson() => {
    'round': round,
    'homeClubId': homeClubId,
    'awayClubId': awayClubId,
    'homeGoals': homeGoals,
    'awayGoals': awayGoals,
    if (penaltyWinnerId != null) 'penaltyWinnerId': penaltyWinnerId,
    if (penaltyScore != null) 'penaltyScore': penaltyScore,
  };
}

/// Bir eleme eşleşmesi: [home] üst sıradaki takımdır.
class EuroTie {
  const EuroTie(this.round, this.home, this.away);

  final int round;
  final CareerClub home;
  final CareerClub away;

  bool involves(int clubId) => home.id == clubId || away.id == clubId;
}

/// Kullanıcının bir sezonluk Avrupa kupası serüveni.
///
/// Yalnızca kullanıcının maç sonuçları saklanır; diğer bütün maçlar tohumdan
/// deterministik olarak yeniden hesaplanır.
class EuropeCampaign {
  const EuropeCampaign({
    required this.cup,
    required this.userClubId,
    required this.participants,
    this.results = const <EuroMatchResult>[],
  });

  factory EuropeCampaign.fromJson(Map<String, dynamic> json) => EuropeCampaign(
    cup: EuroCup.fromCode(json['cup'] as String?) ?? EuroCup.uecl,
    userClubId: json['userClubId'] as int,
    participants: (json['participants'] as List<dynamic>)
        .map((item) {
          final map = item as Map<String, dynamic>;
          return CareerClub(
            id: map['id'] as int,
            name: map['name'] as String,
            rating: map['rating'] as int,
            playerCount: 0,
          );
        })
        .toList(growable: false),
    results: (json['results'] as List<dynamic>? ?? const [])
        .map((item) => EuroMatchResult.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
  );

  final EuroCup cup;
  final int userClubId;
  final List<CareerClub> participants;
  final List<EuroMatchResult> results;

  EuropeCampaign withResult(EuroMatchResult result) => EuropeCampaign(
    cup: cup,
    userClubId: userClubId,
    participants: participants,
    results: [...results, result],
  );

  EuroMatchResult? resultFor(int round) =>
      results.where((item) => item.round == round).firstOrNull;

  int get highestRound =>
      results.isEmpty ? 0 : results.map((item) => item.round).reduce(max);

  bool get wonCup {
    final last = resultFor(EuroRound.finalRound);
    return last != null && last.winnerId == userClubId;
  }

  Map<String, dynamic> toJson() => {
    'cup': cup.code,
    'userClubId': userClubId,
    'participants': [
      for (final club in participants)
        {'id': club.id, 'name': club.name, 'rating': club.rating},
    ],
    'results': results.map((item) => item.toJson()).toList(),
  };
}

/// Avrupa kupalarının bütün hesapları (deterministik).
class EuropeSimulator {
  EuropeSimulator(this.campaign, {required this.seed, required this.season});

  final EuropeCampaign campaign;
  final int seed;
  final int season;

  late final Map<int, CareerClub> _clubs = {
    for (final club in campaign.participants) club.id: club,
  };

  CareerClub club(int id) => _clubs[id]!;

  CareerLeague get pseudoLeague => CareerLeague(
    id: 9000 + campaign.cup.index,
    name: campaign.cup.title,
    country: 'Avrupa',
    clubs: campaign.participants,
  );

  int get _salt => seed ^ (season * 104729) ^ ((campaign.cup.index + 1) * 7477);

  /// Lig aşaması programı: 36 takımlık çember yönteminin ilk 8 turu.
  late final List<List<LeaguePairing>> leagueRounds = () {
    final ids = campaign.participants.map((club) => club.id).toList()..sort();
    ids.shuffle(Random(_salt));
    final slots = <int?>[...ids];
    if (slots.length.isOdd) slots.add(null);
    final count = slots.length;
    final rounds = <List<LeaguePairing>>[];
    for (var round = 0; round < EuroRound.leaguePhase; round++) {
      final pairs = <LeaguePairing>[];
      for (var index = 0; index < count ~/ 2; index++) {
        final a = slots[index];
        final b = slots[count - 1 - index];
        if (a == null || b == null) continue;
        final aHome = index == 0 ? round.isEven : (round + index).isOdd;
        pairs.add(aHome ? LeaguePairing(a, b) : LeaguePairing(b, a));
      }
      rounds.add(pairs);
      final last = slots.removeLast();
      slots.insert(1, last);
    }
    return rounds;
  }();

  /// Kullanıcının lig aşaması maçları (tur, rakip, ev sahibi mi).
  List<({int round, CareerClub opponent, bool isHome})> userLeagueMatches() {
    final user = campaign.userClubId;
    return [
      for (var index = 0; index < leagueRounds.length; index++)
        for (final pair in leagueRounds[index])
          if (pair.homeId == user || pair.awayId == user)
            (
              round: index + 1,
              opponent: club(pair.homeId == user ? pair.awayId : pair.homeId),
              isHome: pair.homeId == user,
            ),
    ];
  }

  (int, int) _score(int round, CareerClub home, CareerClub away) {
    final random = Random(_salt ^ (round * 7919) ^ home.id ^ (away.id * 31));
    final difference = (home.rating + 2) - away.rating;
    return (
      CareerLeagueSimulator.goals(random, 1.35 + difference / 12),
      CareerLeagueSimulator.goals(random, 1.1 - difference / 12),
    );
  }

  /// Bir maçın sonucu: kullanıcının maçıysa kayıttan, değilse simülasyondan.
  EuroMatchResult? result(int round, CareerClub home, CareerClub away) {
    final user = campaign.userClubId;
    if (home.id == user || away.id == user) {
      final stored = campaign.resultFor(round);
      return stored;
    }
    final (homeGoals, awayGoals) = _score(round, home, away);
    int? penaltyWinner;
    String? penaltyScore;
    if (EuroRound.isKnockout(round) && homeGoals == awayGoals) {
      final shootout = penalties(round, home, away);
      penaltyWinner = shootout.winnerId;
      penaltyScore = shootout.score;
    }
    return EuroMatchResult(
      round: round,
      homeClubId: home.id,
      awayClubId: away.id,
      homeGoals: homeGoals,
      awayGoals: awayGoals,
      penaltyWinnerId: penaltyWinner,
      penaltyScore: penaltyScore,
    );
  }

  /// Penaltı atışları: güçlü takım hafif avantajlı.
  ({int winnerId, String score}) penalties(
    int round,
    CareerClub home,
    CareerClub away,
  ) {
    final random = Random(_salt ^ (round * 4241) ^ (home.id * 17) ^ away.id);
    final homeEdge = 0.5 + (home.rating - away.rating) * 0.01;
    final homeWins = random.nextDouble() < homeEdge.clamp(0.3, 0.7);
    final loserGoals = 2 + random.nextInt(3);
    final winnerGoals = loserGoals + 1 + (random.nextInt(4) == 0 ? 1 : 0);
    return (
      winnerId: homeWins ? home.id : away.id,
      score: '${min(winnerGoals, 5)}-$loserGoals',
    );
  }

  /// Oynanmış lig aşaması turu sayısı (kullanıcının oynadığı maç sayısı).
  int get playedLeagueRounds => campaign.results
      .where((item) => item.round <= EuroRound.leaguePhase)
      .length;

  List<CareerLeagueMatchResult> leaguePhaseResults() {
    final played = playedLeagueRounds;
    final output = <CareerLeagueMatchResult>[];
    for (
      var index = 0;
      index < played && index < leagueRounds.length;
      index++
    ) {
      for (final pair in leagueRounds[index]) {
        final value = result(index + 1, club(pair.homeId), club(pair.awayId));
        if (value != null) output.add(value.toLeagueResult());
      }
    }
    return output;
  }

  List<CareerStanding> leagueTable() => CareerLeagueSimulator.standings(
    league: pseudoLeague,
    results: leaguePhaseResults(),
  );

  int? userLeaguePosition() {
    if (playedLeagueRounds == 0) return null;
    final table = leagueTable();
    return table.indexWhere((row) => row.club.id == campaign.userClubId) + 1;
  }

  /// Eleme ağacı, kullanıcı için bilinen tura kadar. Kullanıcının sonucu
  /// henüz girilmemiş bir eşleşmenin olduğu tur son tur olarak döner.
  Map<int, List<EuroTie>> bracket() {
    final output = <int, List<EuroTie>>{};
    if (playedLeagueRounds < EuroRound.leaguePhase) return output;
    final seeds = leagueTable().map((row) => row.club).toList();
    final playoff = [
      for (var index = 0; index < 8; index++)
        EuroTie(EuroRound.playoff, seeds[8 + index], seeds[23 - index]),
    ];
    output[EuroRound.playoff] = playoff;
    final playoffWinners = _winners(playoff);
    if (playoffWinners == null) return output;
    final r16 = [
      for (var index = 0; index < 8; index++)
        EuroTie(EuroRound.roundOf16, seeds[index], playoffWinners[7 - index]),
    ];
    output[EuroRound.roundOf16] = r16;
    final r16Winners = _winners(r16);
    if (r16Winners == null) return output;
    final quarter = [
      for (var index = 0; index < 4; index++)
        EuroTie(
          EuroRound.quarterFinal,
          r16Winners[index],
          r16Winners[7 - index],
        ),
    ];
    output[EuroRound.quarterFinal] = quarter;
    final quarterWinners = _winners(quarter);
    if (quarterWinners == null) return output;
    final semi = [
      EuroTie(EuroRound.semiFinal, quarterWinners[0], quarterWinners[3]),
      EuroTie(EuroRound.semiFinal, quarterWinners[1], quarterWinners[2]),
    ];
    output[EuroRound.semiFinal] = semi;
    final semiWinners = _winners(semi);
    if (semiWinners == null) return output;
    output[EuroRound.finalRound] = [
      EuroTie(EuroRound.finalRound, semiWinners[0], semiWinners[1]),
    ];
    return output;
  }

  List<CareerClub>? _winners(List<EuroTie> ties) {
    final winners = <CareerClub>[];
    for (final tie in ties) {
      final value = result(tie.round, tie.home, tie.away);
      final winner = value?.winnerId;
      if (winner == null) return null;
      winners.add(club(winner));
    }
    return winners;
  }

  /// Kullanıcının bilinen eleme maçları (elendiyse sonrası yok).
  List<EuroTie> userKnockoutTies() {
    final ties = <EuroTie>[];
    final tree = bracket();
    for (
      var round = EuroRound.playoff;
      round <= EuroRound.finalRound;
      round++
    ) {
      final tie = tree[round]
          ?.where((item) => item.involves(campaign.userClubId))
          .firstOrNull;
      if (tie == null) continue;
      ties.add(tie);
      final stored = campaign.resultFor(round);
      if (stored == null || stored.winnerId != campaign.userClubId) break;
    }
    return ties;
  }

  /// Kullanıcı elendiyse ya da kupa bittiyse kupanın şampiyonu.
  CareerClub? champion() {
    final finalTie = bracket()[EuroRound.finalRound]?.firstOrNull;
    if (finalTie == null) return null;
    final value = result(EuroRound.finalRound, finalTie.home, finalTie.away);
    final winner = value?.winnerId;
    return winner == null ? null : club(winner);
  }

  /// Kullanıcının durumu: lig aşamasında 25+ bitirdiyse elenmiştir.
  bool get eliminated {
    final tree = bracket();
    if (tree.isEmpty) return false;
    final ties = userKnockoutTies();
    if (ties.isEmpty) return true;
    final last = campaign.resultFor(ties.last.round);
    return last != null && last.winnerId != campaign.userClubId;
  }
}

/// Lig sıralamasına göre Avrupa kupalarına katılım.
class EuropeQualifier {
  /// Lig id'si → (ŞL, AL, KL) kontenjanları.
  static const quotas = <int, (int, int, int)>{
    13: (4, 2, 1), // Premier League
    53: (4, 2, 1), // La Liga
    19: (4, 2, 1), // Bundesliga
    31: (4, 2, 1), // Serie A
    16: (3, 2, 1), // Ligue 1
    68: (2, 1, 2), // Süper Lig
  };

  static const fieldSize = 36;

  /// Ligin bir önceki sezon sıralaması. [table] verilirse o kullanılır,
  /// yoksa güç + sezonluk küçük bir rastlantıyla tahmin edilir.
  static List<CareerClub> ranking(
    CareerLeague league, {
    required int seed,
    required int season,
    List<CareerClub>? table,
  }) {
    if (table != null && table.length == league.clubs.length) return table;
    double score(CareerClub club) {
      final random = Random(seed ^ (season * 7919) ^ (club.id * 131));
      return club.rating + random.nextDouble() * 3.2;
    }

    final scores = {for (final club in league.clubs) club.id: score(club)};
    return [...league.clubs]
      ..sort((a, b) => scores[b.id]!.compareTo(scores[a.id]!));
  }

  /// Üç kupanın 36'şar takımlık katılımcı listesi.
  static Map<EuroCup, List<CareerClub>> fields({
    required List<CareerLeague> leagues,
    required int seed,
    required int season,
    Map<int, List<CareerClub>> tables = const {},
  }) {
    final fields = {for (final cup in EuroCup.values) cup: <CareerClub>[]};
    for (final league in leagues) {
      final quota = quotas[league.id];
      if (quota == null) continue;
      final order = ranking(
        league,
        seed: seed,
        season: season,
        table: tables[league.id],
      );
      final (ucl, uel, uecl) = quota;
      fields[EuroCup.ucl]!.addAll(order.take(ucl));
      fields[EuroCup.uel]!.addAll(order.skip(ucl).take(uel));
      fields[EuroCup.uecl]!.addAll(order.skip(ucl + uel).take(uecl));
    }
    var external = 0;
    for (final cup in EuroCup.values) {
      final field = fields[cup]!;
      while (field.length < fieldSize && external < externalClubs.length) {
        field.add(externalClubs[external++]);
      }
    }
    return fields;
  }

  /// Bir kulübün gelecek sezon oynayacağı kupa (yoksa `null`).
  static EuroCup? cupFor(int clubId, Map<EuroCup, List<CareerClub>> fields) {
    for (final entry in fields.entries) {
      if (entry.value.any((club) => club.id == clubId)) return entry.key;
    }
    return null;
  }

  static EuropeCampaign? campaignFor({
    required int clubId,
    required List<CareerLeague> leagues,
    required int seed,
    required int season,
    Map<int, List<CareerClub>> tables = const {},
  }) {
    final all = fields(
      leagues: leagues,
      seed: seed,
      season: season,
      tables: tables,
    );
    final cup = cupFor(clubId, all);
    if (cup == null) return null;
    return EuropeCampaign(
      cup: cup,
      userClubId: clubId,
      participants: List.unmodifiable(all[cup]!),
    );
  }
}

CareerClub _ext(int id, String name, int rating) =>
    CareerClub(id: id, name: name, rating: rating, playerCount: 0);

/// Veri setindeki 6 lig dışından Avrupa kupası takımları (güce göre sıralı).
final externalClubs = <CareerClub>[
  _ext(-1, 'Benfica', 79),
  _ext(-2, 'Sporting CP', 79),
  _ext(-3, 'FC Porto', 78),
  _ext(-4, 'PSV', 77),
  _ext(-5, 'Feyenoord', 76),
  _ext(-6, 'Ajax', 76),
  _ext(-7, 'Club Brugge', 75),
  _ext(-8, 'Celtic', 74),
  _ext(-9, 'Shakhtar Donetsk', 73),
  _ext(-10, 'RB Salzburg', 73),
  _ext(-11, 'Olympiakos', 73),
  _ext(-12, 'Slavia Prag', 72),
  _ext(-13, 'Dinamo Zagreb', 72),
  _ext(-14, 'Kızılyıldız', 72),
  _ext(-15, 'Young Boys', 71),
  _ext(-16, 'Braga', 75),
  _ext(-17, 'AZ Alkmaar', 74),
  _ext(-18, 'Rangers', 73),
  _ext(-19, 'Union SG', 73),
  _ext(-20, 'Twente', 72),
  _ext(-21, 'Anderlecht', 72),
  _ext(-22, 'Genk', 72),
  _ext(-23, 'Bodø/Glimt', 72),
  _ext(-24, 'PAOK', 72),
  _ext(-25, 'AEK Atina', 72),
  _ext(-26, 'Midtjylland', 71),
  _ext(-27, 'Kopenhag', 71),
  _ext(-28, 'Panathinaikos', 71),
  _ext(-29, 'Sparta Prag', 71),
  _ext(-30, 'Ferencváros', 70),
  _ext(-31, 'Viktoria Plzeň', 70),
  _ext(-32, 'Sturm Graz', 70),
  _ext(-33, 'Dinamo Kiev', 70),
  _ext(-34, 'Ludogorets', 69),
  _ext(-35, 'FCSB', 69),
  _ext(-36, 'Malmö', 69),
  _ext(-37, 'Karabağ', 69),
  _ext(-38, 'Basel', 69),
  _ext(-39, 'Maccabi Tel Aviv', 68),
  _ext(-40, 'Lech Poznań', 68),
  _ext(-41, 'Vitória SC', 70),
  _ext(-42, 'Gent', 70),
  _ext(-43, 'Utrecht', 70),
  _ext(-44, 'Rapid Wien', 68),
  _ext(-45, 'Legia Varşova', 68),
  _ext(-46, 'LASK', 67),
  _ext(-47, 'Servette', 67),
  _ext(-48, 'Lugano', 67),
  _ext(-49, 'Brøndby', 67),
  _ext(-50, 'Molde', 67),
  _ext(-51, 'Hajduk Split', 67),
  _ext(-52, 'Partizan', 67),
  _ext(-53, 'Jagiellonia', 66),
  _ext(-54, 'Rosenborg', 66),
  _ext(-55, 'Djurgården', 66),
  _ext(-56, 'Rijeka', 66),
  _ext(-57, 'CFR Cluj', 66),
  _ext(-58, 'Hearts', 66),
  _ext(-59, 'APOEL', 65),
  _ext(-60, 'Omonia', 65),
  _ext(-61, 'Hammarby', 65),
  _ext(-62, 'Aberdeen', 65),
  _ext(-63, 'Pafos', 64),
  _ext(-64, 'Slovan Bratislava', 64),
  _ext(-65, 'Mladá Boleslav', 64),
  _ext(-66, 'Celje', 63),
  _ext(-67, 'Olimpija Ljubljana', 63),
  _ext(-68, 'Shamrock Rovers', 63),
  _ext(-69, 'HJK Helsinki', 63),
];

/// Fikstürde Avrupa maçlarını lig haftalarının arasına yerleştirir.
class EuropeFixtures {
  static List<CareerFixtureMatch> interleave({
    required List<CareerFixtureMatch> league,
    required EuropeCampaign campaign,
    required int seed,
    required int season,
  }) {
    final simulator = EuropeSimulator(campaign, seed: seed, season: season);
    final euro = <int, List<({int round, CareerClub opponent, bool isHome})>>{};
    void add(int round, CareerClub opponent, bool isHome) {
      final anchor = EuroRound.anchorWeek(round, league.length);
      euro.putIfAbsent(anchor, () => []).add((
        round: round,
        opponent: opponent,
        isHome: isHome,
      ));
    }

    for (final match in simulator.userLeagueMatches()) {
      add(match.round, match.opponent, match.isHome);
    }
    for (final tie in simulator.userKnockoutTies()) {
      final isHome = tie.home.id == campaign.userClubId;
      add(tie.round, isHome ? tie.away : tie.home, isHome);
    }

    final dayOffset = switch (campaign.cup) {
      EuroCup.ucl => 3,
      EuroCup.uel => 5,
      EuroCup.uecl => 5,
    };
    final output = <CareerFixtureMatch>[];
    for (final match in league) {
      output.add(match.withSlot(output.length + 1));
      for (final item in euro[match.week] ?? const []) {
        output.add(
          CareerFixtureMatch(
            week: item.round,
            date: match.date.add(
              Duration(
                days: item.round == EuroRound.finalRound ? 14 : dayOffset,
              ),
            ),
            opponent: item.opponent,
            isHome: item.isHome,
            half: match.half,
            cup: campaign.cup,
            slot: output.length + 1,
          ),
        );
      }
    }
    return output;
  }
}
