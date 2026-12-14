/// Tipos de ejercicio: cambian cómo se registra cada serie.
class ExerciseKind {
  ExerciseKind._();
  static const strength = 'strength'; // peso × reps × RIR
  static const jump     = 'jump';     // reps de máxima calidad, sin peso
  static const cardio   = 'cardio';   // minutos, distancia, FC, RPE
  static const mobility = 'mobility'; // solo marcar hecho

  static const all = [strength, jump, cardio, mobility];
  static const labels = {
    strength: 'Fuerza',
    jump: 'Salto',
    cardio: 'Cardio',
    mobility: 'Movilidad',
  };
}

class Exercise {
  final int? id;
  final int dayId;
  final String name;
  final String muscleGroup;
  final int targetSets;
  final int repRangeMin;
  final int repRangeMax;
  final int rirTarget;
  final String notes;
  final int orderIndex;
  final int restSeconds;
  final bool isCompound;
  final int? libraryId;
  // v2
  final String kind;
  /// Texto original de las reps ("8 por pierna", "25-30 min"). Si está vacío
  /// se muestra el rango numérico.
  final String repsText;
  /// Texto del RIR/intensidad ("1-2", "Máxima calidad", "RPE 4-5/10").
  final String rirText;
  final bool isKeyLift;
  final bool isOptional;

  const Exercise({
    this.id,
    required this.dayId,
    required this.name,
    required this.muscleGroup,
    this.targetSets = 3,
    this.repRangeMin = 8,
    this.repRangeMax = 12,
    this.rirTarget = 2,
    this.notes = '',
    this.orderIndex = 0,
    this.restSeconds = 90,
    this.isCompound = false,
    this.libraryId,
    this.kind = ExerciseKind.strength,
    this.repsText = '',
    this.rirText = '',
    this.isKeyLift = false,
    this.isOptional = false,
  });

  bool get isStrength => kind == ExerciseKind.strength;
  bool get isJump => kind == ExerciseKind.jump;
  bool get isCardio => kind == ExerciseKind.cardio;
  bool get isMobility => kind == ExerciseKind.mobility;

  String get repRangeDisplay => repsText.isNotEmpty
      ? repsText
      : (repRangeMin == repRangeMax ? '$repRangeMin' : '$repRangeMin-$repRangeMax');
  String get rirDisplay => rirText.isNotEmpty ? rirText : '$rirTarget';
  String get setsDisplay => '$targetSets × $repRangeDisplay · RIR $rirDisplay';

  Exercise copyWith({
    int? id,
    int? dayId,
    String? name,
    String? muscleGroup,
    int? targetSets,
    int? repRangeMin,
    int? repRangeMax,
    int? rirTarget,
    String? notes,
    int? orderIndex,
    int? restSeconds,
    bool? isCompound,
    int? libraryId,
    String? kind,
    String? repsText,
    String? rirText,
    bool? isKeyLift,
    bool? isOptional,
  }) =>
      Exercise(
        id: id ?? this.id,
        dayId: dayId ?? this.dayId,
        name: name ?? this.name,
        muscleGroup: muscleGroup ?? this.muscleGroup,
        targetSets: targetSets ?? this.targetSets,
        repRangeMin: repRangeMin ?? this.repRangeMin,
        repRangeMax: repRangeMax ?? this.repRangeMax,
        rirTarget: rirTarget ?? this.rirTarget,
        notes: notes ?? this.notes,
        orderIndex: orderIndex ?? this.orderIndex,
        restSeconds: restSeconds ?? this.restSeconds,
        isCompound: isCompound ?? this.isCompound,
        libraryId: libraryId ?? this.libraryId,
        kind: kind ?? this.kind,
        repsText: repsText ?? this.repsText,
        rirText: rirText ?? this.rirText,
        isKeyLift: isKeyLift ?? this.isKeyLift,
        isOptional: isOptional ?? this.isOptional,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Exercise && other.id == id;
  @override
  int get hashCode => id.hashCode;
  @override
  String toString() => 'Exercise($id, "$name")';
}
