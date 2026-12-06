part of '../career_dashboard_screen.dart';

class _TeamTab extends StatelessWidget {
  const _TeamTab({
    required this.career,
    required this.onOpenFixture,
    required this.onOpenStandings,
  });

  final SavedCareer career;
  final VoidCallback onOpenFixture;
  final VoidCallback onOpenStandings;

  @override
  Widget build(BuildContext context) {
    final profile = career.profile;
    final offer = career.offer;
    final competition =
        <({String name, String position, int overall, bool isUser})>[
          (
            name: profile.name,
            position: profile.position,
            overall: profile.overall,
            isUser: true,
          ),
          ...offer.competitors.map(
            (player) => (
              name: player.shortName,
              position: player.positions.first,
              overall: player.overall,
              isUser: false,
            ),
          ),
        ]..sort((a, b) {
          final overallOrder = b.overall.compareTo(a.overall);
          if (overallOrder != 0) return overallOrder;
          return a.name.compareTo(b.name);
        });
    final chance = CareerMatchEngine.startingChance(
      profile: profile,
      offer: offer,
      form: career.form,
    );
    final stats = career.seasonStats;

    return _PageFrame(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          _ClubHeader(offer: offer),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _TeamActionButton(
                  key: const Key('teamFixtureButton'),
                  icon: Icons.calendar_month_rounded,
                  label: 'FİKSTÜR',
                  onTap: onOpenFixture,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TeamActionButton(
                  key: const Key('standingsButton'),
                  icon: Icons.leaderboard_rounded,
                  label: 'PUAN DURUMU',
                  onTap: onOpenStandings,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const _SectionTitle(title: 'FORMA REKABETİ'),
          const SizedBox(height: 9),
          for (var index = 0; index < competition.length; index++) ...[
            if (index > 0) const SizedBox(height: 7),
            _SquadPlayerRow(
              name: competition[index].name,
              position: competition[index].position,
              overall: competition[index].overall,
              isUser: competition[index].isUser,
            ),
          ],
          const SizedBox(height: 12),
          _InfoPanel(
            icon: Icons.info_outline_rounded,
            text:
                'İlk 11 şansın şu an %${(chance * 100).round()}. '
                'OVR farkı ve son 5 maçtaki formun (${formatRating(career.form)}) belirler. '
                'İyi maçlar şansını artırır.',
          ),
          const SizedBox(height: 18),
          _SectionTitle(
            title:
                '${career.seasonYear}/${(career.seasonYear + 1) % 100} SEZONU',
          ),
          const SizedBox(height: 9),
          GridView.count(
            key: const Key('seasonStatsGrid'),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1.7,
            children: [
              _MetricTile(value: '${stats.appearances}', label: 'MAÇ'),
              _MetricTile(value: '${stats.starts}', label: 'İLK 11'),
              _MetricTile(
                value: stats.averageRating == null
                    ? '—'
                    : formatRating(stats.averageRating!),
                label: 'ORT. PUAN',
              ),
              if (profile.isGoalkeeper)
                _MetricTile(value: '${stats.saves}', label: 'KURTARIŞ')
              else
                _MetricTile(value: '${stats.goals}', label: 'GOL'),
              _MetricTile(value: '${stats.assists}', label: 'ASİST'),
              _MetricTile(value: '${stats.minutes}', label: 'DAKİKA'),
            ],
          ),
          const SizedBox(height: 18),
          _SectionTitle(
            title:
                'BAŞARIMLAR ${career.achievements.length}/${careerAchievements.length}',
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in careerAchievements)
                _AchievementChip(
                  achievement: item,
                  unlocked: career.achievements.contains(item.id),
                ),
            ],
          ),
          if (career.history.isNotEmpty) ...[
            const SizedBox(height: 18),
            const _SectionTitle(title: 'KARİYER GEÇMİŞİ'),
            const SizedBox(height: 9),
            for (final record in career.history.reversed) ...[
              _HistoryRow(record: record, goalkeeper: profile.isGoalkeeper),
              const SizedBox(height: 7),
            ],
          ],
        ],
      ),
    );
  }
}

