import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';

final exercisesProvider = FutureProvider<List<dynamic>>((ref) => apiClient.getExercises());
