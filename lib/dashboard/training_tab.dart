part of '../career_dashboard_screen.dart';

class _TrainingTab extends StatelessWidget {
  const _TrainingTab({
    required this.profile,
    required this.trainingsCompletedThisWeek,
    required this.blockedAttributes,
    required this.onStartTraining,
  });

  final CareerProfile profile;
  final int trainingsCompletedThisWeek;
  final Set<String> blockedAttributes;
  final ValueChanged<TrainingAttribute> onStartTraining;

  static const _cards = [
    (TrainingAttribute.pace, Icons.speed_rounded, 'paceTrainingCard'),
    (
      TrainingAttribute.shooting,
      Icons.sports_soccer_rounded,
      'shootingTrainingCard',
    ),
    (TrainingAttribute.passing, Icons.route_rounded, 'passingTrainingCard'),
    (
      TrainingAttribute.dribbling,
      Icons.multiple_stop_rounded,
      'dribblingTrainingCard',
    ),
    (
      TrainingAttribute.defending,
      Icons.shield_outlined,
      'defendingTrainingCard',
    ),
    (
      TrainingAttribute.physical,
      Icons.fitness_center_rounded,
      'physicalTrainingCard',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final remainingTrainings = (2 - trainingsCompletedThisWeek).clamp(0, 2);
    final trainedThisWeek = remainingTrainings == 0;

    return _PageFrame(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          _StatusBanner(
            icon: Icons.bolt_rounded,
            title: 'ANTRENMAN HAKKI',
            value: '$remainingTrainings / 2',
            subtitle: trainedThisWeek
                ? 'Bu haftaki iki antrenmanını tamamladın'
                : 'Bu hafta $remainingTrainings antrenman daha yapabilirsin',
            trailing: _OverallProgressIndicator(
              progress: profile.overallProgress,
            ),
          ),
          const SizedBox(height: 18),
          const _SectionTitle(title: 'ANTRENMANINI SEÇ'),
          const SizedBox(height: 9),
          for (final (attribute, icon, key) in _cards) ...[
            _TrainingCard(
              key: Key(key),
              icon: icon,
              title: CareerProfile.longLabel(
                attribute.name,
                goalkeeper: profile.isGoalkeeper,
              ),
              subtitle: blockedAttributes.contains(attribute.name)
                  ? 'Geçen hafta çalıştın, bu hafta dinlen'
                  : null,
              onTap:
                  trainedThisWeek || blockedAttributes.contains(attribute.name)
                  ? null
                  : () => onStartTraining(attribute),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 10),
          const _SectionTitle(title: 'MEVCUT ÖZELLİKLER'),
          const SizedBox(height: 9),
          _AttributeGrid(profile: profile),
        ],
      ),
    );
  }
}

class _OverallProgressIndicator extends StatelessWidget {
  const _OverallProgressIndicator({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final normalizedProgress = progress.clamp(0.0, 1.0);
    final percentage = (normalizedProgress * 100).floor().clamp(0, 99);
    return SizedBox(
      key: const Key('overallProgressIndicator'),
      width: 68,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: normalizedProgress,
                    strokeWidth: 4,
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                    color: const Color(0xFFC8FF4D),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Text(
                  '%$percentage',
                  key: const Key('overallProgressPercentage'),
                  style: const TextStyle(
                    color: Color(0xFFC8FF4D),
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'SONRAKİ OVR',
            maxLines: 1,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.42),
              fontSize: 7,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrainingCard extends StatelessWidget {
  const _TrainingCard({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled ? 1 : 0.42,
      child: Material(
        color: Colors.white.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC8FF4D).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: const Color(0xFFC8FF4D)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: const TextStyle(color: WK.muted, fontSize: 12),
                        ),
                    ],
                  ),
                ),
                Icon(
                  enabled ? Icons.play_arrow_rounded : Icons.lock_rounded,
                  color: const Color(0xFFC8FF4D),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AttributeGrid extends StatelessWidget {
  const _AttributeGrid({required this.profile});

  final CareerProfile profile;

  @override
  Widget build(BuildContext context) {
    final gk = profile.isGoalkeeper;
    final attributes = [
      for (final key in const [
        'pace',
        'shooting',
        'passing',
        'dribbling',
        'defending',
        'physical',
      ])
        (
          CareerProfile.shortLabel(key, goalkeeper: gk),
          profile.attributeValue(key),
        ),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: attributes.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.7,
      ),
      itemBuilder: (context, index) {
        final attribute = attributes[index];
        return _MetricTile(
          value: formatCareerAttribute(attribute.$2),
          label: attribute.$1,
        );
      },
    );
  }
}
