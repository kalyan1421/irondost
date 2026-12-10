import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api/export.dart';
import 'settings_repository.dart';

/// Loads and updates business settings (`/v1/admin/settings`).
class SettingsNotifier extends AsyncNotifier<BusinessSettingsDto> {
  @override
  Future<BusinessSettingsDto> build() {
    return ref.watch(settingsRepositoryProvider).fetchSettings();
  }

  Future<void> refresh() async {
    try {
      final fresh = await ref.read(settingsRepositoryProvider).fetchSettings();
      if (!ref.mounted) return;
      state = AsyncData<BusinessSettingsDto>(fresh);
    } on Object catch (error, stackTrace) {
      if (!ref.mounted) return;
      if (!state.hasValue) {
        state = AsyncError<BusinessSettingsDto>(error, stackTrace);
      }
      rethrow;
    }
  }

  Future<BusinessSettingsDto> applyPatch(Map<String, Object?> patch) async {
    final updated = await ref
        .read(settingsRepositoryProvider)
        .updateSettings(patch);
    if (ref.mounted) {
      state = AsyncData<BusinessSettingsDto>(updated);
    }
    return updated;
  }
}

final settingsProvider =
    AsyncNotifierProvider.autoDispose<SettingsNotifier, BusinessSettingsDto>(
      SettingsNotifier.new,
    );
