import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:tasy/constants/app_constants.dart';
import 'package:tasy/models/folder.dart';
import 'package:tasy/models/task.dart';
import 'package:tasy/models/task_status.dart';
import 'package:tasy/providers/app_provider.dart';
import 'package:tasy/widgets/task_modal.dart';

class CalendarView extends StatefulWidget {
  const CalendarView({super.key});

  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  bool _showCompleted = false;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  List<Task> _getEventsForDay(DateTime day, List<Task> allTasks) {
    // Normaliza el día para ignorar la hora
    final normalizedDay = DateTime.utc(day.year, day.month, day.day);
    return allTasks.where((task) {
      final normalizedDueDate = DateTime.utc(task.dueDate.year, task.dueDate.month, task.dueDate.day);
      final isTaskDay = normalizedDay.isAtSameMomentAs(normalizedDueDate);

      if (!isTaskDay) return false;

      if (task.status == TaskStatus.completed && !_showCompleted) {
        if (task.completedAt != null &&
            task.completedAt!.isBefore(DateTime.now().subtract(const Duration(hours: 24)))) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  Widget _buildSelectedDayTasks(AppProvider appProvider, ThemeData theme) {
    if (_selectedDay == null) {
      return const SizedBox.shrink();
    }

    final selectedDayTasks = _getEventsForDay(_selectedDay!, appProvider.tasks);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Text(
            selectedDayTasks.isEmpty
                ? "No hay tareas para ${DateFormat.yMMMMd('es_ES').format(_selectedDay!)}"
                : "Tareas para ${DateFormat.yMMMMd('es_ES').format(_selectedDay!)}",
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: selectedDayTasks.length,
          itemBuilder: (context, index) {
            final task = selectedDayTasks[index];
            final folder = appProvider.folders.firstWhere((f) => f.id == task.folderId, orElse: () => Folder(id: '', name: '', color: Colors.grey));
            final statusColor = AppConstants.statusColors[task.status] ?? Colors.grey;
            return InkWell(
              onTap: () => showTaskModal(context, task: task),
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 16.0),
                padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [folder.color.withOpacity(0.8), statusColor.withOpacity(0.8)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(8.0),
                ),
                child: Text(
                  task.title,
                  style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 16), // Espacio al final de la lista
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = context.watch<AppProvider>();
    final theme = Theme.of(context);

    return SingleChildScrollView(
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: theme.dividerColor, width: 0.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    DateFormat.yMMMM('es_ES').format(_focusedDay),
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Row(
                    children: [
                      Text("Hechas", style: theme.textTheme.bodySmall),
                      Checkbox(
                        value: _showCompleted,
                        onChanged: (value) => setState(() => _showCompleted = value!),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            TableCalendar<Task>(
              locale: 'es_ES',
              firstDay: DateTime.utc(2020, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: _focusedDay,
              headerVisible: false,
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
              },
              onPageChanged: (focusedDay) {
                setState(() {
                  _focusedDay = focusedDay;
                });
              },
              onCalendarCreated: (controller) => _pageController = controller,
              eventLoader: (day) => _getEventsForDay(day, appProvider.tasks),
              daysOfWeekStyle: DaysOfWeekStyle(
                weekdayStyle: TextStyle(color: theme.textTheme.bodyMedium?.color),
                weekendStyle: TextStyle(color: theme.colorScheme.primary),
              ),
              calendarStyle: CalendarStyle(
                selectedTextStyle: const TextStyle(color: Colors.white),
                weekendTextStyle: TextStyle(color: theme.colorScheme.primary),
                todayTextStyle: const TextStyle(color: Colors.white),
                selectedDecoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                 todayDecoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.5),
                  shape: BoxShape.circle,
                ),
              ),
              calendarBuilders: CalendarBuilders(
                markerBuilder: (context, day, events) {
                  if (events.isEmpty) return null;
                  return Positioned(
                    right: 1,
                    bottom: 1,
                    child: Container(
                      padding: const EdgeInsets.all(1),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondary,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                      child: Text(
                        '${events.length}',
                        style: const TextStyle(color: Colors.white, fontSize: 10),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                },
              ),
            ),
            const Divider(),
            _buildSelectedDayTasks(appProvider, theme),
          ],
        ),
      ),
    );
  }
}