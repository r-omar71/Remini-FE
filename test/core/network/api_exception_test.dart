import 'package:flutter_test/flutter_test.dart';
import 'package:remini/core/network/api_exception.dart';

void main() {
  test('reads the shared error shape', () {
    final error = ApiException.fromJson(const {
      'error': {'code': 'patient_not_found', 'message': 'Patient 12 ...'},
    }, statusCode: 404);

    expect(error.code, 'patient_not_found');
    expect(error.statusCode, 404);
  });

  test('falls back to unknown_error for anything else', () {
    expect(
      ApiException.fromJson('Internal Server Error').code,
      ApiException.unknownCode,
    );
  });
}
