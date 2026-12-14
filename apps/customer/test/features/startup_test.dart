import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/app/provider_retry.dart';
import 'package:irondost_customer/core/crash_log.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/data/wake_retry.dart';
import 'package:irondost_customer/features/startup/startup.dart';
import 'package:package_info_plus/package_info_plus.dart';

const _configJson = <String, Object?>{
  'appName': 'IronDost',
  'supportPhone': '+917993434932',
  'supportEmail': null,
  'minOrderPaise': 0,
  'deliveryFeePaise': 0,
  'freeDeliveryAbovePaise': null,
  'minTurnaroundHours': 20,
  'maxAdvanceDays': 30,
  'expressEnabled': false,
  'expressTurnaroundHours': 24,
  'expressSurchargePercent': 50,
  'expressMinFeePaise': 3000,
  'slots': <Object?>[],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Duration savedDelay;
  late void Function(String) savedSink;

  setUp(() {
    savedDelay = WakeRetry.delay;
    WakeRetry.delay = Duration.zero;
    savedSink = CrashLog.sink;
    PackageInfo.setMockInitialValues(
      appName: 'IronDost',
      packageName: 'com.irondost.customer',
      version: '2.3.0',
      buildNumber: '108',
      buildSignature: '',
    );
  });

  tearDown(() {
    WakeRetry.delay = savedDelay;
    CrashLog.sink = savedSink;
  });

  ProviderContainer containerWith(void Function(RequestOptions options, RequestInterceptorHandler handler) onRequest) {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example'))
      ..interceptors.add(InterceptorsWrapper(onRequest: onRequest));
    final container = ProviderContainer(
      retry: noAutomaticRetry,
      overrides: [dioProvider.overrideWithValue(dio)],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('a failing app-versions call yields version == null without failing startup', () async {
    final logs = <String>[];
    CrashLog.sink = logs.add;

    final container = containerWith((options, handler) {
      if (options.path == '/v1/config') {
        handler.resolve(Response<Map<String, Object?>>(requestOptions: options, data: _configJson));
        return;
      }
      handler.reject(
        DioException.badResponse(
          statusCode: 500,
          requestOptions: options,
          response: Response<Map<String, Object?>>(
            requestOptions: options,
            statusCode: 500,
            data: const {'statusCode': 500, 'code': 'INTERNAL', 'message': 'boom'},
          ),
        ),
      );
    });

    final startup = await container.read(startupProvider.future);
    expect(startup.config.appName, 'IronDost');
    expect(startup.installedVersion, '2.3.0');
    expect(startup.version, isNull);
    expect(startup.updateRequired, isFalse);
    expect(logs, contains('app-versions unavailable: server'));
  });

  test('a failing config call still fails startup with ApiFailure', () async {
    final container = containerWith((options, handler) {
      if (options.path == '/v1/config') {
        handler.reject(DioException.connectionError(requestOptions: options, reason: 'offline'));
        return;
      }
      handler.resolve(Response<Object?>(requestOptions: options, data: null));
    });

    await expectLater(
      container.read(startupProvider.future),
      throwsA(isA<ApiFailure>().having((f) => f.kind, 'kind', ApiFailureKind.offline)),
    );
  });
}
