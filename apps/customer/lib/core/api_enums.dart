import '../data/api/exports.dart';

/// Known [OrderStatus] values in declaration order, excluding [OrderStatusUnknown].
final List<OrderStatus> knownOrderStatuses = List<OrderStatus>.unmodifiable([
  for (final v in OrderStatusValue.values) OrderStatusKnown(v),
]);

/// Known [QuoteDtoReferralError] values in declaration order, excluding [QuoteDtoReferralErrorUnknown].
final List<QuoteDtoReferralError> knownReferralErrors = List<QuoteDtoReferralError>.unmodifiable([
  for (final v in QuoteDtoReferralErrorValue.values) QuoteDtoReferralErrorKnown(v),
]);

// Empty-wire-value sentinels for enum properties marked `nullable: true` in OpenAPI 3.0 without `null` in `enum` or
// on the `$ref` target, which `swagger_parser` 2.x generates as non-nullable with `disallowNullValue: true`.
const NotServiceableReason noNotServiceableReason = NotServiceableReasonUnknown('');
const SlotUnavailableReason noSlotUnavailableReason = SlotUnavailableReasonUnknown('');
const QuoteDtoPromoError noPromoError = QuoteDtoPromoErrorUnknown('');
const QuoteDtoReferralError noReferralError = QuoteDtoReferralErrorUnknown('');
const OrderStatus noOrderStatus = OrderStatusUnknown('');
const Role noActorRole = RoleUnknown('');

/// Normalises API JSON where the server sends `null` (or omits a key) for the OpenAPI 3.0 nullable-enum properties
/// above, and where `GET /v1/app-versions` returns `null` when no version row is configured.
Object? normalizeApiJson(String path, Object? data) {
  final p = path.split('?').first;
  if (p == '/v1/app-versions' && data == null) return <String, Object?>{};
  if (p.startsWith('/v1/schedule/') || p.endsWith('/delivery-slots')) {
    return _mapItems(data, const ['reason']);
  }
  if (p == '/v1/service-area/check') {
    return _fillNullStrings(data, const ['reason']);
  }
  if (p == '/v1/me/addresses' || p.startsWith('/v1/me/addresses/')) {
    return data is List<Object?>
        ? _mapItems(data, const ['notServiceableReason'])
        : _fillNullStrings(data, const ['notServiceableReason']);
  }
  if (p == '/v1/orders/quote') {
    return _fillNullStrings(data, const ['promoError', 'referralError']);
  }
  if (p == '/v1/orders' || p.startsWith('/v1/orders/')) {
    return _normalizeOrderPayload(data);
  }
  return data;
}

Object? _mapItems(Object? data, List<String> keys) {
  if (data is List<Object?>) {
    return <Object?>[for (final item in data) _fillNullStrings(item, keys)];
  }
  return _fillNullStrings(data, keys);
}

Object? _fillNullStrings(Object? value, List<String> keys) {
  if (value is! Map<Object?, Object?>) return value;
  if (keys.every((k) => value[k] != null)) return value;
  return <String, Object?>{
    for (final entry in value.entries) '${entry.key}': entry.value,
    for (final k in keys)
      if (value[k] == null) k: '',
  };
}

Object? _normalizeOrderPayload(Object? data) {
  if (data is! Map<Object?, Object?>) return data;
  final items = data['items'];
  if (items is List<Object?> && data.containsKey('page')) {
    return <String, Object?>{
      for (final entry in data.entries) '${entry.key}': entry.value,
      'items': <Object?>[for (final item in items) _normalizeOrderPayload(item)],
    };
  }
  final events = data['events'];
  if (events is List<Object?>) {
    return <String, Object?>{
      for (final entry in data.entries) '${entry.key}': entry.value,
      'events': _mapItems(events, const ['fromStatus', 'actorRole']),
    };
  }
  return data;
}
