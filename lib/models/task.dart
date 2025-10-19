import 'task_status.dart';

class Task {
  String id;
  String title;
  String description;
  DateTime dueDate;
  TaskStatus status;
  String? folderId;
  DateTime? completedAt;

  Task({
    required this.id,
    required this.title,
    this.description = '',
    required this.dueDate,
    this.status = TaskStatus.active,
    this.folderId,
    this.completedAt,
  });

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      dueDate: DateTime.parse(json['dueDate']),
      status: TaskStatus.values.firstWhere((e) => e.toString() == 'TaskStatus.' + json['status']),
      folderId: json['folderId'],
      completedAt: json['completedAt'] != null ? DateTime.parse(json['completedAt']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'dueDate': dueDate.toIso8601String(),
      'status': status.toString().split('.').last,
      'folderId': folderId,
      'completedAt': completedAt?.toIso8601String(),
    };
  }

  Task copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dueDate,
    TaskStatus? status,
    String? folderId,
    DateTime? completedAt,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      folderId: folderId ?? this.folderId,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}
