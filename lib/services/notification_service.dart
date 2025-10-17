import 'package:flutter_local_notifications/flutter_local_notifications.dart';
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

  Future<void> scheduleTaskNotifications(Task task) async {
    // Asegurarse de que la fecha de vencimiento es en el futuro
    if (task.dueDate.isBefore(DateTime.now())) {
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

    final tz.TZDateTime notificationTime = tz.TZDateTime.from(task.dueDate, tz.local);

    // Usar hashCode del ID de la tarea como ID de notificación
    await flutterLocalNotificationsPlugin.zonedSchedule(
        task.id.hashCode, // ID único de la tarea
        '¡Tu tarea está por vencer!',
        'No te olvides de tu tarea "${task.title}".',
        notificationTime,
        notificationDetails,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  Future<void> cancelTaskNotifications(String taskId) async {
    // Cancelar la notificación usando el mismo hashCode del ID
    await flutterLocalNotificationsPlugin.cancel(taskId.hashCode);
  }
}