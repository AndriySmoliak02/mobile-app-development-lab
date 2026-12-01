import 'package:flutter_app/domain/exceptions/api_exception.dart';
import 'package:flutter_app/domain/models/user.dart';
import 'package:flutter_app/domain/repositories/i_user_repository.dart';
import 'package:flutter_app/domain/services/i_mqtt_service.dart';
import 'package:flutter_app/ui/widgets/async_error_view.dart';
import 'package:flutter_app/ui/widgets/confirm_dialog.dart';
import 'package:flutter_app/ui/widgets/user_profile_content.dart';
import 'package:material_ui/material_ui.dart';

class UserProfileScreen extends StatefulWidget {
  final IUserRepository authRepository;
  final IMqttService mqttService;

  const UserProfileScreen({
    required this.authRepository,
    required this.mqttService,
    super.key,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  late Future<User?> _userFuture;
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    _userFuture = widget.authRepository.getCurrentUser()..ignore();
  }

  void _retryLoad() {
    setState(() {
      _userFuture = widget.authRepository.getCurrentUser()..ignore();
    });
  }

  Future<void> _confirmLogout() async {
    if (_isLoggingOut) return;

    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Log Out',
      content: 'Are you sure you want to log out?',
      confirmLabel: 'Log Out',
    );

    if (confirmed && mounted) {
      await _handleLogout();
    }
  }

  Future<void> _handleLogout() async {
    if (_isLoggingOut) return;

    setState(() => _isLoggingOut = true);

    try {
      widget.mqttService.disconnect();
      await widget.authRepository.logout();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  Widget _buildBody(BuildContext context) {
    return FutureBuilder<User?>(
      future: _userFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          final error = snapshot.error;
          final message = error is ApiException
              ? error.message
              : 'Failed to load profile. Please try again.';
          return AsyncErrorView(message: message, onRetry: _retryLoad);
        }

        final currentUser = snapshot.data;
        if (currentUser == null) {
          return NoSessionView(
            onReturnToStart: () {
              Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
            },
          );
        }

        return UserProfileContent(
          user: currentUser,
          isLoggingOut: _isLoggingOut,
          onLogout: _confirmLogout,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hub Settings & Profile')),
      body: _buildBody(context),
    );
  }
}
