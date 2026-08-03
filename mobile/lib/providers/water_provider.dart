import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';

final waterProvider = AsyncNotifierProvider<WaterNotifier, int>(WaterNotifier.new);

class WaterNotifier extends AsyncNotifier<int> {
  @override
  Future<int> build() async {
    try {
      final data = await apiClient.getWater();
      return (data['glasses'] as num?)?.toInt() ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> setGlasses(int count) async {
    state = AsyncValue.data(count);
    try {
      await apiClient.setWater(count);
    } catch (_) {}
  }

  Future<void> increment() async {
    final current = state.valueOrNull ?? 0;
    await setGlasses(current + 1);
  }

  Future<void> decrement() async {
    final current = state.valueOrNull ?? 0;
    if (current <= 0) return;
    await setGlasses(current - 1);
  }
}
