import 'package:lab_04/data/smart_device.dart';
import 'package:material_ui/material_ui.dart';

class DeviceFormDialog extends StatefulWidget {
  const DeviceFormDialog({this.device, super.key});

  final SmartDevice? device;

  @override
  State<DeviceFormDialog> createState() => _DeviceFormDialogState();
}

class _DeviceFormDialogState extends State<DeviceFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _roomController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _valueController;
  late bool _isOn;

  @override
  void initState() {
    super.initState();
    final SmartDevice? device = widget.device;
    _nameController = TextEditingController(text: device?.name);
    _roomController = TextEditingController(text: device?.room);
    _descriptionController = TextEditingController(text: device?.description);
    _valueController = TextEditingController(text: device?.value);
    _isOn = device?.isOn ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roomController.dispose();
    _descriptionController.dispose();
    _valueController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final SmartDevice? existing = widget.device;
    Navigator.pop(
      context,
      SmartDevice(
        id: existing?.id ?? '',
        name: _nameController.text.trim(),
        room: _roomController.text.trim(),
        description: _descriptionController.text.trim(),
        icon: existing?.icon ?? Icons.devices_other_outlined,
        isOn: _isOn,
        value: _valueController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isEditing = widget.device != null;

    return AlertDialog(
      title: Text(isEditing ? 'Редагувати пристрій' : 'Новий пристрій'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextFormField(
                controller: _nameController,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Назва'),
                validator: _requiredValidator,
              ),
              TextFormField(
                controller: _roomController,
                decoration: const InputDecoration(labelText: 'Кімната'),
                validator: _requiredValidator,
              ),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Опис'),
                validator: _requiredValidator,
              ),
              TextFormField(
                controller: _valueController,
                decoration: const InputDecoration(
                  labelText: 'Поточне значення',
                ),
                validator: _requiredValidator,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Пристрій увімкнено'),
                value: _isOn,
                onChanged: (bool value) => setState(() => _isOn = value),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Скасувати'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(isEditing ? 'Зберегти' : 'Додати'),
        ),
      ],
    );
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Заповніть це поле';
    }
    return null;
  }
}
