import 'package:flutter_app/domain/validators/routine_validator.dart';
import 'package:flutter_app/ui/widgets/input_text_field.dart';
import 'package:flutter_app/ui/widgets/routine_icon_picker.dart';
import 'package:material_ui/material_ui.dart';

class RoutineFormFields extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController titleController;
  final TextEditingController timeController;
  final TextEditingController subtitleController;
  final String selectedIcon;
  final VoidCallback onPickTime;
  final ValueChanged<String> onIconSelected;

  const RoutineFormFields({
    required this.formKey,
    required this.titleController,
    required this.timeController,
    required this.subtitleController,
    required this.selectedIcon,
    required this.onPickTime,
    required this.onIconSelected,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CustomTextField(
              label: 'Title',
              controller: titleController,
              validator: RoutineValidator.validateTitle,
            ),
            CustomTextField(
              label: 'Time',
              hintText: 'Tap to pick a time',
              controller: timeController,
              readOnly: true,
              onTap: onPickTime,
              validator: RoutineValidator.validateTime,
              suffixIcon: IconButton(
                icon: const Icon(Icons.access_time),
                onPressed: onPickTime,
              ),
            ),
            CustomTextField(
              label: 'Actions / Description',
              controller: subtitleController,
              validator: RoutineValidator.validateSubtitle,
            ),
            RoutineIconPicker(
              selectedIcon: selectedIcon,
              onSelected: onIconSelected,
            ),
          ],
        ),
      ),
    );
  }
}
