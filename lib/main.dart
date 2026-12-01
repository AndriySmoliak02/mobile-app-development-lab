import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:lab_03/app_routes.dart';
import 'package:lab_03/data/repositories/local_auth_repository.dart';
import 'package:lab_03/data/repositories/local_device_repository.dart';
import 'package:lab_03/data/storage/string_store.dart';
import 'package:lab_03/domain/models/user_account.dart';
import 'package:lab_03/domain/repositories/auth_repository.dart';
import 'package:lab_03/domain/repositories/device_repository.dart';
import 'package:lab_03/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final SharedPreferences preferences = await SharedPreferences.getInstance();
  final SharedPreferencesStringStore localStore = SharedPreferencesStringStore(
    preferences,
  );
  final AuthRepository authRepository = LocalAuthRepository(
    localStore,
    const SecureStringStore(FlutterSecureStorage()),
  );
  final DeviceRepository deviceRepository = LocalDeviceRepository(localStore);
  final UserAccount? initialUser = await authRepository.currentUser();
  runApp(
    SmartHomeApp(
      authRepository: authRepository,
      deviceRepository: deviceRepository,
      initialUser: initialUser,
    ),
  );
}

class SmartHomeApp extends StatelessWidget {
  const SmartHomeApp({
    required this.authRepository,
    required this.deviceRepository,
    this.initialUser,
    super.key,
  });

  final AuthRepository authRepository;
  final DeviceRepository deviceRepository;
  final UserAccount? initialUser;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Розумний дім — Лабораторна 3',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      initialRoute: initialUser == null ? AppRoutes.login : AppRoutes.dashboard,
      onGenerateRoute: (RouteSettings settings) => generateAppRoute(
        settings,
        authRepository: authRepository,
        deviceRepository: deviceRepository,
        initialUser: initialUser,
      ),
    );
  }
}
