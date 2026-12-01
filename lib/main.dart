import 'package:flutter_app/data/adapters/routine_adapter.dart';
import 'package:flutter_app/data/adapters/user_adapter.dart';
import 'package:flutter_app/data/network/dio_client_factory.dart';
import 'package:flutter_app/data/network/routine_api_client.dart';
import 'package:flutter_app/data/repositories/hive_routine_repository.dart';
import 'package:flutter_app/data/repositories/hive_user_repository.dart';
import 'package:flutter_app/data/repositories/remote_routine_repository.dart';
import 'package:flutter_app/data/services/connectivity_service.dart';
import 'package:flutter_app/data/services/mqtt_service.dart';
import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_app/domain/models/user.dart';
import 'package:flutter_app/domain/repositories/i_routine_repository.dart';
import 'package:flutter_app/domain/repositories/i_user_repository.dart';
import 'package:flutter_app/domain/services/i_connectivity_service.dart';
import 'package:flutter_app/domain/services/i_mqtt_service.dart';
import 'package:flutter_app/ui/screens/home_screen.dart';
import 'package:flutter_app/ui/screens/login_screen.dart';
import 'package:flutter_app/ui/screens/registration_screen.dart';
import 'package:flutter_app/ui/screens/starting_screen.dart';
import 'package:flutter_app/ui/screens/user_profile_screen.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  Hive.registerAdapter(RoutineAdapter());
  final routinesBox = await Hive.openBox<Routine>('routinesBox');
  Hive.registerAdapter(UserAdapter());
  final usersBox = await Hive.openBox<User>('usersBox');

  final IUserRepository userRepository = HiveUserRepository(usersBox);
  final IConnectivityService connectivityService = ConnectivityService();
  final dio = DioClientFactory.create();
  final routineApiClient = RoutineApiClient(dio);
  final localRoutineCache = HiveRoutineRepository(routinesBox);
  final IRoutineRepository routineRepository = RemoteRoutineRepository(
    apiClient: routineApiClient,
    localCache: localRoutineCache,
    connectivityService: connectivityService,
  );
  final IMqttService mqttService = MqttService();

  final currentUser = await userRepository.getCurrentUser();

  runApp(
    SmartSyncApp(
      userRepository: userRepository,
      routineRepository: routineRepository,
      connectivityService: connectivityService,
      mqttService: mqttService,
      initialRoute: currentUser != null ? '/dashboard' : '/',
    ),
  );
}

class SmartSyncApp extends StatelessWidget {
  final IUserRepository userRepository;
  final IRoutineRepository routineRepository;
  final IConnectivityService connectivityService;
  final IMqttService mqttService;
  final String initialRoute;

  const SmartSyncApp({
    required this.userRepository,
    required this.routineRepository,
    required this.connectivityService,
    required this.mqttService,
    required this.initialRoute,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Sync Hub',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      initialRoute: initialRoute,
      routes: {
        '/': (context) => const StartingScreen(),
        '/login': (context) => LoginScreen(
          authRepository: userRepository,
          connectivityService: connectivityService,
        ),
        '/register': (context) =>
            RegistrationScreen(authRepository: userRepository),
        '/dashboard': (context) => HomeScreen(
          routineRepository: routineRepository,
          connectivityService: connectivityService,
          mqttService: mqttService,
        ),
        '/profile': (context) => UserProfileScreen(
          authRepository: userRepository,
          mqttService: mqttService,
        ),
      },
    );
  }
}
