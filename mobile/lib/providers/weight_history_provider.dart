import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';

final weightHistoryProvider =
    AsyncNotifierProvider<WeightHistoryNotifier, List<dynamic>>(WeightHistoryNotifier.new);

class WeightHistoryNotifier extends AsyncNotifier<List<dynamic>> {
  @override
  Future<List<dynamic>> build() async {
    try {
      return await apiClient.getWeightHistory();
    } catch (_) {
      return [];
    }
  }

  Future<void> logWeight(double kg) async {
    await apiClient.logWeight(kg);
    ref.invalidateSelf();
  }
}
