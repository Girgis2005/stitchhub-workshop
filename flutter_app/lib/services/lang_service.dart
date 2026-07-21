import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LangService extends ChangeNotifier {
  String _lang = 'ar';
  String get lang => _lang;
  bool get isAr => _lang == 'ar';

  LangService() {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _lang = prefs.getString('lang') ?? 'ar';
    notifyListeners();
  }

  Future<void> toggle() async {
    _lang = _lang == 'ar' ? 'en' : 'ar';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lang', _lang);
    notifyListeners();
  }

  String t(String ar, String en) => isAr ? ar : en;
}
