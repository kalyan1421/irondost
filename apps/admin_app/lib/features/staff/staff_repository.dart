import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';

/// Raw-map subclass of [UpdateStaffDto] so `PATCH /v1/admin/staff/{id}` sends ONLY changed fields.
class _PatchStaffDto extends UpdateStaffDto {
  const _PatchStaffDto(this._payload);

  final Map<String, Object?> _payload;

  @override
  Map<String, Object?> toJson() => _payload;
}

/// Pure diff helper for editing a staff member. Never includes `role` or `isActive` when [isSelf] is true.
Map<String, Object?> buildStaffUpdatePatch({
  required UserDto member,
  required String name,
  required CreateStaffDtoRole role,
  required bool isActive,
  required bool isSelf,
}) {
  final patch = <String, Object?>{};
  final trimmedName = name.trim();
  if (trimmedName != (member.name ?? '').trim()) {
    patch['name'] = trimmedName;
  }
  if (!isSelf) {
    final currentRole = member.role == Role.superAdmin
        ? CreateStaffDtoRole.superAdmin
        : CreateStaffDtoRole.admin;
    if (role != currentRole) {
      patch['role'] = role.toJson();
    }
    if (isActive != member.isActive) {
      patch['isActive'] = isActive;
    }
  }
  return patch;
}

/// Repository for `/v1/admin/staff`.
class StaffRepository {
  const StaffRepository(this._api);

  final IronDostAdminApi _api;

  Future<List<UserDto>> fetchStaff() {
    return _api.openapi.adminStaffControllerList();
  }

  Future<UserDto> createStaff({
    required String phone,
    required String name,
    required CreateStaffDtoRole role,
  }) {
    return _api.openapi.adminStaffControllerCreate(
      body: CreateStaffDto(phone: phone, name: name.trim(), role: role),
    );
  }

  Future<UserDto> updateStaff({
    required String id,
    required Map<String, Object?> patch,
  }) {
    return _api.openapi.adminStaffControllerUpdate(
      id: id,
      body: _PatchStaffDto(patch),
    );
  }
}

final Provider<StaffRepository> staffRepositoryProvider =
    Provider<StaffRepository>((ref) {
      return StaffRepository(ref.watch(adminApiProvider));
    });
