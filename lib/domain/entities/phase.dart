/// Fase de la periodización (adaptación, progresión, descarga…).
class Phase {
  final int? id;
  final int routineId;
  final int weekFrom;
  final int weekTo;
  final String name;
  /// Si no está vacío, sustituye al RIR de los ejercicios de fuerza.
  final String rirOverride;
  /// Multiplicador de series (0.55 en descarga).
  final double setFactor;
  /// Máximo de series en ejercicios de fuerza de los días de pierna.
  final int? legSetsCap;
  /// Pautas de la fase, una por línea.
  final String guidance;

  const Phase({
    this.id,
    required this.routineId,
    required this.weekFrom,
    required this.weekTo,
    required this.name,
    this.rirOverride = '',
    this.setFactor = 1.0,
    this.legSetsCap,
    this.guidance = '',
  });

  bool contains(int week) => week >= weekFrom && week <= weekTo;
  bool get isDeload => setFactor < 1.0 && name.toLowerCase().contains('descarga');
  List<String> get guidanceLines =>
      guidance.split('\n').where((l) => l.trim().isNotEmpty).toList();
  String get weeksLabel =>
      weekFrom == weekTo ? 'Semana $weekFrom' : 'Semanas $weekFrom-$weekTo';
}
