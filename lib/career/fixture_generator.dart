import 'dart:math';

import '../data/football_repository.dart';
import 'europe.dart';

class CareerFixtureMatch {
  const CareerFixtureMatch({
    required this.week,
    required this.date,
    required this.opponent,
    required this.isHome,
    required this.half,
    this.cup,
    int? slot,
  }) : slot = slot ?? week;

  /// Lig maçında lig haftası; Avrupa maçında kupa turu (1-13).
  final int week;
  final DateTime date;
  final CareerClub opponent;
  final bool isHome;
  final int half;

  /// Avrupa kupası maçıysa kupa; lig maçında `null`.
  final EuroCup? cup;

  /// Sezon fikstüründeki sıra (1'den başlar).
  final int slot;

  bool get isEuropean => cup != null;

  /// Maç motoru tohumu için haftaya karşılık gelen değer.
  int get seedWeek => cup == null ? week : 1000 * (cup!.index + 1) + week * 37;

  /// "12. HAFTA" ya da "SON 16" gibi kısa etiket.
  String get roundLabel =>
      cup == null ? '$week. HAFTA' : trUpper(EuroRound.label(week));

  String competitionName(String leagueName) => cup?.title ?? leagueName;

  CareerFixtureMatch withSlot(int value) => CareerFixtureMatch(
    week: week,
    date: date,
    opponent: opponent,
    isHome: isHome,
    half: half,
    cup: cup,
    slot: value,
  );
}

class CareerSeasonFixture {
  const CareerSeasonFixture({
    required this.seasonYear,
    required this.startDate,
    required this.matches,
    required this.firstHalfMatchCount,
  });

  final int seasonYear;
  final DateTime startDate;
  final List<CareerFixtureMatch> matches;
  final int firstHalfMatchCount;

  CareerFixtureMatch get nextMatch => matches.first;

  List<CareerFixtureMatch> get firstHalf =>
      matches.take(firstHalfMatchCount).toList(growable: false);

  List<CareerFixtureMatch> get secondHalf =>
      matches.skip(firstHalfMatchCount).toList(growable: false);
}

class CareerFixtureGenerator {
  static const seasonYear = 2026;
  static final seasonStartDate = DateTime(2026, 8, 8);

  static DateTime startDateFor(int season) => DateTime(2025 + season, 8, 8);

  /// Kullanıcının sezon fikstürü.
  ///
  /// [scheduleVersion] 2 ise fikstür bütün ligin çift devreli round-robin
  /// programından türetilir; 1 ise eski kayıtlar için önceki yöntem kullanılır.
  static CareerSeasonFixture generate({
    required CareerLeague league,
    required CareerClub club,
    required int seed,
    int season = 1,
    int scheduleVersion = 2,
    EuropeCampaign? europe,
  }) {
    final opponents = league.clubs
        .where((candidate) => candidate.id != club.id)
        .toList(growable: true);

    if (opponents.isEmpty) {
      throw ArgumentError('Fikstür için ligde en az iki takım olmalı.');
    }
    final startDate = startDateFor(season);
    if (scheduleVersion == 1) {
      return _legacy(opponents, league, club, seed, startDate, season);
    }

    final rounds = LeagueSchedule.rounds(
      league: league,
      seed: seed,
      season: season,
    );
    final clubsById = {for (final item in league.clubs) item.id: item};
    final matches = <CareerFixtureMatch>[];
    for (var index = 0; index < rounds.length; index++) {
      final pairing = rounds[index].firstWhere(
        (pair) => pair.homeId == club.id || pair.awayId == club.id,
      );
      final isHome = pairing.homeId == club.id;
      matches.add(
        CareerFixtureMatch(
          week: index + 1,
          date: startDate.add(Duration(days: index * 7)),
          opponent: clubsById[isHome ? pairing.awayId : pairing.homeId]!,
          isHome: isHome,
          half: index < rounds.length ~/ 2 ? 1 : 2,
        ),
      );
    }
    return CareerSeasonFixture(
      seasonYear: startDate.year,
      startDate: startDate,
      matches: List.unmodifiable(
        europe == null
            ? matches
            : EuropeFixtures.interleave(
                league: matches,
                campaign: europe,
                seed: seed,
                season: season,
              ),
      ),
      firstHalfMatchCount: rounds.length ~/ 2,
    );
  }

