import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/api_error.dart';
import '../../data/models/household_models.dart';
import '../../data/repositories/household_repository.dart';

class HouseholdListNotifier extends AsyncNotifier<List<Household>> {
  late final HouseholdRepository _repo;

  @override
  Future<List<Household>> build() async {
    _repo = HouseholdRepository();
    return _fetch();
  }

  Future<List<Household>> _fetch() async {
    return _repo.list();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetch());
  }

  /// Returns null on success, otherwise an error message (P2-07).
  Future<String?> create(String name, {String? timezone}) async {
    try {
      await _repo.create(name, timezone: timezone);
      await refresh();
      return null;
    } on ApiError catch (e) {
      return e.detail;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> rename(String id, String name) async {
    try {
      await _repo.update(id, name: name);
      await refresh();
      return null;
    } on ApiError catch (e) {
      return e.detail;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> delete(String id) async {
    try {
      await _repo.delete(id);
      await refresh();
      return null;
    } on ApiError catch (e) {
      return e.detail;
    } catch (e) {
      return e.toString();
    }
  }
}

final householdListProvider =
    AsyncNotifierProvider<HouseholdListNotifier, List<Household>>(
  HouseholdListNotifier.new,
);
