import 'package:flutter/material.dart';

import '../career/europe.dart';

/// Wonderkid renk ve yazı tipi sabitleri (koyu yeşil + neon kimliği).
abstract final class WK {
  static const bg = Color(0xFF071A12);
  static const surface = Color(0xFF0C2419);
  static const surfaceHigh = Color(0xFF143E2B);
  static const surfaceLow = Color(0xFF0A2017);
  static const border = Color(0xFF1A4430);
  static const borderStrong = Color(0xFF2B6A48);
  static const accent = Color(0xFFC8FF4D);
  static const onAccent = Color(0xFF092115);
  static const ink = Color(0xFFEAF5EE);
  static const muted = Color(0xFF9DBBA9);
  static const neutral = Color(0xFF6E8F7C);
  static const danger = Color(0xFFFF8FA3);
  static const gold = Color(0xFFF5D97A);
  static const goldInk = Color(0xFF2A1E05);

  static const displayFont = 'RussoOne';

  /// Russo One, eski dar fonttan (Barlow Condensed) daha geniş; aynı
  /// boyut değerleri yerleşimi bozmasın diye punto bu oranla küçültülür.
  static const displayScale = 0.78;

  /// Rakamlar ve başlıklar için kalın, oyunsu yazı tipi (Russo One).
  /// Font tek ağırlıklı olduğundan [weight] yok sayılır.
  static TextStyle display(
    double size, {
    Color color = ink,
    FontWeight weight = FontWeight.w800,
    double? height,
    double? letterSpacing,
  }) => TextStyle(
    fontFamily: displayFont,
    fontSize: size * displayScale,
    fontWeight: FontWeight.w400,
    color: color,
    height: height == null ? null : height / displayScale,
    letterSpacing: letterSpacing == null ? null : letterSpacing * 0.6,
  );

  static TextStyle body(
    double size, {
    Color color = ink,
    FontWeight weight = FontWeight.w500,
    double? height,
  }) => TextStyle(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: height,
  );

  static BoxDecoration card({
    Color color = surface,
    Color borderColor = border,
    double radius = 20,
  }) => BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: borderColor),
  );

  /// Maç puanına göre renk.
  static Color ratingColor(double rating) {
    if (rating >= 8) return accent;
    if (rating >= 7) return const Color(0xFF7FD67A);
    if (rating >= 6.3) return ink;
    return danger;
  }
}

/// Kulüp logosu; dosya yoksa kalkan simgesi.
class WkClubCrest extends StatelessWidget {
  const WkClubCrest({
    super.key,
    required this.clubId,
    this.size = 44,
    this.name,
  });

  final int clubId;
  final double size;

  /// Logosu olmayan (veri seti dışı) kulüplerde baş harfler için.
  final String? name;

  @override
  Widget build(BuildContext context) {
    if (clubId < 0) {
      final words = (name ?? '').split(RegExp(r'[\s/]+'))
        ..removeWhere((word) => word.isEmpty);
      final initials = words.length >= 2
          ? '${words[0][0]}${words[1][0]}'
          : words.isEmpty
          ? '?'
          : words[0].substring(0, words[0].length.clamp(1, 3));
      return SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              Icons.shield_rounded,
              size: size * 0.95,
              color: WK.borderStrong,
            ),
            Padding(
              padding: EdgeInsets.only(bottom: size * 0.06),
              child: Text(
                initials.toUpperCase(),
                style: WK.display(size * 0.36, color: WK.ink),
              ),
            ),
          ],
        ),
      );
    }
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        'assets/clubs/$clubId.png',
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) =>
            Icon(Icons.shield_rounded, size: size * 0.85, color: WK.muted),
      ),
    );
  }
}

String formatEuro(int amount) {
  final negative = amount < 0;
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    final remaining = digits.length - index;
    buffer.write(digits[index]);
    if (remaining > 1 && remaining % 3 == 1) buffer.write('.');
  }
  return '${negative ? '-' : ''}€$buffer';
}

String formatRating(double value) =>
    value.toStringAsFixed(1).replaceAll('.', ',');

/// Avrupa kupası renkleri.
Color cupColor(EuroCup cup) => switch (cup) {
  EuroCup.ucl => const Color(0xFF7EB6FF),
  EuroCup.uel => const Color(0xFFFFA24D),
  EuroCup.uecl => const Color(0xFF4DE3C2),
};

/// Kupa rozeti: "★ ŞAMPİYONLAR LİGİ" gibi renkli küçük etiket.
class WkCupBadge extends StatelessWidget {
  const WkCupBadge({
    super.key,
    required this.cup,
    this.short = false,
    this.size = 11,
  });

  final EuroCup cup;
  final bool short;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = cupColor(cup);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: size * 0.6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, size: size + 2, color: color),
          const SizedBox(width: 3),
          Text(
            short ? cup.short : trUpper(cup.title),
            style: WK.display(size + 1, color: color, letterSpacing: 0.4),
          ),
        ],
      ),
    );
  }
}
