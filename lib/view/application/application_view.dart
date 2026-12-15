import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:softel_control/controller/application_controller.dart';
import 'package:softel_control/data/model/application_model.dart';
import 'package:softel_control/view/application/add_edit_application_dialog.dart';
import 'package:softel_control/widget/ui/ui.dart';

/// Search text of the applications page, kept while moving between pages.
final RxString _query = ''.obs;

class ApplicationView extends GetView<ApplicationController> {
  const ApplicationView({super.key});

  void _openDialog(BuildContext context, [ApplicationModel? application]) =>
      showDialog(context: context, builder: (_) => AddEditApplicationDialog(application: application));

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final q = _query.value.trim().toLowerCase();
      final all = controller.applications;
      final list = q.isEmpty ? all.toList() : all.where((a) => a.name.toLowerCase().contains(q)).toList();
      return Column(
        children: [
          RefreshBar(active: controller.isLoading.value && all.isNotEmpty),
          Expanded(
            child: PageScaffold(
              header: PageHeader(
                title: 'Applications',
                subtitle: 'Apps that licences and subscriptions are sold for',
                actions: [
                  AppButton(
                    label: 'New application',
                    icon: Icons.add_rounded,
                    kind: ButtonKind.primary,
                    onPressed: () => _openDialog(context),
                  ),
                ],
              ),
              toolbar: SearchField(
                hint: 'Search applications',
                initialValue: _query.value,
                onChanged: (v) => _query.value = v,
              ),
              child: controller.isLoading.value && all.isEmpty
                  ? const LoadingState(label: 'Loading applications…')
                  : Align(
                      alignment: Alignment.topLeft,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 860),
                        child: _table(context, list, all.isEmpty, q),
                      ),
                    ),
            ),
          ),
        ],
      );
    });
  }

  Widget _table(BuildContext context, List<ApplicationModel> list, bool none, String q) {
    final c = context.colors;
    final t = context.text;
    return TableFrame(
      minWidth: 520,
      child: Column(
        children: [
          const TableHeaderRow(
            cells: [
              TCell(flex: 4, child: Text('Application')),
              TCell(width: 140, child: Text('Added')),
              TCell(width: 48, child: SizedBox()),
            ],
          ),
          Expanded(
            child: list.isEmpty
                ? (none
                      ? EmptyState(
                          icon: Icons.widgets_outlined,
                          title: 'No applications yet',
                          message: 'Add the apps you sell so subscriptions can be created for them.',
                          action: AppButton(
                            label: 'New application',
                            icon: Icons.add_rounded,
                            kind: ButtonKind.primary,
                            onPressed: () => _openDialog(context),
                          ),
                        )
                      : EmptyState(icon: Icons.search_off_rounded, title: 'No application matches “$q”'))
                : Scrollbar(
                    child: ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (context, index) {
                        final application = list[index];
                        return HoverRow(
                          onTap: () => _openDialog(context, application),
                          onContextMenu: (pos) async {
                            final a = await showContextMenuAt<String>(context, pos, const [
                              MenuAction('edit', 'Rename', Icons.edit_outlined),
                            ]);
                            if (a == 'edit' && context.mounted) _openDialog(context, application);
                          },
                          cells: [
                            TCell(
                              flex: 4,
                              child: Row(
                                children: [
                                  InitialsAvatar(name: application.name),
                                  const SizedBox(width: Space.x3),
                                  Expanded(
                                    child: Text(application.name, style: t.bodyStrong, overflow: TextOverflow.ellipsis),
                                  ),
                                ],
                              ),
                            ),
                            TCell(
                              width: 140,
                              child: Text(
                                DateFormat('dd MMM yyyy').format(application.createdAt),
                                style: t.numeric.copyWith(color: c.textSecondary),
                              ),
                            ),
                            TCell(
                              width: 48,
                              align: Alignment.centerRight,
                              child: AppIconButton(
                                icon: Icons.edit_outlined,
                                tooltip: 'Rename',
                                onPressed: () => _openDialog(context, application),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
