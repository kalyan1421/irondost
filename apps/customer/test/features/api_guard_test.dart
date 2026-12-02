import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/basket/quote.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/payment/payment_repository.dart';
import 'package:irondost_customer/features/schedule/schedule.dart';

/// Answers every request with a 200 whose body does not match the model: the generated client throws
/// a parse error (not a DioException) when it reads it.
class _Garbled implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async =>
      ResponseBody.fromString(jsonEncode(options.path.endsWith('slots') ? [{'nope': 1}] : {'id': 42}), 200, headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      });

  @override
  void close({bool force = false}) {}
}

void main() {
  final api = IronDostApi(Dio(BaseOptions(baseUrl: 'http://api.test'))..httpClientAdapter = _Garbled());
  final isFailure = throwsA(isA<ApiFailure>());

  test('an answer the generated client cannot parse reaches callers as an ApiFailure', () async {
    await expectLater(ApiOrderRepository(api).get('o-1'), isFailure);
    await expectLater(ApiPaymentRepository(api).start('o-1'), isFailure);
    await expectLater(ApiQuoteRepository(api).quote(const [], null), isFailure);
    await expectLater(ApiScheduleRepository(api).pickupSlots(), isFailure);
  });

  test('keeps the original stack trace', () async {
    StackTrace? trace;
    try {
      await ApiOrderRepository(api).get('o-1');
    } on ApiFailure catch (_, st) {
      trace = st;
    }
    expect(trace.toString(), contains('order'));
  });
}
