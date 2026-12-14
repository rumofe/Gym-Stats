class SetLog {
  final int? id;
  final int sessionId;
  final int exerciseId;
  final int setNumber;
  final double weightKg;
  final int repsDone;
  final int? rir;
  final bool completed;
  final String notes;
  // v2
  /// Nombre del ejercicio en el momento del registro: el histórico sigue
  /// al ejercicio aunque se edite o se cambie la rutina.
  final String exerciseName;
  /// Segundos de descanso desde la serie anterior.
  final int? restTaken;
  /// Dolor 0-10.
  final int? pain;
  final DateTime? loggedAt;

  const SetLog({
    this.id,
    required this.sessionId,
    required this.exerciseId,
    required this.setNumber,
    this.weightKg = 0,
    this.repsDone = 0,
    this.rir,
    this.completed = false,
    this.notes = '',
    this.exerciseName = '',
    this.restTaken,
    this.pain,
    this.loggedAt,
  });

  SetLog copyWith({
    int? id,
    int? sessionId,
    int? exerciseId,
    int? setNumber,
    double? weightKg,
    int? repsDone,
    int? rir,
    bool? completed,
    String? notes,
    String? exerciseName,
    int? restTaken,
    int? pain,
    DateTime? loggedAt,
  }) =>
      SetLog(
        id: id ?? this.id,
        sessionId: sessionId ?? this.sessionId,
        exerciseId: exerciseId ?? this.exerciseId,
        setNumber: setNumber ?? this.setNumber,
        weightKg: weightKg ?? this.weightKg,
        repsDone: repsDone ?? this.repsDone,
        rir: rir ?? this.rir,
        completed: completed ?? this.completed,
        notes: notes ?? this.notes,
        exerciseName: exerciseName ?? this.exerciseName,
        restTaken: restTaken ?? this.restTaken,
        pain: pain ?? this.pain,
        loggedAt: loggedAt ?? this.loggedAt,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is SetLog && other.id == id;
  @override
  int get hashCode => id.hashCode;
  @override
  String toString() =>
      'SetLog($exerciseName, set=$setNumber, ${weightKg}kg×$repsDone)';
}
