import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const _baseUrl = 'http://192.168.0.109:8080';
const _accessKey = 'access_token';
const _refreshKey = 'refresh_token';

class ApiClient {
  final Dio _dio;
  final FlutterSecureStorage _store;

  bool _refreshing = false;

  ApiClient({String? baseUrl})
      : _dio = Dio(BaseOptions(
          baseUrl: baseUrl ?? _baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
          headers: {'Content-Type': 'application/json'},
        )),
        _store = const FlutterSecureStorage() {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: _onRequest,
      onError: _onError,
    ));
  }

  Future<void> _onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await _store.read(key: _accessKey);
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  Future<void> _onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401 && !_refreshing) {
      _refreshing = true;
      try {
        final raw = await _store.read(key: _refreshKey);
        if (raw == null) {
          _refreshing = false;
          handler.next(err);
          return;
        }
        final res = await _dio.post(
          '/auth/refresh',
          data: {'refresh_token': raw},
          options: Options(extra: {'skipAuth': true}),
        );
        final data = res.data as Map<String, dynamic>;
        await _saveTokens(data['access_token'] as String, data['refresh_token'] as String);

        // Retry original request
        final opts = err.requestOptions;
        opts.headers['Authorization'] = 'Bearer ${data['access_token']}';
        final retried = await _dio.fetch(opts);
        _refreshing = false;
        handler.resolve(retried);
        return;
      } catch (_) {
        await clearTokens();
      }
      _refreshing = false;
    }
    handler.next(err);
  }

  Future<void> _saveTokens(String access, String refresh) async {
    await Future.wait([
      _store.write(key: _accessKey, value: access),
      _store.write(key: _refreshKey, value: refresh),
    ]);
  }

  Future<void> clearTokens() async {
    await Future.wait([
      _store.delete(key: _accessKey),
      _store.delete(key: _refreshKey),
    ]);
  }

  Future<bool> get isLoggedIn async => (await _store.read(key: _accessKey)) != null;

  // Auth
  Future<Map<String, dynamic>> register({required String email, required String password}) async {
    final res = await _dio.post('/auth/register', data: {'email': email, 'password': password});
    final data = res.data as Map<String, dynamic>;
    await _saveTokens(data['access_token'] as String, data['refresh_token'] as String);
    return data;
  }

  Future<Map<String, dynamic>> login({required String email, required String password}) async {
    final res = await _dio.post('/auth/login', data: {'email': email, 'password': password});
    final data = res.data as Map<String, dynamic>;
    await _saveTokens(data['access_token'] as String, data['refresh_token'] as String);
    return data;
  }

  // Profile
  Future<Map<String, dynamic>> getMe() async {
    final res = await _dio.get('/me');
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateMe(Map<String, dynamic> body) async {
    final res = await _dio.put('/me', data: body);
    return res.data as Map<String, dynamic>;
  }

  // Exercises
  Future<List<dynamic>> getExercises() async {
    final res = await _dio.get('/exercises');
    return (res.data as Map<String, dynamic>)['exercises'] as List<dynamic>;
  }

  // Workouts
  Future<Map<String, dynamic>> logWorkout(Map<String, dynamic> body) async {
    final res = await _dio.post('/workouts', data: body);
    return res.data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getWorkouts({DateTime? from, DateTime? to}) async {
    final params = <String, String>{};
    if (from != null) params['from'] = from.toIso8601String().split('T').first;
    if (to != null) params['to'] = to.toIso8601String().split('T').first;
    final res = await _dio.get('/workouts', queryParameters: params);
    return (res.data as Map<String, dynamic>)['workouts'] as List<dynamic>;
  }

  // Food
  Future<Map<String, dynamic>> logFood(Map<String, dynamic> body) async {
    final res = await _dio.post('/food', data: body);
    return res.data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getFood(DateTime date) async {
    final d = date.toIso8601String().split('T').first;
    final res = await _dio.get('/food', queryParameters: {'date': d});
    return (res.data as Map<String, dynamic>)['entries'] as List<dynamic>;
  }

  Future<List<dynamic>> searchFood(String query) async {
    final res = await _dio.get('/foods/search', queryParameters: {'q': query});
    return (res.data as Map<String, dynamic>)['products'] as List<dynamic>;
  }

  // Progress
  Future<Map<String, dynamic>> getProgress({required String metric, String range = '30d'}) async {
    final res = await _dio.get('/progress', queryParameters: {'metric': metric, 'range': range});
    return res.data as Map<String, dynamic>;
  }
}

// Singleton for easy access throughout the app
final apiClient = ApiClient();
