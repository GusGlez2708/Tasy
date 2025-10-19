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

  // Widget para el encabezado del calendario
  Widget _buildCalendarHeader(ThemeData theme, bool isLandscape) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            DateFormat.yMMMM('es_ES').format(_focusedDay),
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          if (!isLandscape) // No mostrar el checkbox en el header en landscape
            Checkbox(
              value: _showCompleted,
              onChanged: (value) => setState(() => _showCompleted = value!),
              visualDensity: VisualDensity.compact,
            )
        ],
      ),
    );
  }

  // Widget para la lista de tareas de un día (para modo horizontal)
  Widget _buildDayTasks(List<Task> tasks, AppProvider appProvider, ThemeData theme) {
    if (tasks.isEmpty) {
      return const Center(child: Text("No hay tareas para este día."));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(8.0),
      itemCount: tasks.length,
      itemBuilder: (context, index) {
        final task = tasks[index];
        final folder =
            appProvider.folders.firstWhere((f) => f.id == task.folderId, orElse: () => Folder(id: '', name: '', color: Colors.grey));
        final statusColor = AppConstants.statusColors[task.status] ?? Colors.grey;
        return InkWell(
          onTap: () => showTaskModal(context, task: task),
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 4.0),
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
    );
  }

  // Widget que construye el TableCalendar
  Widget _buildTableCalendar(AppProvider appProvider, ThemeData theme, {bool isLandscape = false}) {
    return TableCalendar<Task>(
      locale: 'es_ES',
      firstDay: DateTime.utc(2020, 1, 1),
      lastDay: DateTime.utc(2030, 12, 31),
      focusedDay: _focusedDay,
      headerVisible: false, // Usamos nuestro encabezado personalizado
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
      eventLoader: isLandscape ? (day) => _getEventsForDay(day, appProvider.tasks) : null,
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
      calendarBuilders: isLandscape
          ? CalendarBuilders() // En landscape, los eventos se muestran a la derecha
          : CalendarBuilders(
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = context.watch<AppProvider>();
    final theme = Theme.of(context);

    return OrientationBuilder(builder: (context, orientation) {
      final isLandscape = orientation == Orientation.landscape;

      // Vista para modo horizontal
      if (isLandscape) {
        final selectedDayTasks = _selectedDay != null ? _getEventsForDay(_selectedDay!, appProvider.tasks) : <Task>[];

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: theme.dividerColor, width: 0.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    _buildCalendarHeader(theme, isLandscape),
                    Expanded(
                      child: _buildTableCalendar(appProvider, theme, isLandscape: true),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _selectedDay != null ? DateFormat.yMMMMd('es_ES').format(_selectedDay!) : "Selecciona un día",
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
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
                    Expanded(
                      child: _buildDayTasks(selectedDayTasks, appProvider, theme),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }

      // Vista para modo vertical (diseño original mejorado)
      return Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: theme.dividerColor, width: 0.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            _buildCalendarHeader(theme, isLandscape),
            Expanded(
              child: _buildTableCalendar(appProvider, theme, isLandscape: false),
            ),
            if (_selectedDay != null)
              SizedBox(
                height: MediaQuery.of(context).size.height * 0.25,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      child: Text(
                        "Tareas para ${DateFormat.yMMMMd('es_ES').format(_selectedDay!)}",
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    Expanded(
                      child: _buildDayTasks(_getEventsForDay(_selectedDay!, appProvider.tasks), appProvider, theme),
                    ),
                  ],
                ),
              )
          ],
        ),
      );
    });
  }
}