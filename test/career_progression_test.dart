import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wonderkid/career/career_profile.dart';
import 'package:wonderkid/career/career_progression.dart';
import 'package:wonderkid/career/career_save_repository.dart';
import 'package:wonderkid/career/fixture_generator.dart';
import 'package:wonderkid/career/league_progress.dart';
import 'package:wonderkid/career/offer_generator.dart';
import 'package:wonderkid/career_dashboard_screen.dart';
import 'package:wonderkid/data/football_repository.dart';
import 'package:wonderkid/main.dart';
import 'package:wonderkid/match/match_simulation.dart';
import 'package:wonderkid/season/season_end_screen.dart';
import 'package:wonderkid/settings/app_settings.dart';
import 'package:wonderkid/settings/settings_screen.dart';

const _clubs = [
  CareerClub(id: 1, name: 'Wonderkid FC', rating: 72, playerCount: 25),
  CareerClub(id: 2, name: 'A FC', rating: 70, playerCount: 25),
  CareerClub(id: 3, name: 'B FC', rating: 74, playerCount: 25),
  CareerClub(id: 4, name: 'C FC', rating: 68, playerCount: 25),
  CareerClub(id: 5, name: 'D FC', rating: 71, playerCount: 25),
  CareerClub(id: 6, name: 'E FC', rating: 69, playerCount: 25),
];
const _league = CareerLeague(
  id: 68,
  name: 'Süper Lig',
  country: 'Türkiye',
  clubs: _clubs,
);
const _rival = CareerPlayer(
  id: 901,
  shortName: 'Rakip',
  longName: 'Rakip Oyuncu',
  positions: ['ST'],
  overall: 72,
  potential: 74,
  age: 26,
  clubId: 1,
  clubName: 'Wonderkid FC',
  leagueId: 68,
  nationality: 'Türkiye',
  preferredFoot: 'Right',
  pace: 70,
  shooting: 74,
  passing: 60,
  dribbling: 68,
  defending: 35,
  physical: 70,
  gkDiving: null,
  gkHandling: null,
  gkKicking: null,
  gkPositioning: null,
  gkReflexes: null,
);
const _offer = ClubOffer(
  club: CareerClub(id: 1, name: 'Wonderkid FC', rating: 72, playerCount: 25),
  league: _league,
  competitors: [_rival],
  role: 'Rotasyon',
  contractYears: 1,
  weeklySalaryEuro: 3000,
);

CareerProfile _profile([String position = 'ST']) => CareerProfile.create(
  name: 'Furkan',
  nationality: 'Türkiye',
  shirtNumber: 9,
  position: position,
);

SavedCareer _newCareer() => SavedCareer(
  profile: _profile(),
  offer: _offer,
  seasonGoal: const SeasonGoal(type: 'goals', target: 1),
);

