import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api/export.dart';
import 'staff_repository.dart';

/// Loads and refreshes the staff list (`/v1/admin/staff`) for `SUPER_ADMIN` sessions.
class StaffListNotifier extends AsyncNotifier<List<UserDto>> {
  @override
  Future<List<UserDto>> build() {
    return ref.watch(staffRepositoryProvider).fetchStaff();
  }

  Future<void> refresh() async {
    try {
      final fresh = await ref.read(staffRepositoryProvider).fetchStaff();
      if (!ref.mounted) return;
      state = AsyncData<List<UserDto>>(fresh);
    } on Object catch (error, stackTrace) {
      if (!ref.mounted) return;
      if (!state.hasValue) {
        state = AsyncError<List<UserDto>>(error, stackTrace);
      }
      rethrow;
    }
  }
}

final staffListProvider =
    AsyncNotifierProvider.autoDispose<StaffListNotifier, List<UserDto>>(
      StaffListNotifier.new,
    );
