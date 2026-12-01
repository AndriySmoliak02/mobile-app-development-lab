import 'package:flutter_app/domain/models/user.dart';
import 'package:flutter_app/ui/widgets/centered_content.dart';
import 'package:material_ui/material_ui.dart';

class NoSessionView extends StatelessWidget {
  final VoidCallback onReturnToStart;

  const NoSessionView({required this.onReturnToStart, super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'No active user session found.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onReturnToStart,
              child: const Text('Return to Start'),
            ),
          ],
        ),
      ),
    );
  }
}

class UserProfileContent extends StatelessWidget {
  final User user;
  final bool isLoggingOut;
  final VoidCallback onLogout;

  const UserProfileContent({
    required this.user,
    required this.isLoggingOut,
    required this.onLogout,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return CenteredContent(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Center(
            child: CircleAvatar(
              radius: 50,
              child: Icon(Icons.person, size: 50),
            ),
          ),
          const SizedBox(height: 32),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Full Name'),
            subtitle: Text(user.name),
          ),
          ListTile(
            leading: const Icon(Icons.email_outlined),
            title: const Text('Email Address'),
            subtitle: Text(user.email),
          ),
          const Divider(),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: isLoggingOut ? null : onLogout,
            icon: isLoggingOut
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.redAccent,
                    ),
                  )
                : const Icon(Icons.logout, color: Colors.redAccent),
            label: const Text(
              'Log Out',
              style: TextStyle(color: Colors.redAccent),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.redAccent),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}