SavedCareer _playWeek(SavedCareer career) {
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
  while (!CareerProgression.isSeasonComplete(current)) {
    current = _playWeek(current);
  }
  return current;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CareerSaveRepository.activeSlot = 0;
    AppSettings.instance.resetForTest();
  });

  group('league schedule', () {
    test('every club meets every other club home and away', () {
      final rounds = LeagueSchedule.rounds(league: _league, seed: 99);
      expect(rounds, hasLength((_clubs.length - 1) * 2));
      for (final round in rounds) {
        final ids = round.expand((pair) => [pair.homeId, pair.awayId]);
        expect(ids.toSet(), hasLength(_clubs.length));
      }
      for (final a in _clubs) {
        for (final b in _clubs) {
          if (a.id == b.id) continue;
          final meetings = rounds
              .expand((round) => round)
              .where((pair) => pair.homeId == a.id && pair.awayId == b.id);
          expect(meetings, hasLength(1), reason: '${a.name} vs ${b.name}');
        }
      }
    });

    test('other league matches follow the schedule', () {
      final career = _newCareer();
      final played = _playWeek(career);
      final rounds = LeagueSchedule.rounds(
        league: _league,
        seed: career.profile.seed,
      );
      final expected = rounds.first
          .map((pair) => '${pair.homeId}-${pair.awayId}')
          .toSet();
      final actual = played.matchResults
          .map((result) => '${result.homeClubId}-${result.awayClubId}')
          .toSet();
      expect(actual, expected);
    });
  });

  group('season flow', () {
    test('the last match ends the season instead of repeating', () {
      final finished = _playSeason(_newCareer());
      final fixture = CareerProgression.fixtureFor(finished);
      expect(finished.currentWeek, fixture.matches.length + 1);
      expect(CareerProgression.isSeasonComplete(finished), isTrue);
      expect(
        finished.matchResults,
        hasLength(fixture.matches.length * _clubs.length ~/ 2),
      );
      final table = CareerLeagueSimulator.standings(
        league: _league,
        results: finished.matchResults,
      );
      expect(
        table.every((row) => row.played == fixture.matches.length),
        isTrue,
      );
    });

    test('salary and form are recorded after each match', () {
      final career = _newCareer();
      final played = _playWeek(career);
      expect(played.shopState.balanceEuro, greaterThanOrEqualTo(3000));
      expect(played.recentForm, hasLength(1));
      expect(played.achievements, isNotEmpty);
    });

    test('a new season ages the player and resets the league', () {
      final finished = _playSeason(_newCareer());
      final summary = CareerProgression.summarizeSeason(finished);
      final aged = CareerProgression.ageProfile(finished.profile);
      final next = CareerProgression.startNewSeason(
        career: finished,
        summary: summary,
        agedProfile: aged,
        offer: CareerOfferEngine.renewal(finished.offer, aged),
      );
      expect(next.season, 2);
      expect(next.seasonYear, 2027);
      expect(next.currentWeek, 1);
      expect(next.matchResults, isEmpty);
      expect(next.profile.age, finished.profile.age + 1);
      expect(next.history.single.season, 1);
      expect(
        next.shopState.balanceEuro,
        finished.shopState.balanceEuro + summary.goalReward,
      );
      final fixture = CareerProgression.fixtureFor(next);
      expect(fixture.seasonYear, 2027);
      expect(fixture.startDate, DateTime(2027, 8, 8));
    });

    test('players over 30 lose pace with age', () {
      final veteran = _profile('LW').withAge(31);
      final older = CareerProgression.ageProfile(veteran);
      expect(older.age, 32);
      expect(older.pace, lessThan(veteran.pace));
    });
  });

  group('match engine', () {
    test('better form raises the starting chance', () {
      final profile = _profile();
      final low = CareerMatchEngine.startingChance(
        profile: profile,
        offer: _offer,
        form: 6.0,
      );
      final high = CareerMatchEngine.startingChance(
        profile: profile,
        offer: _offer,
        form: 8.0,
      );
      expect(high, greaterThan(low));
    });

    test('outcome odds add up to one', () {
      final odds = CareerMatchEngine.outcomeOdds(
        userClub: _clubs[0],
        opponent: _clubs[2],
        isHome: true,
      );
      expect(odds.win + odds.draw + odds.loss, closeTo(1, 1e-9));
      expect(odds.win, greaterThan(0));
    });

    test('a stronger player improves the team expectation', () {
      final impact = CareerMatchEngine.playerImpact(
        profile: _profile().increaseAttributeBy('shooting', 40),
        clubRating: 72,
        minutesShare: 1,
      );
      expect(impact.attack, greaterThan(0));
    });

    test('decisions are deterministic and a goal changes the score', () {
      final profile = _profile();
      final fixture = CareerFixtureMatch(
        week: 3,
        date: DateTime(2026, 8, 22),
        opponent: _clubs[1],
        isHome: true,
        half: 1,
      );
      final simulation = CareerMatchSimulation(
        fixture: fixture,
        homeClub: _clubs[0],
        awayClub: _clubs[1],
        homeGoals: 0,
        awayGoals: 0,
        events: const [],
        squadStatus: PlayerSquadStatus.starting,
        entryMinute: 1,
        exitMinute: 90,
        playerGoals: 0,
        playerAssists: 0,
        playerShots: 0,
        playerShotsOnTarget: 0,
        playerTurnovers: 0,
        playerRating: 6.5,
        decisionMinutes: const [30],
      );
      MatchDecisionResult resolve(MatchDecisionChoice choice) =>
          MatchDecisionEngine.resolve(
            profile: profile,
            simulation: simulation,
            minute: 30,
            choice: choice,
            teammate: 'Arda',
          );
      for (final choice in MatchDecisionChoice.values.take(3)) {
        final first = resolve(choice);
        final second = resolve(choice);
        expect(first.success, second.success);
        expect(first.description, second.description);
      }
      const goal = MatchDecisionResult(
        choice: MatchDecisionChoice.shoot,
        success: true,
        userGoal: true,
        teamGoal: true,
        shot: true,
        description: 'Gol',
      );
      final updated = MatchDecisionEngine.apply(
        simulation: simulation,
        profile: profile,
        minute: 30,
        result: goal,
        teammate: 'Arda',
        opponentScorer: 'Rakip',
      );
      expect(updated.homeGoals, 1);
      expect(updated.playerGoals, 1);
      expect(updated.playerRating, greaterThan(7.5));
      expect(updated.events.single.minute, 31);
    });

    test('decision scenes vary and crowded teammates are harder to reach', () {
      final profile = _profile();
      final simulation = CareerMatchSimulation(
        fixture: CareerFixtureMatch(
          week: 5,
          date: DateTime(2026, 9, 5),
          opponent: _clubs[1],
          isHome: true,
          half: 1,
        ),
        homeClub: _clubs[0],
        awayClub: _clubs[1],
        homeGoals: 0,
        awayGoals: 0,
        events: const [],
        squadStatus: PlayerSquadStatus.starting,
        entryMinute: 1,
        exitMinute: 90,
        playerGoals: 0,
        playerAssists: 0,
        playerShots: 0,
        playerShotsOnTarget: 0,
        playerTurnovers: 0,
        playerRating: 6.5,
        decisionMinutes: const [30],
      );
      final zones = <String>{};
      var crowdedHarder = 0;
      for (var minute = 1; minute <= 90; minute++) {
        final spot = MatchDecisionEngine.startSpot(
          profile: profile,
          simulation: simulation,
          minute: minute,
        );
        zones.add('${(spot.x * 5).floor()}_${(spot.y * 3).floor()}');
        final scene = MatchDecisionEngine.sceneFor(
          profile: profile,
          simulation: simulation,
          minute: minute,
          spot: spot,
        );
        expect(scene.teammates, hasLength(4));
        expect(scene.opponents.length, greaterThanOrEqualTo(5));
        final again = MatchDecisionEngine.sceneFor(
          profile: profile,
          simulation: simulation,
          minute: minute,
          spot: spot,
        );
        expect(again.opponents.first.x, scene.opponents.first.x);
        double chance(int i) => MatchDecisionEngine.passChance(
          profile: profile,
          simulation: simulation,
          spot: spot,
          scene: scene,
          target: i,
        );
        final pressures = [
          for (final mate in scene.teammates) scene.pressureAt(mate.x, mate.y),
        ];
        final mostCrowded = pressures.indexOf(pressures.reduce(max));
        final freest = pressures.indexOf(pressures.reduce(min));
        if (chance(mostCrowded) < chance(freest)) crowdedHarder++;
      }
      expect(zones.length, greaterThanOrEqualTo(5));
      expect(crowdedHarder, greaterThan(70));
    });

    test('a pass to a teammate in front of goal can become an assist', () {
      final profile = _profile();
      var assists = 0;
      var chained = 0;
      var finishes = 0;
      for (var week = 1; week <= 12; week++) {
        final simulation = CareerMatchSimulation(
          fixture: CareerFixtureMatch(
            week: week,
            date: DateTime(2026, 8, 1),
            opponent: _clubs[1],
            isHome: true,
            half: 1,
          ),
          homeClub: _clubs[0],
          awayClub: _clubs[1],
          homeGoals: 0,
          awayGoals: 0,
          events: const [],
          squadStatus: PlayerSquadStatus.starting,
          entryMinute: 1,
          exitMinute: 90,
          playerGoals: 0,
          playerAssists: 0,
          playerShots: 0,
          playerShotsOnTarget: 0,
          playerTurnovers: 0,
          playerRating: 6.5,
          decisionMinutes: const [30],
        );
        for (var minute = 1; minute <= 90; minute++) {
          final spot = MatchDecisionEngine.startSpot(
            profile: profile,
            simulation: simulation,
            minute: minute,
          );
          final scene = MatchDecisionEngine.sceneFor(
            profile: profile,
            simulation: simulation,
            minute: minute,
            spot: spot,
          );
          for (var i = 0; i < scene.teammates.length; i++) {
            final mate = scene.teammates[i];
            final result = MatchDecisionEngine.resolve(
              profile: profile,
              simulation: simulation,
              minute: minute,
              choice: MatchDecisionChoice.pass,
              teammate: 'Arda',
              spot: spot,
              passTarget: i,
            );
            if (!result.success) continue;
            expect(result.description, isNot(contains('yavaşladı')));
            if (result.continues) chained++;
            if (mate.x >= 0.8 && (mate.y - 0.5).abs() < 0.22) {
              finishes++;
              if (result.userAssist) assists++;
              expect(result.continues, isFalse);
            }
          }
        }
      }
      expect(finishes, greaterThan(20));
      expect(assists / finishes, greaterThan(0.25));
      expect(chained, greaterThan(50));
    });

    test('a successful dribble advances the player and chains a decision', () {
      final profile = _profile();
      final fixture = CareerFixtureMatch(
        week: 3,
        date: DateTime(2026, 8, 22),
        opponent: _clubs[1],
        isHome: true,
        half: 1,
      );
      final simulation = CareerMatchSimulation(
        fixture: fixture,
        homeClub: _clubs[0],
        awayClub: _clubs[1],
        homeGoals: 0,
        awayGoals: 0,
        events: const [],
        squadStatus: PlayerSquadStatus.starting,
        entryMinute: 1,
        exitMinute: 90,
        playerGoals: 0,
        playerAssists: 0,
        playerShots: 0,
        playerShotsOnTarget: 0,
        playerTurnovers: 0,
        playerRating: 6.5,
        decisionMinutes: const [30],
      );
      MatchDecisionResult? chained;
      DecisionSpot? start;
      for (var minute = 1; minute <= 90 && chained == null; minute++) {
        final spot = MatchDecisionEngine.startSpot(
          profile: profile,
          simulation: simulation,
          minute: minute,
        );
        final result = MatchDecisionEngine.resolve(
          profile: profile,
          simulation: simulation,
          minute: minute,
          choice: MatchDecisionChoice.dribble,
          teammate: 'Arda',
          spot: spot,
        );
        if (result.continues) {
          chained = result;
          start = spot;
        }
      }
      expect(chained, isNotNull);
      final next = chained!.nextSpot!;
      expect(next.step, start!.step + 1);
      expect(next.x, greaterThan(start.x));
      // Her ilerleme kaleye yaklaştırır; en sonunda kaleciyle karşı karşıya.
      var spot = next;
      for (var i = 0; i < 6 && !spot.oneOnOne; i++) {
        spot = spot.advance(Random(i));
      }
      expect(spot.oneOnOne, isTrue);
      expect(spot.zoneLabel, 'Kaleciyle karşı karşıya');
    });
  });

  group('saving', () {
    test('season state survives a save and load cycle in its slot', () async {
      final dataset = await FootballRepository.load();
      final profile = _profile();
      final offer = CareerOfferEngine.generate(
        dataset: dataset,
        profile: profile,
      ).first;
      final career = SavedCareer(
        profile: profile,
        offer: offer,
        season: 2,
        currentWeek: 5,
        trainedThisWeek: const ['pace'],
        trainedLastWeek: const ['shooting', 'passing'],
        recentForm: const [7.1, null, 6.4],
        seasonStats: const PlayerSeasonStats(appearances: 3, goals: 2),
        achievements: const ['first_goal'],
      );
      await CareerSaveRepository.saveCareer(career, slot: 1);

      final slots = await CareerSaveRepository.loadAll();
      expect(slots[0], isNull);
      expect(slots[2], isNull);
      final loaded = slots[1]!;
      expect(loaded.season, 2);
      expect(loaded.currentWeek, 5);
      expect(loaded.trainedThisWeek, ['pace']);
      expect(loaded.trainedLastWeek, ['shooting', 'passing']);
      expect(loaded.recentForm, [7.1, null, 6.4]);
      expect(loaded.seasonStats.goals, 2);
      expect(loaded.achievements, ['first_goal']);

      final latest = await CareerSaveRepository.load();
      expect(latest?.season, 2);
      expect(CareerSaveRepository.activeSlot, 1);

      await CareerSaveRepository.deleteSlot(1);
      expect(await CareerSaveRepository.loadSlot(1), isNull);
    });

    test('an old save that repeated the final week is repaired', () async {
      final dataset = await FootballRepository.load();
      final profile = _profile();
      final offer = CareerOfferEngine.generate(
        dataset: dataset,
        profile: profile,
      ).first;
      final repeated = {
        'week': 34,
        'homeClubId': offer.club.id,
        'awayClubId': offer.league.clubs.last.id,
        'homeGoals': 1,
        'awayGoals': 0,
      };
      SharedPreferences.setMockInitialValues({
        'wonderkid.saved_career.v1': jsonEncode({
          'version': 1,
          'economyVersion': 2,
          'profile': profile.toJson(),
          'progress': {
            'currentWeek': 34,
            'lastTrainingWeek': 33,
            'lastTrainingAttribute': 'pace',
            'trainingsCompletedThisWeek': 0,
          },
          'shop': {'balanceEuro': 5000, 'categoryLevels': <String, int>{}},
          'matchResults': [repeated, repeated, repeated],
          'offer': {
            'leagueId': offer.league.id,
            'clubId': offer.club.id,
            'competitorIds': offer.competitors.map((p) => p.id).toList(),
            'role': offer.role,
            'contractYears': 1,
            'weeklySalaryEuro': offer.weeklySalaryEuro,
          },
        }),
      });

      final loaded = await CareerSaveRepository.load();
      expect(loaded, isNotNull);
      expect(loaded!.currentWeek, 35);
      expect(loaded.matchResults, hasLength(1));
      expect(loaded.scheduleVersion, 1);
      // Sezon bittiği için eski antrenman haftası artık geride kaldı.
      expect(loaded.trainedLastWeek, isEmpty);
      // Eski kayıt yeni slot anahtarına taşınır.
      expect(await CareerSaveRepository.loadSlot(0), isNotNull);
    });
  });

  group('screens', () {
    testWidgets('a finished season shows the season button', (tester) async {
      final finished = _playSeason(_newCareer());
      await tester.pumpWidget(
        WonderkidApp(home: CareerDashboardScreen.fromCareer(finished)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('seasonCompleteCard')), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('finishSeasonButton')), findsOneWidget);
      expect(find.byKey(const Key('playNextMatchButton')), findsNothing);
    });

    testWidgets('renewing a contract starts the next season', (tester) async {
      final finished = _playSeason(_newCareer());
      SavedCareer? next;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                next = await Navigator.of(context).push<SavedCareer>(
                  MaterialPageRoute(
                    builder: (_) => SeasonEndScreen(
                      career: finished,
                      dataset: FootballDataset(
                        meta: const FootballDatasetMeta(
                          source: 'test',
                          snapshotDate: '2025-09-21',
                          overallBoost: 3,
                          leagueCount: 1,
                          clubCount: 6,
                          playerCount: 1,
                        ),
                        leagues: const [_league],
                        players: const [_rival],
                      ),
                    ),
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('seasonEndScreen')), findsOneWidget);
      expect(find.byKey(const Key('seasonChampion')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('showContractsButton')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('showContractsButton')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('renewContractButton')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(const Key('renewContractButton')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('renewContractButton')));
      await tester.pumpAndSettle();
      expect(next, isNotNull);
      expect(next!.season, 2);
      expect(next!.offer.club.id, 1);
    });

    testWidgets('settings toggle sound and list save slots', (tester) async {
      await tester.runAsync(() async {
        final dataset = await FootballRepository.load();
        final profile = _profile();
        final offer = CareerOfferEngine.generate(
          dataset: dataset,
          profile: profile,
        ).first;
        await CareerSaveRepository.saveCareer(
          SavedCareer(profile: profile, offer: offer),
          slot: 2,
        );
      });
      await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pumpAndSettle();
      expect(AppSettings.instance.soundEnabled, isTrue);
      await tester.tap(find.byKey(const Key('soundSwitch')));
      await tester.pumpAndSettle();
      expect(AppSettings.instance.soundEnabled, isFalse);
      expect(AppSettings.instance.effectiveVolume, 0);
      expect(find.byKey(const Key('deleteSlot_2')), findsOneWidget);
      expect(find.byKey(const Key('deleteSlot_0')), findsNothing);
    });
  });
}
