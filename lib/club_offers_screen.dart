import 'package:flutter/material.dart';

import 'career/career_profile.dart';
import 'career/career_save_repository.dart';
import 'career/career_progression.dart';
import 'career/offer_generator.dart';
import 'career_dashboard_screen.dart';
import 'data/football_repository.dart';
import 'match/match_simulation.dart';
import 'widgets/wk_style.dart';

String _formatEuro(int amount) {
  var remaining = amount.toString();
  final groups = <String>[];
  while (remaining.length > 3) {
    groups.insert(0, remaining.substring(remaining.length - 3));
    remaining = remaining.substring(0, remaining.length - 3);
  }
  groups.insert(0, remaining);
  return '€${groups.join('.')}';
}

class ClubOffersScreen extends StatefulWidget {
  const ClubOffersScreen({
    super.key,
    required this.profile,
    required this.offers,
  });

  final CareerProfile profile;
  final List<ClubOffer> offers;

  @override
  State<ClubOffersScreen> createState() => _ClubOffersScreenState();
}

class _ClubOffersScreenState extends State<ClubOffersScreen> {
  static const _accent = Color(0xFFC8FF4D);
  ClubOffer? _selectedOffer;
  Map<EuroCup, List<CareerClub>> _europeFields = const {};

  @override
  void initState() {
    super.initState();
    _loadEurope();
  }

  Future<void> _loadEurope() async {
    try {
      final dataset = await FootballRepository.load();
      final fields = EuropeQualifier.fields(
        leagues: dataset.leagues,
        seed: widget.profile.seed,
        season: 1,
      );
      if (mounted) setState(() => _europeFields = fields);
    } on Object {
      // Avrupa bilgisi gösterilmez.
    }
  }

