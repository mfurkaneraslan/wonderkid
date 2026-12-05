part of '../training_game_screen.dart';

class _TrainingStartView extends StatelessWidget {
  const _TrainingStartView({
    required this.info,
    required this.countdownValue,
    required this.onStart,
  });

  final _TrainingInfo info;
  final int? countdownValue;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final countingDown = countdownValue != null;
    return Center(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: countingDown
            ? Text(
                '$countdownValue',
                key: ValueKey('countdown_$countdownValue'),
                style: const TextStyle(
                  color: _TrainingGameScreenState._accent,
                  fontSize: 96,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              )
            : Column(
                key: const Key('trainingReadyView'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 82,
                    height: 82,
                    decoration: BoxDecoration(
                      color: _TrainingGameScreenState._accent.withValues(
                        alpha: 0.12,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      info.icon,
                      size: 42,
                      color: _TrainingGameScreenState._accent,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    '${info.title.toUpperCase()} ANTRENMANI',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      info.instruction,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: 220,
                    height: 54,
                    child: FilledButton.icon(
                      key: const Key('startTrainingButton'),
                      onPressed: onStart,
                      style: FilledButton.styleFrom(
                        backgroundColor: _TrainingGameScreenState._accent,
                        foregroundColor: const Color(0xFF092115),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(17),
                        ),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text(
                        'BAŞLAT',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _LifeLostOverlay extends StatelessWidget {
  const _LifeLostOverlay({super.key, required this.livesLeft});

  final int livesLeft;

  @override
  Widget build(BuildContext context) {
    return AbsorbPointer(
      key: const Key('lifeLossOverlay'),
      child: ColoredBox(
        color: const Color(0xFF071A12).withValues(alpha: 0.88),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 720),
                curve: Curves.easeOutBack,
                builder: (context, value, child) {
                  final shake = sin(value * pi * 7) * (1 - value) * 0.16;
                  return Transform.rotate(
                    angle: shake,
                    child: Transform.scale(
                      scale: 0.45 + (value * 0.75),
                      child: child,
                    ),
                  );
                },
                child: const Icon(
                  Icons.heart_broken_rounded,
                  key: Key('brokenHeartAnimation'),
                  color: Color(0xFFFF5E72),
                  size: 92,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                '$livesLeft CANIN KALDI',
                key: const Key('livesLeftMessage'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BalanceControlButton extends StatelessWidget {
  const _BalanceControlButton({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final bool active;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => onChanged(true),
        onPointerUp: (_) => onChanged(false),
        onPointerCancel: (_) => onChanged(false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          height: 64,
          decoration: BoxDecoration(
            color: active ? const Color(0xFFC8FF4D) : const Color(0xFF123524),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: active ? const Color(0xFFC8FF4D) : Colors.white24,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 30,
                color: active ? const Color(0xFF092115) : Colors.white,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: active ? const Color(0xFF092115) : Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FallingBall extends StatelessWidget {
  const _FallingBall({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: Colors.black54, width: 1.5),
        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 8)],
      ),
      child: Icon(
        Icons.sports_soccer_rounded,
        color: const Color(0xFF092115),
        size: size * 0.88,
      ),
    );
  }
}

class _DefendingPlayerCard extends StatelessWidget {
  const _DefendingPlayerCard({
    required this.width,
    required this.height,
    this.avatarAsset,
  });

  final double width;
  final double height;
  final String? avatarAsset;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFE47A), Color(0xFFC98716), Color(0xFFFFD65A)],
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFFFF1A6), width: 2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFC83D).withValues(alpha: 0.35),
            blurRadius: 16,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: avatarAsset == null
            ? const ColoredBox(
                color: Color(0xFF123524),
                child: Icon(
                  Icons.person_rounded,
                  color: Colors.white,
                  size: 38,
                ),
              )
            : Image.asset(avatarAsset!, fit: BoxFit.cover),
      ),
    );
  }
}

class _ConeMarker extends StatelessWidget {
  const _ConeMarker({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.change_history_rounded,
            color: const Color(0xFFFF9A45),
            size: size,
            shadows: const [Shadow(color: Colors.black54, blurRadius: 7)],
          ),
          Positioned(
            bottom: 5,
            child: Container(
              width: size * 0.7,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFFFC46B),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DribblePlayer extends StatelessWidget {
  const _DribblePlayer({required this.size, this.avatarAsset});

  final double size;
  final String? avatarAsset;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFC8FF4D),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFC8FF4D).withValues(alpha: 0.3),
            blurRadius: 14,
          ),
        ],
      ),
      child: ClipOval(
        child: avatarAsset == null
            ? const ColoredBox(
                color: Color(0xFF123524),
                child: Icon(Icons.person_rounded, color: Colors.white),
              )
            : Image.asset(avatarAsset!, fit: BoxFit.cover),
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({
    required this.result,
    required this.onRetry,
    required this.onFinish,
  });

  final TrainingResult result;
  final VoidCallback onRetry;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('trainingResult'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 118,
          height: 118,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Color(0xFFC8FF4D),
            shape: BoxShape.circle,
          ),
          child: Text(
            result.grade,
            style: const TextStyle(
              color: Color(0xFF092115),
              fontSize: 62,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'ANTRENMAN TAMAMLANDI',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 8),
        Text(
          result.isSuccessful
              ? '${result.score} doğru hamle  •  ${result.attribute.turkishLabel} +${formatCareerAttribute(result.statIncrease)}'
              : '${result.score} doğru hamle  •  Gelişim kazanamadın',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.55),
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          result.isSuccessful
              ? 'Başarılı antrenman!'
              : result.attribute == TrainingAttribute.passing
              ? '3 hakkın da bitti.'
              : 'Süre dolmadan 3 hakkın da bitti.',
          style: TextStyle(
            color: result.isSuccessful
                ? const Color(0xFFC8FF4D)
                : const Color(0xFFFFC46B),
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 38),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: FilledButton(
            key: const Key('finishTrainingButton'),
            onPressed: onFinish,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFC8FF4D),
              foregroundColor: const Color(0xFF092115),
            ),
            child: const Text(
              'ANTRENMANA DÖN',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          key: const Key('retryTrainingButton'),
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('TEKRAR OYNA'),
        ),
      ],
    );
  }
}

class _CounterPill extends StatelessWidget {
  const _CounterPill({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: const Color(0xFFC8FF4D)),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}
