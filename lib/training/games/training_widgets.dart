part of '../training_game_screen.dart';

class _TrainingStartView extends StatelessWidget {
  const _TrainingStartView({
    required this.info,
    required this.attribute,
    required this.currentStat,
    required this.countdownValue,
    required this.onStart,
  });

  final _TrainingInfo info;
  final TrainingAttribute attribute;
  final double currentStat;
  final int? countdownValue;
  final VoidCallback onStart;

  List<(IconData, String)> get _rules => [
    attribute == TrainingAttribute.passing
        ? (Icons.all_inclusive_rounded, 'Süre yok')
        : (Icons.timer_outlined, '20 saniye'),
    (Icons.favorite_rounded, '3 can'),
    switch (attribute) {
      TrainingAttribute.shooting => (Icons.flag_rounded, '8 isabet'),
      TrainingAttribute.passing => (Icons.flag_rounded, '4 desen'),
      TrainingAttribute.physical => (Icons.flag_rounded, 'Dengede kal'),
      _ => (Icons.stars_rounded, 'Puan topla'),
    },
  ];

  @override
  Widget build(BuildContext context) {
    final countingDown = countdownValue != null;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: countingDown
          ? Center(
              key: ValueKey('countdownStage_$countdownValue'),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 1.6, end: 1),
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutBack,
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Container(
                  width: 170,
                  height: 170,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: WK.accent, width: 4),
                    boxShadow: [
                      BoxShadow(
                        color: WK.accent.withValues(alpha: 0.35),
                        blurRadius: 40,
                      ),
                    ],
                  ),
                  child: Text(
                    '$countdownValue',
                    key: ValueKey('countdown_$countdownValue'),
                    style: WK.display(110, color: WK.accent, height: 1),
                  ),
                ),
              ),
            )
          : Column(
              key: const Key('trainingReadyView'),
              children: [
                Expanded(
                  child: _Arena(
                    radius: 26,
                    stripes: 10,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  WK.bg.withValues(alpha: 0.92),
                                ],
                                stops: const [0.25, 1],
                              ),
                            ),
                          ),
                        ),
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(22),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 96,
                                  height: 96,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: WK.bg.withValues(alpha: 0.6),
                                    border: Border.all(
                                      color: WK.accent,
                                      width: 2.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: WK.accent.withValues(alpha: 0.4),
                                        blurRadius: 30,
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    info.icon,
                                    size: 48,
                                    color: WK.accent,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  info.title.toUpperCase(),
                                  style: WK.display(44, height: 1),
                                ),
                                Text(
                                  'ANTRENMANI',
                                  style: WK.display(
                                    18,
                                    color: WK.accent,
                                    letterSpacing: 3,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  info.instruction,
                                  textAlign: TextAlign.center,
                                  style: WK.body(
                                    14,
                                    color: WK.ink,
                                    weight: FontWeight.w600,
                                    height: 1.4,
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
                const SizedBox(height: 14),
                Row(
                  children: [
                    for (final (icon, label) in _rules) ...[
                      if (label != _rules.first.$2) const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: WK.card(radius: 14),
                          child: Column(
                            children: [
                              Icon(icon, size: 18, color: WK.accent),
                              const SizedBox(height: 4),
                              Text(
                                label,
                                style: WK.body(12, weight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Mevcut ${attribute.turkishLabel.toLowerCase()} değerin: '
                  '${currentStat.floor()} • Yüksek değer daha zor antrenman demek.',
                  textAlign: TextAlign.center,
                  style: WK.body(11, color: WK.muted),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: FilledButton.icon(
                    key: const Key('startTrainingButton'),
                    onPressed: onStart,
                    style: FilledButton.styleFrom(
                      backgroundColor: WK.accent,
                      foregroundColor: WK.onAccent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 26),
                    label: Text(
                      'BAŞLAT',
                      style: WK.display(22, color: WK.onAccent),
                    ),
                  ),
                ),
              ],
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
        color: WK.bg.withValues(alpha: 0.88),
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
                style: WK.display(30, letterSpacing: 1),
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
            color: active ? WK.accent : WK.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: active ? WK.accent : WK.borderStrong),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: WK.accent.withValues(alpha: 0.4),
                      blurRadius: 16,
                    ),
                  ]
                : null,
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
                style: WK.display(16, color: active ? WK.onAccent : WK.ink),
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
  Widget build(BuildContext context) => _FootballBall(size: size);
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
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: const CustomPaint(painter: _ConePainter()),
  );
}

class _DribblePlayer extends StatelessWidget {
  const _DribblePlayer({required this.size, this.avatarAsset});

  final double size;
  final String? avatarAsset;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: WK.accent,
              boxShadow: [
                BoxShadow(
                  color: WK.accent.withValues(alpha: 0.45),
                  blurRadius: 16,
                ),
                const BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: ClipOval(
              child: avatarAsset == null
                  ? const ColoredBox(
                      color: WK.surfaceHigh,
                      child: Icon(Icons.person_rounded, color: Colors.white),
                    )
                  : Image.asset(avatarAsset!, fit: BoxFit.cover),
            ),
          ),
          Positioned(
            top: -size * 0.22,
            left: size * 0.34,
            child: _FootballBall(size: size * 0.32),
          ),
        ],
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
    final success = result.isSuccessful;
    final tone = success ? WK.accent : WK.gold;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(child: _content(success, tone)),
        ),
      ),
    );
  }

  Widget _content(bool success, Color tone) {
    return Column(
      key: const Key('trainingResult'),
      children: [
        const Spacer(),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.3, end: 1),
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeOutBack,
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: Container(
            width: 140,
            height: 140,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [tone, Color.lerp(tone, WK.bg, 0.25)!],
              ),
              boxShadow: [
                BoxShadow(color: tone.withValues(alpha: 0.45), blurRadius: 40),
              ],
            ),
            child: Text(
              result.grade,
              style: WK.display(84, color: WK.onAccent, height: 1),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text('ANTRENMAN TAMAMLANDI', style: WK.display(28)),
        const SizedBox(height: 6),
        Text(
          success
              ? 'Başarılı antrenman!'
              : result.attribute == TrainingAttribute.passing
              ? '3 hakkın da bitti.'
              : 'Süre dolmadan 3 hakkın da bitti.',
          style: WK.body(14, color: tone, weight: FontWeight.w800),
        ),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: WK.card(radius: 18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('SKOR', style: WK.body(11, color: WK.muted)),
                    Text('${result.score} doğru hamle', style: WK.display(24)),
                  ],
                ),
              ),
              Container(width: 1, height: 40, color: WK.border),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('GELİŞİM', style: WK.body(11, color: WK.muted)),
                    Text(
                      success
                          ? '${result.attribute.turkishLabel} +${formatCareerAttribute(result.statIncrease)}'
                          : 'Gelişim kazanamadın',
                      style: WK.display(
                        26,
                        color: success ? WK.accent : WK.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          height: 58,
          child: FilledButton(
            key: const Key('finishTrainingButton'),
            onPressed: onFinish,
            style: FilledButton.styleFrom(
              backgroundColor: WK.accent,
              foregroundColor: WK.onAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: Text(
              'ANTRENMANA DÖN',
              style: WK.display(21, color: WK.onAccent),
            ),
          ),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          key: const Key('retryTrainingButton'),
          onPressed: onRetry,
          style: TextButton.styleFrom(foregroundColor: WK.ink),
          icon: const Icon(Icons.refresh_rounded),
          label: Text('TEKRAR OYNA', style: WK.display(17)),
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
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: WK.card(radius: 12),
      child: Row(
        children: [
          Icon(icon, size: 17, color: WK.accent),
          const SizedBox(width: 6),
          Text(text, style: WK.display(18, letterSpacing: 0.4)),
        ],
      ),
    );
  }
}
