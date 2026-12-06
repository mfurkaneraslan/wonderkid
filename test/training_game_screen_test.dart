import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wonderkid/training/training_game_screen.dart';

Future<List<Offset>> _passingPatternCenters(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 2900));
  await tester.pump();
  final centers = <Offset>[];
  for (var step = 0; step < 9; step++) {
    final finder = find.byKey(Key('passingPatternStep$step'));
    if (finder.evaluate().isEmpty) break;
    centers.add(tester.getCenter(finder));
  }
  return centers;
}

Future<void> _drawPassingPattern(
  WidgetTester tester,
  List<Offset> centers,
) async {
  final gesture = await tester.startGesture(centers.first);
  for (final center in centers.skip(1)) {
    await gesture.moveTo(center);
    await tester.pump(const Duration(milliseconds: 40));
  }
  await gesture.up();
  await tester.pump();
}

/// Nişangah kalecinin uzağında ve kale içindeyken kilitler, sonra gücü
/// yeşil bölgede durdurur.
Future<void> _aimAndShoot(WidgetTester tester) async {
  final goal = tester.getRect(find.byKey(const Key('shootingGoal')));
  for (var step = 0; step < 600; step++) {
    final aim = tester.getCenter(find.byKey(const Key('shootingAim')));
    final rel = (aim.dx - goal.left) / goal.width;
    if (rel > 0.08 && rel < 0.92 && (rel - 0.5).abs() > 0.26) break;
    await tester.pump(const Duration(milliseconds: 16));
  }
  await tester.tap(find.byKey(const Key('shootingSwipeArea')));
  await tester.pump();
  for (var step = 0; step < 600; step++) {
    final sweet = tester.getRect(
      find.byKey(const Key('shootingPowerSweetSpot')),
    );
    final marker = tester.getCenter(
      find.byKey(const Key('shootingPowerMarker')),
    );
    if (marker.dx > sweet.left + 4 && marker.dx < sweet.right - 4) break;
    await tester.pump(const Duration(milliseconds: 16));
  }
  await tester.tap(find.byKey(const Key('shootingSwipeArea')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
}

Future<void> _scoreGoal(WidgetTester tester) async {
  await _aimAndShoot(tester);
  await tester.pump(const Duration(milliseconds: 800));
  await tester.pump();
}

Future<void> _startTraining(WidgetTester tester) async {
  expect(find.byKey(const Key('trainingReadyView')), findsOneWidget);
  await tester.tap(find.byKey(const Key('startTrainingButton')));
  await tester.pump();
  expect(find.byKey(const ValueKey('countdown_3')), findsOneWidget);
  await tester.pump(const Duration(seconds: 1));
  expect(find.byKey(const ValueKey('countdown_2')), findsOneWidget);
  await tester.pump(const Duration(seconds: 1));
  expect(find.byKey(const ValueKey('countdown_1')), findsOneWidget);
  await tester.pump(const Duration(seconds: 1));
  await tester.pump();
  expect(find.byKey(const Key('startTrainingButton')), findsNothing);
}

void main() {
  testWidgets('leaving an active training warns and consumes the attempt', (
    tester,
  ) async {
    TrainingResult? returnedResult;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              key: const Key('openTraining'),
              onPressed: () async {
                returnedResult = await Navigator.of(context)
                    .push<TrainingResult>(
                      MaterialPageRoute(
                        builder: (_) => const TrainingGameScreen(
                          attribute: TrainingAttribute.pace,
                        ),
                      ),
                    );
              },
              child: const Text('OPEN'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('openTraining')));
    await tester.pumpAndSettle();
    await _startTraining(tester);

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byKey(const Key('leaveTrainingDialog')), findsOneWidget);
    expect(
      find.text('Geri dönersen bu antrenman hakkını kaybedeceksin.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('continueTrainingButton')));
    await tester.pump();
    expect(find.byKey(const Key('leaveTrainingDialog')), findsNothing);
    expect(find.byKey(const Key('trainingGameScreen')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.tap(find.byKey(const Key('leaveTrainingButton')));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('openTraining')), findsOneWidget);
    expect(returnedResult?.wasAbandoned, isTrue);
    expect(returnedResult?.isSuccessful, isFalse);
  });

  testWidgets('every attribute opens its own training game', (tester) async {
    for (final attribute in TrainingAttribute.values) {
      await tester.pumpWidget(
        MaterialApp(home: TrainingGameScreen(attribute: attribute)),
      );

      expect(find.byKey(const Key('trainingGameScreen')), findsOneWidget);
      expect(find.byKey(const Key('trainingTimer')), findsNothing);
      expect(find.byKey(const Key('trainingLives')), findsNothing);
      await _startTraining(tester);
      if (attribute == TrainingAttribute.shooting) {
        expect(find.byKey(const Key('shootingStatus')), findsOneWidget);
        expect(find.byKey(const Key('trainingTimer')), findsNothing);
      } else if (attribute == TrainingAttribute.passing) {
        expect(find.byKey(const Key('passingStatus')), findsOneWidget);
        expect(find.byKey(const Key('trainingTimer')), findsNothing);
        expect(find.text('20 sn'), findsNothing);
      } else {
        expect(find.byKey(const Key('trainingTimer')), findsOneWidget);
        expect(find.text('20 sn'), findsOneWidget);
      }
      expect(find.byKey(const Key('trainingLives')), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });

  testWidgets('shooting finishes successfully after six goals', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TrainingGameScreen(attribute: TrainingAttribute.shooting),
      ),
    );
    await _startTraining(tester);

    for (var shot = 0; shot < 6; shot++) {
      await _scoreGoal(tester);
    }

    expect(find.byKey(const Key('trainingResult')), findsOneWidget);
    expect(find.text('ANTRENMAN TAMAMLANDI'), findsOneWidget);
    expect(find.byKey(const Key('retryTrainingButton')), findsNothing);
    expect(find.byKey(const Key('finishTrainingButton')), findsOneWidget);
    expect(find.text('Başarılı antrenman!'), findsOneWidget);
    expect(find.textContaining('6 doğru hamle'), findsOneWidget);
  });

  testWidgets('successful training shows the tiered stat reward', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TrainingGameScreen(
          attribute: TrainingAttribute.pace,
          statIncrease: 0.5,
        ),
      ),
    );
    await _startTraining(tester);

    for (var index = 0; index < 200; index++) {
      final activeTarget = find
          .byWidgetPredicate(
            (widget) =>
                widget.key is ValueKey<String> &&
                (widget.key! as ValueKey<String>).value.startsWith(
                  'paceActiveTarget',
                ),
          )
          .first;
      await tester.tap(activeTarget);
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump();

    expect(find.text('Başarılı antrenman!'), findsOneWidget);
    expect(find.textContaining('Hız +0,5'), findsOneWidget);
  });

  testWidgets('score does not grant a reward when all three lives are lost', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TrainingGameScreen(attribute: TrainingAttribute.pace),
      ),
    );
    await _startTraining(tester);

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith('paceTarget'),
      ),
      findsNWidgets(9),
    );

    for (final livesLeft in [2, 1, 0]) {
      await tester.pump(const Duration(milliseconds: 1300));
      expect(find.byKey(const Key('lifeLossOverlay')), findsOneWidget);
      expect(find.text('$livesLeft CANIN KALDI'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
    }

    expect(find.text('Süre dolmadan 3 hakkın da bitti.'), findsOneWidget);
    expect(find.textContaining('Gelişim kazanamadın'), findsOneWidget);
  });

  testWidgets('pace lights the next target halfway through the window', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TrainingGameScreen(attribute: TrainingAttribute.pace),
      ),
    );
    await _startTraining(tester);

    Finder activeTargets() => find.byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith(
            'paceActiveTarget',
          ),
    );

    expect(activeTargets(), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 610));
    expect(activeTargets(), findsNWidgets(2));
  });

  testWidgets('higher pace stat shortens the reaction window', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TrainingGameScreen(
          attribute: TrainingAttribute.pace,
          currentStat: 40,
        ),
      ),
    );
    await _startTraining(tester);
    await tester.pump(const Duration(milliseconds: 950));
    expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(3));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      const MaterialApp(
        home: TrainingGameScreen(
          attribute: TrainingAttribute.pace,
          currentStat: 90,
        ),
      ),
    );
    await _startTraining(tester);
    await tester.pump(const Duration(milliseconds: 950));
    expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(2));
  });

  testWidgets('shooting scores with good aim and power', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TrainingGameScreen(attribute: TrainingAttribute.shooting),
      ),
    );
    await _startTraining(tester);

    expect(find.byKey(const Key('shootingGoal')), findsOneWidget);
    expect(find.byKey(const Key('shootingBall')), findsOneWidget);
    expect(find.byKey(const Key('shootingAim')), findsOneWidget);
    expect(find.byKey(const Key('trainingTimer')), findsNothing);
    await _aimAndShoot(tester);

    final feedback = find.byKey(const Key('shotFeedback'));
    expect(feedback, findsOneWidget);
    expect(tester.widget<Text>(feedback).data, contains('GOL'));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    expect(find.text('1/6'), findsOneWidget);
    expect(find.byKey(const Key('shootingAim')), findsOneWidget);
  });

  testWidgets('shooting asks for power after the aim is locked', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TrainingGameScreen(attribute: TrainingAttribute.shooting),
      ),
    );
    await _startTraining(tester);

    expect(find.byKey(const Key('shootingPowerBar')), findsNothing);
    await tester.tap(find.byKey(const Key('shootingSwipeArea')));
    await tester.pump();
    expect(find.byKey(const Key('shootingPowerBar')), findsOneWidget);
    expect(find.text('0/6'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(3));
  });

  testWidgets('shooting loses a life when the shot is too weak', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TrainingGameScreen(attribute: TrainingAttribute.shooting),
      ),
    );
    await _startTraining(tester);

    await tester.tap(find.byKey(const Key('shootingSwipeArea')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('shootingSwipeArea')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('ZAYIF ŞUT, KALECİ TUTTU'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(2));
    expect(find.text('2 CANIN KALDI'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.byKey(const Key('lifeLossOverlay')), findsNothing);
    expect(find.byKey(const Key('shootingAim')), findsOneWidget);
  });

  testWidgets('shooting has no time limit', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TrainingGameScreen(attribute: TrainingAttribute.shooting),
      ),
    );
    await _startTraining(tester);
    await tester.pump(const Duration(seconds: 30));
    expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(3));
    expect(find.byKey(const Key('trainingResult')), findsNothing);
  });

  testWidgets('higher shooting stat narrows the power sweet spot', (
    tester,
  ) async {
    Future<double> sweetWidth(double stat) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        MaterialApp(
          home: TrainingGameScreen(
            attribute: TrainingAttribute.shooting,
            currentStat: stat,
          ),
        ),
      );
      await _startTraining(tester);
      await tester.tap(find.byKey(const Key('shootingSwipeArea')));
      await tester.pump();
      return tester
          .getSize(find.byKey(const Key('shootingPowerSweetSpot')))
          .width;
    }

    final easy = await sweetWidth(40);
    final hard = await sweetWidth(90);
    expect(hard, lessThan(easy));
  });

  testWidgets('passing has no timer and completes after four patterns', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TrainingGameScreen(attribute: TrainingAttribute.passing),
      ),
    );
    await _startTraining(tester);

    expect(find.text('DESENİ İZLE'), findsOneWidget);
    expect(find.byKey(const Key('trainingTimer')), findsNothing);
    await tester.pump(const Duration(seconds: 30));
    await tester.pump();
    expect(find.byKey(const Key('trainingResult')), findsNothing);
    expect(find.text('SIRA SENDE'), findsOneWidget);

    for (var round = 0; round < 4; round++) {
      final centers = await _passingPatternCenters(tester);
      expect(centers.length, 6 + round);
      expect(find.text('SIRA SENDE'), findsOneWidget);
      await _drawPassingPattern(tester, centers);
    }

    expect(find.byKey(const Key('trainingResult')), findsOneWidget);
    expect(find.text('Başarılı antrenman!'), findsOneWidget);
    expect(find.textContaining('4 doğru hamle'), findsOneWidget);
  });

  testWidgets('passing loses a life for an incomplete pattern', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TrainingGameScreen(attribute: TrainingAttribute.passing),
      ),
    );
    await _startTraining(tester);

    for (var attempt = 0; attempt < 3; attempt++) {
      final centers = await _passingPatternCenters(tester);
      expect(centers.length, 6);
      await _drawPassingPattern(tester, centers.take(2).toList());
      expect(find.byKey(const Key('lifeLossOverlay')), findsOneWidget);
      expect(find.text('${2 - attempt} CANIN KALDI'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
    }

    expect(find.byKey(const Key('trainingResult')), findsOneWidget);
    expect(find.text('3 hakkın da bitti.'), findsOneWidget);
    expect(find.textContaining('Gelişim kazanamadın'), findsOneWidget);
  });

  testWidgets('higher passing stat previews the pattern faster', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TrainingGameScreen(
          attribute: TrainingAttribute.passing,
          currentStat: 40,
        ),
      ),
    );
    await _startTraining(tester);
    await tester.pump(const Duration(milliseconds: 2400));
    expect(find.text('DESENİ İZLE'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      const MaterialApp(
        home: TrainingGameScreen(
          attribute: TrainingAttribute.passing,
          currentStat: 90,
        ),
      ),
    );
    await _startTraining(tester);
    await tester.pump(const Duration(milliseconds: 2400));
    expect(find.text('SIRA SENDE'), findsOneWidget);
  });

  testWidgets('physical training uses left and right balance controls', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TrainingGameScreen(attribute: TrainingAttribute.physical),
      ),
    );
    await _startTraining(tester);

    final board = find.byKey(const Key('physicalBalanceBoard'));
    final indicator = find.byKey(const Key('physicalIndicator'));
    final left = find.byKey(const Key('physicalLeftButton'));
    final right = find.byKey(const Key('physicalRightButton'));
    expect(board, findsOneWidget);
    expect(indicator, findsOneWidget);
    expect(left, findsOneWidget);
    expect(right, findsOneWidget);
    expect(find.byKey(const Key('physicalStopButton')), findsNothing);

    final initialPosition = tester.getCenter(indicator).dx;
    final leftGesture = await tester.startGesture(tester.getCenter(left));
    await tester.pump(const Duration(milliseconds: 220));
    await leftGesture.up();
    await tester.pump();
    expect(tester.getCenter(indicator).dx, isNot(initialPosition));

    final rightGesture = await tester.startGesture(tester.getCenter(right));
    await tester.pump(const Duration(milliseconds: 220));
    await rightGesture.up();
    await tester.pump();
    expect(find.byKey(const Key('trainingGameScreen')), findsOneWidget);
  });

  testWidgets('physical balance fails without player input', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TrainingGameScreen(attribute: TrainingAttribute.physical),
      ),
    );
    await _startTraining(tester);

    await tester.pump(const Duration(seconds: 20));
    await tester.pump();

    expect(find.byKey(const Key('trainingResult')), findsOneWidget);
    expect(find.textContaining('Gelişim kazanamadın'), findsOneWidget);
  });

  testWidgets('defending card catches falling balls by dragging', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TrainingGameScreen(attribute: TrainingAttribute.defending),
      ),
    );
    await _startTraining(tester);

    final dragArea = find.byKey(const Key('defendingDragArea'));
    final card = find.byKey(const Key('defendingPlayerCard'));
    final firstBall = find.byKey(const Key('defendingBall0'));
    expect(dragArea, findsOneWidget);
    expect(card, findsOneWidget);
    expect(firstBall, findsOneWidget);
    expect(find.byKey(const Key('defendingLeftButton')), findsNothing);
    expect(find.byKey(const Key('defendingRightButton')), findsNothing);

    final before = tester.getCenter(card).dx;
    final ballX = tester.getCenter(firstBall).dx;
    for (var adjustment = 0; adjustment < 3; adjustment++) {
      final remaining = ballX - tester.getCenter(card).dx;
      await tester.drag(dragArea, Offset(remaining, 0));
      await tester.pump();
    }
    expect(tester.getCenter(card).dx, isNot(before));
    expect(tester.getCenter(card).dx, closeTo(ballX, 6));

    for (var frame = 0; frame < 45; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final scoreText = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('trainingScore')),
        matching: find.byType(Text),
      ),
    );
    expect(int.parse(scoreText.data!), greaterThan(0));
  });

  testWidgets('dribbling player follows horizontal drag without lane taps', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TrainingGameScreen(attribute: TrainingAttribute.dribbling),
      ),
    );
    await _startTraining(tester);

    final player = find.byKey(const Key('dribblingPlayer'));
    final before = tester.getCenter(player).dx;
    await tester.drag(
      find.byKey(const Key('dribblingDragArea')),
      const Offset(90, 0),
    );
    await tester.pump(const Duration(milliseconds: 50));
    final after = tester.getCenter(player).dx;

    expect(after, greaterThan(before));
    expect(find.byKey(const Key('dribblingLane0')), findsNothing);
  });
}
