// lib/controllers/auth_controller.dart
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:softel_control/controller/application_controller.dart';
import 'package:softel_control/controller/client_controller.dart';
import 'package:softel_control/controller/dashboard_controller.dart';
import 'package:softel_control/controller/subscription_controller.dart';
import 'package:softel_control/core/config/app_config.dart';
import 'package:softel_control/core/services/admin_session.dart';
import 'package:softel_control/linkapi.dart';
import 'package:softel_control/main_screen.dart';
import 'package:softel_control/view/auth/login_screen.dart';

/// The key as pasted, without spaces, tabs or line breaks copied along with it.
String normalizeAdminKey(String input) => input.replaceAll(RegExp(r'\s'), '');

/// Result of checking an admin key against the server.
enum AdminKeyCheck { valid, invalid, unreachable }

class AuthController extends GetxController {
  TextEditingController passwordController = TextEditingController();

  RxBool isLoading = false.obs;
  RxBool hidePassword = true.obs;
  RxString errorText = ''.obs;
  GlobalKey<FormState> formKey = GlobalKey<FormState>();

  // Show/Hide password
  void showPassword() {
    hidePassword.value = !hidePassword.value;
  }

  /// Asks the server whether [key] is the admin key. Only HTTP 200 counts.
  static Future<AdminKeyCheck> checkAdminKey(String key, {http.Client? client}) async {
    final c = client ?? http.Client();
    try {
      final response = await c
          .get(Uri.parse(AppLink.adminPing), headers: {'Accept': 'application/json', 'X-DESKTOP-APP-KEY': key})
          .timeout(const Duration(seconds: 20));
      if (response.statusCode == 200) return AdminKeyCheck.valid;
      if (response.statusCode == 401 || response.statusCode == 403) return AdminKeyCheck.invalid;
      return AdminKeyCheck.unreachable;
    } on SocketException {
      return AdminKeyCheck.unreachable;
    } on TimeoutException {
      return AdminKeyCheck.unreachable;
    } on http.ClientException {
      return AdminKeyCheck.unreachable;
    } on ArgumentError {
      return AdminKeyCheck.invalid; // e.g. characters not allowed in a header
    } finally {
      if (client == null) c.close();
    }
  }

  // Login: the shared password is checked here, then the admin key built
  // into the app is checked by the server and kept in memory for requests.
  Future<void> login() async {
    errorText.value = '';
    if (!formKey.currentState!.validate()) return;

    isLoading.value = true;
    try {
      if (!AppConfig.checkPassword(passwordController.text)) {
        await Future<void>.delayed(const Duration(milliseconds: 600));
        errorText.value = 'Incorrect password';
        return;
      }
      if (!AppConfig.hasAdminKey) {
        errorText.value = 'This build has no admin key. Rebuild it with config/local.json (see README).';
        return;
      }
      final key = normalizeAdminKey(AppConfig.adminKey);
      switch (await checkAdminKey(key)) {
        case AdminKeyCheck.valid:
          AdminSession.signIn(key);
          passwordController.clear();
          _reloadData();
          Get.offAll(() => MainScreen());
        case AdminKeyCheck.invalid:
          errorText.value = 'The server rejected the admin key in this build. Rebuild the app with the current key.';
        case AdminKeyCheck.unreachable:
          errorText.value = 'Cannot reach the server. Check the internet connection and try again.';
      }
    } finally {
      isLoading.value = false;
    }
  }

  /// Controllers are created before login, so their first load had no key.
  void _reloadData() {
    if (Get.isRegistered<ClientController>()) Get.find<ClientController>().loadClients();
    if (Get.isRegistered<ApplicationController>()) Get.find<ApplicationController>().loadApplications();
    if (Get.isRegistered<SubscriptionController>()) {
      Get.find<SubscriptionController>().loadSubscriptions().then((_) {
        if (Get.isRegistered<DashboardController>()) Get.find<DashboardController>().refreshDashboard();
      });
    }
  }

  // Logout: forget the session and go back to the login screen.
  Future<void> logout() async {
    AdminSession.signOut();
    Get.offAll(() => const LoginScreen());
  }
}
