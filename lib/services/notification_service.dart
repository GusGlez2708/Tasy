import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:tasy/models/task_status.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:tasy/models/task.dart';

// Clase Singleton para gestionar todas las notificaciones
class NotificationService {
  static final NotificationService _notificationService = NotificationService._internal();

  factory NotificationService() {
    return _notificationService;
  }

  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // Canal específico para notificaciones de alta importancia (como las de FCM)
  static const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'high_importance_channel', // id
    'Notificaciones Importantes', // title
    description: 'Este canal se usa para notificaciones importantes.', // description
    importance: Importance.max,
  );

  Future<void> init() async {
    // 1. Inicializar Timezones
    tz.initializeTimeZones();

    // 2. Configuración de inicialización para cada plataforma
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('ic_notification'); // Usa el nombre de tu icono

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestSoundPermission: true,
      requestBadgePermission: true,
      requestAlertPermission: true,
    );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    // 3. Inicializar el plugin
    await flutterLocalNotificationsPlugin.initialize(initializationSettings);

    // 4. Crear el canal de notificaciones para Android
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
    
    // 5. Solicitar permisos (especialmente para Android 13+ e iOS)
    await requestPermissions();
  }

  Future<void> requestPermissions() async {
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  // --- NUEVO MÉTODO PARA MOSTRAR NOTIFICACIONES DE FCM ---
  Future<void> showFcmNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    final notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        channel.id,
        channel.name,
        channelDescription: channel.description,
        icon: 'ic_notification', // Asegúrate de que este icono exista
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await flutterLocalNotificationsPlugin.show(
      id,
      title,
      body,
      notificationDetails,
      payload: payload,
    );
  }


  // --- MÉTODOS EXISTENTES PARA PROGRAMAR TAREAS (SIN CAMBIOS) ---

Future<void> cancelTaskNotifications(String taskId) async {
    await flutterLocalNotificationsPlugin.cancel(taskId.hashCode);       // Notificación final
    await flutterLocalNotificationsPlugin.cancel(taskId.hashCode + 1); // Recordatorio En Progreso
    await flutterLocalNotificationsPlugin.cancel(taskId.hashCode + 2); // Notificación urgente (legacy)

    // Cancelamos los recordatorios diarios (IDs +10 a +14)
    for (int i = 1; i <= 4; i++) {
      await flutterLocalNotificationsPlugin.cancel(taskId.hashCode + 10 + i);
    }

    // Cancelamos los nuevos recordatorios de urgencia (IDs +20 a +27)
    for (int i = 0; i < 8; i++) { // Máximo 8 recordatorios en 4 horas
        await flutterLocalNotificationsPlugin.cancel(taskId.hashCode + 20 + i);
    }
}

// Método para programar las notificaciones de forma inteligente
Future<void> scheduleTaskNotifications(Task task) async {
    // 1. Siempre cancelamos cualquier notificación vieja que exista para esta tarea.
    await cancelTaskNotifications(task.id);

    final now = tz.TZDateTime.now(tz.local);
    final dueDate = tz.TZDateTime.from(task.dueDate, tz.local);

    // 2. Si la tarea está terminada o la fecha ya pasó, no programamos nada.
    if (task.status == TaskStatus.completed || dueDate.isBefore(now)) {
        return;
    }

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        'task_channel',
        'Recordatorios de Tareas',
        channelDescription: 'Notificaciones para recordar tareas pendientes.',
        importance: Importance.max,
        priority: Priority.high,
    );
    const NotificationDetails notificationDetails =
        NotificationDetails(android: androidDetails);

    // 3. Lógica de programación general (ya no depende del estado)

    // --- REGLA GENERAL PARA RECORDATORIOS DIARIOS ---
    // Se programa un recordatorio diario a las 9 AM si la tarea vence en los próximos 4 días.
    int dailyNotificationCount = 0;
    for (int i = 0; i < 4; i++) { // Iteramos sobre los próximos 4 días.
      final dayToScheduleFor = now.add(Duration(days: i));
      
      final specificReminderTime = tz.TZDateTime(
        tz.local,
        dayToScheduleFor.year,
        dayToScheduleFor.month,
        dayToScheduleFor.day,
        9, // 9 AM
      );

      // Si estamos revisando "hoy" (i=0) y ya pasaron las 9 AM, saltamos al siguiente día.
      if (i == 0 && specificReminderTime.isBefore(now)) {
        continue;
      }

      // Solo programamos si la hora del recordatorio es ANTES de la fecha de vencimiento.
      if (specificReminderTime.isBefore(dueDate)) {
        // Calculamos los días restantes para el mensaje.
        final daysUntilDue = (dueDate.difference(specificReminderTime).inHours / 24).ceil();

        await flutterLocalNotificationsPlugin.zonedSchedule(
          task.id.hashCode + 11 + dailyNotificationCount, // ID único secuencial
          '¡Tarea pendiente! ⏰',
          "Recuerda la tarea '${task.title}'. Vence en $daysUntilDue día(s).",
          specificReminderTime,
          notificationDetails,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
        dailyNotificationCount++;
      }
    }
    
    // --- REGLA GENERAL PARA RECORDATORIO DE 12 HORAS ---
    // Se programa una única notificación para exactamente 12 horas antes del vencimiento.
    final reminderTime12Hours = dueDate.subtract(const Duration(hours: 12));

    if (reminderTime12Hours.isAfter(now)) {
        await flutterLocalNotificationsPlugin.zonedSchedule(
            task.id.hashCode + 1, // ID de recordatorio para "12 horas"
            'Recordatorio de Tarea 📝',
            'La tarea \'${task.title}\' vence en 12 horas.',
            reminderTime12Hours,
            notificationDetails,
            uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
    }

    // 4. Lógica de urgencia: Múltiples recordatorios en las últimas 4 horas.
    int notificationCount = 0;
    for (int i = 0; i < 8; i++) { // 8 intervalos de 30 mins en 4 horas
        final minutesBefore = 30 * (i + 1); // 30, 60, 90, ... 240 minutos antes
        final notificationTime = dueDate.subtract(Duration(minutes: minutesBefore));

        if (notificationTime.isAfter(now)) {
            final hoursUntil = dueDate.difference(notificationTime).inHours;
            final minutesPart = dueDate.difference(notificationTime).inMinutes % 60;
            String timeUntil = '';
            if (hoursUntil > 0) {
              timeUntil += '$hoursUntil h ';
            }
            if (minutesPart > 0) {
              timeUntil += '$minutesPart min';
            }
            
            await flutterLocalNotificationsPlugin.zonedSchedule(
                task.id.hashCode + 20 + notificationCount, // ID único
                '¡Tarea Urgente! 🚨',
                "La tarea '${task.title}' vence en ${timeUntil.trim()}.",
                notificationTime,
                notificationDetails,
                uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
                androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            );
            notificationCount++;
        }
    }

    // 5. SIEMPRE programamos la notificación de vencimiento final.
    await flutterLocalNotificationsPlugin.zonedSchedule(
        task.id.hashCode,
        '¡La tarea ha vencido!',
        "El plazo para tu tarea '${task.title}' ha terminado.",
        dueDate,
        notificationDetails,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
}
}