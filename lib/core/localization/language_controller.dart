import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_strings.dart';

/// Lightweight global language controller supporting English ('en') and Bahasa Melayu ('ms').
/// Persists selection in SharedPreferences and immediately rebuilds subscribed widgets.
class LanguageController extends ValueNotifier<String> {
  static const String _prefKey = 'obp_app_language_code';
  static const String english = 'en';
  static const String malay = 'ms';

  static final LanguageController instance = LanguageController._();

  LanguageController._() : super(english);

  String get languageCode => value;
  bool get isMalay => value == malay;
  bool get isEnglish => value == english;
  String get shortLabel => isMalay ? 'BM' : 'EN';
  Locale get locale => Locale(value);

  static String normalizeCode(String input) {
    final lower = input.trim().toLowerCase();
    if (lower == 'ms' || lower == 'bm' || lower == 'my' || lower == 'bahasa melayu') {
      return malay;
    }
    return english;
  }

  /// Loads saved language preference before app startup.
  Future<void> loadSavedLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved != null && saved.isNotEmpty) {
        final normalized = normalizeCode(saved);
        if (value != normalized) {
          value = normalized;
        }
      }
    } catch (e) {
      debugPrint('[LanguageController] Failed to load saved language: $e');
    }
  }

  /// Updates active language immediately and saves to SharedPreferences.
  Future<void> setLanguage(String code) async {
    final normalized = normalizeCode(code);
    if (value != normalized) {
      value = normalized;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, normalized);
    } catch (e) {
      debugPrint('[LanguageController] Failed to save language: $e');
    }
  }
}

/// InheritedNotifier scope placed above MaterialApp so every active screen
/// (including const tabs inside IndexedStack) rebuilds immediately on language change.
class LanguageScope extends InheritedNotifier<LanguageController> {
  const LanguageScope({
    super.key,
    required LanguageController controller,
    required super.child,
  }) : super(notifier: controller);

  static LanguageController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<LanguageScope>();
    return scope?.notifier ?? LanguageController.instance;
  }
}

/// Top-level translation helper using the active LanguageController language.
String tr(String key, {Map<String, String>? params}) {
  return AppStrings.translate(
    key,
    languageCode: LanguageController.instance.languageCode,
    params: params,
  );
}

/// BuildContext extension that subscribes the widget to LanguageScope so it rebuilds
/// immediately whenever the driver switches between EN and BM.
extension LocalizationContextExt on BuildContext {
  String tr(String key, {Map<String, String>? params}) {
    final langCode = LanguageScope.of(this).languageCode;
    return AppStrings.translate(
      key,
      languageCode: langCode,
      params: params,
    );
  }

  LanguageController get languageController => LanguageScope.of(this);
}
