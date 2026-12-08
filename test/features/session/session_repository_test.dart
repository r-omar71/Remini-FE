import 'package:flutter_test/flutter_test.dart';
import 'package:remini/core/network/api_exception.dart';
import 'package:remini/features/patient_dashboard/repository/patient_api.dart';
import 'package:remini/features/session/repository/session_repository.dart';

class _PhotosApi implements PatientApi {
  _PhotosApi(this.photos);

  final Object? photos;

  @override
  Future<Object?> getSessionPhotos(String patientId) async => photos;

  @override
  Future<Object?> getPatient(String patientId) => throw UnimplementedError();

  @override
  Future<Object?> getSessions(String patientId, {int limit = 20}) =>
      throw UnimplementedError();

  @override
  Future<Object?> getSession(String sessionId) => throw UnimplementedError();

  @override
  Future<void> saveSession(Map<String, Object?> body) =>
      throw UnimplementedError();
}

Map<String, Object?> _photo(String id, int? order) => {
  'memory_id': id,
  'description': null,
  'image_url': 'http://x/$id.jpg',
  'manual_order': order,
};

void main() {
  test(
    'keeps the server order: photos without manual_order stay last',
    () async {
      final repository = SessionRepository(
        _PhotosApi({
          'patient_id': 'p',
          'memories': [
            _photo('a', 1),
            _photo('b', 2),
            _photo('c', null),
            _photo('d', null),
          ],
        }),
      );
      final photos = await repository.getSessionPhotos('p');
      expect(photos.map((p) => p.memoryId), ['a', 'b', 'c', 'd']);
      expect(photos.map((p) => p.manualOrder), [1, 2, null, null]);
      expect(photos.first.description, '');
    },
  );

  test('a body of the wrong shape is an unknown_error', () async {
    // The old shape: a bare list.
    final repository = SessionRepository(_PhotosApi(<Object?>[]));
    await expectLater(
      repository.getSessionPhotos('p'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.code,
          'code',
          ApiException.unknownCode,
        ),
      ),
    );
  });
}
