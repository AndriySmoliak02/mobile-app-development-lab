import 'package:flutter_app/data/models/routine_dto.dart';
import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RoutineDto', () {
    test('parses valid JSON with string or int id', () {
      final dtoFromString = RoutineDto.fromJson({
        'id': '1',
        'time': '07:00 AM',
        'title': 'Morning Wakeup',
        'subtitle': 'Coffee ON',
        'icon': 'wb_sunny',
        'isActive': false,
      });
      final dtoFromInt = RoutineDto.fromJson({
        'id': 42,
        'time': '09:00 PM',
        'title': 'Night Mode',
        'subtitle': 'Lights OFF',
        'icon': 'nightlight_round',
        'isActive': true,
      });

      expect(dtoFromString.id, '1');
      expect(dtoFromString.time, '07:00 AM');
      expect(dtoFromString.title, 'Morning Wakeup');
      expect(dtoFromString.subtitle, 'Coffee ON');
      expect(dtoFromString.icon, 'wb_sunny');
      expect(dtoFromString.isActive, isFalse);
      expect(dtoFromInt.id, '42');
    });

    test(
      'applies safe defaults when optional fields are missing or invalid',
      () {
        final dto = RoutineDto.fromJson({'title': 'Minimal Routine'});

        expect(dto.id, '');
        expect(dto.time, '');
        expect(dto.title, 'Minimal Routine');
        expect(dto.subtitle, '');
        expect(dto.icon, 'device_hub');
        expect(dto.isActive, isTrue);
      },
    );

    test('throws FormatException when title is missing or blank', () {
      expect(() => RoutineDto.fromJson({}), throwsFormatException);
      expect(
        () => RoutineDto.fromJson({'title': '   '}),
        throwsFormatException,
      );
      expect(() => RoutineDto.fromJson({'title': 123}), throwsFormatException);
    });

    test('serializes toJson with optional id', () {
      const dto = RoutineDto(
        id: '7',
        time: '08:00 AM',
        title: 'Work Start',
        subtitle: 'Desk Lamp ON',
        icon: 'security',
        isActive: false,
      );

      expect(dto.toJson(), {
        'time': '08:00 AM',
        'title': 'Work Start',
        'subtitle': 'Desk Lamp ON',
        'icon': 'security',
        'isActive': false,
      });
      expect(dto.toJson(includeId: true), {
        'id': '7',
        'time': '08:00 AM',
        'title': 'Work Start',
        'subtitle': 'Desk Lamp ON',
        'icon': 'security',
        'isActive': false,
      });
    });

    test('round-trips cleanly between Routine and RoutineDto', () {
      const routine = Routine(
        id: '10',
        time: '06:30 PM',
        title: 'Evening Mode',
        subtitle: 'TV ON',
        icon: 'nightlight_round',
        isActive: false,
      );

      final dto = RoutineDto.fromDomain(routine);
      final converted = dto.toDomain();

      expect(dto, RoutineDto.fromDomain(converted));
      expect(converted.id, routine.id);
      expect(converted.time, routine.time);
      expect(converted.title, routine.title);
      expect(converted.subtitle, routine.subtitle);
      expect(converted.icon, routine.icon);
      expect(converted.isActive, routine.isActive);
    });
  });
}
