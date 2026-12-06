import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wonderkid/career_dashboard_screen.dart';
import 'package:wonderkid/main.dart';
import 'package:wonderkid/career/career_profile.dart';
import 'package:wonderkid/career/career_progression.dart';
import 'package:wonderkid/career/career_save_repository.dart';
import 'package:wonderkid/career/league_progress.dart';
import 'package:wonderkid/career/offer_generator.dart';
import 'package:wonderkid/data/football_repository.dart';
import 'package:wonderkid/match/match_simulation.dart';

CareerProfile _profile({int overall = 80, int age = 19}) => CareerProfile(
  name: 'Test Yildiz',
  nationality: 'Türkiye',
  shirtNumber: 9,
  position: 'ST',
  avatarId: 1,
  age: age,
  overall: overall,
  pace: overall.toDouble(),
  shooting: overall.toDouble(),
  passing: overall.toDouble(),
  dribbling: overall.toDouble(),
  defending: 40,
  physical: overall.toDouble(),
  seed: 4242,
);

ClubOffer _offerFor(FootballDataset dataset, int leagueId, {int rank = 0}) {
  final league = dataset.leagues.firstWhere((item) => item.id == leagueId);
  final clubs = [...league.clubs]..sort((a, b) => b.rating.compareTo(a.rating));
  return ClubOffer(
    club: clubs[rank],
    league: league,
    competitors: const [],
    role: 'Rotasyon',
    contractYears: 1,
    weeklySalaryEuro: 20000,
  );
}

SavedCareer _play(SavedCareer career) {
  final fixture = CareerProgression.fixtureFor(career);
  final match = fixture.matches[career.currentWeek - 1];
  final simulation = CareerMatchEngine.generate(
    profile: career.profile,
    offer: career.offer,
    fixture: match,
    userClubPlayers: const [],
    opponentPlayers: const [],
    form: career.form,
    season: career.season,
  );
  return CareerProgression.applyMatch(career, simulation).career;
}

