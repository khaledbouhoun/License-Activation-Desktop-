import 'package:softel_control/core/services/admin_session.dart';
import 'package:get/get.dart';
import 'package:softel_control/controller/dashboard_controller.dart';
import 'package:softel_control/core/functions/auth_post.dart';
import 'package:softel_control/linkapi.dart';
import 'package:softel_control/data/model/application_model.dart';
import 'dart:convert';
import 'package:softel_control/widget/ui/ui.dart';

class ApplicationController extends GetxController {
  DashboardController get _dashboardController =>
      Get.find<DashboardController>();
  final RxList<ApplicationModel> applications = <ApplicationModel>[].obs;
  final RxList<ApplicationModel> filteredApplications =
      <ApplicationModel>[].obs;

      

  final RxBool isLoading = false.obs;
  RxString get searchQuery => _dashboardController.searchQuery;

  @override
  void onInit() {
    super.onInit();
    // Data loads after login (AuthController reloads it); before that the
    // server would answer 401.
    if (AdminSession.isSignedIn) loadApplications();
  }

  @override
  void onClose() {
    super.onClose();
    applications.close();
    filteredApplications.close();
    isLoading.close();
    searchQuery.close();
  }

  Future<void> loadApplications() async {
    try {
      isLoading.value = true;
      var response = await authGet(AppLink.applications);

      if (response.statusCode == 200) {
        dynamic responseBody = jsonDecode(response.body);
        List<dynamic> data = [];
        if (responseBody is Map && responseBody['data'] != null) {
          data = responseBody['data'];
        } else if (responseBody is List) {
          data = responseBody;
        }

        applications.value = data
            .map((e) => ApplicationModel.fromJson(e))
            .toList();
        filterApplications();
      } else {
        AppNotify.snackbar(
          "Error",
          "Failed to load applications: ${response.statusCode}",
        );
      }
    } catch (e) {
      AppNotify.snackbar("Error", "Exception loading applications: $e");
    } finally {
      isLoading.value = false;
    }
  }

  void filterApplications() {
    if (searchQuery.value.isEmpty) {
      filteredApplications.value = applications;
    } else {
      filteredApplications.value = applications
          .where(
            (c) => (c.name).toLowerCase().contains(
              searchQuery.value.toLowerCase(),
            ),
          )
          .toList();
    }
  }

  void updateSearchQuery(String query) {
    searchQuery.value = query;
    filterApplications();
  }

  Future<void> addApplication(ApplicationModel application) async {
    try {
      var response = await authPost(AppLink.applications, application.toJson());
      if (response.statusCode == 200 || response.statusCode == 201) {
        AppNotify.snackbar("Success", "Application added");
        await loadApplications();
      } else {
        AppNotify.snackbar("Error", "Failed to add application: ${response.body}");
      }
    } catch (e) {
      AppNotify.snackbar("Error", "Exception: $e");
    }
  }

  Future<void> editApplication(ApplicationModel application) async {
    try {
      var response = await authPut(
        "${AppLink.applications}/${application.id}",
        application.toJson(),
      );
      if (response.statusCode == 200) {
        AppNotify.snackbar("Success", "Application updated");
        await loadApplications();
      } else {
        AppNotify.snackbar("Error", "Failed to update application: ${response.body}");
      }
    } catch (e) {
      AppNotify.snackbar("Error", "Exception: $e");
    }
  }

  // Future<void> deleteApplication(ApplicationModel application) async {
  //   try {
  //     var response = await authDelete(
  //       "${AppLink.applications}/${application.id}",
  //       {},
  //     );
  //     if (response.statusCode == 200 || response.statusCode == 204) {
  //       AppNotify.snackbar("Success", "Application deleted");
  //       applications.removeWhere((c) => c.id == application.id);
  //       filterApplications();
  //     } else {
  //       AppNotify.snackbar("Error", "Failed to delete application: ${response.body}");
  //     }
  //   } catch (e) {
  //     AppNotify.snackbar("Error", "Exception: $e");
  //   }
  // }

}
