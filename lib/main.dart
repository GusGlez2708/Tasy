import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tasy/providers/app_provider.dart';
import 'package:tasy/screens/layout.dart';
import 'package:tasy/services/notification_service.dart';
import 'package:tasy/models/theme_type.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<void> main() async {
  // Asegura que los servicios de plugins estén inicializados antes de correr la app
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa nuestro servicio de notificaciones
  await NotificationService().init();

  // Inicializa los datos de formato de fecha para el locale 'es'
  await initializeDateFormatting('es');

  // Corre la aplicación
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Usamos un ChangeNotifierProvider para que el AppProvider esté disponible en todo el árbol de widgets
    return ChangeNotifierProvider(
      create: (context) => AppProvider(),
      child: Consumer<AppProvider>(
        builder: (context, appProvider, child) {
          return MaterialApp(
            title: 'Tasy',
            theme: appProvider.theme == ThemeType.dark
                ? ThemeData.dark().copyWith(
                    primaryColor: Colors.blue,
                    hintColor: Colors.blueAccent,
                  )
                : ThemeData.light().copyWith(
                    primaryColor: Colors.blue,
                    hintColor: Colors.blueAccent,
                  ),
            home: const Layout(),
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }
}
