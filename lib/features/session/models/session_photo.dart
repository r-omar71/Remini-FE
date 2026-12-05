import 'package:equatable/equatable.dart';

/// One photo to show in a session.
///
/// Matches one item of `GET /patients/{patient_id}/session-photos` (card
/// BE-03): approved, not deleted memories, in `manual_order`.
class SessionPhoto extends Equatable {
  const SessionPhoto({
    required this.memoryId,
    required this.description,
    required this.imageUrl,
    required this.order,
  });

  factory SessionPhoto.fromJson(Map<String, Object?> json) => SessionPhoto(
    memoryId: json['memory_id']! as String,
    // Typed by a relative: shown as typed, never translated.
    description: (json['description'] as String?) ?? '',
    imageUrl: json['image_url']! as String,
    order: (json['manual_order'] as int?) ?? 0,
  );

  final String memoryId;
  final String description;
  final String imageUrl;
  final int order;

  @override
  List<Object?> get props => [memoryId, description, imageUrl, order];
}
