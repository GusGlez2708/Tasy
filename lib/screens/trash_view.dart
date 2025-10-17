import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:tasy/providers/app_provider.dart';

class TrashView extends StatelessWidget {
  const TrashView({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, appProvider, child) {
        final theme = Theme.of(context);

        if (appProvider.trash.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                 Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    shape: BoxShape.circle,
                  ),
                  child: SvgPicture.asset(
                    'assets/icons/trash.svg',
                    width: 48,
                    colorFilter: ColorFilter.mode(theme.iconTheme.color!.withOpacity(0.5), BlendMode.srcIn),
                  ),
                ),
                const SizedBox(height: 24),
                Text('La papelera está vacía', style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  'Las tareas eliminadas aparecerán aquí.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(8.0),
          itemCount: appProvider.trash.length,
          itemBuilder: (context, index) {
            final task = appProvider.trash[index];
            return Card(
              elevation: 1,
              margin: const EdgeInsets.symmetric(vertical: 4),
              shape: RoundedRectangleBorder(
                side: BorderSide(color: theme.dividerColor, width: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                title: Text(task.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(task.description, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: SvgPicture.asset('assets/icons/arrow_path.svg', width: 22, colorFilter: const ColorFilter.mode(Colors.green, BlendMode.srcIn)),
                      onPressed: () => appProvider.restoreTask(task.id),
                      tooltip: 'Restaurar',
                    ),
                    IconButton(
                      icon: SvgPicture.asset('assets/icons/trash.svg', width: 22, colorFilter: const ColorFilter.mode(Colors.red, BlendMode.srcIn)),
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Eliminar Permanentemente'),
                            content: const Text('¿Estás seguro de que quieres eliminar esta tarea permanentemente?'),
                            actions: [
                              TextButton(child: const Text('Cancelar'), onPressed: () => Navigator.of(ctx).pop()),
                              TextButton(
                                child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
                                onPressed: () {
                                  appProvider.deleteTaskPermanently(task.id);
                                  Navigator.of(ctx).pop();
                                },
                              ),
                            ],
                          ),
                        );
                      },
                      tooltip: 'Eliminar Permanentemente',
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}