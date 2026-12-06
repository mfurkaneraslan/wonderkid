import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wonderkid/career/career_profile.dart';
import 'package:wonderkid/career/fixture_generator.dart';
import 'package:wonderkid/career/offer_generator.dart';
import 'package:wonderkid/data/football_repository.dart';
import 'package:wonderkid/match/match_simulation.dart';
import 'package:wonderkid/match/match_audio_controller.dart';
import 'package:wonderkid/match/match_simulation_screen.dart';

class _FakeMatchAudioController implements MatchAudioController {
  int entrances = 0;
  int kickoffs = 0;
  int goals = 0;
  int finishes = 0;

  @override
  Future<void> enterMatchDay() async => entrances++;

  @override
  Future<void> playKickoff() async => kickoffs++;

  @override
  Future<void> playGoal() async => goals++;

  @override
  Future<void> playFulltime() async => finishes++;

  @override
  Future<void> dispose() async {}
}

void main() {
  test(
    'match simulation is deterministic and creates a complete scoreline',
    () {
      final profile = CareerProfile.create(
        name: 'Furkan',
        nationality: 'Türkiye',
        shirtNumber: 7,
        position: 'LW',
      );
      const club = CareerClub(
        id: 1,
        name: 'Wonderkid FC',
        rating: 73,
        playerCount: 25,
      );
      const opponent = CareerClub(
        id: 2,
        name: 'Rakip FC',
        rating: 71,
        playerCount: 25,
      );
      const competitor = CareerPlayer(
        id: 10,
        shortName: 'Rakip Oyuncu',
        longName: 'Rakip Oyuncu',
        positions: ['LW'],
        overall: 72,
        potential: 75,
        age: 24,
        clubId: 1,
        clubName: 'Wonderkid FC',
        leagueId: 68,
        nationality: 'Türkiye',
        preferredFoot: 'Right',
        pace: 74,
        shooting: 68,
        passing: 69,
        dribbling: 73,
        defending: 40,
        physical: 65,
        gkDiving: null,
        gkHandling: null,
        gkKicking: null,
        gkPositioning: null,
        gkReflexes: null,
      );
      const league = CareerLeague(
        id: 68,
        name: 'Süper Lig',
        country: 'Türkiye',
        clubs: [club, opponent],
      );
      const offer = ClubOffer(
        club: club,
        league: league,
        competitors: [competitor],
        role: 'Rotasyon',
        contractYears: 1,
        weeklySalaryEuro: 9000,
      );
      final fixture = CareerFixtureMatch(
        week: 1,
        date: DateTime(2026, 8, 8),
        opponent: opponent,
        isHome: true,
        half: 1,
      );

      final first = CareerMatchEngine.generate(
        profile: profile,
        offer: offer,
        fixture: fixture,
        userClubPlayers: const [competitor],
        opponentPlayers: const [],
      );
      final second = CareerMatchEngine.generate(
        profile: profile,
        offer: offer,
        fixture: fixture,
        userClubPlayers: const [competitor],
        opponentPlayers: const [],
      );

      expect(first.homeGoals, second.homeGoals);
      expect(first.awayGoals, second.awayGoals);
      expect(first.squadStatus, second.squadStatus);
      expect(
        first.events.where((event) => event.isGoal).length,
        first.homeGoals + first.awayGoals,
      );
      expect(
        first.events
            .where((event) => event.isGoal)
            .every((event) => event.assist != null && event.assist!.isNotEmpty),
        isTrue,
      );
      expect(first.playerShotsOnTarget, lessThanOrEqualTo(first.playerShots));
      expect(first.playerTurnovers, greaterThanOrEqualTo(0));
      final actions = first.events.where((event) => !event.isGoal);
      expect(actions, isNotEmpty);
      // Oyuncu kendi kendine aksiyona girmez: bütün katkısı karar anlarından.
      final name = profile.name;
      expect(
        first.events.every(
          (event) =>
              event.scorer != name &&
              event.assist != name &&
              !(event.description ?? '').contains(name),
        ),
        isTrue,
      );
      expect(first.playerGoals, 0);
      expect(first.playerShots, 0);
      if (first.minutesPlayed > 0) {
        expect(first.decisionMinutes, isNotEmpty);
        expect(first.decisionMinutes.every(first.isPlayerOnPitch), isTrue);
      }
      expect(
        first.events.map((event) => event.minute),
        orderedEquals([...first.events.map((event) => event.minute)]..sort()),
      );
    },
  );

  testWidgets('match screen shows squad status and starts at zero', (
    tester,
  ) async {
    final audio = _FakeMatchAudioController();
    final profile = CareerProfile.create(
      name: 'Furkan',
      nationality: 'Türkiye',
      shirtNumber: 7,
      position: 'LW',
    );
    const club = CareerClub(
      id: 1,
      name: 'Wonderkid FC',
      rating: 73,
      playerCount: 25,
    );
    const opponent = CareerClub(
      id: 2,
      name: 'Rakip FC',
      rating: 71,
      playerCount: 25,
    );
    final fixture = CareerFixtureMatch(
      week: 1,
      date: DateTime(2026, 8, 8),
      opponent: opponent,
      isHome: true,
      half: 1,
    );
    final simulation = CareerMatchSimulation(
      fixture: fixture,
      homeClub: club,
      awayClub: opponent,
      homeGoals: 1,
      awayGoals: 0,
      events: const [
        CareerMatchEvent(
          minute: 24,
          isHomeGoal: true,
          scorer: 'Furkan',
          assist: 'Piatek',
        ),
        CareerMatchEvent.action(
          minute: 4,
          type: CareerMatchEventType.pass,
          description: 'Furkan ortasını açtı, Piatek vurdu — üstten dışarı!',
        ),
      ],
      squadStatus: PlayerSquadStatus.substitute,
      entryMinute: 3,
      exitMinute: 90,
      playerGoals: 1,
      playerAssists: 0,
      playerShots: 4,
      playerShotsOnTarget: 3,
      playerTurnovers: 6,
      playerRating: 7.8,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: MatchSimulationScreen(
          profile: profile,
          leagueName: 'Süper Lig',
          simulation: simulation,
          audioController: audio,
        ),
      ),
    );

    expect(find.byKey(const Key('matchSimulationScreen')), findsOneWidget);
    expect(find.text('MAÇ GÜNÜ'), findsOneWidget);
    expect(find.text('YEDEK'), findsOneWidget);
    expect(find.textContaining('3. dakikada'), findsNothing);
    expect(find.textContaining('Maça yedek başlayacaksın'), findsOneWidget);
    expect(find.text('0 – 0'), findsOneWidget);
    expect(find.text('MAÇI BAŞLAT'), findsOneWidget);
    expect(audio.entrances, 1);
    expect(audio.kickoffs, 0);

    await tester.tap(find.byKey(const Key('matchPrimaryButton')));
    await tester.pump(const Duration(milliseconds: 280));

    expect(audio.kickoffs, 1);

    expect(find.byKey(const Key('substitutionBanner')), findsOneWidget);
    expect(find.text('OYUNA GİRDİN!'), findsOneWidget);
    expect(find.text('OYUNDA'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 150));
    expect(
      find.text('Furkan ortasını açtı, Piatek vurdu — üstten dışarı!'),
      findsOneWidget,
    );

    for (var tick = 0; tick < 60; tick++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('GOL • Furkan'), findsOneWidget);
    expect(find.text('Asist: Piatek'), findsOneWidget);

    for (var tick = 0; tick < 220; tick++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.byKey(const Key('matchPerformanceSummary')), findsOneWidget);
    expect(find.byKey(const Key('playerMatchRating')), findsOneWidget);
    expect(find.text('GOL'), findsOneWidget);
    expect(find.text('ASİST'), findsOneWidget);
    expect(find.text('ŞUT'), findsOneWidget);
    expect(find.text('İSABETLİ ŞUT'), findsOneWidget);
    expect(find.text('TOP KAYBI'), findsOneWidget);
    expect(find.byKey(const Key('continueAfterMatchButton')), findsOneWidget);
    expect(audio.goals, 1);
    expect(audio.finishes, 1);
  });

  testWidgets('decision moments pause the match until a choice is made', (
    tester,
  ) async {
    final audio = _FakeMatchAudioController();
    final profile = CareerProfile.create(
      name: 'Furkan',
      nationality: 'Türkiye',
      shirtNumber: 9,
      position: 'ST',
    );
    const club = CareerClub(
      id: 1,
      name: 'Wonderkid FC',
      rating: 73,
      playerCount: 25,
    );
    const opponent = CareerClub(
      id: 2,
      name: 'Rakip FC',
      rating: 71,
      playerCount: 25,
    );
    final simulation = CareerMatchSimulation(
      fixture: CareerFixtureMatch(
        week: 2,
        date: DateTime(2026, 8, 15),
        opponent: opponent,
        isHome: true,
        half: 1,
      ),
      homeClub: club,
      awayClub: opponent,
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
      playerRating: 6.6,
      decisionMinutes: const [3],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: MatchSimulationScreen(
          profile: profile,
          leagueName: 'Süper Lig',
          simulation: simulation,
          audioController: audio,
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('matchPrimaryButton')));
    for (var tick = 0; tick < 10; tick++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('decisionPanel')), findsOneWidget);
    expect(find.byKey(const Key('decisionPitch')), findsOneWidget);
    expect(find.byKey(const Key('decisionPlayerMarker')), findsOneWidget);
    String clock() =>
        tester.widget<Text>(find.byKey(const Key('matchMinute'))).data!;
    expect(clock(), "3'");
    // Karar beklenirken maç saati ilerlemez.
    await tester.pump(const Duration(seconds: 2));
    expect(clock(), "3'");

    // Pas: önce kime atılacağı seçilir; sahada arkadaşlar ve rakipler var.
    await tester.tap(find.byKey(const Key('decision_pass')));
    await tester.pump();
    expect(find.byKey(const Key('decisionResult')), findsNothing);
    expect(find.byKey(const Key('decisionPassCancel')), findsOneWidget);
    expect(find.byKey(const Key('decisionMate_3')), findsOneWidget);
    await tester.tap(find.byKey(const Key('decisionPassCancel')));
    await tester.pump();
    expect(find.byKey(const Key('decision_pass')), findsOneWidget);
    await tester.tap(find.byKey(const Key('decision_pass')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('decisionMate_0')));
    await tester.pump();
    expect(find.byKey(const Key('decisionResult')), findsOneWidget);
    // Ver-kaç olursa atak sürer; değilse karar kapanır.
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 1900));
      if (find.byKey(const Key('decisionPanel')).evaluate().isEmpty) break;
      if (find.byKey(const Key('decision_shoot')).evaluate().isNotEmpty) {
        await tester.tap(find.byKey(const Key('decision_shoot')));
        await tester.pump();
      }
    }
    expect(find.byKey(const Key('decisionPanel')), findsNothing);

    await tester.tap(find.byKey(const Key('skipToEndButton')));
    await tester.pump();
    expect(find.byKey(const Key('matchPerformanceSummary')), findsOneWidget);
    expect(audio.finishes, 1);
  });
}
