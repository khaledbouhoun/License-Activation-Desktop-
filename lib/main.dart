import 'package:softel_control/core/intialbindings.dart';
import 'package:softel_control/core/services/services.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softel_control/core/theme/app_theme.dart';
import 'package:softel_control/core/theme/theme_controller.dart';
import 'package:softel_control/view/auth/login_screen.dart';
import 'package:window_manager/window_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await windowsInitialize();

  await initialServices();
  Get.put(ThemeController(), permanent: true);
  runApp(const MyApp());
}

Future<void> windowsInitialize() async {
  await windowManager.ensureInitialized();
  windowManager.waitUntilReadyToShow(null, () async {
    await windowManager.setMinimumSize(const Size(1024, 640));
    await windowManager.maximize();
    await windowManager.setTitleBarStyle(TitleBarStyle.hidden, windowButtonVisibility: false);
    await windowManager.center();
    await windowManager.show();
    await windowManager.focus();
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Softel Control",
      theme: AppThemes.light,
      darkTheme: AppThemes.dark,
      themeMode: Get.find<ThemeController>().mode.value,
      initialBinding: InitialBindings(),
      defaultTransition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
      locale: const Locale('en', 'DZ'),
      home: const LoginScreen(),
    );
  }
}
