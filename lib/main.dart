import 'package:crew_management/config/supabase_config.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:crew_management/providers/notification_provider.dart';
import 'package:crew_management/providers/theme_provider.dart';
import 'package:crew_management/services/supabase_service.dart';
import 'package:crew_management/ui/screens/crew_management_modern_screen.dart';
import 'package:crew_management/ui/screens/forgot_password_screen.dart';
import 'package:crew_management/ui/screens/home_screen.dart';
import 'package:crew_management/ui/screens/login_screen.dart';
import 'package:crew_management/ui/screens/milestone_dashboard_screen.dart';
import 'package:crew_management/ui/screens/not_found_screen.dart';
import 'package:crew_management/ui/screens/plant_detail_screen.dart';
import 'package:crew_management/ui/screens/replacement_engine_screen.dart';
import 'package:crew_management/ui/screens/shift_calendar_screen.dart';
import 'package:crew_management/ui/screens/shift_configuration_screen.dart';
import 'package:crew_management/ui/screens/smart_crew_creator_screen.dart';
import 'package:crew_management/ui/screens/worker_management_screen.dart';
import 'package:crew_management/ui/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();

  // Inicializar variables de entorno
  await dotenv.load(fileName: ".env");

  // Inicializar formato de fechas para español
  await initializeDateFormatting('es_ES');

  // Inicializar Supabase
  await Supabase.initialize(
    url: SupabaseConfig.supabaseUrl,
    anonKey: SupabaseConfig.supabaseAnonKey,
  );

  // Inicializar Singleton de SupabaseService
  SupabaseService();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return MaterialApp(
      title: 'Gestión de Cuadrillas',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeProvider.themeMode,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('es', 'ES'),
      ],
      // Auth Flow Wrapper
      home: StreamBuilder<AuthState>(
        stream: SupabaseService().authStateChanges,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }

          final session = snapshot.data?.session;
          if (session != null) {
            return const HomeScreen(); // Usuario autenticado
          } else {
            return const LoginScreen(); // Usuario no autenticado
          }
        },
      ),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/forgot-password': (context) => const ForgotPasswordScreen(),
        '/home': (context) => const HomeScreen(),
        '/planning': (context) => const ShiftCalendarScreen(),
        '/planning/create': (context) => const ShiftConfigurationScreen(),
        '/crews': (context) => const CrewManagementModernScreen(),
        '/workers': (context) => const WorkerManagementScreen(),
        '/milestones': (context) => const MilestoneDashboardScreen(),
        '/plant-detail': (context) => const PlantDetailScreen(),
        '/replacements': (context) => const ReplacementEngineScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/crew_creation') {
          final args = settings.arguments as Map<String, dynamic>?;

          // Protección: Si no hay argumentos (ej. refresh de página), redirigir a planificación
          if (args == null) {
            return MaterialPageRoute(
              builder: (context) => const ShiftCalendarScreen(),
            );
          }

          if (args['isSpot'] == true) {
            return MaterialPageRoute(
              builder: (context) => SmartCrewCreatorScreen(
                shiftConfig: {
                  'plantId': '1',
                  'date': DateTime.now(),
                  'time': DateFormat('HH:mm').format(DateTime.now()),
                  'isNightShift': false,
                  'drivers': 1,
                  'operators': 3,
                  'isSpot': true,
                },
              ),
            );
          }
          // Caso 2: Edición o Nueva Estructura
          if (args.containsKey('shiftConfig')) {
            return MaterialPageRoute(
              builder: (context) => SmartCrewCreatorScreen(
                shiftConfig: args['shiftConfig'] as Map<String, dynamic>,
                existingCrew: args['existingCrew'] as Map<String, dynamic>?,
              ),
            );
          }

          // Caso 3: Planificación Normal (Legacy)
          return MaterialPageRoute(
            builder: (context) => SmartCrewCreatorScreen(shiftConfig: args),
          );
        }
        return null;
      },
      onUnknownRoute: (settings) {
        return MaterialPageRoute(
          builder: (context) => const NotFoundScreen(),
        );
      },
    );
  }
}
