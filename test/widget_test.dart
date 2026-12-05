import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wonderkid/career/career_save_repository.dart';
import 'package:wonderkid/career/league_progress.dart';
import 'package:wonderkid/create_career_screen.dart';
import 'package:wonderkid/career/career_profile.dart';
import 'package:wonderkid/career/offer_generator.dart';
import 'package:wonderkid/career_dashboard_screen.dart';
import 'package:wonderkid/data/football_repository.dart';
import 'package:wonderkid/main.dart';

const _topCompetitor = CareerPlayer(
  id: 10,
  shortName: 'Top Rakip',
  longName: 'Top Rakip',
  positions: ['ST'],
  overall: 77,
  potential: 77,
  age: 25,
  clubId: 1,
  clubName: 'Wonderkid FC',
  leagueId: 68,
  nationality: 'Türkiye',
  preferredFoot: 'Right',
  pace: 70,
  shooting: 75,
  passing: 65,
  dribbling: 70,
  defending: 40,
  physical: 72,
  gkDiving: null,
  gkHandling: null,
  gkKicking: null,
  gkPositioning: null,
  gkReflexes: null,
);

const _lowerCompetitor = CareerPlayer(
  id: 11,
  shortName: 'Alt Rakip',
  longName: 'Alt Rakip',
  positions: ['ST'],
  overall: 66,
  potential: 70,
  age: 22,
  clubId: 1,
  clubName: 'Wonderkid FC',
  leagueId: 68,
  nationality: 'Türkiye',
  preferredFoot: 'Left',
  pace: 65,
  shooting: 66,
  passing: 60,
  dribbling: 64,
  defending: 35,
  physical: 63,
  gkDiving: null,
  gkHandling: null,
  gkKicking: null,
  gkPositioning: null,
  gkReflexes: null,
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('home screen shows the Wonderkid menu', (tester) async {
    await tester.pumpWidget(const WonderkidApp());
    await tester.pumpAndSettle();

    expect(find.text('WONDERKID'), findsOneWidget);
    expect(find.text('YENİ KARİYER'), findsOneWidget);
    expect(find.text('AYARLAR'), findsOneWidget);
    expect(find.text('KARİYERE DEVAM ET'), findsNothing);
  });

  testWidgets('continue button appears when a save exists', (tester) async {
    final profile = CareerProfile.create(
      name: 'Furkan Eraslan',
      nationality: 'Türkiye',
      shirtNumber: 7,
      position: 'ST',
    );
    const club = CareerClub(
      id: 1,
      name: 'Wonderkid FC',
      rating: 72,
      playerCount: 25,
    );
    const opponent = CareerClub(
      id: 2,
      name: 'Rakip FC',
      rating: 70,
      playerCount: 25,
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
      competitors: [],
      role: 'Rotasyon',
      contractYears: 1,
      weeklySalaryEuro: 9000,
    );
    await tester.pumpWidget(
      WonderkidApp(
        home: HomeScreen(
          initialCareer: SavedCareer(profile: profile, offer: offer),
        ),
      ),
    );

    expect(find.text('KARİYERE DEVAM ET'), findsOneWidget);
    await tester.tap(find.text('KARİYERE DEVAM ET'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('careerDashboard')), findsOneWidget);
  });

  testWidgets('new career opens player creation screen', (tester) async {
    await tester.pumpWidget(const WonderkidApp());

    await tester.tap(find.text('YENİ KARİYER'));
    await tester.pumpAndSettle();

    expect(find.text('OYUNCUNU OLUŞTUR'), findsNothing);
    expect(find.text('Ad'), findsOneWidget);
    expect(find.text('Uyruk'), findsOneWidget);
    expect(find.text('Forma No'), findsOneWidget);
    expect(find.text('OYUNCU ADI'), findsNothing);
    expect(find.byKey(const Key('playerNameField')), findsOneWidget);
    expect(find.byKey(const Key('nationalityField')), findsOneWidget);
    expect(find.byKey(const Key('shirtNumberField')), findsOneWidget);
    expect(find.byType(CreateCareerScreen), findsOneWidget);
  });

  testWidgets('shirt number selector offers numbers from 1 to 99', (
    tester,
  ) async {
    await tester.pumpWidget(const WonderkidApp(home: CreateCareerScreen()));

    await tester.tap(find.byKey(const Key('shirtNumberField')));
    await tester.pumpAndSettle();

    expect(find.text('1'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('99'),
      500,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('99'), findsOneWidget);
  });

  testWidgets('third avatar is default and all six can be selected', (
    tester,
  ) async {
    await tester.pumpWidget(const WonderkidApp(home: CreateCareerScreen()));

    expect(find.byKey(const Key('selectedAvatar_3')), findsOneWidget);
    await tester.tap(find.byKey(const Key('avatarSelector')));
    await tester.pumpAndSettle();

    for (var avatarId = 1; avatarId <= 6; avatarId++) {
      expect(find.byKey(Key('avatarOption_$avatarId')), findsOneWidget);
    }

    await tester.tap(find.byKey(const Key('avatarOption_5')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('selectedAvatar_5')), findsOneWidget);
  });

  testWidgets('pitch contains and highlights every requested position', (
    tester,
  ) async {
    await tester.pumpWidget(const WonderkidApp(home: CreateCareerScreen()));

    const positions = [
      'GK',
      'LB',
      'CB',
      'RB',
      'CDM',
      'CM',
      'CAM',
      'LM',
      'RM',
      'RW',
      'LW',
      'ST',
    ];

    for (final position in positions) {
      expect(find.byKey(Key('position_$position')), findsOneWidget);
    }

    final striker = find.byKey(const Key('position_ST'));
    await tester.ensureVisible(striker);
    await tester.tap(striker);
    await tester.pumpAndSettle();

    expect(find.text('ST'), findsNWidgets(2));
  });

  testWidgets('completed player is confirmed before club offers', (
    tester,
  ) async {
    await tester.pumpWidget(const WonderkidApp(home: CreateCareerScreen()));

    await tester.enterText(
      find.byKey(const Key('playerNameField')),
      'Furkan Eraslan',
    );
    await tester.tap(find.byKey(const Key('nationalityField')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Türkiye').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shirtNumberField')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1').last);
    await tester.pumpAndSettle();
    final striker = find.byKey(const Key('position_ST'));
    await tester.ensureVisible(striker);
    await tester.tap(striker);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('continueButton')));
    await tester.pumpAndSettle();

    expect(find.text('OYUNCUNU ONAYLA'), findsOneWidget);
    expect(find.byKey(const Key('fcPlayerCard')), findsOneWidget);
    expect(find.byKey(const Key('cardOverall')), findsOneWidget);
    expect(find.byKey(const Key('cardPosition')), findsOneWidget);
    expect(find.text('HIZ'), findsOneWidget);
    expect(find.text('ŞUT'), findsOneWidget);
    expect(find.text('PAS'), findsOneWidget);
    expect(find.text('SÜR'), findsOneWidget);
    expect(find.text('SAV'), findsOneWidget);
    expect(find.text('FİZ'), findsOneWidget);

    await tester.tap(find.byKey(const Key('confirmPlayerButton')));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pumpAndSettle();

    expect(find.text('KULÜP TEKLİFLERİ'), findsOneWidget);
    expect(find.text('3 kulüp seni kadrosuna katmak istiyor.'), findsOneWidget);
    expect(find.textContaining('forma rekabetini'), findsNothing);
    expect(find.text('1 yıl'), findsNWidgets(3));
    expect(find.textContaining('/ hafta'), findsNWidgets(3));
    expect(find.byKey(const Key('backFromOffersButton')), findsOneWidget);
    expect(find.byKey(const Key('acceptOfferButton')), findsOneWidget);

    await tester.tap(find.byKey(const Key('backFromOffersButton')));
    await tester.pumpAndSettle();
    expect(find.byType(CreateCareerScreen), findsOneWidget);
  });

  testWidgets('career dashboard switches between all four tabs', (
    tester,
  ) async {
    final profile = CareerProfile.create(
      name: 'Furkan Eraslan',
      nationality: 'Türkiye',
      shirtNumber: 7,
      position: 'ST',
    ).increaseAttribute('shooting');
    const club = CareerClub(
      id: 1,
      name: 'Wonderkid FC',
      rating: 72,
      playerCount: 25,
    );
    const opponent = CareerClub(
      id: 2,
      name: 'Rakip FC',
      rating: 71,
      playerCount: 25,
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
      competitors: [_topCompetitor, _lowerCompetitor],
      role: 'Rotasyon',
      contractYears: 1,
      weeklySalaryEuro: 9000,
    );

    await tester.pumpWidget(
      WonderkidApp(
        home: CareerDashboardScreen(
          profile: profile,
          offer: offer,
          currentWeek: 2,
          matchResults: const [
            CareerLeagueMatchResult(
              week: 1,
              homeClubId: 1,
              awayClubId: 2,
              homeGoals: 1,
              awayGoals: 0,
            ),
          ],
        ),
      ),
    );

    expect(find.byKey(const Key('careerDashboard')), findsOneWidget);
    expect(find.text('KARİYER MERKEZİ'), findsNothing);
    expect(find.text('AĞUSTOS 2026'), findsOneWidget);
    expect(find.text('2026 • 2. HAFTA'), findsOneWidget);
    expect(find.byKey(const Key('fcPlayerCard')), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('SIRADAKİ MAÇ'), findsOneWidget);
    expect(find.text('İLK ANTRENMANINA ÇIK'), findsNothing);
    expect(find.text('OYUNCU ÖZELLİKLERİ'), findsNothing);
    expect(find.byKey(const Key('playNextMatchButton')), findsOneWidget);

    await tester.tap(find.byKey(const Key('playNextMatchButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('skipTrainingDialog')), findsOneWidget);
    expect(
      find.text('Bu haftaki antrenmanı atlamak mı istiyorsun?'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('goToTrainingButton')));
    await tester.pumpAndSettle();
    expect(find.text('ANTRENMANINI SEÇ'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dashboardTab')));
    await tester.pumpAndSettle();

    final fixtureButton = find.byKey(const Key('openFixtureButton'));
    await tester.ensureVisible(fixtureButton);
    await tester.pumpAndSettle();
    await tester.tap(fixtureButton);
    await tester.pumpAndSettle();
    expect(find.text('İLK YARI'), findsNothing);
    expect(find.text('İKİNCİ YARI'), findsNothing);
    expect(find.byIcon(Icons.home_rounded), findsOneWidget);
    expect(find.byIcon(Icons.flight_rounded), findsOneWidget);
    expect(find.text('Ev sahibi'), findsNothing);
    expect(find.text('Deplasman'), findsNothing);
    expect(find.byKey(const Key('fixtureResult_1')), findsOneWidget);
    expect(find.text('1 - 0'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('trainingTab')));
    await tester.pumpAndSettle();
    expect(find.text('ANTRENMANINI SEÇ'), findsOneWidget);
    expect(find.byKey(const Key('overallProgressIndicator')), findsOneWidget);
    expect(find.byKey(const Key('overallProgressPercentage')), findsOneWidget);
    expect(find.text('%27'), findsOneWidget);
    expect(find.text('SONRAKİ OVR'), findsOneWidget);
    expect(find.byKey(const Key('paceTrainingCard')), findsOneWidget);
    expect(find.byKey(const Key('shootingTrainingCard')), findsOneWidget);
    expect(find.byKey(const Key('passingTrainingCard')), findsOneWidget);
    expect(find.byKey(const Key('dribblingTrainingCard')), findsOneWidget);
    expect(find.byKey(const Key('defendingTrainingCard')), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -420));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('physicalTrainingCard')), findsOneWidget);

    await tester.tap(find.byKey(const Key('teamTab')));
    await tester.pumpAndSettle();
    expect(find.text('FORMA REKABETİ'), findsOneWidget);
    expect(find.text('KADRO ROLÜ'), findsNothing);
    expect(find.text('Rotasyon'), findsNothing);
    expect(find.byKey(const Key('teamFixtureButton')), findsOneWidget);
    expect(find.byKey(const Key('standingsButton')), findsOneWidget);
    final topY = tester.getTopLeft(find.text('Top Rakip')).dy;
    final userY = tester.getTopLeft(find.textContaining('(Sen)')).dy;
    final lowerY = tester.getTopLeft(find.text('Alt Rakip')).dy;
    expect(topY, lessThan(userY));
    expect(userY, lessThan(lowerY));

    await tester.tap(find.byKey(const Key('standingsButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('standingsSheet')), findsOneWidget);
    expect(find.text('PUAN DURUMU'), findsNWidgets(2));
    expect(
      find.descendant(
        of: find.byKey(const Key('standing_1')),
        matching: find.text('3'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('teamFixtureButton')));
    await tester.pumpAndSettle();
    expect(find.text('2026/27 FİKSTÜRÜ'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('shopTab')));
    await tester.pumpAndSettle();
    expect(find.text('KATEGORİLER'), findsOneWidget);
    expect(find.byKey(const Key('shopCategory_vehicles')), findsOneWidget);
    expect(find.byKey(const Key('shopCategory_homes')), findsOneWidget);
    expect(find.byKey(const Key('shopCategory_technology')), findsOneWidget);
    expect(find.byKey(const Key('shopCategory_skills')), findsOneWidget);
    expect(find.byKey(const Key('shopCategory_defense')), findsOneWidget);
    expect(find.text('Şehir Otomobili'), findsOneWidget);
    expect(find.text('€0'), findsOneWidget);
    expect(find.text('€36.000'), findsOneWidget);
    expect(find.text('YETERSİZ'), findsWidgets);
    await tester.drag(find.byType(ListView).last, const Offset(0, -140));
    await tester.pumpAndSettle();
    expect(find.text('Sportif Hatchback'), findsOneWidget);
    expect(find.text('+0 HIZ'), findsOneWidget);
    for (var scroll = 0; scroll < 4; scroll++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    expect(find.text('Özel Hypercar'), findsOneWidget);
    expect(find.text('€900.000'), findsOneWidget);
    for (var scroll = 0; scroll < 4; scroll++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, 300));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byKey(const Key('shopCategory_homes')));
    await tester.pumpAndSettle();
    expect(find.text('Stüdyo Daire'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -140));
    await tester.pumpAndSettle();
    expect(find.text('Şehir Dairesi'), findsOneWidget);
    expect(find.text('+0 FİZ'), findsOneWidget);
  });

  testWidgets('two trainings can be completed each week', (tester) async {
    final profile = CareerProfile.create(
      name: 'Furkan Eraslan',
      nationality: 'Türkiye',
      shirtNumber: 7,
      position: 'ST',
    );
    const club = CareerClub(
      id: 1,
      name: 'Wonderkid FC',
      rating: 72,
      playerCount: 25,
    );
    const opponent = CareerClub(
      id: 2,
      name: 'Rakip FC',
      rating: 71,
      playerCount: 25,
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
      competitors: [_topCompetitor, _lowerCompetitor],
      role: 'Rotasyon',
      contractYears: 1,
      weeklySalaryEuro: 9000,
    );

    await tester.pumpWidget(
      WonderkidApp(
        home: CareerDashboardScreen(
          profile: profile,
          offer: offer,
          currentWeek: 2,
          lastTrainingWeek: 2,
          lastTrainingAttribute: 'shooting',
          trainingsCompletedThisWeek: 2,
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('trainingTab')));
    await tester.pumpAndSettle();

    expect(find.text('0 / 2'), findsOneWidget);
    expect(find.text('Bu haftaki iki antrenmanını tamamladın'), findsOneWidget);
    final paceInkWell = find.descendant(
      of: find.byKey(const Key('paceTrainingCard')),
      matching: find.byType(InkWell),
    );
    expect(tester.widget<InkWell>(paceInkWell).onTap, isNull);
  });

  testWidgets('dashboard fits a phone screen and returns to the main menu', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final profile = CareerProfile.create(
      name: 'Furkan Eraslan',
      nationality: 'Türkiye',
      shirtNumber: 7,
      position: 'ST',
    );
    const club = CareerClub(
      id: 1,
      name: 'Wonderkid FC',
      rating: 72,
      playerCount: 25,
    );
    const opponent = CareerClub(
      id: 2,
      name: 'Rakip FC',
      rating: 71,
      playerCount: 25,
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
      competitors: [_topCompetitor, _lowerCompetitor],
      role: 'Rotasyon',
      contractYears: 1,
      weeklySalaryEuro: 9000,
    );
    await tester.pumpWidget(
      WonderkidApp(
        home: CareerDashboardScreen(profile: profile, offer: offer),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('overviewFitted')), findsOneWidget);
    final button = tester.getRect(find.byKey(const Key('playNextMatchButton')));
    expect(button.bottom, lessThanOrEqualTo(844));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('backToMenuButton')));
    await tester.pumpAndSettle();
    expect(find.text('YENİ KARİYER'), findsOneWidget);
    expect(find.byKey(const Key('careerDashboard')), findsNothing);
  });
}
