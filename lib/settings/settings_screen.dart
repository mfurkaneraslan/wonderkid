import 'package:flutter/material.dart';

import '../career/career_save_repository.dart';
import '../main.dart';
import '../widgets/wk_style.dart';
import 'app_settings.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.playingSlot});

  /// Kariyer içinden açıldıysa oynanan slot. Silinirse ana menüye dönülür.
  final int? playingSlot;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _settings = AppSettings.instance;
  List<SavedCareer?>? _slots;

  @override
  void initState() {
    super.initState();
    _settings.addListener(_onChanged);
    _settings.load();
    _loadSlots();
  }

  @override
  void dispose() {
    _settings.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadSlots() async {
    final slots = await CareerSaveRepository.loadAll();
    if (mounted) setState(() => _slots = slots);
  }

  Future<void> _deleteSlot(int slot, SavedCareer career) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('deleteCareerDialog'),
        backgroundColor: const Color(0xFF102A1D),
        title: const Text('Kariyer silinsin mi?'),
        content: Text(
          '${career.profile.name} (${career.offer.club.name}) kalıcı olarak silinecek. '
          'Bu işlem geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            key: const Key('confirmDeleteCareerButton'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: WK.danger,
              foregroundColor: const Color(0xFF2A0A12),
            ),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await CareerSaveRepository.deleteSlot(slot);
    if (!mounted) return;
    if (widget.playingSlot == slot) {
      await Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
        (_) => false,
      );
      return;
    }
    await _loadSlots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('settingsScreen'),
      backgroundColor: WK.bg,
      appBar: AppBar(
        backgroundColor: WK.bg,
        title: Text('Ayarlar', style: WK.display(24)),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text('Ses', style: WK.display(20)),
              const SizedBox(height: 8),
              Material(
                color: WK.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: WK.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    SwitchListTile(
                      key: const Key('soundSwitch'),
                      value: _settings.soundEnabled,
                      onChanged: _settings.setSoundEnabled,
                      activeThumbColor: WK.onAccent,
                      activeTrackColor: WK.accent,
                      title: const Text('Maç sesleri'),
                      subtitle: const Text(
                        'Tribün ambiyansı, düdük ve gol sesi',
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.volume_down_rounded,
                            color: WK.muted,
                          ),
                          Expanded(
                            child: Slider(
                              key: const Key('volumeSlider'),
                              value: _settings.volume,
                              onChanged: _settings.soundEnabled
                                  ? _settings.setVolume
                                  : null,
                              activeColor: WK.accent,
                              label: '%${(_settings.volume * 100).round()}',
                            ),
                          ),
                          const Icon(Icons.volume_up_rounded, color: WK.muted),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text('Maç hızı', style: WK.display(20)),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                key: const Key('matchSpeedSelector'),
                segments: const [
                  ButtonSegment(value: 1, label: Text('1x')),
                  ButtonSegment(value: 2, label: Text('2x')),
                  ButtonSegment(value: 4, label: Text('4x')),
                ],
                selected: {_settings.matchSpeed},
                onSelectionChanged: (values) =>
                    _settings.setMatchSpeed(values.first),
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: WK.accent,
                  selectedForegroundColor: WK.onAccent,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Maç ekranındaki varsayılan hız. Maç sırasında da değiştirebilirsin.',
                style: WK.body(13, color: WK.muted),
              ),
              const SizedBox(height: 20),
              Text('Kayıtlar', style: WK.display(20)),
              const SizedBox(height: 8),
              if (_slots == null)
                const Center(child: CircularProgressIndicator(color: WK.accent))
              else
                for (var slot = 0; slot < _slots!.length; slot++)
                  _SlotRow(
                    slot: slot,
                    career: _slots![slot],
                    playing: widget.playingSlot == slot,
                    onDelete: _slots![slot] == null
                        ? null
                        : () => _deleteSlot(slot, _slots![slot]!),
                  ),
              const SizedBox(height: 20),
              Center(
                child: Text(
                  'Wonderkid v0.2.0',
                  style: WK.body(12, color: WK.neutral),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlotRow extends StatelessWidget {
  const _SlotRow({
    required this.slot,
    required this.career,
    required this.playing,
    required this.onDelete,
  });

  final int slot;
  final SavedCareer? career;
  final bool playing;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final item = career;
    return Container(
      key: Key('settingsSlot_$slot'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: WK.card(radius: 16),
      child: Row(
        children: [
          Text('${slot + 1}', style: WK.display(22, color: WK.muted)),
          const SizedBox(width: 12),
          Expanded(
            child: item == null
                ? Text('Boş slot', style: WK.body(14, color: WK.muted))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${item.profile.name}${playing ? ' (oynanıyor)' : ''}',
                        style: WK.body(14, weight: FontWeight.w800),
                      ),
                      Text(
                        '${item.offer.club.name} • ${item.profile.overall} OVR • ${item.seasonYear}',
                        style: WK.body(12, color: WK.muted),
                      ),
                    ],
                  ),
          ),
          if (onDelete != null)
            IconButton(
              key: Key('deleteSlot_$slot'),
              tooltip: 'Kariyeri sil',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded, color: WK.danger),
            ),
        ],
      ),
    );
  }
}
