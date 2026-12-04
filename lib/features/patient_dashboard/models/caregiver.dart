import 'package:equatable/equatable.dart';

/// The signed-in caregiver, for the header chip.
///
/// Sprint 1 has no accounts, so this comes from mock data shaped like a
/// future `GET /me` (Sprint 2).
class Caregiver extends Equatable {
  const Caregiver({required this.id, required this.name});

  factory Caregiver.fromJson(Map<String, Object?> json) =>
      Caregiver(id: json['user_id']! as String, name: json['name']! as String);

  final String id;

  /// Shown as typed, never translated.
  final String name;

  /// Up to two letters for the avatar, e.g. "Noura Ali" → "NA".
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p.characters.first).join().toUpperCase();
  }

  @override
  List<Object?> get props => [id, name];
}

extension on String {
  // Keeps Arabic letters and emoji whole.
  Iterable<String> get characters => runes.map(String.fromCharCode);
}
