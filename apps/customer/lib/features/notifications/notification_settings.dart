import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';

/// Which pushes the customer wants. Offers and news can be turned off; order, payment and report updates always come.
abstract class NotificationSettingsRepository {
  Future<NotificationSettingsDto> load();
  Future<NotificationSettingsDto> setOffers(bool offers);
}

class ApiNotificationSettingsRepository implements NotificationSettingsRepository {
  ApiNotificationSettingsRepository(this._api);
  final IronDostApi _api;

  @override
  Future<NotificationSettingsDto> load() => _guard(_api.me.usersControllerNotificationSettings);

  @override
  Future<NotificationSettingsDto> setOffers(bool offers) =>
      _guard(() => _api.me.usersControllerUpdateNotificationSettings(body: UpdateNotificationSettingsDto(offers: offers)));

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } catch (e, st) {
      // Anything, not only Dio: a body the generated client cannot parse must still reach the UI as an ApiFailure.
      Error.throwWithStackTrace(ApiFailure.from(e), st);
    }
  }
}

final notificationSettingsRepositoryProvider =
    Provider<NotificationSettingsRepository>((ref) => ApiNotificationSettingsRepository(ref.watch(apiProvider)));

final notificationSettingsProvider =
    AsyncNotifierProvider.autoDispose<NotificationSettingsController, NotificationSettingsDto>(NotificationSettingsController.new);

class NotificationSettingsController extends AsyncNotifier<NotificationSettingsDto> {
  @override
  Future<NotificationSettingsDto> build() => ref.read(notificationSettingsRepositoryProvider).load();

  /// Flips the switch at once, then saves. Returns false (and puts the switch back) when the save fails.
  Future<bool> setOffers(bool offers) async {
    final current = state.value;
    if (current == null || current.offers == offers) return true;
    state = AsyncData(NotificationSettingsDto(offers: offers, orderUpdates: current.orderUpdates));
    try {
      final saved = await ref.read(notificationSettingsRepositoryProvider).setOffers(offers);
      // The customer may have left the screen while it saved: the provider is gone, and so is the state to set.
      if (!ref.mounted) return true;
      state = AsyncData(saved);
      return true;
    } on ApiFailure {
      if (!ref.mounted) return false;
      state = AsyncData(current);
      return false;
    }
  }
}
