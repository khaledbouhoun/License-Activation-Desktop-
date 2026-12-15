import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:softel_control/core/services/services.dart';

/// Light or dark appearance, remembered between launches.
class ThemeController extends GetxController {
  static const _prefKey = 'theme_mode';

  final Rx<ThemeMode> mode = ThemeMode.dark.obs;

  @override
  void onInit() {
    super.onInit();
    final saved = _prefs?.getString(_prefKey);
    mode.value = saved == 'light' ? ThemeMode.light : ThemeMode.dark;
  }

  bool get isDark => mode.value == ThemeMode.dark;

  void toggle() {
    mode.value = isDark ? ThemeMode.light : ThemeMode.dark;
    Get.changeThemeMode(mode.value);
    _prefs?.setString(_prefKey, isDark ? 'dark' : 'light');
  }

  SharedPreferences? get _prefs => Get.isRegistered<MyServices>() ? Get.find<MyServices>().sharedPreferences : null;
}
