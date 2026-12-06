part of '../career_dashboard_screen.dart';

class _FixtureSheet extends StatelessWidget {
  const _FixtureSheet({
    required this.fixture,
    required this.league,
    required this.selectedClub,
    required this.results,
    this.europe,
  });

  final CareerSeasonFixture fixture;
  final CareerLeague league;
  final CareerClub selectedClub;
  final List<CareerLeagueMatchResult> results;
  final EuropeCampaign? europe;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.84,
        child: Column(
          children: [
            const SizedBox(height: 9),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${fixture.seasonYear}/${(fixture.seasonYear + 1) % 100} FİKSTÜRÜ',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          europe == null
                              ? '${league.name} • ${fixture.matches.length} maç'
                              : '${league.name} + ${europe!.cup.title} • ${fixture.matches.length} maç',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.42),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
            Expanded(
              child: _FixtureList(
                matches: fixture.matches,
                selectedClub: selectedClub,
                results: results,
                europe: europe,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FixtureList extends StatelessWidget {
  const _FixtureList({
    required this.matches,
    required this.selectedClub,
    required this.results,
    this.europe,
  });

  final List<CareerFixtureMatch> matches;
  final CareerClub selectedClub;
  final List<CareerLeagueMatchResult> results;
  final EuropeCampaign? europe;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: matches.length,
      separatorBuilder: (_, _) => const SizedBox(height: 7),
      itemBuilder: (context, index) {
        final match = matches[index];
        final cup = match.cup;
        final cupColor_ = cup == null ? null : cupColor(cup);
        final result = cup != null
            ? europe?.resultFor(match.week)?.toLeagueResult()
            : results
                  .where(
                    (item) =>
                        item.week == match.week &&
                        ((item.homeClubId == selectedClub.id &&
                                item.awayClubId == match.opponent.id) ||
                            (item.awayClubId == selectedClub.id &&
                                item.homeClubId == match.opponent.id)),
                  )
                  .firstOrNull;
        return Container(
          key: Key('fixtureRow_${match.slot}'),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: cupColor_ == null
                ? Colors.white.withValues(alpha: 0.045)
                : cupColor_.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: cupColor_ == null
                  ? Colors.white.withValues(alpha: 0.07)
                  : cupColor_.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 44,
                child: cup == null
                    ? Column(
                        children: [
                          Text(
                            '${match.week}',
                            style: const TextStyle(
                              color: Color(0xFFC8FF4D),
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            'HAFTA',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.3),
                              fontSize: 6,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.star_rounded,
                                size: 11,
                                color: cupColor_,
                              ),
                              Text(
                                cup.short,
                                style: WK.display(13, color: cupColor_!),
                              ),
                            ],
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              EuroRound.shortLabel(match.week),
                              style: TextStyle(
                                color: cupColor_.withValues(alpha: 0.8),
                                fontSize: 7,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
              const SizedBox(width: 8),
              _ClubLogo(club: match.opponent, size: 36),
              const SizedBox(width: 9),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        match.opponent.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Tooltip(
                      message: match.isHome ? 'Ev' : 'Deplasman',
                      child: Icon(
                        match.isHome
                            ? Icons.home_rounded
                            : Icons.flight_rounded,
                        key: Key(
                          cup != null
                              ? 'euroMatch_${match.week}'
                              : match.isHome
                              ? 'homeMatch_${match.week}'
                              : 'awayMatch_${match.week}',
                        ),
                        size: 14,
                        color: const Color(0xFFC8FF4D),
                      ),
                    ),
                  ],
                ),
              ),
              if (result == null)
                Text(
                  _shortDate(match.date),
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                )
              else
                _FixtureResultBadge(
                  key: Key(
                    cup == null
                        ? 'fixtureResult_${match.week}'
                        : 'euroResult_${match.week}',
                  ),
                  result: result,
                  selectedClubId: selectedClub.id,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _FixtureResultBadge extends StatelessWidget {
  const _FixtureResultBadge({
    super.key,
    required this.result,
    required this.selectedClubId,
  });

  final CareerLeagueMatchResult result;
  final int selectedClubId;

  @override
  Widget build(BuildContext context) {
    final userIsHome = result.homeClubId == selectedClubId;
    final userGoals = userIsHome ? result.homeGoals : result.awayGoals;
    final opponentGoals = userIsHome ? result.awayGoals : result.homeGoals;
    final color = userGoals > opponentGoals
        ? const Color(0xFFC8FF4D)
        : userGoals < opponentGoals
        ? const Color(0xFFFF6577)
        : const Color(0xFFFFD65A);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color, width: 1.2),
      ),
      child: Text(
        '$userGoals - $opponentGoals',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _StandingsSheet extends StatefulWidget {
  const _StandingsSheet({
    required this.league,
    required this.selectedClub,
    required this.results,
    this.europe,
  });

  final CareerLeague league;
  final CareerClub selectedClub;
  final List<CareerLeagueMatchResult> results;
  final EuropeSimulator? europe;

  @override
  State<_StandingsSheet> createState() => _StandingsSheetState();
}

class _StandingsSheetState extends State<_StandingsSheet> {
  bool _europe = false;

  @override
  Widget build(BuildContext context) {
    final europe = widget.europe;
    final showEurope = _europe && europe != null;
    final league = showEurope ? europe.pseudoLeague : widget.league;
    final selectedClub = widget.selectedClub;
    final standings = showEurope
        ? europe.leagueTable()
        : CareerLeagueSimulator.standings(
            league: widget.league,
            results: widget.results,
          );
    final cup = europe?.campaign.cup;
    Color? zone(int position) {
      if (!showEurope) return null;
      if (position <= 8) return WK.accent;
      if (position <= 24) return cupColor(cup!);
      return WK.danger.withValues(alpha: 0.6);
    }

    return SafeArea(
      top: false,
      child: SizedBox(
        key: const Key('standingsSheet'),
        height: MediaQuery.sizeOf(context).height * 0.84,
        child: Column(
          children: [
            const SizedBox(height: 9),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'PUAN DURUMU',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          showEurope
                              ? '${league.name} • Lig aşaması • 1-8 Son 16, 9-24 Play-off'
                              : league.name,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.42),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            if (europe != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: SegmentedButton<bool>(
                  key: const Key('standingsToggle'),
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: WK.accent,
                    selectedForegroundColor: WK.onAccent,
                    foregroundColor: WK.ink,
                    side: const BorderSide(color: WK.border),
                  ),
                  segments: [
                    ButtonSegment(
                      value: false,
                      label: Text(
                        widget.league.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text(
                        cup!.title,
                        key: const Key('standingsEuropeTab'),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  selected: {_europe},
                  onSelectionChanged: (value) =>
                      setState(() => _europe = value.first),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const SizedBox(width: 34),
                  Expanded(
                    child: Text(
                      'TAKIM',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.38),
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const _StandingsHeader(label: 'O'),
                  const _StandingsHeader(label: 'AV'),
                  const _StandingsHeader(label: 'P'),
                ],
              ),
            ),
            const SizedBox(height: 7),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                itemCount: standings.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  final standing = standings[index];
                  final club = standing.club;
                  final selected = club.id == selectedClub.id;
                  final zoneColor = zone(index + 1);
                  return Container(
                    key: Key('standing_${club.id}'),
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    decoration: BoxDecoration(
                      gradient: zoneColor == null
                          ? null
                          : LinearGradient(
                              stops: const [0, 0.03, 0.03],
                              colors: [
                                zoneColor,
                                zoneColor,
                                selected
                                    ? WK.accent.withValues(alpha: 0.1)
                                    : Colors.white.withValues(alpha: 0.04),
                              ],
                            ),
                      color: selected
                          ? const Color(0xFFC8FF4D).withValues(alpha: 0.1)
                          : Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: selected
                            ? const Color(0xFFC8FF4D)
                            : Colors.white.withValues(alpha: 0.06),
                      ),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 25,
                          child: Text(
                            '${index + 1}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: selected
                                  ? const Color(0xFFC8FF4D)
                                  : Colors.white54,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        _ClubLogo(club: club, size: 30),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            club.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        _StandingsValue(value: '${standing.played}'),
                        _StandingsValue(value: '${standing.goalDifference}'),
                        _StandingsValue(
                          value: '${standing.points}',
                          strong: true,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StandingsHeader extends StatelessWidget {
  const _StandingsHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.38),
          fontSize: 8,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _StandingsValue extends StatelessWidget {
  const _StandingsValue({required this.value, this.strong = false});

  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      child: Text(
        value,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: strong ? const Color(0xFFC8FF4D) : Colors.white70,
          fontSize: 11,
          fontWeight: strong ? FontWeight.w900 : FontWeight.w700,
        ),
      ),
    );
  }
}
