import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';

final authProvider = AsyncNotifierProvider<AuthNotifier, bool>(AuthNotifier.new);

class AuthNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => apiClient.isLoggedIn;

  Future<void> login(String email, String password) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => apiClient.login(email: email, password: password).then((_) => true),
    );
  }

  Future<void> register(String email, String password) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => apiClient.register(email: email, password: password).then((_) => true),
    );
  }

  Future<void> logout() async {
    await apiClient.clearTokens();
    state = const AsyncValue.data(false);
  }
}
