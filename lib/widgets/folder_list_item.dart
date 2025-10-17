import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:tasy/models/folder.dart';
import 'package:tasy/providers/app_provider.dart';

class FolderListItem extends StatefulWidget {
  final Folder folder;
  final int level;
  final Function(String?) onSelect;
  final Function(Folder) onLongPress;

  const FolderListItem({
    super.key,
    required this.folder,
    required this.level,
    required this.onSelect,
    required this.onLongPress,
  });

  @override
  State<FolderListItem> createState() => _FolderListItemState();
}

class _FolderListItemState extends State<FolderListItem> {
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final appProvider = context.watch<AppProvider>();
    final childFolders = appProvider.folders.where((f) => f.parentId == widget.folder.id).toList();
    final currentFolderId = appProvider.currentPath.last?.id;
    final theme = Theme.of(context);
    final isSelected = currentFolderId == widget.folder.id;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: isSelected ? theme.colorScheme.primary.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: () => widget.onSelect(widget.folder.id),
            onLongPress: () => widget.onLongPress(widget.folder),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: EdgeInsets.only(left: (widget.level * 16.0) + 8.0, right: 8.0, top: 4.0, bottom: 4.0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      if (childFolders.isNotEmpty) {
                        setState(() => _isOpen = !_isOpen);
                      }
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      color: Colors.transparent, // To make the gesture detector work on empty space
                      child: childFolders.isNotEmpty
                          ? Icon(
                              _isOpen ? Icons.expand_more : Icons.chevron_right,
                              size: 20,
                              color: theme.iconTheme.color,
                            )
                          : const SizedBox(),
                    ),
                  ),
                  SvgPicture.asset(
                    'assets/icons/folder.svg',
                    width: 22,
                    colorFilter: ColorFilter.mode(widget.folder.color, BlendMode.srcIn),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.folder.name,
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? theme.colorScheme.primary : theme.textTheme.bodyLarge?.color,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_isOpen && childFolders.isNotEmpty)
          Column(
            children: childFolders
                .map((child) => FolderListItem(
                      folder: child,
                      level: widget.level + 1,
                      onSelect: widget.onSelect,
                      onLongPress: widget.onLongPress,
                    ))
                .toList(),
          ),
      ],
    );
  }
}
