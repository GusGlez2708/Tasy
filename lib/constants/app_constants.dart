import 'package:flutter/material.dart';
import '../models/task_status.dart';

class AppConstants {
  static const List<Color> folderColors = [
    Color(0xFF3b82f6), // blue-500
    Color(0xFFef4444), // red-500
    Color(0xFF22c55e), // green-500
    Color(0xFFeab308), // yellow-500
    Color(0xFFa855f7), // purple-500
    Color(0xFFec4899), // pink-500
    Color(0xFFf97316), // orange-500
    Color(0xFF14b8a6), // teal-500
  ];

  static const Map<TaskStatus, Color> statusColors = {
    TaskStatus.active: Color(0xFF22c55e),
    TaskStatus.inProgress: Color(0xFFf97316),
    TaskStatus.completed: Color(0xFFef4444),
  };

  static const Map<TaskStatus, String> statusNames = {
    TaskStatus.active: 'Activa',
    TaskStatus.inProgress: 'En Progreso',
    TaskStatus.completed: 'Terminada',
  };
}
