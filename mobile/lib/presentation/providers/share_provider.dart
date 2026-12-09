import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/api_error.dart';
import '../../data/models/share_models.dart';
import '../../data/repositories/share_repository.dart';

class DeviceShareListNotifier extends AsyncNotifier<List<Share>> {
  late final ShareRepository _repo;
  String? _deviceId;

  @override
  Future<List<Share>> build() async {
    _repo = ShareRepository();
    return [];
  }

  Future<void> fetch(String deviceId) async {
    _deviceId = deviceId;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repo.listDeviceShares(deviceId));
  }

  Future<void> refresh() async {
    if (_deviceId == null) return;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repo.listDeviceShares(_deviceId!));
  }

  /// Returns null on success, otherwise an error message (P2-07).
  Future<String?> create(String phone, String permission) async {
    if (_deviceId == null) return 'No device selected';
    try {
      await _repo.create(ShareCreateRequest(
        targetPhone: phone,
        scope: 'device',
        scopeId: _deviceId!,
        permission: permission,
      ));
      await refresh();
      return null;
    } on ApiError catch (e) {
      return e.detail;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> revoke(String id) async {
    try {
      await _repo.revoke(id);
      await refresh();
      return null;
    } on ApiError catch (e) {
      return e.detail;
    } catch (e) {
      return e.toString();
    }
  }
}

final deviceShareListProvider =
    AsyncNotifierProvider<DeviceShareListNotifier, List<Share>>(
  DeviceShareListNotifier.new,
);

class IncomingShareListNotifier extends AsyncNotifier<List<Share>> {
  late final ShareRepository _repo;

  @override
  Future<List<Share>> build() async {
    _repo = ShareRepository();
    return _fetch();
  }

  Future<List<Share>> _fetch() async {
    return _repo.listIncoming();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetch());
  }

  Future<String?> accept(String id) async {
    try {
      await _repo.accept(id);
      await refresh();
      return null;
    } on ApiError catch (e) {
      return e.detail;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> decline(String id) async {
    try {
      await _repo.decline(id);
      await refresh();
      return null;
    } on ApiError catch (e) {
      return e.detail;
    } catch (e) {
      return e.toString();
    }
  }
}

final incomingShareListProvider =
    AsyncNotifierProvider<IncomingShareListNotifier, List<Share>>(
  IncomingShareListNotifier.new,
);

class HouseholdShareListNotifier extends AsyncNotifier<List<Share>> {
  late final ShareRepository _repo;
  String? _householdId;

  @override
  Future<List<Share>> build() async {
    _repo = ShareRepository();
    return [];
  }

  Future<void> fetch(String householdId) async {
    _householdId = householdId;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final all = await _repo.listMyShares();
      return all
          .where((s) =>
              s.scope == 'household' && s.scopeId == householdId)
          .toList();
    });
  }

  Future<void> refresh() async {
    if (_householdId == null) return;
    await fetch(_householdId!);
  }

  Future<String?> create(String phone, String permission) async {
    if (_householdId == null) return 'No household selected';
    try {
      await _repo.create(ShareCreateRequest(
        targetPhone: phone,
        scope: 'household',
        scopeId: _householdId!,
        permission: permission,
      ));
      await refresh();
      return null;
    } on ApiError catch (e) {
      return e.detail;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> revoke(String id) async {
    try {
      await _repo.revoke(id);
      await refresh();
      return null;
    } on ApiError catch (e) {
      return e.detail;
    } catch (e) {
      return e.toString();
    }
  }
}

final householdShareListProvider =
    AsyncNotifierProvider<HouseholdShareListNotifier, List<Share>>(
  HouseholdShareListNotifier.new,
);
