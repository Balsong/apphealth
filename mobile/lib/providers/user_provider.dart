import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import 'database_provider.dart';

final userProvider = AsyncNotifierProvider<UserNotifier, Map<String, dynamic>>(UserNotifier.new);

class UserNotifier extends AsyncNotifier<Map<String, dynamic>> {
  @override
  Future<Map<String, dynamic>> build() async {
    final dao = ref.read(databaseProvider).userDao;

    // 1. Return cached profile immediately
    final cached = await dao.get();
    if (cached != null) {
      state = AsyncValue.data(cached);
    }

    // 2. Fetch fresh from server
    try {
      final fresh = await apiClient.getMe();
      await dao.save(fresh);
      return fresh;
    } catch (_) {
      return cached ?? <String, dynamic>{};
    }
  }

  Future<void> save(Map<String, dynamic> body) async {
    final updated = await apiClient.updateMe(body);
    await ref.read(databaseProvider).userDao.save(updated);
    state = AsyncValue.data(updated);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
  }
}
