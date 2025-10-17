import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:tasy/providers/app_provider.dart';
import 'package:tasy/widgets/task_item.dart';

class TaskListView extends StatelessWidget {
  const TaskListView({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, appProvider, child) {
        final currentFolderId = appProvider.currentPath.last?.id;
        final filteredTasks = appProvider.tasks
            .where((task) => task.folderId == currentFolderId)
            .where((task) {
              if (appProvider.activeFilter.isAll) return true;
              return task.status == appProvider.activeFilter.status;
            })
            .toList();

        if (filteredTasks.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    shape: BoxShape.circle,
                  ),
                  child: SvgPicture.asset(
                    'assets/icons/list.svg',
                    width: 48,
                    colorFilter: ColorFilter.mode(Theme.of(context).iconTheme.color!.withOpacity(0.5), BlendMode.srcIn),
                  ),
                ),
                const SizedBox(height: 24),
                Text('No hay tareas aquí', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  '¡Crea una nueva tarea para empezar!',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(8.0),
          itemCount: filteredTasks.length,
          itemBuilder: (context, index) {
            final task = filteredTasks[index];
            return TaskItem(task: task);
          },
        );
      },
    );
  }
}