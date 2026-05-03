import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_colors.dart';

class AppSettings extends ChangeNotifier {
  AppSettings({
    Color? accentColor,
    double volume = 0.5,
    bool musicEnabled = true,
    int characterIndex = 0,
  })  : _accentColor = accentColor ?? AppColors.pink,
        _volume = volume,
        _musicEnabled = musicEnabled,
        _characterIndex = characterIndex;

  Color _accentColor;
  double _volume;
  bool _musicEnabled;
  int _characterIndex;

  Color get accentColor => _accentColor;
  double get volume => _volume;
  bool get musicEnabled => _musicEnabled;
  int get characterIndex => _characterIndex;

  static Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final accentColorIndex = prefs.getInt('accentColor') ?? 0;
    final volume = prefs.getDouble('volume') ?? 0.5;
    final musicEnabled = prefs.getBool('musicEnabled') ?? true;
    final characterIndex = prefs.getInt('characterIndex') ?? 0;

    final accentColor = _colorFromIndex(accentColorIndex);

    return AppSettings(
      accentColor: accentColor,
      volume: volume,
      musicEnabled: musicEnabled,
      characterIndex: characterIndex,
    );
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('accentColor', _colorToIndex(_accentColor));
    await prefs.setDouble('volume', _volume);
    await prefs.setBool('musicEnabled', _musicEnabled);
    await prefs.setInt('characterIndex', _characterIndex);
  }

  void setAccentColor(Color color) {
    if (color == _accentColor) {
      return;
    }
    _accentColor = color;
    notifyListeners();
    save();
  }

  void setVolume(double value) {
    if (value == _volume) {
      return;
    }
    _volume = value;
    notifyListeners();
    save();
  }

  void setMusicEnabled(bool value) {
    if (value == _musicEnabled) {
      return;
    }
    _musicEnabled = value;
    notifyListeners();
    save();
  }

  void setCharacterIndex(int index) {
    if (index == _characterIndex) {
      return;
    }
    _characterIndex = index;
    notifyListeners();
    save();
  }

  static Color _colorFromIndex(int index) {
    final colors = [AppColors.pink, AppColors.orange, AppColors.blue];
    return colors[index % colors.length];
  }

  static int _colorToIndex(Color color) {
    final colors = [AppColors.pink, AppColors.orange, AppColors.blue];
    return colors.indexOf(color);
  }
}

class AppSettingsScope extends InheritedNotifier<AppSettings> {
  const AppSettingsScope({
    super.key,
    required AppSettings settings,
    required super.child,
  }) : super(notifier: settings);

  static AppSettings of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AppSettingsScope>();
    assert(scope != null, 'AppSettingsScope not found in widget tree.');
    return scope!.notifier!;
  }
}
