import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const supportedLangs = ['fr', 'en', 'ar'];
const langNames = {'fr': 'Français', 'en': 'English', 'ar': 'العربية'};

/// Préférences de l'utilisateur : langue, thème, délai de paiement par défaut.
class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final AppSettings instance = AppSettings._();

  SharedPreferences? _prefs;
  String lang = 'fr';
  ThemeMode themeMode = ThemeMode.system;
  int paymentDays = 30;
  bool onboardingHidden = false;

  bool get isRtl => lang == 'ar';
  Locale get locale => Locale(lang);

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final device = PlatformDispatcher.instance.locale.languageCode;
    lang = _prefs!.getString('lang') ?? (supportedLangs.contains(device) ? device : 'fr');
    themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == _prefs!.getString('themeMode'),
      orElse: () => ThemeMode.system,
    );
    paymentDays = _prefs!.getInt('paymentDays') ?? 30;
    onboardingHidden = _prefs!.getBool('onboardingHidden') ?? false;
  }

  Future<void> setLang(String v) async {
    lang = v;
    await _prefs?.setString('lang', v);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode v) async {
    themeMode = v;
    await _prefs?.setString('themeMode', v.name);
    notifyListeners();
  }

  Future<void> setPaymentDays(int v) async {
    paymentDays = v;
    await _prefs?.setInt('paymentDays', v);
    notifyListeners();
  }

  Future<void> setOnboardingHidden(bool v) async {
    onboardingHidden = v;
    await _prefs?.setBool('onboardingHidden', v);
    notifyListeners();
  }
}
