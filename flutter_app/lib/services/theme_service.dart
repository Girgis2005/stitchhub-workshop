import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeColor {
  final String name;
  final Color color;
  final Color dark;
  ThemeColor(this.name, this.color, this.dark);
}

class ThemeService extends ChangeNotifier {
  static final List<ThemeColor> themeColors = [
    ThemeColor('black', const Color(0xFF1e1e1e), const Color(0xFF111111)),
    ThemeColor('purple', const Color(0xFF5b5fe3), const Color(0xFF4a4ed1)),
    ThemeColor('red', const Color(0xFFef4444), const Color(0xFFdc2626)),
    ThemeColor('crimson', const Color(0xFFdc143c), const Color(0xFFb91030)),
    ThemeColor('green', const Color(0xFF10b981), const Color(0xFF059669)),
    ThemeColor('emerald', const Color(0xFF059669), const Color(0xFF047857)),
    ThemeColor('lime', const Color(0xFF84cc16), const Color(0xFF65a30d)),
    ThemeColor('blue', const Color(0xFF3b82f6), const Color(0xFF2563eb)),
    ThemeColor('sky', const Color(0xFF0ea5e9), const Color(0xFF0284c7)),
    ThemeColor('navy', const Color(0xFF1e3a8a), const Color(0xFF172554)),
    ThemeColor('orange', const Color(0xFFf97316), const Color(0xFFea580c)),
    ThemeColor('amber', const Color(0xFFf59e0b), const Color(0xFFd97706)),
    ThemeColor('pink', const Color(0xFFec4899), const Color(0xFFdb2777)),
    ThemeColor('rose', const Color(0xFFf43f5e), const Color(0xFFe11d48)),
    ThemeColor('fuchsia', const Color(0xFFd946ef), const Color(0xFFc026d3)),
    ThemeColor('teal', const Color(0xFF14b8a6), const Color(0xFF0d9488)),
    ThemeColor('cyan', const Color(0xFF06b6d4), const Color(0xFF0891b2)),
    ThemeColor('indigo', const Color(0xFF6366f1), const Color(0xFF4f46e5)),
    ThemeColor('violet', const Color(0xFF8b5cf6), const Color(0xFF7c3aed)),
    ThemeColor('gold', const Color(0xFFc8a62e), const Color(0xFFa88c1f)),
    ThemeColor('brown', const Color(0xFF92400e), const Color(0xFF78350f)),
    ThemeColor('maroon', const Color(0xFF831843), const Color(0xFF701a36)),
    ThemeColor('slate', const Color(0xFF475569), const Color(0xFF334155)),
    ThemeColor('gray', const Color(0xFF6b7280), const Color(0xFF4b5563)),
  ];

  String _currentName = 'purple';
  ThemeMode _themeMode = ThemeMode.system;

  ThemeService() {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _currentName = prefs.getString('themeColor') ?? 'purple';
    final mode = prefs.getString('themeMode') ?? 'system';
    _themeMode = mode == 'dark' ? ThemeMode.dark : mode == 'light' ? ThemeMode.light : ThemeMode.system;
    notifyListeners();
  }

  ThemeColor get current =>
      themeColors.firstWhere((t) => t.name == _currentName,
          orElse: () => themeColors[1]);

  Color get primaryColor => current.color;
  Color get primaryDark => current.dark;
  String get currentName => _currentName;
  ThemeMode get themeMode => _themeMode;

  Future<void> setTheme(String name) async {
    _currentName = name;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('themeColor', name);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('themeMode',
        mode == ThemeMode.dark ? 'dark' : mode == ThemeMode.light ? 'light' : 'system');
    notifyListeners();
  }
}
