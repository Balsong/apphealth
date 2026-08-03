import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';

final prsProvider = AsyncNotifierProvider<PRsNotifier, List<dynamic>>(PRsNotifier.new);

class PRsNotifier extends AsyncNotifier<List<dynamic>> {
  @override
  Future<List<dynamic>> build() async {
    try {
      return await apiClient.getWorkoutPRs();
    } catch (_) {
      return [];
    }
  }
}
