import 'package:equatable/equatable.dart';

/// One photo to show in a session.
///
/// Matches one item of `memories` in
/// `GET /patients/{patient_id}/session-photos` (card BE-03): approved, not
/// deleted memories. The server sends them in the order to show them
/// (`manual_order` first, then photos without one), so the app keeps that
/// order and never sorts them itself.
class SessionPhoto extends Equatable {
  const SessionPhoto({
    required this.memoryId,
    required this.description,
    required this.imageUrl,
    this.manualOrder,
  });

  factory SessionPhoto.fromJson(Map<String, Object?> json) => SessionPhoto(
    memoryId: json['memory_id']! as String,
    // Typed by a relative: shown as typed, never translated.
    description: (json['description'] as String?) ?? '',
    imageUrl: json['image_url']! as String,
    manualOrder: json['manual_order'] as int?,
  );

  final String memoryId;
  final String description;
  final String imageUrl;

  /// Set by the caregiver; `null` when the photo has no place of its own.
  final int? manualOrder;

  @override
  List<Object?> get props => [memoryId, description, imageUrl, manualOrder];
}
