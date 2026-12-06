import 'package:flutter/material.dart';

import '../career/career_progression.dart';
import '../career/career_state.dart';
import '../career/europe.dart';
import '../career/offer_generator.dart';
import '../data/football_repository.dart';
import '../widgets/wk_style.dart';

/// Sezon sonu özeti ve yeni sezon için sözleşme seçimi.
/// Seçim yapılınca yeni sezonun kariyer durumunu döndürür.
class SeasonEndScreen extends StatefulWidget {
  const SeasonEndScreen({super.key, required this.career, this.dataset});

  final SavedCareer career;

  /// Testlerde veri seti doğrudan verilebilir.
  final FootballDataset? dataset;

  @override
  State<SeasonEndScreen> createState() => _SeasonEndScreenState();
}

class _SeasonEndScreenState extends State<SeasonEndScreen> {
  late SeasonSummary _summary;
  FootballDataset? _dataset;
  Map<EuroCup, List<CareerClub>> _europeFields = const {};
  late final ClubOffer _renewal;
  late final agedProfile = CareerProgression.ageProfile(widget.career.profile);
  List<ClubOffer>? _offers;
  bool _showContracts = false;

  @override
  void initState() {
    super.initState();
    _summary = CareerProgression.summarizeSeason(widget.career);
    _renewal = CareerOfferEngine.renewal(widget.career.offer, agedProfile);
    _loadOffers();
  }

  Future<void> _loadOffers() async {
    try {
      final dataset = widget.dataset ?? await FootballRepository.load();
      final offers = CareerProgression.newSeasonOffers(
        dataset,
        widget.career,
        agedProfile,
      );
      final summary = CareerProgression.summarizeSeason(
        widget.career,
        dataset: dataset,
      );
      if (mounted) {
        setState(() {
          _dataset = dataset;
          _summary = summary;
          _europeFields = CareerProgression.nextSeasonEuropeFields(
            dataset,
            widget.career,
            summary.table,
          );
          _offers = offers;
        });
      }
    } on Object {
      if (mounted) setState(() => _offers = const []);
    }
  }

  void _sign(ClubOffer offer) {
    final next = CareerProgression.startNewSeason(
      career: widget.career,
      summary: _summary,
      agedProfile: agedProfile,
      offer: offer,
      dataset: _dataset,
    );
    Navigator.of(context).pop(next);
  }

