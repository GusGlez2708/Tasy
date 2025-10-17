import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tasy/models/view_type.dart';
import 'package:tasy/providers/app_provider.dart';
import '../widgets/app_header.dart';
import '../widgets/sidebar.dart';
import 'task_list_view.dart';
import 'calendar_view.dart';
import 'trash_view.dart';

class Layout extends StatelessWidget {
  const Layout({super.key});

  Widget _buildContent(ViewType activeView) {
    switch (activeView) {
      case ViewType.list:
        return const TaskListView();
      case ViewType.calendar:
        return const CalendarView();
      case ViewType.trash:
        return const TrashView();
      default:
        return const TaskListView();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, appProvider, child) {
        final currentFolder = appProvider.currentPath.last;
        final titleText = appProvider.activeView == ViewType.trash
            ? 'Papelera'
            : (currentFolder?.name ?? 'Inicio');

        return Scaffold(
          appBar: AppHeader(title: titleText),
          drawer: const Sidebar(),
          body: Padding(
            padding: const EdgeInsets.all(8.0),
            child: _buildContent(appProvider.activeView),
          ),
        );
      },
    );
  }
}
