import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kmr_marketplace/core/network/api_error.dart';

DioException _resp(int status, Object? data) {
  final req = RequestOptions(path: '/api/x');
  return DioException(
    requestOptions: req,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: req, statusCode: status, data: data),
  );
}

void main() {
  test('uses the server message when present', () {
    expect(apiMessage(_resp(400, {'message': 'Minimum order value is ₹99', 'code': 'BAD_REQUEST'})),
        'Minimum order value is ₹99');
  });

  test('never shows raw Dio text for a bare 403', () {
    final m = apiMessage(_resp(403, null));
    expect(m, "You don't have access to this.");
    expect(m.contains('DioException'), isFalse);
  });

  test('server errors carry a support reference', () {
    expect(apiMessage(_resp(500, {'message': 'Something went wrong on our side. Please try again.', 'requestId': 'ab12cd34'})),
        'Something went wrong on our side. Please try again. (ref ab12cd34)');
  });

  test('offline and timeouts get network wording', () {
    final req = RequestOptions(path: '/');
    expect(apiMessage(DioException(requestOptions: req, type: DioExceptionType.connectionError)),
        contains('offline'));
    expect(isOffline(DioException(requestOptions: req, type: DioExceptionType.receiveTimeout)), isTrue);
  });

  test('reads code and field errors', () {
    final e = _resp(400, {'code': 'VALIDATION_FAILED', 'message': 'x', 'errors': {'phone': 'Phone is required.'}});
    expect(apiCode(e), 'VALIDATION_FAILED');
    expect(apiFieldErrors(e)['phone'], 'Phone is required.');
  });
}
