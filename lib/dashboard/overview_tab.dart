part of '../career_dashboard_screen.dart';

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({
    required this.career,
    required this.fixture,
    required this.onOpenFixture,
    required this.onOpenStandings,
    required this.onOpenTraining,
    required this.onOpenSettings,
    required this.onOpenMainMenu,
    required this.onPlayMatch,
    required this.onFinishSeason,
  });

  /// Bu yükseklikten itibaren ana sayfa kaydırmadan ekrana sığdırılır.
  static const fitHeight = 600.0;

  final SavedCareer career;
  final CareerSeasonFixture fixture;
  final VoidCallback onOpenFixture;
  final VoidCallback onOpenStandings;
  final VoidCallback onOpenTraining;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenMainMenu;
  final VoidCallback onPlayMatch;
  final VoidCallback onFinishSeason;

  @override
  Widget build(BuildContext context) {
    final seasonComplete = career.currentWeek > fixture.matches.length;
    final table = CareerLeagueSimulator.standings(
      league: career.offer.league,
      results: career.matchResults,
    );
    final position =
        table.indexWhere((row) => row.club.id == career.offer.club.id) + 1;
    final points = table[position - 1].points;
    final header = _DashboardHeader(
      career: career,
      fixture: fixture,
      onOpenSettings: onOpenSettings,
      onOpenMainMenu: onOpenMainMenu,
    );
    final matchCard = seasonComplete
        ? _SeasonCompleteCard(position: position, points: points)
        : _NextMatchCard(
            career: career,
            fixture: fixture,
            table: table,
            onOpenFixture: onOpenFixture,
          );
    final clubCard = _ClubCard(
      career: career,
      position: position,
      points: points,
      played: table[position - 1].played,
      onTap: onOpenStandings,
    );
    final tiles = IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _WeeklyTrainingTile(career: career, onTap: onOpenTraining),
          ),
          const SizedBox(width: 10),
          Expanded(child: _SeasonGoalStrip(career: career)),
        ],
      ),
    );
    final button = SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton.icon(
        key: Key(seasonComplete ? 'finishSeasonButton' : 'playNextMatchButton'),
        onPressed: seasonComplete ? onFinishSeason : onPlayMatch,
        style: FilledButton.styleFrom(
          backgroundColor: WK.accent,
          foregroundColor: WK.onAccent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        icon: Icon(
          seasonComplete
              ? Icons.emoji_events_rounded
              : Icons.sports_soccer_rounded,
        ),
        label: Text(
          seasonComplete ? 'SEZONU TAMAMLA' : 'MAÇ GÜNÜNE GİT',
          style: WK.display(20, color: WK.onAccent, letterSpacing: 0.5),
        ),
      ),
    );
    const gap = SizedBox(height: 10);
    return _PageFrame(
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxHeight >= fitHeight) {
            // Ekrana sığdır: kalan yükseklik oyuncu kartına gider, buton
            // her zaman alt menünün hemen üstünde durur.
            return Padding(
              key: const Key('overviewFitted'),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Column(
                children: [
                  header,
                  gap,
                  clubCard,
                  gap,
                  Expanded(child: _PlayerHero(career: career, fill: true)),
                  gap,
                  matchCard,
                  gap,
                  tiles,
                  const SizedBox(height: 12),
                  button,
                ],
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            children: [
              header,
              gap,
              clubCard,
              gap,
              _PlayerHero(career: career),
              gap,
              matchCard,
              gap,
              tiles,
              const SizedBox(height: 12),
              button,
            ],
          );
        },
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.career,
    required this.fixture,
    required this.onOpenSettings,
    required this.onOpenMainMenu,
  });

  final SavedCareer career;
  final CareerSeasonFixture fixture;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenMainMenu;

  @override
  Widget build(BuildContext context) {
    final weekIndex = (career.currentWeek - 1).clamp(
      0,
      fixture.matches.length - 1,
    );
    final date = fixture.matches[weekIndex].date;
    // Avrupa maçları hafta içine düşer: başlıkta lig haftası gösterilir.
    final leagueWeek = fixture.matches
        .take(weekIndex + 1)
        .lastWhere(
          (match) => !match.isEuropean,
          orElse: () => fixture.matches.first,
        )
        .week;
    final weekly =
        career.offer.weeklySalaryEuro +
        CareerProgression.sponsorWeekly(career.profile.overall);
    return Row(
      children: [
        IconButton(
          key: const Key('backToMenuButton'),
          tooltip: 'Ana menü',
          onPressed: onOpenMainMenu,
          visualDensity: VisualDensity.compact,
          style: IconButton.styleFrom(
            backgroundColor: WK.surface,
            side: const BorderSide(color: WK.border),
          ),
          icon: const Icon(Icons.home_rounded, color: WK.ink, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _monthYear(date),
                key: const Key('careerDate'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: WK.display(19, height: 1.1),
              ),
              const SizedBox(height: 2),
              Text(
                '${fixture.seasonYear} • $leagueWeek. HAFTA',
                key: const Key('careerWeek'),
                style: WK.body(12, color: WK.accent, weight: FontWeight.w800),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              formatEuro(career.shopState.balanceEuro),
              key: const Key('headerBalance'),
              style: WK.display(20, color: WK.accent, weight: FontWeight.w700),
            ),
            Text(
              '+${formatEuro(weekly)} / hafta',
              style: WK.body(11, color: WK.muted),
            ),
          ],
        ),
        const SizedBox(width: 4),
        IconButton(
          key: const Key('openSettingsButton'),
          tooltip: 'Ayarlar',
          onPressed: onOpenSettings,
          icon: const Icon(Icons.settings_rounded, color: WK.muted),
        ),
      ],
    );
  }
}

