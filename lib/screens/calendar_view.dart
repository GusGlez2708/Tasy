import 'package:tasy/constants/app_constants.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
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

  List<Task> _getEventsForDay(DateTime day, List<Task> allTasks) {
    return allTasks.where((task) {
      final isTaskDay = isSameDay(task.dueDate, day);
      if (!isTaskDay) return false;

      if (task.status == TaskStatus.completed && !_showCompleted) {
        if (task.completedAt != null &&
            task.completedAt!
                .isBefore(DateTime.now().subtract(const Duration(hours: 24)))) {
          return false;
        }
      }
      return true;
    }).toList();
  }


  @override
  Widget build(BuildContext context) {
    final appProvider = context.watch<AppProvider>();
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: theme.dividerColor, width: 0.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    DateFormat.yMMMM('es_ES').format(_focusedDay),
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Checkbox(
                    value: _showCompleted,
                    onChanged: (value) =>
                        setState(() => _showCompleted = value!),
                    visualDensity: VisualDensity.compact,
                  )
                ],
              ),
            ),
            Expanded(
              child: TableCalendar<Task>(
                locale: 'es_ES',
                firstDay: DateTime.utc(2020, 1, 1),
                lastDay: DateTime.utc(2030, 12, 31),
                focusedDay: _focusedDay,
                headerVisible: false, // Use custom header
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                onDaySelected: (selectedDay, focusedDay) {
                  if (!isSameDay(_selectedDay, selectedDay)) {
                    setState(() {
                      _selectedDay = selectedDay;
                      _focusedDay = focusedDay;
                    });
                  }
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
                ),
                calendarBuilders: CalendarBuilders(
                  todayBuilder: (context, day, focusedDay) {
                    final events = _getEventsForDay(day, appProvider.tasks);
                    return Container(
                      margin: const EdgeInsets.all(2.0),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(2.0),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '${day.day}',
                            style: theme.textTheme.bodySmall?.copyWith(color: Colors.white),
                          ),
                          if (events.isNotEmpty)
                            Expanded(
                              child: ListView.builder(
                                itemCount: events.length,
                                itemBuilder: (context, index) {
                                  final task = events[index];
                                  final folder = appProvider.folders.firstWhere(
                                      (f) => f.id == task.folderId,
                                      orElse: () => Folder(
                                          id: '', name: '', color: Colors.grey));
                                  final statusColor = AppConstants.statusColors[task.status] ?? Colors.grey;
                                  return InkWell(
                                    onTap: () => showTaskModal(context, task: task),
                                    child: Container(
                                      margin: const EdgeInsets.only(
                                          top: 2.0, left: 2.0, right: 2.0),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 4.0, vertical: 2.0),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            folder.color.withOpacity(0.8),
                                            statusColor.withOpacity(0.8)
                                          ],
                                          begin: Alignment.centerLeft,
                                          end: Alignment.centerRight,
                                        ),
                                        borderRadius: BorderRadius.circular(4.0),
                                      ),
                                      child: Text(
                                        task.title,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(color: Colors.white),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                  defaultBuilder: (context, day, focusedDay) {
                    final events = _getEventsForDay(day, appProvider.tasks);
                    if (events.isNotEmpty) {
                      return Container(
                        margin: const EdgeInsets.all(2.0),
                        decoration: BoxDecoration(
                          border: Border.all(color: theme.dividerColor, width: 0.5),
                          borderRadius: BorderRadius.circular(2.0),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '${day.day}',
                              style: theme.textTheme.bodySmall,
                            ),
                            Expanded(
                              child: ListView.builder(
                                itemCount: events.length,
                                itemBuilder: (context, index) {
                                  final task = events[index];
                                  final folder = appProvider.folders.firstWhere(
                                      (f) => f.id == task.folderId,
                                      orElse: () => Folder(
                                          id: '', name: '', color: Colors.grey));
                                  final statusColor = AppConstants.statusColors[task.status] ?? Colors.grey;
                                  return InkWell(
                                    onTap: () => showTaskModal(context, task: task),
                                    child: Container(
                                      margin: const EdgeInsets.only(
                                          top: 2.0, left: 2.0, right: 2.0),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 4.0, vertical: 2.0),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            folder.color.withOpacity(0.8),
                                            statusColor.withOpacity(0.8)
                                          ],
                                          begin: Alignment.centerLeft,
                                          end: Alignment.centerRight,
                                        ),
                                        borderRadius: BorderRadius.circular(4.0),
                                      ),
                                      child: Text(
                                        task.title,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(color: Colors.white),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    return Container(
                      margin: const EdgeInsets.all(2.0),
                      decoration: BoxDecoration(
                        border: Border.all(color: theme.dividerColor, width: 0.5),
                        borderRadius: BorderRadius.circular(2.0),
                      ),
                      alignment: Alignment.topCenter,
                      child: Text(
                        '${day.day}',
                        style: theme.textTheme.bodySmall,
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
    );
  }
}