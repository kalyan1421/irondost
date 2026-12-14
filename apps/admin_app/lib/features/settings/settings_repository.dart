import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import 'settings_models.dart';

/// Raw-map subclass of [UpdateSettingsDto] so `PATCH /v1/admin/settings` sends ONLY changed fields
/// and preserves explicit `null` values (e.g. `freeDeliveryAbovePaise: null`, `issueFirstResponseHours: null`),
/// working around generated `include_if_null: false`.
class _PatchSettingsDto extends UpdateSettingsDto {
  const _PatchSettingsDto(this._payload);

  final Map<String, Object?> _payload;

  @override
  Map<String, Object?> toJson() => _payload;
}

/// Repository for `/v1/admin/settings` and `/v1/admin/settings/check-address`.
class SettingsRepository {
  const SettingsRepository(this._api);

  final IronDostAdminApi _api;

  Future<BusinessSettingsDto> fetchSettings() {
    return _api.openapi.adminControllerGetSettings();
  }

  /// Sends a diff-only PATCH payload after stripping any forbidden dispatch/partner keys as a hard guardrail.
  Future<BusinessSettingsDto> updateSettings(Map<String, Object?> patch) {
    final sanitized = <String, Object?>{
      for (final entry in patch.entries)
        if (!forbiddenSettingsPatchKeys.contains(entry.key))
          entry.key: entry.value,
    };
    return _api.openapi.adminControllerUpdateSettings(
      body: _PatchSettingsDto(sanitized),
    );
  }

  Future<CheckAddressResultDto> checkAddress(CheckAddressDto body) {
    return _api.openapi.checkAddressControllerCheck(body: body);
  }
}

final Provider<SettingsRepository> settingsRepositoryProvider =
    Provider<SettingsRepository>((ref) {
      return SettingsRepository(ref.watch(adminApiProvider));
    });