  @override
  Widget build(BuildContext context) {
    final record = _summary.record;
    final stats = record.stats;
    final gk = widget.career.profile.isGoalkeeper;
    return Scaffold(
      key: const Key('seasonEndScreen'),
      backgroundColor: WK.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Geri',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    Expanded(
                      child: Text(
                        '${record.seasonYear}/${(record.seasonYear + 1) % 100} SEZONU BİTTİ',
                        textAlign: TextAlign.center,
                        style: WK.display(22),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1E5A37), WK.surface],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: WK.border),
                  ),
                  child: Column(
                    children: [
                      Text('Şampiyon', style: WK.body(13, color: WK.muted)),
                      const SizedBox(height: 6),
                      WkClubCrest(clubId: _summary.champion.id, size: 60),
                      const SizedBox(height: 6),
                      Text(
                        _summary.champion.name,
                        key: const Key('seasonChampion'),
                        textAlign: TextAlign.center,
                        style: WK.display(24, color: WK.gold),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        record.champion
                            ? 'Şampiyon oldunuz! ${record.clubName} zirvede.'
                            : '${record.clubName} ligi ${record.leaguePosition}. sırada bitirdi.',
                        key: const Key('seasonUserPosition'),
                        textAlign: TextAlign.center,
                        style: WK.body(15, weight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                if (_summary.europe != null) ...[
                  const SizedBox(height: 12),
                  _EuropeCard(summary: _summary.europe!),
                ],
                if (_summary.awards != null) ...[
                  const SizedBox(height: 12),
                  _AwardsCard(
                    awards: _summary.awards!,
                    goalkeeper: widget.career.profile.isGoalkeeper,
                  ),
                ],
                const SizedBox(height: 12),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.5,
                  children: [
                    _Stat(value: '${stats.appearances}', label: 'Maç'),
                    _Stat(
                      value: gk ? '${stats.saves}' : '${stats.goals}',
                      label: gk ? 'Kurtarış' : 'Gol',
                    ),
                    _Stat(value: '${stats.assists}', label: 'Asist'),
                    _Stat(value: '${stats.starts}', label: 'İlk 11'),
                    _Stat(
                      value: stats.averageRating == null
                          ? '—'
                          : formatRating(stats.averageRating!),
                      label: 'Ort. puan',
                    ),
                    _Stat(value: '${record.overallAtEnd}', label: 'OVR'),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: WK.card(
                    color: record.goalMet
                        ? WK.gold.withValues(alpha: 0.1)
                        : WK.surface,
                    borderColor: record.goalMet
                        ? WK.gold.withValues(alpha: 0.5)
                        : WK.border,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        record.goalMet
                            ? Icons.verified_rounded
                            : Icons.flag_outlined,
                        color: WK.gold,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          record.goalMet
                              ? 'Sezon hedefi tamam (${_summary.goal.label}). Prim: ${formatEuro(_summary.goalReward)}'
                              : 'Sezon hedefi kaçtı: ${_summary.goal.label} '
                                    '(${_summary.goal.progress(stats)}/${_summary.goal.target})',
                          style: WK.body(14, weight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_summary.unlocked.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Yeni başarım: ${_summary.unlocked.map((item) => item.title).join(', ')}',
                    style: WK.body(14, color: WK.gold, weight: FontWeight.w700),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  agedProfile.age >= 31
                      ? 'Yeni sezonda ${agedProfile.age} yaşındasın. Yaş ilerledikçe hız ve fizik biraz düşüyor.'
                      : 'Yeni sezonda ${agedProfile.age} yaşındasın. Sözleşmen bitti, yeni sezon için kulübünü seç.',
                  style: WK.body(14, color: WK.muted),
                ),
                const SizedBox(height: 16),
                if (!_showContracts)
                  SizedBox(
                    height: 56,
                    child: FilledButton(
                      key: const Key('showContractsButton'),
                      onPressed: () => setState(() => _showContracts = true),
                      style: FilledButton.styleFrom(
                        backgroundColor: WK.accent,
                        foregroundColor: WK.onAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: Text(
                        'SÖZLEŞME TEKLİFLERİNİ GÖR',
                        style: WK.display(19, color: WK.onAccent),
                      ),
                    ),
                  )
                else ...[
                  Text('Sözleşme teklifleri', style: WK.display(22)),
                  const SizedBox(height: 8),
                  _OfferCard(
                    key: const Key('renewContractCard'),
                    cup: EuropeQualifier.cupFor(
                      _renewal.club.id,
                      _europeFields,
                    ),
                    europeKnown: _dataset != null,
                    offer: _renewal,
                    title: 'Mevcut kulübünle uzat',
                    buttonKey: const Key('renewContractButton'),
                    onSign: () => _sign(_renewal),
                  ),
                  if (_offers == null)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(
                        child: CircularProgressIndicator(color: WK.accent),
                      ),
                    )
                  else
                    for (final offer in _offers!)
                      _OfferCard(
                        offer: offer,
                        cup: EuropeQualifier.cupFor(
                          offer.club.id,
                          _europeFields,
                        ),
                        europeKnown: true,
                        title: 'Transfer teklifi',
                        buttonKey: Key('signOffer_${offer.club.id}'),
                        onSign: () => _sign(offer),
                      ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: WK.card(radius: 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(value, style: WK.display(26, height: 1.1)),
          Text(label, style: WK.body(12, color: WK.muted)),
        ],
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    super.key,
    required this.offer,
    required this.title,
    required this.buttonKey,
    required this.onSign,
    this.cup,
    this.europeKnown = false,
  });

  final EuroCup? cup;
  final bool europeKnown;
  final ClubOffer offer;
  final String title;
  final Key buttonKey;
  final VoidCallback onSign;

  @override
  Widget build(BuildContext context) {
    final rival = offer.competitors.isEmpty ? null : offer.competitors.first;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: WK.card(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: WK.body(12, color: WK.muted)),
          const SizedBox(height: 8),
          Row(
            children: [
              WkClubCrest(clubId: offer.club.id, size: 44),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      offer.club.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WK.body(16, weight: FontWeight.w800),
                    ),
                    Text(
                      '${offer.league.name} • Takım gücü ${offer.club.rating}',
                      style: WK.body(12, color: WK.muted),
                    ),
                    if (europeKnown)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: cup == null
                            ? Text(
                                'Avrupa kupası yok',
                                style: WK.body(12, color: WK.neutral),
                              )
                            : Align(
                                alignment: Alignment.centerLeft,
                                child: WkCupBadge(cup: cup!, size: 10),
                              ),
                      ),
                    if (rival != null)
                      Text(
                        'Pozisyon rakibi: ${rival.shortName} (${rival.overall})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: WK.body(12, color: WK.muted),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${formatEuro(offer.weeklySalaryEuro)} / hafta • 1 yıl',
                  style: WK.display(
                    19,
                    color: WK.accent,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              FilledButton(
                key: buttonKey,
                onPressed: onSign,
                style: FilledButton.styleFrom(
                  backgroundColor: WK.accent,
                  foregroundColor: WK.onAccent,
                  minimumSize: const Size(96, 44),
                ),
                child: const Text(
                  'İMZALA',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EuropeCard extends StatelessWidget {
  const _EuropeCard({required this.summary});

  final EuropeSeasonSummary summary;

  @override
  Widget build(BuildContext context) {
    final color = cupColor(summary.cup);
    final champion = summary.champion;
    return Container(
      key: const Key('seasonEuropeCard'),
      padding: const EdgeInsets.all(14),
      decoration: WK.card(
        color: Color.alphaBlend(color.withValues(alpha: 0.08), WK.surface),
        borderColor: color.withValues(alpha: summary.won ? 0.9 : 0.45),
      ),
      child: Row(
        children: [
          Icon(
            summary.won ? Icons.emoji_events_rounded : Icons.star_rounded,
            color: color,
            size: 34,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trUpper(summary.cup.title),
                  style: WK.display(16, color: color),
                ),
                const SizedBox(height: 2),
                Text(
                  summary.won
                      ? 'Kupayı kaldırdınız! Avrupa\'nın zirvesindesiniz.'
                      : 'Ulaşılan tur: ${summary.stage}',
                  key: const Key('seasonEuropeStage'),
                  style: WK.body(14, weight: FontWeight.w700),
                ),
                if (!summary.won && champion != null)
                  Text(
                    'Şampiyon: ${champion.name}',
                    style: WK.body(12, color: WK.muted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AwardsCard extends StatelessWidget {
  const _AwardsCard({required this.awards, required this.goalkeeper});

  final SeasonAwards awards;
  final bool goalkeeper;

  @override
  Widget build(BuildContext context) {
    final rank = awards.ballonRank;
    final ballonText = rank == 1
        ? 'KAZANDIN!'
        : rank <= 30
        ? '$rank. sıra • Kazanan: ${awards.ballonTop.first.name}'
        : 'İlk 30\'a giremedin • Kazanan: ${awards.ballonTop.first.name}';
    Widget row({
      required Key key,
      required IconData icon,
      required String title,
      required String value,
      required bool won,
    }) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: won ? WK.gold.withValues(alpha: 0.18) : WK.surfaceLow,
              border: Border.all(color: won ? WK.gold : WK.border),
            ),
            child: Icon(icon, size: 18, color: won ? WK.gold : WK.neutral),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: WK.display(14, color: won ? WK.gold : WK.ink),
                ),
                Text(
                  value,
                  key: key,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WK.body(12.5, color: WK.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return Container(
      key: const Key('seasonAwardsCard'),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: WK.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('SEZON ÖDÜLLERİ', style: WK.display(15, color: WK.muted)),
          const SizedBox(height: 4),
          row(
            key: const Key('ballonDorResult'),
            icon: Icons.sports_soccer_rounded,
            title: 'Ballon d\'Or',
            value: ballonText,
            won: rank == 1,
          ),
          if (!goalkeeper)
            row(
              key: const Key('goldenBootResult'),
              icon: Icons.local_fire_department_rounded,
              title: 'Gol Krallığı',
              value: awards.goldenBoot
                  ? 'Gol kralı sensin! ${awards.leagueGoals} gol (${awards.topRivalName} ${awards.topRivalGoals})'
                  : '${awards.topRivalName} ${awards.topRivalGoals} gol • Sen ${awards.leagueGoals}',
              won: awards.goldenBoot,
            ),
          if (awards.goldenBoyEligible)
            row(
              key: const Key('goldenBoyResult'),
              icon: Icons.auto_awesome_rounded,
              title: 'Golden Boy',
              value: awards.goldenBoy
                  ? 'Yılın en iyi genç oyuncusu sensin!'
                  : 'Kazanan: ${awards.goldenBoyWinner}',
              won: awards.goldenBoy,
            ),
        ],
      ),
    );
  }
}
