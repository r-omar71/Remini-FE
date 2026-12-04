import 'package:equatable/equatable.dart';

/// The patient the caregiver looks after (Sprint 1: the seeded test patient).
///
/// [name] is shown exactly as typed, in any language, never translated.
class Patient extends Equatable {
  const Patient({required this.id, required this.name, this.birthDate});

  /// From `GET /patients/{patient_id}`.
  factory Patient.fromJson(Map<String, Object?> json) => Patient(
    id: json['patient_id']! as String,
    name: json['name']! as String,
    birthDate: switch (json['birth_date']) {
      final String date => DateTime.parse(date),
      _ => null,
    },
  );

  final String id;
  final String name;

  /// Not in the BE-03 response yet (only `patient_id` and `name`); the
  /// dashboard hides the age while it's missing.
  final DateTime? birthDate;

  /// Age in whole years on [today].
  int? ageOn(DateTime today) {
    final birth = birthDate;
    if (birth == null) return null;
    final hadBirthday =
        today.month > birth.month ||
        (today.month == birth.month && today.day >= birth.day);
    return today.year - birth.year - (hadBirthday ? 0 : 1);
  }

  @override
  List<Object?> get props => [id, name, birthDate];
}
