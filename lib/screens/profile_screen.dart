import 'package:lab_04/app_routes.dart';
import 'package:lab_04/domain/models/user_account.dart';
import 'package:lab_04/domain/repositories/auth_repository.dart';
import 'package:lab_04/widgets/primary_button.dart';
import 'package:material_ui/material_ui.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    required this.user,
    required this.authRepository,
    super.key,
  });

  final UserAccount user;
  final AuthRepository authRepository;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isSigningOut = false;

  Future<void> _signOut() async {
    final bool confirmed =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext context) => AlertDialog(
            title: const Text('Вийти з акаунта?'),
            content: const Text('Ви впевнені, що хочете завершити сесію?'),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Скасувати'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Вийти'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !mounted) {
      return;
    }

    setState(() => _isSigningOut = true);
    try {
      await widget.authRepository.signOut();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil<void>(
          context,
          AppRoutes.login,
          (_) => false,
        );
      }
    } on AuthRepositoryException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) {
        setState(() => _isSigningOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Профіль')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const CircleAvatar(
                  radius: 44,
                  child: Icon(Icons.person_outline, size: 44),
                ),
                const SizedBox(height: 16),
                Text(
                  widget.user.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(widget.user.email),
                const SizedBox(height: 32),
                PrimaryButton(
                  label: 'Вийти',
                  onPressed: _signOut,
                  isLoading: _isSigningOut,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