const _heroColor = Color(0xFF0F2E20);

class _PlayerHero extends StatelessWidget {
  const _PlayerHero({required this.career, this.fill = false});

  final SavedCareer career;

  /// true ise kart, verilen yüksekliği dolduracak şekilde büyür/küçülür.
  final bool fill;

  @override
  Widget build(BuildContext context) {
    final profile = career.profile;
    final progress = profile.overallProgress.clamp(0.0, 0.99);
    final chance = CareerMatchEngine.startingChance(
      profile: profile,
      offer: career.offer,
      form: career.form,
    );
    final rival = career.offer.competitors.firstOrNull;
    Widget body(double cardWidth) => Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: cardWidth,
          child: FcPlayerCard(profile: profile, backdrop: _heroColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'OVR ${profile.overall + 1}\'e',
                    style: WK.body(12, color: WK.muted),
                  ),
                  const Spacer(),
                  Text(
                    '%${(progress * 100).floor()}',
                    key: const Key('heroOverallProgress'),
                    style: WK.body(
                      12,
                      color: WK.accent,
                      weight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: WK.surfaceLow,
                  color: WK.accent,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Form • ${_formLabel(career.form)}',
                style: WK.body(12, color: WK.muted),
              ),
              const SizedBox(height: 5),
              _FormStrip(ratings: career.recentForm),
              const SizedBox(height: 12),
              Container(
                key: const Key('startingChancePanel'),
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                decoration: BoxDecoration(
                  color: WK.surfaceLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.trending_up_rounded,
                      color: WK.accent,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'İlk 11 şansı %${(chance * 100).round()}',
                            style: WK.body(13, weight: FontWeight.w800),
                          ),
                          Text(
                            rival == null
                                ? 'Pozisyonunda rakip yok'
                                : 'Rakip: ${rival.shortName} (${rival.overall})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: WK.body(11, color: WK.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
    final decoration = BoxDecoration(
      color: _heroColor,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFF1F5239)),
    );
    if (!fill) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: decoration,
        child: body(124),
      );
    }
    return Container(
      key: const Key('playerHero'),
      padding: const EdgeInsets.all(12),
      decoration: decoration,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final byHeight = constraints.maxHeight * 1086 / 1460;
          final maxWidth = constraints.maxWidth * 0.46;
          final cardWidth = byHeight
              .clamp(84.0, maxWidth < 200 ? maxWidth : 200.0)
              .toDouble();
          // Çok kısa ekranlarda içerik taşmak yerine orantılı küçülür.
          return Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: constraints.maxWidth,
                child: body(cardWidth),
              ),
            ),
          );
        },
      ),
    );
  }
}