  Future<void> _acceptOffer() async {
    final offer = _selectedOffer;
    if (offer == null) return;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF10291C),
        title: const Text('Teklifi kabul et?'),
        content: Text(
          '${offer.club.name} ile ${offer.contractYears} yıllık sözleşme imzalayacaksın.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('VAZGEÇ'),
          ),
          FilledButton(
            key: const Key('signContractButton'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('İMZALA'),
          ),
        ],
      ),
    );
    if (accepted != true || !mounted) return;
    EuropeCampaign? europe;
    try {
      final dataset = await FootballRepository.load();
      europe = CareerProgression.europeForNewCareer(
        dataset,
        widget.profile,
        offer,
      );
    } on Object {
      europe = null;
    }
    if (!mounted) return;
    final career = SavedCareer(
      profile: widget.profile,
      offer: offer,
      europe: europe,
      seasonGoal: SeasonGoal.forPosition(
        widget.profile.position,
        widget.profile.overall,
      ),
    );
    await CareerSaveRepository.saveCareer(career);
    if (!mounted) return;
    await Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => CareerDashboardScreen.fromCareer(career),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WK.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          key: const Key('backFromOffersButton'),
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Geri',
        ),
        title: Text(
          'KULÜP TEKLİFLERİ',
          style: WK.display(20, letterSpacing: 1),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PlayerSummary(profile: widget.profile),
                  const SizedBox(height: 12),
                  Text(
                    '${widget.offers.length} KULÜP SENİ İSTİYOR',
                    style: WK.display(26),
                  ),
                  Text(
                    'Büyük kulüp daha çok kazandırır ama forma rekabeti sertleşir.',
                    style: WK.body(13, color: WK.muted),
                  ),
                  const SizedBox(height: 10),
                  for (final offer in widget.offers) ...[
                    _OfferCard(
                      offer: offer,
                      profile: widget.profile,
                      cup: EuropeQualifier.cupFor(offer.club.id, _europeFields),
                      selected: _selectedOffer == offer,
                      onTap: () => setState(() => _selectedOffer = offer),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 6, 16, 10),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton(
                key: const Key('acceptOfferButton'),
                onPressed: _selectedOffer == null ? null : _acceptOffer,
                style: FilledButton.styleFrom(
                  backgroundColor: _accent,
                  disabledBackgroundColor: Colors.white.withValues(alpha: 0.08),
                  foregroundColor: const Color(0xFF0A2116),
                  disabledForegroundColor: Colors.white.withValues(alpha: 0.25),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  _selectedOffer == null
                      ? 'BİR TEKLİF SEÇ'
                      : '${_selectedOffer!.club.name.toUpperCase()} İLE İMZALA',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: WK.displayFont,
                    fontSize: 19 * WK.displayScale,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayerSummary extends StatelessWidget {
  const _PlayerSummary({required this.profile});

  final CareerProfile profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            height: 52,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: Image.asset(
                      profile.avatarAssetPath,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      cacheWidth: 156,
                    ),
                  ),
                ),
                Positioned(
                  right: -4,
                  bottom: -3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFC8FF4D),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFF10291C),
                        width: 2,
                      ),
                    ),
                    child: Text(
                      '${profile.overall}',
                      style: const TextStyle(
                        color: Color(0xFF092115),
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WK.display(20),
                ),
                const SizedBox(height: 2),
                Text(
                  '${profile.age} yaş  •  ${profile.position}  •  #${profile.shirtNumber}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.offer,
    required this.profile,
    required this.selected,
    required this.onTap,
    this.cup,
  });

  final EuroCup? cup;
  final ClubOffer offer;
  final CareerProfile profile;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final chance = CareerMatchEngine.startingChance(
      profile: profile,
      offer: offer,
      form: 6.5,
    );
    return Material(
      color: selected
          ? const Color(0xFFC8FF4D).withValues(alpha: 0.08)
          : Colors.white.withValues(alpha: 0.045),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: Key('offer_${offer.club.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? const Color(0xFFC8FF4D)
                  : Colors.white.withValues(alpha: 0.08),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _ClubLogo(club: offer.club),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          offer.club.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: WK.display(21, height: 1.1),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${offer.league.country} • ${offer.league.name}',
                          style: WK.body(12, color: WK.muted),
                        ),
                      ],
                    ),
                  ),
                  _TeamRating(rating: offer.club.rating, selected: selected),
                ],
              ),
              const SizedBox(height: 9),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (cup != null) WkCupBadge(cup: cup!, size: 10),
                  _InfoChip(label: '${offer.contractYears} yıl'),
                  _InfoChip(
                    label: '${_formatEuro(offer.weeklySalaryEuro)} / hafta',
                  ),
                  _InfoChip(
                    label: 'İlk 11 şansı %${(chance * 100).round()}',
                    highlight: chance >= 0.5,
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                'POZİSYON RAKİPLERİ',
                style: WK
                    .body(10, color: WK.muted, weight: FontWeight.w800)
                    .copyWith(letterSpacing: 1.1),
              ),
              const SizedBox(height: 5),
              for (final competitor in offer.competitors)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          competitor.shortName,
                          overflow: TextOverflow.ellipsis,
                          style: WK.body(13),
                        ),
                      ),
                      Text(
                        '${competitor.overall}',
                        style: WK.display(
                          16,
                          color: competitor.overall > profile.overall
                              ? WK.danger
                              : WK.accent,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClubLogo extends StatelessWidget {
  const _ClubLogo({required this.club});

  final CareerClub club;

  @override
  Widget build(BuildContext context) {
    final initials = club.name
        .split(' ')
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0])
        .join()
        .toUpperCase();
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(5),
      child: Image.asset(
        'assets/clubs/${club.id}.png',
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Center(
          child: Text(
            initials,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
      ),
    );
  }
}

class _TeamRating extends StatelessWidget {
  const _TeamRating({required this.rating, required this.selected});

  final int rating;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: selected
            ? const Color(0xFFC8FF4D)
            : Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            '$rating',
            style: WK.display(
              20,
              color: selected ? WK.onAccent : WK.ink,
              height: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'TAKIM',
            style: TextStyle(
              color: selected
                  ? const Color(0xFF092115).withValues(alpha: 0.7)
                  : Colors.white.withValues(alpha: 0.4),
              fontSize: 7,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label, this.highlight = false});

  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: highlight
            ? WK.accent.withValues(alpha: 0.14)
            : Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: WK.body(
          12,
          color: highlight ? WK.accent : WK.ink.withValues(alpha: 0.8),
          weight: FontWeight.w700,
        ),
      ),
    );
  }
}
