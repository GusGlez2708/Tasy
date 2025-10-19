import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/folder.dart';
import '../models/task.dart';
import '../models/task_status.dart';
import '../models/theme_type.dart';
import '../models/view_type.dart';
import '../services/notification_service.dart';

// Using a class to represent the filter type to handle 'all' or a specific TaskStatus
class AppFilter {
  final dynamic _value;
  const AppFilter._(this._value);

  static const AppFilter all = AppFilter._('all');
  
  factory AppFilter.fromStatus(TaskStatus status) => AppFilter._(status);

  bool get isAll => _value == 'all';
  TaskStatus? get status => _value is TaskStatus ? _value : null;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppFilter && other._value == _value;
  }

  @override
  int get hashCode => _value.hashCode;

  // For JSON serialization
  dynamic toJson() {
    if (isAll) return 'all';
    return status.toString().split('.').last;
  }

  factory AppFilter.fromJson(dynamic json) {
    if (json == 'all') return AppFilter.all;
    try {
      final status = TaskStatus.values.firstWhere((e) => e.toString().split('.').last == json);
      return AppFilter.fromStatus(status);
    } catch (e) {
      return AppFilter.all;
    }
  }
}

class AppProvider with ChangeNotifier {
  List<Folder> _folders = [];
  List<Task> _tasks = [];
  List<Task> _trash = [];
  ViewType _activeView = ViewType.list;
  AppFilter _activeFilter = AppFilter.all;
  List<Folder?> _currentPath = [null];
  ThemeType _theme = ThemeType.light;

  List<Folder> get folders => _folders;
  List<Task> get tasks => _tasks;
  List<Task> get trash => _trash;
  ViewType get activeView => _activeView;
  AppFilter get activeFilter => _activeFilter;
  List<Folder?> get currentPath => _currentPath;
  ThemeType get theme => _theme;

  AppProvider() {
    loadState().then((_) {
      _checkAndCompleteOverdueTasks();
    });
  }

  void _checkAndCompleteOverdueTasks() {
    final now = DateTime.now();
    bool changed = false;
    for (int i = 0; i < _tasks.length; i++) {
      final task = _tasks[i];
      if (task.status != TaskStatus.completed && task.dueDate.isBefore(now)) {
        _tasks[i] = task.copyWith(status: TaskStatus.completed, completedAt: now);
        NotificationService().cancelTaskNotifications(task.id);
        changed = true;
      }
    }
    if (changed) {
      _saveAndNotify();
    }
  }

  // --- State Modification Methods (Actions) ---

  void addFolder(Folder folder) {
    _folders.add(folder);
    _saveAndNotify();
  }

  void updateFolder(Folder folder) {
    final index = _folders.indexWhere((f) => f.id == folder.id);
    if (index != -1) {
      _folders[index] = folder;
      _saveAndNotify();
    }
  }

  void deleteFolder(String folderId) {
    final foldersToDelete = <String>{folderId};
    bool changed = true;
    while (changed) {
      changed = false;
      final sizeBefore = foldersToDelete.length;
      _folders.where((f) => f.parentId != null && foldersToDelete.contains(f.parentId)).forEach((f) {
        foldersToDelete.add(f.id);
      });
      if (foldersToDelete.length > sizeBefore) changed = true;
    }

    final tasksToMove = _tasks.where((t) => t.folderId != null && foldersToDelete.contains(t.folderId)).toList();
    for (final task in tasksToMove) {
      NotificationService().cancelTaskNotifications(task.id);
    }
    _trash.addAll(tasksToMove);

    _folders.removeWhere((f) => foldersToDelete.contains(f.id));
    _tasks.removeWhere((t) => t.folderId != null && foldersToDelete.contains(t.folderId));
    _currentPath = [null];
    _saveAndNotify();
  }

  void addTask(Task task) {
    _tasks.add(task);
    _saveAndNotify();
  }

  void updateTask(Task task) {
    final index = _tasks.indexWhere((t) => t.id == task.id);
    if (index != -1) {
      final oldTask = _tasks[index];
      if (task.status == TaskStatus.completed && oldTask.status != TaskStatus.completed) {
        NotificationService().cancelTaskNotifications(task.id);
      }
      _tasks[index] = task;
      _saveAndNotify();
    }
  }

