import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softel_control/controller/auth_controller.dart';
import 'package:softel_control/widget/ui/ui.dart';

class LoginScreen extends GetView<AuthController> {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Ensure controller is initialized
    Get.put(AuthController());
    final c = context.colors;
    final t = context.text;

    return AppWindowFrame(
      titleBarColor: c.canvas,
      showTitle: false,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.x6),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Form(
              key: controller.formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Align(alignment: Alignment.centerLeft, child: BrandMark(size: 40)),
                  const SizedBox(height: Space.x6),
                  Text('Sign in to Softel Control', style: t.display),
                  const SizedBox(height: Space.x2),
                  Text(
                    'Enter the admin key to manage licences, subscriptions and tunnels.',
                    style: t.bodySecondary.copyWith(height: 1.5),
                  ),
                  const SizedBox(height: Space.x8),
                  LabeledField(
                    label: 'Admin key',
                    child: Obx(
                      () => TextFormField(
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter the admin key';
                          }
                          return null;
                        },
                        onFieldSubmitted: (v) => controller.login(),
                        controller: controller.passwordController,
                        autofocus: true,
                        obscureText: controller.hidePassword.value,
                        style: t.mono,
                        decoration: InputDecoration(
                          hintText: 'Paste the key',
                          hintStyle: t.body.copyWith(color: c.textTertiary),
                          contentPadding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: 12),
                          prefixIcon: const Icon(Icons.key_outlined, size: 17),
                          suffixIcon: IconButton(
                            tooltip: controller.hidePassword.value ? 'Show key' : 'Hide key',
                            iconSize: 17,
                            icon: Icon(
                              controller.hidePassword.value ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                            ),
                            onPressed: controller.showPassword,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Server answer (wrong key, no connection)
                  Obx(
                    () => AnimatedSize(
                      duration: Motion.base,
                      curve: Motion.curve,
                      child: controller.errorText.value.isEmpty
                          ? const SizedBox(width: double.infinity)
                          : Padding(
                              padding: const EdgeInsets.only(top: Space.x3),
                              child: InlineAlert(message: controller.errorText.value),
                            ),
                    ),
                  ),
                  const SizedBox(height: Space.x5),
                  Obx(
                    () => SizedBox(
                      height: 40,
                      child: AppButton(
                        label: controller.isLoading.value ? 'Checking key…' : 'Sign in',
                        kind: ButtonKind.primary,
                        loading: controller.isLoading.value,
                        expand: true,
                        onPressed: () => controller.login(),
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.x6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.shield_outlined, size: 15, color: c.textTertiary),
                      const SizedBox(width: Space.x2),
                      Expanded(
                        child: Text(
                          'The key is checked by the server and kept in memory only. Logging out forgets it.',
                          style: t.caption,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
