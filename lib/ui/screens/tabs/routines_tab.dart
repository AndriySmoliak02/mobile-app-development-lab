import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_app/ui/utils/routine_icons.dart';
import 'package:flutter_app/ui/widgets/centered_content.dart';
import 'package:flutter_app/ui/widgets/routine_card.dart';
import 'package:material_ui/material_ui.dart';

class RoutinesTab extends StatelessWidget {
  final List<Routine> routines;
  final bool isLoading;
  final void Function(Routine routine, bool value) onToggle;
  final ValueChanged<Routine> onEdit;
  final ValueChanged<Routine> onDelete;

  const RoutinesTab({
    required this.routines,
    required this.isLoading,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (routines.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No routines yet. Tap + to add one.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return CenteredContent(
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: routines.length,
        itemBuilder: (context, index) {
          final routine = routines[index];
          return RoutineCard(
            time: routine.time,
            title: routine.title,
            subtitle: routine.subtitle,
            icon: RoutineIcons.fromName(routine.icon),
            isActive: routine.isActive,
            onChanged: (bool value) => onToggle(routine, value),
            onEdit: () => onEdit(routine),
            onDelete: () => onDelete(routine),
          );
        },
      ),
    );
  }
}
