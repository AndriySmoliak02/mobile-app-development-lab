import 'package:lab_03/app_routes.dart';
import 'package:lab_03/domain/models/user_account.dart';
import 'package:lab_03/domain/repositories/auth_repository.dart';
import 'package:lab_03/widgets/primary_button.dart';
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
