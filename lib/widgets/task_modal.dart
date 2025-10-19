import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:tasy/constants/app_constants.dart';
import 'package:tasy/models/task.dart';
import 'package:tasy/models/task_status.dart';
import 'package:tasy/providers/app_provider.dart';
import 'package:tasy/services/notification_service.dart';

// This function will be called to show the modal
void showTaskModal(BuildContext context, {Task? task}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).cardColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: TaskModal(task: task),
    ),
  );
}

class TaskModal extends StatefulWidget {
  final Task? task;
  const TaskModal({super.key, this.task});

  @override
  State<TaskModal> createState() => _TaskModalState();
}

class _TaskModalState extends State<TaskModal> {
  final _formKey = GlobalKey<FormState>();
  late String _title;
  late String _description;
  late DateTime _dueDate;
  late TaskStatus _status;

  @override
  void initState() {
    super.initState();
    _title = widget.task?.title ?? '';
    _description = widget.task?.description ?? '';
    _dueDate = widget.task?.dueDate ?? DateTime.now();
    _status = widget.task?.status ?? TaskStatus.active;
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueDate),
    );
    if (time == null) return;

    setState(() {
      _dueDate = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  void _submitForm() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      final appProvider = context.read<AppProvider>();
      final currentFolderId = appProvider.currentPath.last?.id;

      if (widget.task == null) {
        // Add new task
        final newTask = Task(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: _title,
          description: _description,
          dueDate: _dueDate,
          status: _status,
          folderId: currentFolderId,
        );
        appProvider.addTask(newTask);
        if (_status == TaskStatus.completed) {
          NotificationService().cancelTaskNotifications(newTask.id);
        } else {
          NotificationService().scheduleTaskNotifications(newTask);
        }
      } else {
        // Update existing task
        final updatedTask = Task(
          id: widget.task!.id,
          title: _title,
          description: _description,
          dueDate: _dueDate,
          status: _status,
          folderId: widget.task!.folderId, // Keep original folderId
          completedAt: _status == TaskStatus.completed && widget.task!.status != TaskStatus.completed
              ? DateTime.now()
              : (_status != TaskStatus.completed ? null : widget.task!.completedAt),
        );
        appProvider.updateTask(updatedTask);
        if (_status == TaskStatus.completed) {
          NotificationService().cancelTaskNotifications(updatedTask.id);
        } else {
          NotificationService().scheduleTaskNotifications(updatedTask);
        }
      }
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.task == null ? 'Nueva Tarea' : 'Editar Tarea', style: theme.textTheme.headlineSmall),
              const SizedBox(height: 24),
              TextFormField(
                initialValue: _title,
                decoration: const InputDecoration(labelText: 'Título', border: OutlineInputBorder()),
                validator: (value) => value!.trim().isEmpty ? 'El título no puede estar vacío' : null,
                onSaved: (value) => _title = value!,
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: _description,
                decoration: const InputDecoration(labelText: 'Descripción', border: OutlineInputBorder()),
                maxLines: 3,
                onSaved: (value) => _description = value!,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<TaskStatus>(
                value: _status,
                items: TaskStatus.values.map((status) {
                  return DropdownMenuItem(
                    value: status,
                    child: Text(AppConstants.statusNames[status]!),
                  );
                }).toList(),
                onChanged: (value) => setState(() => _status = value!),
                decoration: const InputDecoration(labelText: 'Estado', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Fecha Límite'),
                subtitle: Text(DateFormat("d 'de' MMMM, yyyy HH:mm", 'es').format(_dueDate)),
                trailing: const Icon(Icons.calendar_today),
                onTap: _pickDateTime,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitForm,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Guardar Cambios'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