SavedCareer _playSeason(SavedCareer career) {
  var current = career;
  var guard = 0;
  while (!CareerProgression.isSeasonComplete(current) && guard++ < 80) {
    current = _play(current);
  }
  return current;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FootballDataset dataset;
  setUpAll(() async => dataset = await FootballRepository.load());

  test('every cup has 36 distinct clubs and realistic league quotas', () {
    final fields = EuropeQualifier.fields(
      leagues: dataset.leagues,
      seed: 7,
      season: 1,
    );
    final all = <int>{};
    for (final cup in EuroCup.values) {
      expect(fields[cup], hasLength(36));
      for (final club in fields[cup]!) {
        expect(all.add(club.id), isTrue, reason: '${club.name} iki kupada');
      }
    }
    int count(EuroCup cup, int leagueId) {
      final ids = dataset.leagues
          .firstWhere((league) => league.id == leagueId)
          .clubs
          .map((club) => club.id)
          .toSet();
      return fields[cup]!.where((club) => ids.contains(club.id)).length;
    }

    expect(count(EuroCup.ucl, 13), 4); // Premier League
    expect(count(EuroCup.ucl, 16), 3); // Ligue 1
    expect(count(EuroCup.ucl, 68), 2); // Süper Lig
    expect(count(EuroCup.uel, 68), 1);
    expect(count(EuroCup.uecl, 68), 2);
  });

  test('final league table decides next season qualification', () {
    final league = dataset.leagues.firstWhere((item) => item.id == 68);
    final weakest = [...league.clubs]
      ..sort((a, b) => a.rating.compareTo(b.rating));
    // En zayıf takım ligi birinci bitirdiyse Şampiyonlar Ligi'ne gider.
    final table = [
      weakest.first,
      ...league.clubs.where((club) => club.id != weakest.first.id),
    ];
    final fields = EuropeQualifier.fields(
      leagues: dataset.leagues,
      seed: 7,
      season: 2,
      tables: {68: table},
    );
    expect(EuropeQualifier.cupFor(weakest.first.id, fields), EuroCup.ucl);
    expect(EuropeQualifier.cupFor(table.last.id, fields), isNull);
  });

  test('european nights are interleaved with league weeks', () {
    final profile = _profile();
    final offer = _offerFor(dataset, 13);
    final europe = CareerProgression.europeForNewCareer(
      dataset,
      profile,
      offer,
    );
    expect(europe, isNotNull);
    expect(europe!.cup, EuroCup.ucl);
    final career = SavedCareer(profile: profile, offer: offer, europe: europe);
    final fixture = CareerProgression.fixtureFor(career);
    final euro = fixture.matches.where((match) => match.isEuropean).toList();
    final league = fixture.matches.where((match) => !match.isEuropean);
    expect(euro, hasLength(8));
    expect(league, hasLength(38));
    expect(fixture.matches.first.isEuropean, isFalse);
    expect(euro.map((match) => match.opponent.id).toSet(), hasLength(8));
    for (var index = 0; index < fixture.matches.length; index++) {
      expect(fixture.matches[index].slot, index + 1);
      if (index > 0) {
        expect(
          fixture.matches[index].date.isAfter(fixture.matches[index - 1].date),
          isTrue,
        );
      }
    }
  });

  test('a full season with a cup run is deterministic and consistent', () {
    final profile = _profile(overall: 86);
    final offer = _offerFor(dataset, 53);
    final career = SavedCareer(
      profile: profile,
      offer: offer,
      europe: CareerProgression.europeForNewCareer(dataset, profile, offer),
    );
    final finished = _playSeason(career);
    final again = _playSeason(career);
    expect(CareerProgression.isSeasonComplete(finished), isTrue);
    final campaign = finished.europe!;
    expect(
      campaign.results.where((r) => r.round <= EuroRound.leaguePhase),
      hasLength(8),
    );
    expect(campaign.results.length, again.europe!.results.length);
    // Elemede her maçın bir kazananı olur.
    for (final result in campaign.results) {
      if (EuroRound.isKnockout(result.round)) {
        expect(result.winnerId, isNotNull);
      }
    }
    // Lig maçları tam: her takım 38 maç.
    final table = CareerLeagueSimulator.standings(
      league: offer.league,
      results: finished.matchResults,
    );
    expect(table.every((row) => row.played == 38), isTrue);
    expect(finished.europeStats.appearances, lessThanOrEqualTo(13));

    final simulator = EuropeSimulator(campaign, seed: profile.seed, season: 1);
    expect(simulator.leagueTable().every((row) => row.played == 8), isTrue);
    expect(simulator.champion(), isNotNull);
    final summary = CareerProgression.summarizeSeason(
      finished,
      dataset: dataset,
    );
    expect(summary.europe, isNotNull);
    expect(summary.europe!.won, campaign.wonCup);
    expect(summary.awards, isNotNull);
    expect(summary.awards!.ballonTop, hasLength(3));

    final next = CareerProgression.startNewSeason(
      career: finished,
      summary: summary,
      agedProfile: CareerProgression.ageProfile(finished.profile),
      offer: offer,
      dataset: dataset,
    );
    expect(next.europeStats.appearances, 0);
    expect(next.history.single.euroCup, EuroCup.ucl);
  });

  test('knockout draws are settled on penalties', () {
    final profile = _profile();
    final offer = _offerFor(dataset, 13);
    var campaign = CareerProgression.europeForNewCareer(
      dataset,
      profile,
      offer,
    )!;
    // Lig aşamasını kazanarak bitir.
    final simulator = EuropeSimulator(campaign, seed: profile.seed, season: 1);
    for (final match in simulator.userLeagueMatches()) {
      campaign = campaign.withResult(
        EuroMatchResult(
          round: match.round,
          homeClubId: match.isHome ? offer.club.id : match.opponent.id,
          awayClubId: match.isHome ? match.opponent.id : offer.club.id,
          homeGoals: match.isHome ? 3 : 0,
          awayGoals: match.isHome ? 0 : 3,
        ),
      );
    }
    final afterLeague = EuropeSimulator(
      campaign,
      seed: profile.seed,
      season: 1,
    );
    expect(afterLeague.userLeaguePosition(), lessThanOrEqualTo(8));
    final ties = afterLeague.userKnockoutTies();
    expect(ties.single.round, EuroRound.roundOf16);

    final career = SavedCareer(
      profile: profile,
      offer: offer,
      europe: campaign,
    );
    final fixture = CareerProgression.fixtureFor(career);
    final r16 = fixture.matches.firstWhere(
      (match) => match.week == EuroRound.roundOf16 && match.isEuropean,
    );
    final simulation = CareerMatchEngine.generate(
      profile: profile,
      offer: offer,
      fixture: r16,
      userClubPlayers: const [],
      opponentPlayers: const [],
      form: 6.5,
    );
    final drawn = CareerMatchSimulation(
      fixture: simulation.fixture,
      homeClub: simulation.homeClub,
      awayClub: simulation.awayClub,
      homeGoals: 1,
      awayGoals: 1,
      squadStatus: simulation.squadStatus,
      entryMinute: simulation.entryMinute,
      exitMinute: simulation.exitMinute,
      playerGoals: 0,
      playerAssists: 0,
      playerShots: 0,
      playerShotsOnTarget: 0,
      playerTurnovers: 0,
      playerRating: 7,
      events: const [],
    );
    final outcome = CareerProgression.applyMatch(
      career.copyWith(currentWeek: r16.slot),
      drawn,
    );
    final stored = outcome.career.europe!.resultFor(EuroRound.roundOf16)!;
    expect(stored.penaltyWinnerId, isNotNull);
    expect(stored.penaltyScore, isNotNull);
    expect(outcome.impact.europeValue, contains('pen.'));
  });

  test('save round trip keeps the european campaign', () async {
    final profile = _profile();
    final offer = _offerFor(dataset, 68);
    final career = _play(
      _play(
        SavedCareer(
          profile: profile,
          offer: offer,
          europe: CareerProgression.europeForNewCareer(dataset, profile, offer),
        ),
      ),
    );
    final json = CareerSaveRepository.toJson(career);
    final loaded = await CareerSaveRepository.fromJson(json);
    expect(loaded!.europe!.cup, career.europe!.cup);
    expect(
      loaded.europe!.participants.map((club) => club.id),
      career.europe!.participants.map((club) => club.id),
    );
    expect(
      CareerProgression.fixtureFor(loaded).matches.length,
      CareerProgression.fixtureFor(career).matches.length,
    );
  });

  test('new achievements unlock from match and season events', () {
    expect(careerAchievements.length, greaterThanOrEqualTo(35));
    expect(
      careerAchievements.map((item) => item.id).toSet(),
      hasLength(careerAchievements.length),
    );
    final profile = _profile(overall: 90);
    final offer = _offerFor(dataset, 13);
    final (updated, unlocked) = CareerProgression.checkOverallAchievements(
      SavedCareer(profile: profile, offer: offer),
    );
    expect(updated.achievements, contains('ovr90'));
    expect(unlocked.map((item) => item.id), contains('ovr90'));
  });

  test('a dominant season can win the Ballon d\'Or', () {
    final profile = _profile(overall: 90, age: 21);
    final offer = _offerFor(dataset, 13);
    var stats = const PlayerSeasonStats();
    for (var match = 0; match < 36; match++) {
      stats = stats.addMatch(
        started: true,
        minutesPlayed: 90,
        goals: 1,
        assists: 1,
        rating: 8.4,
      );
    }
    final career = SavedCareer(
      profile: profile,
      offer: offer,
    ).copyWith(seasonStats: stats);
    final awards = CareerProgression.seasonAwards(
      career,
      dataset,
      leaguePosition: 1,
    );
    expect(awards.ballonRank, 1);
    expect(awards.goldenBoot, isTrue);
    expect(awards.goldenBoy, isTrue);
    expect(awards.ballonTop.first.isUser, isTrue);

    final quiet = SavedCareer(profile: _profile(overall: 70), offer: offer);
    final none = CareerProgression.seasonAwards(
      quiet,
      dataset,
      leaguePosition: 12,
    );
    expect(none.ballonRank, greaterThan(30));
    expect(none.goldenBoot, isFalse);
  });

  testWidgets('home shows the cup badge before a european night', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final profile = _profile();
    final offer = _offerFor(dataset, 13);
    var career = SavedCareer(
      profile: profile,
      offer: offer,
      europe: CareerProgression.europeForNewCareer(dataset, profile, offer),
    );
    while (!CareerProgression.fixtureFor(career)
        .matches[career.currentWeek - 1]
        .isEuropean) {
      career = _play(career);
    }
    await tester.binding.setSurfaceSize(const Size(400, 860));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      WonderkidApp(home: CareerDashboardScreen.fromCareer(career)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('nextMatchCupBadge')), findsOneWidget);
    expect(find.text('ŞAMPİYONLAR LİGİ'), findsOneWidget);
    expect(find.text('Lig aşaması 1/8 • 15 Ağu'), findsNothing);
    expect(find.textContaining('Lig aşaması 1/8'), findsOneWidget);
  });
}
