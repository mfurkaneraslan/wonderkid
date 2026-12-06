import 'package:flutter/material.dart';

import 'career/career_profile.dart';
import 'widgets/fc_player_card.dart';
import 'widgets/wk_style.dart';
import 'player_confirmation_screen.dart';

class CreateCareerScreen extends StatefulWidget {
  const CreateCareerScreen({super.key});

  @override
  State<CreateCareerScreen> createState() => _CreateCareerScreenState();
}

class _CreateCareerScreenState extends State<CreateCareerScreen> {
  static const _accent = Color(0xFFC8FF4D);
  static const _nationalities = [
    'Türkiye',
    'Almanya',
    'Arjantin',
    'Belçika',
    'Brezilya',
    'Danimarka',
    'Fas',
    'Fransa',
    'Hırvatistan',
    'Hollanda',
    'İngiltere',
    'İspanya',
    'İsveç',
    'İtalya',
    'Japonya',
    'Kolombiya',
    'Meksika',
    'Norveç',
    'Polonya',
    'Portekiz',
    'Senegal',
    'Sırbistan',
    'Uruguay',
    'ABD',
  ];

  final _nameController = TextEditingController();
  String? _nationality;
  int? _shirtNumber;
  String? _position;
  int _avatarId = 3;

  bool get _canContinue =>
      _nameController.text.trim().length >= 2 &&
      _nationality != null &&
      _shirtNumber != null &&
      _position != null;

  /// Seçimler yapılırken kartta canlı gösterilen oyuncu.
  CareerProfile get _previewProfile {
    final name = _nameController.text.trim();
    return CareerProfile.create(
      name: name.isEmpty ? 'İSMİN' : name,
      nationality: _nationality ?? 'Türkiye',
      shirtNumber: _shirtNumber ?? 10,
      position: _position ?? 'ST',
      avatarId: _avatarId,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    FocusScope.of(context).unfocus();
    final profile = CareerProfile.create(
      name: _nameController.text.trim(),
      nationality: _nationality!,
      shirtNumber: _shirtNumber!,
      position: _position!,
      avatarId: _avatarId,
    );
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlayerConfirmationScreen(profile: profile),
      ),
    );
  }

  Future<void> _selectAvatar() async {
    FocusScope.of(context).unfocus();
    final selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: const Color(0xFF10291C),
      useSafeArea: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) =>
          _AvatarPicker(selectedAvatarId: _avatarId, preview: _previewProfile),
    );
    if (selected != null && mounted) {
      setState(() => _avatarId = selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF071A12),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          'YENİ KARİYER',
          style: WK.display(18, color: WK.ink, letterSpacing: 1.2),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            const heroHeight = 222.0;
            const chrome = heroHeight + 14 + 30 + 8 + 12;
            final pitchHeight = (constraints.maxHeight - chrome).clamp(
              380.0,
              560.0,
            );
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: heroHeight,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _SelectedAvatar(
                              avatarId: _avatarId,
                              profile: _previewProfile,
                              onTap: _selectAvatar,
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: _buildFields()),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 30,
                        child: Row(
                          children: [
                            Text(
                              'POZİSYONUNU SEÇ',
                              style: WK.display(15, color: WK.ink),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _position == null
                                    ? 'Sahada bir mevkiye dokun'
                                    : _positionName(_position!),
                                style: WK.body(
                                  12,
                                  color: _position == null ? WK.muted : _accent,
                                  weight: FontWeight.w700,
                                ),
                                textAlign: TextAlign.right,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: pitchHeight,
                        child: _PositionPitch(
                          selectedPosition: _position,
                          onSelected: (value) =>
                              setState(() => _position = value),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 14),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton(
                key: const Key('continueButton'),
                onPressed: _canContinue ? _continue : null,
                style: FilledButton.styleFrom(
                  backgroundColor: _accent,
                  disabledBackgroundColor: Colors.white.withValues(alpha: 0.08),
                  foregroundColor: const Color(0xFF0A2116),
                  disabledForegroundColor: Colors.white.withValues(alpha: 0.25),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'DEVAM ET',
                      style: WK.display(
                        17,
                        color: _canContinue
                            ? WK.onAccent
                            : Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_rounded, size: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _positionName(String position) => switch (position) {
    'ST' => 'Santrfor',
    'LW' => 'Sol kanat',
    'RW' => 'Sağ kanat',
    'CAM' => 'Ofansif orta saha',
    'LM' => 'Sol orta saha',
    'RM' => 'Sağ orta saha',
    'CM' => 'Merkez orta saha',
    'CDM' => 'Defansif orta saha',
    'LB' => 'Sol bek',
    'CB' => 'Stoper',
    'RB' => 'Sağ bek',
    'GK' => 'Kaleci',
    _ => position,
  };

  Widget _fieldLabel(String text) => Padding(
    padding: const EdgeInsets.only(left: 2, bottom: 5),
    child: Text(
      text,
      style: WK.body(11, color: WK.muted, weight: FontWeight.w800),
    ),
  );

  Widget _buildFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _fieldLabel('OYUNCU ADIN'),
            TextField(
              key: const Key('playerNameField'),
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              maxLength: 24,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontWeight: FontWeight.w700),
              decoration: _inputDecoration(hintText: 'Ad')
                  .copyWith(counterText: ''),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _fieldLabel('ÜLKE'),
            DropdownButtonFormField<String>(
              key: const Key('nationalityField'),
              initialValue: _nationality,
              isExpanded: true,
              menuMaxHeight: 360,
              dropdownColor: const Color(0xFF143323),
              icon: const Icon(Icons.keyboard_arrow_down_rounded),
              hint: Text(
                'Uyruk',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.38)),
              ),
              decoration: _inputDecoration(),
              items: _nationalities
                  .map(
                    (country) => DropdownMenuItem(
                      value: country,
                      child: Text(country, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _nationality = value),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _fieldLabel('FORMA'),
            DropdownButtonFormField<int>(
              key: const Key('shirtNumberField'),
              initialValue: _shirtNumber,
              isExpanded: true,
              menuMaxHeight: 360,
              dropdownColor: const Color(0xFF143323),
              icon: const Icon(Icons.keyboard_arrow_down_rounded),
              hint: Text(
                'Forma No',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.38)),
              ),
              decoration: _inputDecoration(),
              items: List.generate(
                99,
                (index) => DropdownMenuItem(
                  value: index + 1,
                  child: Text('${index + 1}'),
                ),
              ),
              onChanged: (value) => setState(() => _shirtNumber = value),
            ),
          ],
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({String? hintText}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.38)),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.055),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.09)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _accent, width: 1.4),
      ),
    );
  }
}

