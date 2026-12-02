import 'package:lab_04/data/smart_device.dart';
import 'package:lab_04/domain/models/user_account.dart';
import 'package:lab_04/domain/repositories/auth_repository.dart';
import 'package:lab_04/domain/repositories/device_repository.dart';
import 'package:lab_04/domain/services/mqtt_sensor_service.dart';
import 'package:lab_04/domain/services/network_status_service.dart';
import 'package:lab_04/screens/dashboard_screen.dart';
import 'package:lab_04/screens/device_details_screen.dart';
import 'package:lab_04/screens/login_screen.dart';
import 'package:lab_04/screens/profile_screen.dart';
import 'package:lab_04/screens/registration_screen.dart';
import 'package:material_ui/material_ui.dart';

abstract final class AppRoutes {
  static const String login = '/';
  static const String registration = '/registration';
  static const String dashboard = '/dashboard';
  static const String profile = '/profile';
  static const String deviceDetails = '/device';
}

Route<void> generateAppRoute(
  RouteSettings settings, {
  required AuthRepository authRepository,
  required DeviceRepository deviceRepository,
  required NetworkStatusService networkStatusService,
  required MqttSensorService mqttSensorService,
  UserAccount? initialUser,
}) {
  final Widget page = switch (settings.name) {
    AppRoutes.registration => RegistrationScreen(
      authRepository: authRepository,
    ),
    AppRoutes.dashboard =>
      settings.arguments is UserAccount || initialUser != null
          ? DashboardScreen(
              user: settings.arguments is UserAccount
                  ? settings.arguments! as UserAccount
                  : initialUser!,
              authRepository: authRepository,
              deviceRepository: deviceRepository,
              networkStatusService: networkStatusService,
              mqttSensorService: mqttSensorService,
            )
          : const _UnknownRouteScreen(),
    AppRoutes.profile when settings.arguments is UserAccount => ProfileScreen(
      user: settings.arguments! as UserAccount,
      authRepository: authRepository,
    ),
    AppRoutes.deviceDetails when settings.arguments is SmartDevice =>
      DeviceDetailsScreen(device: settings.arguments! as SmartDevice),
    AppRoutes.deviceDetails => const _UnknownRouteScreen(),
    AppRoutes.login => LoginScreen(
      authRepository: authRepository,
      networkStatusService: networkStatusService,
    ),
    _ => const _UnknownRouteScreen(),
  };

  return MaterialPageRoute<void>(settings: settings, builder: (_) => page);
}

class _UnknownRouteScreen extends StatelessWidget {
  const _UnknownRouteScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Сторінку не знайдено')),
      body: Center(
        child: TextButton(
          onPressed: () => Navigator.pushNamedAndRemoveUntil<void>(
            context,
            AppRoutes.login,
            (_) => false,
          ),
          child: const Text('На екран входу'),
        ),
      ),
    );
  }
}
