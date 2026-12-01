const String resetCommand = 'Avada Kedavra';

final RegExp _integerPattern = RegExp(r'^[+-]?\d+$');

sealed class CounterCommand {
  const CounterCommand();
}

class AddValue extends CounterCommand {
  const AddValue(this.value);

  final int value;
}

class ResetCounter extends CounterCommand {
  const ResetCounter();
}

class InvalidInput extends CounterCommand {
  const InvalidInput();
}

CounterCommand parseInput(String input) {
  if (input == resetCommand) {
    return const ResetCounter();
  }

  final String trimmed = input.trim();
  if (!_integerPattern.hasMatch(trimmed)) {
    return const InvalidInput();
  }

  final int? value = int.tryParse(trimmed);
  if (value == null) {
    return const InvalidInput();
  }

  return AddValue(value);
}