class _AchievementChip extends StatelessWidget {
  const _AchievementChip({required this.achievement, required this.unlocked});

  final CareerAchievement achievement;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final legendary = achievement.legendary;
    const purple = Color(0xFFC9A5FF);
    final tone = legendary ? purple : WK.gold;
    return Tooltip(
      message: achievement.description,
      triggerMode: TooltipTriggerMode.tap,
      child: Container(
        key: Key('achievement_${achievement.id}'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: unlocked ? tone.withValues(alpha: 0.14) : WK.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: unlocked
                ? tone.withValues(alpha: 0.7)
                : legendary
                ? purple.withValues(alpha: 0.3)
                : WK.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              unlocked
                  ? (legendary
                        ? Icons.workspace_premium_rounded
                        : Icons.emoji_events_rounded)
                  : Icons.lock_outline_rounded,
              size: 15,
              color: unlocked ? tone : WK.neutral,
            ),
            const SizedBox(width: 6),
            Text(
              achievement.title,
              style: WK.body(
                12,
                weight: FontWeight.w700,
                color: unlocked ? WK.ink : WK.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.record, required this.goalkeeper});

  final SeasonRecord record;
  final bool goalkeeper;

  @override
  Widget build(BuildContext context) {
    final stats = record.stats;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: WK.card(radius: 16),
      child: Row(
        children: [
          WkClubCrest(clubId: record.clubId, size: 34),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${record.seasonYear}/${(record.seasonYear + 1) % 100} • ${record.clubName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WK.body(13, weight: FontWeight.w800),
                ),
                Text(
                  '${record.leaguePosition}. sıra • ${stats.appearances} maç • '
                  '${goalkeeper ? '${stats.saves} kurtarış' : '${stats.goals} gol'} • ${stats.assists} asist',
                  style: WK.body(12, color: WK.muted),
                ),
                if (record.euroCup != null || record.ballonRank != null)
                  Text(
                    [
                      if (record.euroCup != null)
                        '${record.euroCup!.short}: ${record.euroStage ?? '-'}',
                      if (record.ballonRank != null)
                        'Ballon d\'Or ${record.ballonRank}.',
                      if (record.goldenBoot) 'Gol kralı',
                    ].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WK.body(
                      12,
                      color: record.euroWon || record.ballonRank == 1
                          ? WK.gold
                          : WK.muted,
                      weight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
          if (record.champion)
            const Icon(Icons.emoji_events_rounded, color: WK.gold),
          const SizedBox(width: 6),
          Text('${record.overallAtEnd}', style: WK.display(22)),
        ],
      ),
    );
  }
}

class _ClubHeader extends StatelessWidget {
  const _ClubHeader({required this.offer});

  final ClubOffer offer;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        children: [
          _ClubLogo(club: offer.club, size: 54),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  offer.club.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${offer.league.country} • ${offer.league.name}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.48),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFC8FF4D),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${offer.club.rating}',
              style: const TextStyle(
                color: Color(0xFF092115),
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TeamActionButton extends StatelessWidget {
  const _TeamActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.055),
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: const Color(0xFFC8FF4D), size: 19),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                color: const Color(0xFFC8FF4D),
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.38),
              fontSize: 8,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

class _SquadPlayerRow extends StatelessWidget {
  const _SquadPlayerRow({
    required this.name,
    required this.position,
    required this.overall,
    this.isUser = false,
  });

  final String name;
  final String position;
  final int overall;
  final bool isUser;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: isUser
            ? const Color(0xFFC8FF4D).withValues(alpha: 0.1)
            : Colors.white.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: isUser
              ? const Color(0xFFC8FF4D)
              : Colors.white.withValues(alpha: 0.07),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              position,
              style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isUser ? '$name  (Sen)' : name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
          Text(
            '$overall',
            style: const TextStyle(
              color: Color(0xFFC8FF4D),
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
