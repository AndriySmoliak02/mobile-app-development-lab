import 'package:flutter_app/domain/models/routine.dart';

class RoutineDto {
  final String id;
  final String time;
  final String title;
  final String subtitle;
  final String icon;
  final bool isActive;

  const RoutineDto({
    required this.id,
    required this.time,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isActive,
  });

  factory RoutineDto.fromJson(Map<String, dynamic> json) {
    final rawTitle = json['title'];
    if (rawTitle is! String || rawTitle.trim().isEmpty) {
      throw const FormatException('Missing or invalid routine title.');
    }
    final rawTime = json['time'];
    final rawSubtitle = json['subtitle'];
    final rawIcon = json['icon'];
    final rawActive = json['isActive'];

    return RoutineDto(
      id: (json['id'] ?? '').toString(),
      time: rawTime is String ? rawTime : '',
      title: rawTitle,
      subtitle: rawSubtitle is String ? rawSubtitle : '',
      icon: rawIcon is String && rawIcon.isNotEmpty ? rawIcon : 'device_hub',
      isActive: rawActive is! bool || rawActive,
    );
  }

  factory RoutineDto.fromDomain(Routine routine) {
    return RoutineDto(
      id: routine.id,
      time: routine.time,
      title: routine.title,
      subtitle: routine.subtitle,
      icon: routine.icon,
      isActive: routine.isActive,
    );
  }

  Map<String, dynamic> toJson({bool includeId = false}) {
    return {
      if (includeId) 'id': id,
      'time': time,
      'title': title,
      'subtitle': subtitle,
      'icon': icon,
      'isActive': isActive,
    };
  }

  Routine toDomain() {
    return Routine(
      id: id,
      time: time,
      title: title,
      subtitle: subtitle,
      icon: icon,
      isActive: isActive,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RoutineDto &&
        other.id == id &&
        other.time == time &&
        other.title == title &&
        other.subtitle == subtitle &&
        other.icon == icon &&
        other.isActive == isActive;
  }

  @override
  int get hashCode => Object.hash(id, time, title, subtitle, icon, isActive);
}