  void moveTaskToTrash(String taskId) {
    final taskToTrash = _tasks.firstWhere((t) => t.id == taskId, orElse: () => throw Exception('Task not found'));
    NotificationService().cancelTaskNotifications(taskId);
    _tasks.removeWhere((t) => t.id == taskId);
    _trash.add(taskToTrash);
    _saveAndNotify();
  }

  void restoreTask(String taskId) {
    final taskToRestore = _trash.firstWhere((t) => t.id == taskId, orElse: () => throw Exception('Task not found'));
    _trash.removeWhere((t) => t.id == taskId);
    _tasks.add(taskToRestore);
    // Al restaurar, podrías volver a programar la notificación si la fecha aún es futura
    if (taskToRestore.dueDate.isAfter(DateTime.now())) {
      NotificationService().scheduleTaskNotifications(taskToRestore);
    }
    _saveAndNotify();
  }

  void deleteTaskPermanently(String taskId) {
    NotificationService().cancelTaskNotifications(taskId);
    _trash.removeWhere((t) => t.id == taskId);
    _saveAndNotify();
  }

  void deleteAllTrash() {
    for (final task in _trash) {
      NotificationService().cancelTaskNotifications(task.id);
    }
    _trash.clear();
    _saveAndNotify();
  }

  void setView(ViewType view) {
    _activeView = view;
    _saveAndNotify();
  }

  void setFilter(AppFilter filter) {
    _activeFilter = filter;
    _saveAndNotify();
  }

  void setPath(String? folderId) {
    _currentPath = _buildPath(folderId, _folders);
    _saveAndNotify();
  }

  void setTheme(ThemeType theme) {
    _theme = theme;
    _saveAndNotify();
  }

  List<Folder?> _buildPath(String? folderId, List<Folder> allFolders) {
    if (folderId == null) return [null];
    final path = <Folder>[];
    String? currentId = folderId;
    while (currentId != null) {
      final folder = allFolders.firstWhere((f) => f.id == currentId, orElse: () => throw Exception('Folder not found'));
      path.insert(0, folder);
      currentId = folder.parentId;
    }
    return [null, ...path];
  }

  // --- Persistence ---

  void _saveAndNotify() {
    saveState();
    notifyListeners();
  }

  Future<void> saveState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final state = {
        'folders': _folders.map((f) => f.toJson()).toList(),
        'tasks': _tasks.map((t) => t.toJson()).toList(),
        'trash': _trash.map((t) => t.toJson()).toList(),
        'activeView': _activeView.toString().split('.').last,
        'activeFilter': _activeFilter.toJson(),
        'currentPath': _currentPath.map((f) => f?.id).toList(),
        'theme': _theme.toString().split('.').last,
      };
      await prefs.setString('tasy-state', json.encode(state));
    } catch (e) {
      print("Error saving state: $e");
    }
  }

  Future<void> loadState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stateString = prefs.getString('tasy-state');
      if (stateString == null) return;

      final state = json.decode(stateString);
      
      _folders = (state['folders'] as List).map((f) => Folder.fromJson(f)).toList();
      _tasks = (state['tasks'] as List).map((t) => Task.fromJson(t)).toList();
      _trash = (state['trash'] as List).map((t) => Task.fromJson(t)).toList();
      
      _activeView = ViewType.values.firstWhere((e) => e.toString().split('.').last == state['activeView'], orElse: () => ViewType.list);
      _activeFilter = AppFilter.fromJson(state['activeFilter']);
      
      List<String?> pathIds = (state['currentPath'] as List).map((id) => id as String?).toList();
      _currentPath = pathIds.map((id) {
        if (id == null) return null;
        return _folders.firstWhere((f) => f.id == id, orElse: () => throw Exception('Folder not found'));
      }).toList();

      _theme = ThemeType.values.firstWhere((e) => e.toString().split('.').last == state['theme'], orElse: () => ThemeType.light);

    } catch (e) {
      print("Error loading state: $e");
    }
    notifyListeners();
  }
}