String _formLabel(double form) {
  if (form >= 7.5) return 'Harika';
  if (form >= 7.0) return 'İyi';
  if (form >= 6.5) return 'Orta';
  return 'Düşük';
}

class _FormStrip extends StatelessWidget {
  const _FormStrip({required this.ratings});

  final List<double?> ratings;

  @override
  Widget build(BuildContext context) {
    final cells = <double?>[...ratings];
    final placeholders = 5 - cells.length;
    return Row(
      key: const Key('formStrip'),
      children: [
        for (var index = 0; index < 5; index++) ...[
          if (index > 0) const SizedBox(width: 4),
          Expanded(
            child: index < placeholders
                ? Container(
                    height: 24,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: WK.border),
                    ),
                  )
                : _FormCell(rating: cells[index - placeholders]),
          ),
        ],
      ],
    );
  }
}

class _FormCell extends StatelessWidget {
  const _FormCell({required this.rating});

  final double? rating;

  @override
  Widget build(BuildContext context) {
    final value = rating;
    final best = value != null && value >= 8;
    return Container(
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: value == null
            ? const Color(0xFF3B2E14)
            : best
            ? WK.accent
            : value >= 7
            ? const Color(0xFF2C6B3F)
            : value >= 6.3
            ? const Color(0xFF1E4A33)
            : const Color(0xFF4A1F2A),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        value == null ? 'Yd' : formatRating(value),
        style: WK.body(
          11,
          weight: FontWeight.w800,
          color: value == null
              ? const Color(0xFFFFD27A)
              : best
              ? WK.onAccent
              : WK.ink,
        ),
      ),
    );
  }
}

class _NextMatchCard extends StatelessWidget {
  const _NextMatchCard({
    required this.career,
    required this.fixture,
    required this.table,
    required this.onOpenFixture,
  });

  final SavedCareer career;
  final CareerSeasonFixture fixture;
  final List<CareerStanding> table;
  final VoidCallback onOpenFixture;

