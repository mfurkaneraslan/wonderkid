import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Uygulama genel ayarları (ses). Değişiklikler hemen kaydedilir.
class AppSettings extends ChangeNotifier {
  AppSettings._();

  static final AppSettings instance = AppSettings._();

  static const _soundKey = 'wonderkid.settings.sound';
  static const _volumeKey = 'wonderkid.settings.volume';
  static const _speedKey = 'wonderkid.settings.match_speed';

  bool _soundEnabled = true;
  double _volume = 0.8;
  int _matchSpeed = 1;
  bool _loaded = false;

  bool get soundEnabled => _soundEnabled;
  double get volume => _volume;

  /// Varsayılan maç hızı çarpanı: 1, 2 veya 4.
  int get matchSpeed => _matchSpeed;

  /// Ses çalınacaksa etkin ses seviyesi çarpanı, kapalıysa 0.
  double get effectiveVolume => _soundEnabled ? _volume : 0;

  Future<void> load() async {
    if (_loaded) return;
    try {
      final preferences = await SharedPreferences.getInstance();
      _soundEnabled = preferences.getBool(_soundKey) ?? true;
      _volume = preferences.getDouble(_volumeKey) ?? 0.8;
      _matchSpeed = preferences.getInt(_speedKey) ?? 1;
      _loaded = true;
      notifyListeners();
    } on Object {
      // Ayarlar okunamazsa varsayılanlarla devam edilir.
    }
  }

  Future<void> setSoundEnabled(bool value) async {
    _soundEnabled = value;
    notifyListeners();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_soundKey, value);
  }

  Future<void> setVolume(double value) async {
    _volume = value.clamp(0, 1).toDouble();
    notifyListeners();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setDouble(_volumeKey, _volume);
  }

  Future<void> setMatchSpeed(int value) async {
    _matchSpeed = value;
    notifyListeners();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(_speedKey, value);
  }

  @visibleForTesting
  void resetForTest() {
    _soundEnabled = true;
    _volume = 0.8;
    _matchSpeed = 1;
    _loaded = false;
  }
}
