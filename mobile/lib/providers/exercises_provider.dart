import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';

class Exercise {
  final String id;
  final String name;
  final double met;
  final String muscleGroup;
  final String bodyPart;
  final String equipment;
  final String target;
  final List<String> secondaryMuscles;
  final String instructionsEn;

  const Exercise({
    required this.id,
    required this.name,
    required this.met,
    required this.muscleGroup,
    required this.bodyPart,
    required this.equipment,
    required this.target,
    required this.secondaryMuscles,
    required this.instructionsEn,
  });

  factory Exercise.fromJson(Map<String, dynamic> j) => Exercise(
        id: j['id'] as String,
        name: j['name'] as String,
        met: (j['met'] as num).toDouble(),
        muscleGroup: j['muscle_group'] as String? ?? '',
        bodyPart: j['body_part'] as String? ?? '',
        equipment: j['equipment'] as String? ?? '',
        target: j['target'] as String? ?? '',
        secondaryMuscles: (j['secondary_muscles'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        instructionsEn: j['instructions_en'] as String? ?? '',
      );
}

final exercisesProvider = FutureProvider<List<Exercise>>((ref) async {
  final raw = await apiClient.getExercises();
  return raw.map((e) => Exercise.fromJson(e as Map<String, dynamic>)).toList();
});
