import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:tasy/constants/app_constants.dart';
import 'package:tasy/models/folder.dart';
import 'package:tasy/models/theme_type.dart';
import 'package:tasy/models/view_type.dart';
import 'package:tasy/providers/app_provider.dart';
import 'folder_list_item.dart';

class Sidebar extends StatelessWidget {
  const Sidebar({super.key});

  void _showAddFolderDialog(BuildContext context) {
    final appProvider = context.read<AppProvider>();
    final nameController = TextEditingController();
    Color selectedColor = AppConstants.folderColors[0];
    final currentFolderId = appProvider.currentPath.last?.id;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Nueva Carpeta'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(hintText: 'Nombre de la carpeta'),
                    autofocus: true,
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: AppConstants.folderColors.map((color) {
                      return GestureDetector(
                        onTap: () => setDialogState(() => selectedColor = color),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selectedColor == color
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).dividerColor,
                              width: selectedColor == color ? 3 : 1,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (nameController.text.trim().isEmpty) return;
                    final newFolder = Folder(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      name: nameController.text.trim(),
                      color: selectedColor,
                      parentId: currentFolderId,
                    );
                    appProvider.addFolder(newFolder);
                    Navigator.pop(context);
                  },
                  child: const Text('Crear'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showFolderContextMenu(BuildContext context, Folder folder) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Wrap(
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Editar'),
              onTap: () {
                Navigator.pop(context);
                _showEditFolderDialog(context, folder);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Eliminar'),
              onTap: () {
                Navigator.pop(context);
                _showDeleteConfirmationDialog(context, folder);
              },
            ),
          ],
        );
      },
    );
  }

  void _showEditFolderDialog(BuildContext context, Folder folder) {
    final appProvider = context.read<AppProvider>();
    final nameController = TextEditingController(text: folder.name);
    Color selectedColor = folder.color;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Editar Carpeta'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(hintText: 'Nombre de la carpeta'),
                    autofocus: true,
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: AppConstants.folderColors.map((color) {
                      return GestureDetector(
                        onTap: () => setDialogState(() => selectedColor = color),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selectedColor == color
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).dividerColor,
                              width: selectedColor == color ? 3 : 1,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (nameController.text.trim().isEmpty) return;
                    final updatedFolder = folder.copyWith(
                      name: nameController.text.trim(),
                      color: selectedColor,
                    );
                    appProvider.updateFolder(updatedFolder);
                    Navigator.pop(context);
                  },
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showDeleteConfirmationDialog(BuildContext context, Folder folder) {
    final appProvider = context.read<AppProvider>();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Eliminar Carpeta'),
          content: const Text('¿Estás seguro de que quieres eliminar esta carpeta? Las tareas que contiene se moverán a la papelera.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                appProvider.deleteFolder(folder.id);
                Navigator.pop(context);
              },
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = context.watch<AppProvider>();
    final currentFolderId = appProvider.currentPath.last?.id;
    final theme = Theme.of(context);

    void handleSelectFolder(String? folderId) {
      appProvider.setView(ViewType.list);
      appProvider.setPath(folderId);
      Navigator.pop(context); // Close drawer
    }

    return Drawer(
      child: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
            color: theme.appBarTheme.backgroundColor,
            child: Text(
              'Tasy',
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),

          // Navigation
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(8.0),
              children: [
                // Inicio (Home)
                ListTile(
                  leading: SvgPicture.asset(
                    'assets/icons/folder.svg',
                    width: 24,
                    colorFilter: ColorFilter.mode(theme.iconTheme.color!, BlendMode.srcIn),
                  ),
                  title: const Text('Inicio'),
                  selected: currentFolderId == null && appProvider.activeView != ViewType.trash,
                  onTap: () => handleSelectFolder(null),
                  selectedTileColor: theme.colorScheme.primary.withOpacity(0.1),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                
                // Folder List
                ...appProvider.folders
                    .where((f) => f.parentId == null)
                    .map((folder) => FolderListItem(
                          folder: folder,
                          level: 0,
                          onSelect: handleSelectFolder,
                          onLongPress: (folder) => _showFolderContextMenu(context, folder),
                        )),

                const Divider(height: 24),

                // Papelera (Trash)
                ListTile(
                  leading: SvgPicture.asset(
                    'assets/icons/trash.svg',
                    width: 24,
                    colorFilter: ColorFilter.mode(theme.iconTheme.color!, BlendMode.srcIn),
                  ),
                  title: const Text('Papelera'),
                  selected: appProvider.activeView == ViewType.trash,
                  onTap: () {
                    appProvider.setView(ViewType.trash);
                    Navigator.pop(context);
                  },
                  selectedTileColor: theme.colorScheme.primary.withOpacity(0.1),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ],
            ), 
          ),

          // Footer
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    icon: SvgPicture.asset('assets/icons/plus.svg', width: 20, colorFilter: ColorFilter.mode(theme.colorScheme.primary, BlendMode.srcIn)),
                    label: Text('Nueva Carpeta', style: TextStyle(color: theme.colorScheme.primary)),
                    style: TextButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () {
                      Navigator.pop(context); // Close drawer first
                      _showAddFolderDialog(context);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: SvgPicture.asset(
                    appProvider.theme == ThemeType.light ? 'assets/icons/moon.svg' : 'assets/icons/sun.svg',
                    width: 24,
                    colorFilter: ColorFilter.mode(theme.iconTheme.color!, BlendMode.srcIn),
                  ),
                  style: IconButton.styleFrom(
                     backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                     padding: const EdgeInsets.all(12),
                  ),
                  onPressed: () {
                    final newTheme = appProvider.theme == ThemeType.light ? ThemeType.dark : ThemeType.light;
                    appProvider.setTheme(newTheme);
                  },
                  tooltip: 'Cambiar tema',
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}