  @override
  Widget build(BuildContext context) {
    final match = fixture.matches[career.currentWeek - 1];
    final club = career.offer.club;
    final homeClub = match.isHome ? club : match.opponent;
    final awayClub = match.isHome ? match.opponent : club;
    final chance = CareerMatchEngine.startingChance(
      profile: career.profile,
      offer: career.offer,
      form: career.form,
    );
    final impact = CareerMatchEngine.playerImpact(
      profile: career.profile,
      clubRating: club.rating,
      minutesShare: chance * 0.95 + (1 - chance) * 0.2,
    );
    final odds = CareerMatchEngine.outcomeOdds(
      userClub: club,
      opponent: match.opponent,
      isHome: match.isHome,
      userAttackBonus: impact.attack,
      userDefenceBonus: impact.defence,
    );
    int positionOf(CareerClub item) =>
        table.indexWhere((row) => row.club.id == item.id) + 1;
    final hasPlayed = career.matchResults.isNotEmpty && !match.isEuropean;
    return Container(
      key: const Key('nextMatchCard'),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: match.cup == null
          ? WK.card(radius: 22)
          : WK.card(
              radius: 22,
              color: Color.alphaBlend(
                cupColor(match.cup!).withValues(alpha: 0.07),
                WK.surface,
              ),
              borderColor: cupColor(match.cup!).withValues(alpha: 0.55),
            ),
      child: Column(
        children: [
          Row(
            children: [
              if (match.cup != null)
                WkCupBadge(
                  key: const Key('nextMatchCupBadge'),
                  cup: match.cup!,
                  size: 11,
                )
              else
                Text(
                  'SIRADAKİ MAÇ',
                  style: WK.display(15, weight: FontWeight.w700),
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  match.cup != null
                      ? '${EuroRound.label(match.week)} • ${match.date.day.toString().padLeft(2, '0')}.${match.date.month.toString().padLeft(2, '0')}'
                      : '${career.offer.league.name} • ${_shortDate(match.date)}',
                  key: const Key('nextMatchCompetition'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WK.body(
                    11,
                    color: match.cup != null ? cupColor(match.cup!) : WK.muted,
                    weight: match.cup != null
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ),
              TextButton(
                key: const Key('openFixtureButton'),
                onPressed: onOpenFixture,
                style: TextButton.styleFrom(
                  foregroundColor: WK.accent,
                  minimumSize: const Size(44, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: const Text(
                  'Fikstür',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _MatchClub(
                  club: homeClub,
                  detail: hasPlayed
                      ? '${homeClub.rating} • ${positionOf(homeClub)}.'
                      : '${homeClub.rating} • Ev sahibi',
                  highlight: homeClub.id == club.id,
                ),
              ),
              Column(
                children: [
                  Icon(
                    match.isHome
                        ? Icons.house_rounded
                        : Icons.flight_takeoff_rounded,
                    size: 16,
                    color: WK.muted,
                  ),
                  Text('VS', style: WK.display(26, color: WK.neutral)),
                ],
              ),
              Expanded(
                child: _MatchClub(
                  club: awayClub,
                  detail: hasPlayed
                      ? '${awayClub.rating} • ${positionOf(awayClub)}.'
                      : '${awayClub.rating} • Deplasman',
                  highlight: awayClub.id == club.id,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            key: const Key('matchOddsBar'),
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 8,
              child: Row(
                children: [
                  Expanded(
                    flex: (odds.win * 1000).round().clamp(1, 1000),
                    child: Container(color: WK.accent),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    flex: (odds.draw * 1000).round().clamp(1, 1000),
                    child: Container(color: WK.neutral),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    flex: (odds.loss * 1000).round().clamp(1, 1000),
                    child: Container(color: WK.danger),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              for (final (label, value, align) in [
                ('Galibiyet', odds.win, Alignment.centerLeft),
                ('Beraberlik', odds.draw, Alignment.center),
                ('Mağlubiyet', odds.loss, Alignment.centerRight),
              ])
                Expanded(
                  child: Align(
                    alignment: align,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$label %${(value * 100).round()}',
                        style: WK.body(11, color: WK.muted),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MatchClub extends StatelessWidget {
  const _MatchClub({
    required this.club,
    required this.detail,
    required this.highlight,
  });

  final CareerClub club;
  final String detail;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        WkClubCrest(clubId: club.id, size: 46, name: club.name),
        const SizedBox(height: 6),
        Text(
          club.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: WK.body(
            13,
            weight: FontWeight.w800,
            color: highlight ? WK.accent : WK.ink,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 2),
        Text(detail, style: WK.body(11, color: WK.muted)),
      ],
    );
  }
}

class _SeasonCompleteCard extends StatelessWidget {
  const _SeasonCompleteCard({required this.position, required this.points});

  final int position;
  final int points;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('seasonCompleteCard'),
      padding: const EdgeInsets.all(16),
      decoration: WK.card(
        color: WK.surfaceHigh,
        borderColor: WK.accent,
        radius: 22,
      ),
      child: Row(
        children: [
          const Icon(Icons.emoji_events_rounded, color: WK.gold, size: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sezon bitti', style: WK.display(22)),
                Text(
                  'Ligi $position. sırada, $points puanla tamamladın. '
                  'Sezon özetini gör ve yeni sözleşmeni seç.',
                  style: WK.body(13, color: WK.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyTrainingTile extends StatelessWidget {
  const _WeeklyTrainingTile({required this.career, required this.onTap});

  final SavedCareer career;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final done = career.trainedThisWeek;
    final goalkeeper = career.profile.isGoalkeeper;
    return Material(
      color: WK.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: const Key('weeklyTrainingTile'),
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: WK.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Haftalık antrenman', style: WK.body(12, color: WK.muted)),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var index = 0; index < 2; index++) ...[
                    if (index > 0) const SizedBox(width: 6),
                    Expanded(
                      child: Container(
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: index < done.length ? WK.accent : null,
                          borderRadius: BorderRadius.circular(9),
                          border: index < done.length
                              ? null
                              : Border.all(color: WK.borderStrong),
                        ),
                        child: Text(
                          index < done.length
                              ? CareerProfile.shortLabel(
                                  done[index],
                                  goalkeeper: goalkeeper,
                                )
                              : 'Boş',
                          style: WK.body(
                            11,
                            weight: FontWeight.w800,
                            color: index < done.length ? WK.onAccent : WK.muted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Takım kartı: kulüp, lig sırası, puan ve son 5 maçın sonucu.
class _ClubCard extends StatelessWidget {
  const _ClubCard({
    required this.career,
    required this.position,
    required this.points,
    required this.played,
    required this.onTap,
  });

  final SavedCareer career;
  final int position;
  final int points;
  final int played;
  final VoidCallback onTap;

  /// Son 5 maç, eskiden yeniye: 'G', 'B' ya da 'M'.
  List<String> _lastFive() {
    final clubId = career.offer.club.id;
    final games =
        career.matchResults
            .where((r) => r.homeClubId == clubId || r.awayClubId == clubId)
            .toList()
          ..sort((a, b) => a.week.compareTo(b.week));
    return [
      for (final r in games.skip(max(0, games.length - 5)))
        () {
          final home = r.homeClubId == clubId;
          final scored = home ? r.homeGoals : r.awayGoals;
          final conceded = home ? r.awayGoals : r.homeGoals;
          return scored > conceded
              ? 'G'
              : scored == conceded
              ? 'B'
              : 'M';
        }(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final form = _lastFive();
    return Material(
      color: WK.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: const Key('leaguePositionTile'),
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: WK.border),
          ),
          child: Row(
            children: [
              WkClubCrest(clubId: career.offer.club.id, size: 42),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      career.offer.club.name,
                      key: const Key('clubCardName'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WK.display(16, height: 1.1),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        for (var i = 0; i < 5; i++) ...[
                          if (i > 0) const SizedBox(width: 4),
                          _FormBadge(result: i < form.length ? form[i] : null),
                        ],
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Son 5 maç',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: WK.body(10.5, color: WK.muted),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$position.',
                    key: const Key('clubCardPosition'),
                    style: WK.display(28, color: WK.accent, height: 1),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$points puan',
                    style: WK.body(
                      11,
                      color: WK.muted,
                      weight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 2),
              const Icon(Icons.chevron_right_rounded, color: WK.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _FormBadge extends StatelessWidget {
  const _FormBadge({required this.result});

  final String? result;

  @override
  Widget build(BuildContext context) {
    final color = switch (result) {
      'G' => WK.accent,
      'B' => const Color(0xFFB9C4BD),
      'M' => WK.danger,
      _ => null,
    };
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
        border: color == null ? Border.all(color: WK.borderStrong) : null,
      ),
      child: result == null
          ? null
          : Text(result!, style: WK.display(11, color: WK.onAccent, height: 1)),
    );
  }
}

class _SeasonGoalStrip extends StatelessWidget {
  const _SeasonGoalStrip({required this.career});

  final SavedCareer career;

  @override
  Widget build(BuildContext context) {
    final goal = career.activeSeasonGoal;
    final progress = goal.progress(career.seasonStats);
    final ratio = (progress / goal.target).clamp(0.0, 1.0);
    final met = goal.isMet(career.seasonStats);
    return Container(
      key: const Key('seasonGoalStrip'),
      padding: const EdgeInsets.all(12),
      decoration: WK.card(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                met ? Icons.verified_rounded : Icons.flag_rounded,
                color: WK.gold,
                size: 15,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Sezon hedefi',
                  style: WK.body(12, color: WK.muted),
                ),
              ),
              Text(
                '$progress/${goal.target}',
                style: WK.display(15, color: WK.gold),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            goal.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: WK.body(13, weight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: WK.surfaceLow,
              color: WK.gold,
            ),
          ),
        ],
      ),
    );
  }
}
