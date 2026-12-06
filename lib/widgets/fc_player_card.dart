import 'package:flutter/material.dart';

import '../career/career_profile.dart';

class FcPlayerCard extends StatelessWidget {
  const FcPlayerCard({
    super.key,
    required this.profile,
    this.backdrop = const Color(0xFF071A12),
    this.showShirtNumber = false,
  });

  final CareerProfile profile;

  /// Kartın sağ üstünde forma numarasını gösterir (oluşturma önizlemesi).
  final bool showShirtNumber;

  /// Kart görselinin siyah zemini bu renge eritilir; kartın üstünde durduğu
  /// yüzeyin rengiyle aynı olmalı.
  final Color backdrop;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF2B1803);
    const designWidth = 310.0;
    const designHeight = designWidth * 1460 / 1086;
    return AspectRatio(
      key: const Key('fcPlayerCard'),
      aspectRatio: 1086 / 1460,
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: designWidth,
          height: designHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // ClipRect şart: iOS'taki Impeller motoru, şeffaf pikselleri de
              // boyayan bu filtreyi kart sınırında durdurmaz; klip olmadan
              // zemin rengi bütün ekrana taşıyor ve üstteki öğeleri örtüyordu.
              ClipRect(
                child: ColorFiltered(
                  colorFilter: ColorFilter.mode(backdrop, BlendMode.lighten),
                  child: Image.asset(
                    profile.avatarAssetPath,
                    fit: BoxFit.contain,
                    cacheWidth: 620,
                  ),
                ),
              ),
              Positioned(
                left: 47,
                top: 60,
                child: Column(
                  children: [
                    Text(
                      '${profile.overall}',
                      key: const Key('cardOverall'),
                      style: const TextStyle(
                        color: ink,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        height: 1,
                        shadows: [
                          Shadow(color: ink, offset: Offset(0.35, 0)),
                          Shadow(color: ink, offset: Offset(-0.35, 0)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      profile.position,
                      key: const Key('cardPosition'),
                      style: const TextStyle(
                        color: ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                        shadows: [
                          Shadow(color: ink, offset: Offset(0.3, 0)),
                          Shadow(color: ink, offset: Offset(-0.3, 0)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (showShirtNumber)
                Positioned(
                  right: 47,
                  top: 60,
                  child: Column(
                    children: [
                      Text(
                        '${profile.shirtNumber}',
                        key: const Key('cardShirtNumber'),
                        style: const TextStyle(
                          color: ink,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          height: 1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'NO',
                        style: TextStyle(
                          color: ink,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              Positioned(
                left: 48,
                right: 48,
                top: 267,
                bottom: 58,
                child: Column(
                  children: [
                    SizedBox(
                      height: 16,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          profile.name.toUpperCase(),
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                            shadows: [
                              Shadow(color: ink, offset: Offset(0.3, 0)),
                              Shadow(color: ink, offset: Offset(-0.3, 0)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(height: 1, color: ink.withValues(alpha: 0.28)),
                    const SizedBox(height: 5),
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: _StatColumn(
                              stats: [
                                _CardStat(
                                  CareerProfile.shortLabel(
                                    'pace',
                                    goalkeeper: profile.isGoalkeeper,
                                  ),
                                  profile.pace,
                                ),
                                _CardStat(
                                  CareerProfile.shortLabel(
                                    'shooting',
                                    goalkeeper: profile.isGoalkeeper,
                                  ),
                                  profile.shooting,
                                ),
                                _CardStat(
                                  CareerProfile.shortLabel(
                                    'passing',
                                    goalkeeper: profile.isGoalkeeper,
                                  ),
                                  profile.passing,
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 1,
                            margin: const EdgeInsets.symmetric(horizontal: 12),
                            color: ink.withValues(alpha: 0.22),
                          ),
                          Expanded(
                            child: _StatColumn(
                              stats: [
                                _CardStat(
                                  CareerProfile.shortLabel(
                                    'dribbling',
                                    goalkeeper: profile.isGoalkeeper,
                                  ),
                                  profile.dribbling,
                                ),
                                _CardStat(
                                  CareerProfile.shortLabel(
                                    'defending',
                                    goalkeeper: profile.isGoalkeeper,
                                  ),
                                  profile.defending,
                                ),
                                _CardStat(
                                  CareerProfile.shortLabel(
                                    'physical',
                                    goalkeeper: profile.isGoalkeeper,
                                  ),
                                  profile.physical,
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
          ),
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({required this.stats});

  final List<_CardStat> stats;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final stat in stats)
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: _StatLine(stat: stat),
              ),
            ),
          ),
      ],
    );
  }
}

class _StatLine extends StatelessWidget {
  const _StatLine({required this.stat});

  final _CardStat stat;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          formatCareerAttribute(stat.value),
          style: const TextStyle(
            color: Color(0xFF2B1803),
            fontSize: 17,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          stat.label,
          style: TextStyle(
            color: const Color(0xFF2B1803).withValues(alpha: 0.72),
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _CardStat {
  const _CardStat(this.label, this.value);

  final String label;
  final double value;
}
