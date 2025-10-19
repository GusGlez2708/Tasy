import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:tasy/constants/app_constants.dart';
import 'package:tasy/models/task.dart';
import 'package:tasy/providers/app_provider.dart';

import 'package:tasy/widgets/task_modal.dart';
import 'package:tasy/services/notification_service.dart';

class TaskItem extends StatelessWidget {
  final Task task;

  const TaskItem({super.key, required this.task});

  @override
  Widget build(BuildContext context) {
    final appProvider = context.read<AppProvider>();
    final theme = Theme.of(context);
    final statusColor = AppConstants.statusColors[task.status]!;

    return Dismissible(
      key: Key(task.id),
      direction: DismissDirection.startToEnd,
      onDismissed: (direction) {
        appProvider.moveTaskToTrash(task.id);
        NotificationService().cancelTaskNotifications(task.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"${task.title}" movida a la papelera.'),
            action: SnackBarAction(
              label: 'DESHACER',
              onPressed: () => appProvider.restoreTask(task.id), // This is a simplified undo
            ),
          ),
        );
      },
      background: Container(
        decoration: BoxDecoration(
          color: Colors.redAccent,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Icon(Icons.delete_sweep_outlined, color: Colors.white),
      ),
      child: Card(
        elevation: 1,
        margin: const EdgeInsets.symmetric(vertical: 4),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: theme.dividerColor, width: 0.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: ListTile(
          onTap: () => showTaskModal(context, task: task),
          title: Text(task.title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('Vence: ${DateFormat('d MMM, HH:mm', 'es').format(task.dueDate)} h'),
          trailing: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: statusColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: statusColor.withOpacity(0.7),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
