/// The four reaction labels from the API contract.
///
/// Sprint 1's smile reader only produces [positive], [neutral] and
/// [unknown]; [negative] arrives with the real emotion model.
enum ReactionLabel {
  positive('positive'),
  neutral('neutral'),
  negative('negative'),
  unknown('unknown');

  const ReactionLabel(this.code);

  /// The exact string the backend sends and stores.
  final String code;

  static ReactionLabel fromCode(String code) => values.firstWhere(
    (label) => label.code == code,
    orElse: () => ReactionLabel.unknown,
  );
}
