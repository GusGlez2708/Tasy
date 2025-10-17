import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:tasy/constants/app_constants.dart';
import 'package:tasy/models/task_status.dart';
import 'package:tasy/models/view_type.dart';
import 'package:tasy/providers/app_provider.dart';

import 'package:tasy/widgets/task_modal.dart';

class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;

  const AppHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    final appProvider = context.watch<AppProvider>();
    final theme = Theme.of(context);

    Color getFilterColor() {
      if (appProvider.activeFilter.isAll) {
        return theme.chipTheme.backgroundColor ?? theme.colorScheme.surface;
      }
      return AppConstants.statusColors[appProvider.activeFilter.status] ?? Colors.grey;
    }

    Widget buildDefaultActions() {
      return Row(
        children: [
          // Filter Button
          if (appProvider.activeView == ViewType.list)
            PopupMenuButton<AppFilter>(
              onSelected: (filter) => appProvider.setFilter(filter),
              itemBuilder: (context) => [
                const PopupMenuItem(value: AppFilter.all, child: Text('Todas')),
                ...TaskStatus.values.map((status) => PopupMenuItem(
                      value: AppFilter.fromStatus(status),
                      child: Text(AppConstants.statusNames[status]!),
                    )),
              ],
              child: CircleAvatar(
                backgroundColor: getFilterColor(),
                child: SvgPicture.asset(
                  'assets/icons/filter.svg',
                  width: 20,
                  colorFilter: ColorFilter.mode(getFilterColor().computeLuminance() > 0.5 ? Colors.black : Colors.white, BlendMode.srcIn),
                ),
              ),
            ),
          const SizedBox(width: 8),

          // View Toggle
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: SvgPicture.asset('assets/icons/list.svg', width: 20, colorFilter: ColorFilter.mode(theme.iconTheme.color!, BlendMode.srcIn)),
                  onPressed: () => appProvider.setView(ViewType.list),
                  isSelected: appProvider.activeView == ViewType.list,
                  style: IconButton.styleFrom(backgroundColor: theme.scaffoldBackgroundColor),
                ),
                IconButton(
                  icon: SvgPicture.asset('assets/icons/calendar.svg', width: 20, colorFilter: ColorFilter.mode(theme.iconTheme.color!, BlendMode.srcIn)),
                  onPressed: () => appProvider.setView(ViewType.calendar),
                  isSelected: appProvider.activeView == ViewType.calendar,
                  style: IconButton.styleFrom(backgroundColor: theme.scaffoldBackgroundColor),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // New Task Button
          ElevatedButton.icon(
            icon: SvgPicture.asset('assets/icons/plus.svg', width: 20, colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn)),
            label: const Text('Nueva Tarea'),
            onPressed: () => showTaskModal(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      );
    }

    Widget buildTrashActions(BuildContext context) {
      return ElevatedButton.icon(
        icon: SvgPicture.asset('assets/icons/trash.svg', width: 20, colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn)),
        label: const Text('Vaciar Papelera'),
        onPressed: appProvider.trash.isEmpty
            ? null
            : () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Vaciar Papelera'),
                    content: const Text('¿Estás seguro de que quieres vaciar la papelera? Esta acción no se puede deshacer.'),
                    actions: [
                      TextButton(child: const Text('Cancelar'), onPressed: () => Navigator.of(ctx).pop()),
                      TextButton(
                        child: const Text('Vaciar'),
                        onPressed: () {
                          appProvider.deleteAllTrash();
                          Navigator.of(ctx).pop();
                        },
                      ),
                    ],
                  ),
                );
              },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }

    return AppBar(
      title: Text(title),
      centerTitle: false,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16.0),
          child: appProvider.activeView == ViewType.trash
              ? buildTrashActions(context)
              : buildDefaultActions(),
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