class _SelectedAvatar extends StatelessWidget {
  const _SelectedAvatar({
    required this.avatarId,
    required this.profile,
    required this.onTap,
  });

  final int avatarId;
  final CareerProfile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Oyuncu görünümünü seç',
      child: GestureDetector(
        key: const Key('avatarSelector'),
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AspectRatio(
              key: Key('selectedAvatar_$avatarId'),
              aspectRatio: 1086 / 1460,
              child: FcPlayerCard(profile: profile, showShirtNumber: true),
            ),
            Positioned(
              right: -2,
              bottom: 0,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: WK.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: WK.bg, width: 2.5),
                  boxShadow: const [
                    BoxShadow(color: Color(0x66C8FF4D), blurRadius: 10),
                  ],
                ),
                child: const Icon(
                  Icons.edit_rounded,
                  size: 16,
                  color: WK.onAccent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarPicker extends StatelessWidget {
  const _AvatarPicker({required this.selectedAvatarId, required this.preview});

  final int selectedAvatarId;
  final CareerProfile preview;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    'GÖRÜNÜMÜNÜ SEÇ',
                    style: WK.display(18, color: WK.ink, letterSpacing: 1),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Kartın böyle görünecek',
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WK.body(
                        12,
                        color: WK.muted,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 6,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 1086 / 1460,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemBuilder: (context, index) {
                  final avatarId = index + 1;
                  final selected = avatarId == selectedAvatarId;
                  final profile = CareerProfile.create(
                    name: preview.name,
                    nationality: preview.nationality,
                    shirtNumber: preview.shirtNumber,
                    position: preview.position,
                    avatarId: avatarId,
                  );
                  return GestureDetector(
                    key: Key('avatarOption_$avatarId'),
                    onTap: () => Navigator.of(context).pop(avatarId),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected ? WK.accent : Colors.transparent,
                          width: 2,
                        ),
                        boxShadow: selected
                            ? const [
                                BoxShadow(
                                  color: Color(0x55C8FF4D),
                                  blurRadius: 16,
                                ),
                              ]
                            : const [],
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          FcPlayerCard(
                            profile: profile,
                            backdrop: const Color(0xFF10291C),
                            showShirtNumber: true,
                          ),
                          if (selected)
                            Positioned(
                              right: 4,
                              top: 4,
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: const BoxDecoration(
                                  color: WK.accent,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  size: 15,
                                  color: WK.onAccent,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PositionPitch extends StatelessWidget {
  const _PositionPitch({
    required this.selectedPosition,
    required this.onSelected,
  });

  static const _positions = <_PositionNode>[
    _PositionNode('ST', 0.50, 0.08),
    _PositionNode('LW', 0.18, 0.20),
    _PositionNode('RW', 0.82, 0.20),
    _PositionNode('CAM', 0.50, 0.31),
    _PositionNode('LM', 0.17, 0.40),
    _PositionNode('RM', 0.83, 0.40),
    _PositionNode('CM', 0.50, 0.48),
    _PositionNode('CDM', 0.50, 0.61),
    _PositionNode('LB', 0.15, 0.73),
    _PositionNode('CB', 0.50, 0.76),
    _PositionNode('RB', 0.85, 0.73),
    _PositionNode('GK', 0.50, 0.91),
  ];

  final String? selectedPosition;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: const Color(0xFF0E442A),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            const nodeWidth = 54.0;
            const nodeHeight = 38.0;
            return Stack(
              children: [
                const Positioned.fill(
                  child: CustomPaint(painter: _CareerPitchPainter()),
                ),
                for (final node in _positions)
                  Positioned(
                    left: constraints.maxWidth * node.x - nodeWidth / 2,
                    top: constraints.maxHeight * node.y - nodeHeight / 2,
                    width: nodeWidth,
                    height: nodeHeight,
                    child: _PositionButton(
                      label: node.label,
                      selected: selectedPosition == node.label,
                      onTap: () => onSelected(node.label),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PositionNode {
  const _PositionNode(this.label, this.x, this.y);

  final String label;
  final double x;
  final double y;
}

class _PositionButton extends StatelessWidget {
  const _PositionButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      label: '$label pozisyonu',
      child: Material(
        color: selected ? const Color(0xFFC8FF4D) : const Color(0xE61A3526),
        borderRadius: BorderRadius.circular(12),
        elevation: selected ? 8 : 0,
        shadowColor: const Color(0xFFC8FF4D).withValues(alpha: 0.5),
        child: InkWell(
          key: Key('position_$label'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: selected ? const Color(0xFF092115) : Colors.white,
                fontFamily: WK.displayFont,
                fontSize: label.length > 2 ? 11 : 12.5,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CareerPitchPainter extends CustomPainter {
  const _CareerPitchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stripe = Paint()..color = Colors.white.withValues(alpha: 0.022);
    for (var i = 0; i < 8; i += 2) {
      canvas.drawRect(
        Rect.fromLTWH(0, size.height * i / 8, size.width, size.height / 8),
        stripe,
      );
    }

    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final field = Rect.fromLTWH(14, 14, size.width - 28, size.height - 28);
    canvas.drawRect(field, line);
    canvas.drawLine(
      Offset(field.left, field.center.dy),
      Offset(field.right, field.center.dy),
      line,
    );
    canvas.drawCircle(field.center, size.width * 0.16, line);
    canvas.drawCircle(field.center, 2.5, line);

    final penaltyWidth = size.width * 0.52;
    final penaltyHeight = size.height * 0.14;
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(field.center.dx, field.top),
        width: penaltyWidth,
        height: penaltyHeight,
      ),
      line,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(field.center.dx, field.bottom),
        width: penaltyWidth,
        height: penaltyHeight,
      ),
      line,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
