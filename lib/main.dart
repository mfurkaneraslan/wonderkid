import 'package:flutter/material.dart';

import 'career/career_save_repository.dart';
import 'career_dashboard_screen.dart';
import 'create_career_screen.dart';
import 'settings/app_settings.dart';
import 'settings/settings_screen.dart';
import 'widgets/fc_player_card.dart';
import 'widgets/wk_style.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  AppSettings.instance.load();
  runApp(const WonderkidApp());
}

class WonderkidApp extends StatelessWidget {
  const WonderkidApp({super.key, this.home});

  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Wonderkid',
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFC8FF4D),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF071A12),
        snackBarTheme: const SnackBarThemeData(
          contentTextStyle: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        useMaterial3: true,
      ),
      home: home ?? const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialCareer});

  final SavedCareer? initialCareer;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  SavedCareer? _savedCareer;
  List<SavedCareer?> _slots = const [];
  late bool _loading;

  @override
  void initState() {
    super.initState();
    _savedCareer = widget.initialCareer;
    _loading = widget.initialCareer == null;
    if (_loading) _loadCareer();
  }

  Future<void> _loadCareer() async {
    final career = await CareerSaveRepository.load();
    final slots = await CareerSaveRepository.loadAll();
    if (!mounted) return;
    setState(() {
      _savedCareer = career;
      _slots = slots;
      _loading = false;
    });
  }

  Future<void> _openCareer(SavedCareer career) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CareerDashboardScreen.fromCareer(career),
      ),
    );
    if (mounted) await _loadCareer();
  }

  void _continueCareer() {
    final career = _savedCareer;
    if (career == null) return;
    _openCareer(career);
  }

  Future<void> _startNewCareer() async {
    final empty = _slots.isEmpty
        ? 0
        : _slots.indexWhere((item) => item == null);
    if (empty == -1) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Color(0xFF183A29),
            content: Text(
              'Üç kayıt slotu da dolu. Yeni kariyer için Ayarlar\'dan birini sil.',
            ),
          ),
        );
      return;
    }
    CareerSaveRepository.activeSlot = empty;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const CreateCareerScreen()));
    if (mounted) await _loadCareer();
  }

  Future<void> _showSlots() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: const Color(0xFF0A2116),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          key: const Key('careerSlotsSheet'),
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Kariyerler', style: WK.display(24)),
              const SizedBox(height: 10),
              for (var slot = 0; slot < _slots.length; slot++)
                if (_slots[slot] != null)
                  ListTile(
                    key: Key('careerSlot_$slot'),
                    contentPadding: EdgeInsets.zero,
                    leading: WkClubCrest(clubId: _slots[slot]!.offer.club.id),
                    title: Text(
                      _slots[slot]!.profile.name,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      '${_slots[slot]!.offer.club.name} • ${_slots[slot]!.profile.overall} OVR • ${_slots[slot]!.seasonYear}',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(sheetContext).pop(slot),
                  ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    final career = _slots[picked];
    if (career == null) return;
    CareerSaveRepository.activeSlot = picked;
    await _openCareer(career);
  }

  Future<void> _openSettings() async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
    if (mounted) await _loadCareer();
  }

  @override
  Widget build(BuildContext context) {
    final career = _loading ? null : _savedCareer;
    final saves = _slots.where((item) => item != null).length;
    return Scaffold(
      backgroundColor: WK.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF0E3322), Color(0xFF06140E)],
              ),
            ),
          ),
          const CustomPaint(painter: PitchPainter()),
          const CustomPaint(painter: _FloodlightPainter()),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: LayoutBuilder(
                  builder: (context, constraints) => Padding(
                    padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
                    child: Builder(
                      builder: (context) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Logo üstte ortada büyük; ayarlar sağ üstte.
                          Stack(
                            alignment: Alignment.topCenter,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _BrandMark(
                                      size: (constraints.maxHeight * 0.12)
                                          .clamp(70.0, 110.0),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'WONDERKID',
                                      style: WK.display(22, letterSpacing: 4),
                                    ),
                                  ],
                                ),
                              ),
                              Align(
                                alignment: Alignment.topRight,
                                child: IconButton(
                                  key: const Key('homeSettingsButton'),
                                  tooltip: 'Ayarlar',
                                  onPressed: _openSettings,
                                  icon: const Icon(
                                    Icons.settings_rounded,
                                    color: WK.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          // Kahraman alanı kalan yüksekliğe sığacak kadar
                          // küçülür; butonlar her zaman görünür kalır.
                          Expanded(
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: SizedBox(
                                  width: constraints.maxWidth - 44,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    child: _loading
                                        ? const SizedBox(
                                            height: 260,
                                            child: Center(
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: WK.accent,
                                              ),
                                            ),
                                          )
                                        : career != null
                                        ? _ContinueHero(career: career)
                                        : const _WelcomeHero(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (career != null) ...[
                            _MenuButton(
                              label: 'KARİYERE DEVAM ET',
                              icon: Icons.play_arrow_rounded,
                              isPrimary: true,
                              onPressed: _continueCareer,
                            ),
                            const SizedBox(height: 10),
                          ],
                          Row(
                            children: [
                              Expanded(
                                child: _MenuButton(
                                  label: 'YENİ KARİYER',
                                  icon: Icons.add_rounded,
                                  isPrimary: career == null && !_loading,
                                  onPressed: _startNewCareer,
                                ),
                              ),
                              if (saves > 1) ...[
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MenuButton(
                                    label: 'KARİYERLER',
                                    icon: Icons.folder_open_rounded,
                                    onPressed: _showSlots,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 10),
                          _MenuButton(
                            label: 'AYARLAR',
                            icon: Icons.tune_rounded,
                            compact: true,
                            onPressed: _openSettings,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'v0.3.0 • Erken erişim',
                            textAlign: TextAlign.center,
                            style: WK.body(
                              11,
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kayıt yokken: oyunun vaadini anlatan karşılama alanı.
class _WelcomeHero extends StatelessWidget {
  const _WelcomeHero();

  @override
  Widget build(BuildContext context) {
    const art = 1.0;
    return Column(
      children: [
        SizedBox(
          height: 190 * art,
          child: Transform.scale(
            scale: art,
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (final (avatar, dx, angle, scale) in const [
                  (2, -96.0, -0.16, 0.82),
                  (5, 96.0, 0.16, 0.82),
                  (3, 0.0, 0.0, 1.0),
                ])
                  Transform.translate(
                    offset: Offset(dx, scale < 1 ? 14 : 0),
                    child: Transform.rotate(
                      angle: angle,
                      child: Transform.scale(
                        scale: scale,
                        child: _AvatarTile(
                          asset: 'assets/players/avatar_$avatar.webp',
                          highlight: scale == 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'GENÇ YETENEKTEN\nEFSANEYE',
          textAlign: TextAlign.center,
          style: WK.display(44, height: 0.95),
        ),
        const SizedBox(height: 10),
        Text(
          'Oyuncunu yarat, kulübünü seç, antrenmanda geliş ve '
          'maç günü kritik kararları sen ver.',
          textAlign: TextAlign.center,
          style: WK.body(14, color: WK.muted, height: 1.4),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (icon, label) in const [
              (Icons.fitness_center_rounded, '6 antrenman oyunu'),
              (Icons.sports_soccer_rounded, 'Canlı maç kararları'),
              (Icons.emoji_events_rounded, 'Sezonlar ve kupalar'),
            ])
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: WK.surface.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: WK.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 14, color: WK.accent),
                    const SizedBox(width: 5),
                    Text(label, style: WK.body(12, weight: FontWeight.w700)),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _AvatarTile extends StatelessWidget {
  const _AvatarTile({required this.asset, required this.highlight});

  final String asset;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 124,
      height: 164,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: highlight ? WK.accent : WK.borderStrong,
          width: highlight ? 2.5 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: highlight
                ? WK.accent.withValues(alpha: 0.35)
                : Colors.black.withValues(alpha: 0.4),
            blurRadius: highlight ? 34 : 16,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: WK.surfaceHigh),
            Image.asset(asset, fit: BoxFit.cover),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    WK.bg.withValues(alpha: highlight ? 0.25 : 0.6),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kayıt varken: kaldığın yerden devam kartı.
class _ContinueHero extends StatelessWidget {
  const _ContinueHero({required this.career});

  final SavedCareer career;

  @override
  Widget build(BuildContext context) {
    final profile = career.profile;
    final week = career.currentWeek;
    const cardWidth = 170.0;
    return Column(
      children: [
        Container(
          width: cardWidth + 28,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: WK.surface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: WK.borderStrong),
            boxShadow: [
              BoxShadow(
                color: WK.gold.withValues(alpha: 0.18),
                blurRadius: 50,
                spreadRadius: 2,
              ),
            ],
          ),
          child: FcPlayerCard(profile: profile, backdrop: WK.surface),
        ),
        const SizedBox(height: 16),
        Text(
          profile.name.toUpperCase(),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: WK.display(34, height: 1),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
          decoration: BoxDecoration(
            color: WK.surface.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: WK.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              WkClubCrest(clubId: career.offer.club.id, size: 28),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  career.offer.club.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WK.body(14, weight: FontWeight.w800),
                ),
              ),
              Container(
                width: 1,
                height: 18,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: WK.border,
              ),
              Text(
                '${career.seasonYear} • $week. HAFTA',
                style: WK.body(12, color: WK.accent, weight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FloodlightPainter extends CustomPainter {
  const _FloodlightPainter();

  @override
  void paint(Canvas canvas, Size size) {
    for (final x in [-0.1, 1.1]) {
      final center = Offset(size.width * x, -size.height * 0.04);
      final radius = size.longestSide * 0.7;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFE8FFD0).withValues(alpha: 0.16),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.1),
          radius: 0.6,
          colors: [WK.accent.withValues(alpha: 0.10), Colors.transparent],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.size = 82});

  /// Logonun yüksekliği.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/brand/logo.png',
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'Wonderkid',
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.isPrimary = false,
    this.compact = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool isPrimary;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final foreground = isPrimary ? WK.onAccent : WK.ink;
    return SizedBox(
      width: double.infinity,
      height: compact ? 48 : 58,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: isPrimary
              ? WK.accent
              : WK.surface.withValues(alpha: compact ? 0.5 : 0.9),
          foregroundColor: foreground,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: isPrimary
                ? BorderSide.none
                : const BorderSide(color: WK.borderStrong),
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: compact ? 18 : 22),
              const SizedBox(width: 8),
              Text(
                label,
                style: WK.display(
                  compact ? 16 : 20,
                  color: foreground,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PitchPainter extends CustomPainter {
  const PitchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.045)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final fieldWidth = size.width * 1.25;
    final fieldHeight = size.height * 0.9;
    final field = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: fieldWidth,
      height: fieldHeight,
    );

    canvas.drawRect(field, paint);
    canvas.drawLine(
      Offset(field.left, field.center.dy),
      Offset(field.right, field.center.dy),
      paint,
    );
    canvas.drawCircle(field.center, size.shortestSide * 0.17, paint);
    canvas.drawCircle(field.center, 3, paint..style = PaintingStyle.fill);
    paint.style = PaintingStyle.stroke;

    final boxWidth = fieldWidth * 0.42;
    final boxHeight = fieldHeight * 0.16;
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(field.center.dx, field.top),
        width: boxWidth,
        height: boxHeight,
      ),
      paint,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(field.center.dx, field.bottom),
        width: boxWidth,
        height: boxHeight,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