  static CareerSeasonFixture _legacy(
    List<CareerClub> opponents,
    CareerLeague league,
    CareerClub club,
    int seed,
    DateTime startDate,
    int season,
  ) {
    final random = Random(
      season == 1
          ? seed ^ league.id ^ club.id
          : seed ^ league.id ^ club.id ^ season,
    );
    opponents.shuffle(random);
    final startsAtHome = random.nextBool();
    final firstHalf = <CareerFixtureMatch>[];

    for (var index = 0; index < opponents.length; index++) {
      final isHome = index.isEven ? startsAtHome : !startsAtHome;
      firstHalf.add(
        CareerFixtureMatch(
          week: index + 1,
          date: startDate.add(Duration(days: index * 7)),
          opponent: opponents[index],
          isHome: isHome,
          half: 1,
        ),
      );
    }

    final secondHalf = <CareerFixtureMatch>[];
    for (var index = 0; index < firstHalf.length; index++) {
      final firstLeg = firstHalf[index];
      final week = firstHalf.length + index + 1;
      secondHalf.add(
        CareerFixtureMatch(
          week: week,
          date: startDate.add(Duration(days: (week - 1) * 7)),
          opponent: firstLeg.opponent,
          isHome: !firstLeg.isHome,
          half: 2,
        ),
      );
    }

    return CareerSeasonFixture(
      seasonYear: startDate.year,
      startDate: startDate,
      matches: List.unmodifiable([...firstHalf, ...secondHalf]),
      firstHalfMatchCount: firstHalf.length,
    );
  }
}

class LeaguePairing {
  const LeaguePairing(this.homeId, this.awayId);

  final int homeId;
  final int awayId;
}

/// Bütün lig için çift devreli round-robin programı (çember yöntemi).
/// İkinci devre, ilk devrenin aynı sırayla ev/deplasman değiştirilmiş halidir.
class LeagueSchedule {
  static final _cache = <String, List<List<LeaguePairing>>>{};

  static List<List<LeaguePairing>> rounds({
    required CareerLeague league,
    required int seed,
    int season = 1,
  }) {
    final key = '${league.id}|$seed|$season|${league.clubs.length}';
    return _cache.putIfAbsent(key, () => _build(league, seed, season));
  }

  static List<List<LeaguePairing>> _build(
    CareerLeague league,
    int seed,
    int season,
  ) {
    final ids = league.clubs.map((club) => club.id).toList()..sort();
    final random = Random(seed ^ (league.id * 7919) ^ (season * 104729));
    ids.shuffle(random);
    final slots = <int?>[...ids];
    if (slots.length.isOdd) slots.add(null);
    final count = slots.length;
    final firstHalf = <List<LeaguePairing>>[];
    for (var round = 0; round < count - 1; round++) {
      final pairs = <LeaguePairing>[];
      for (var index = 0; index < count ~/ 2; index++) {
        final a = slots[index];
        final b = slots[count - 1 - index];
        if (a == null || b == null) continue;
        // Sabit takımın ev/deplasman sırası turdan tura değişir; diğer
        // eşleşmelerde de tur ve sıra paritesine göre dönüşümlü olur.
        final aHome = index == 0 ? round.isEven : (round + index).isOdd;
        pairs.add(aHome ? LeaguePairing(a, b) : LeaguePairing(b, a));
      }
      firstHalf.add(pairs);
      // Çember: ilk eleman sabit, diğerleri bir adım döner.
      final last = slots.removeLast();
      slots.insert(1, last);
    }
    final secondHalf = [
      for (final round in firstHalf)
        [for (final pair in round) LeaguePairing(pair.awayId, pair.homeId)],
    ];
    return List.unmodifiable([...firstHalf, ...secondHalf]);
  }
}
