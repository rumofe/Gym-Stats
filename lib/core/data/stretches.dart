import '../constants/app_constants.dart';

/// Un estiramiento para hacer en casa, sin material (como mucho una toalla,
/// una pared o el marco de una puerta).
class Stretch {
  final String id;
  final String name;
  /// Grupos musculares que estira (mismos nombres que AppConstants).
  final List<String> groups;
  final int seconds;
  final bool perSide;
  final String how;
  final String cue;

  const Stretch({
    required this.id,
    required this.name,
    required this.groups,
    required this.seconds,
    this.perSide = false,
    required this.how,
    required this.cue,
  });

  int get totalSeconds => seconds * (perSide ? 2 : 1);
  String get holdLabel => perSide ? '$seconds s por lado' : '$seconds s';
}

/// Biblioteca ordenada como un flujo: de pie → pared → suelo → relajación.
/// La rutina respeta este orden para no subir y bajar del suelo.
const List<Stretch> stretchLibrary = [
  // ── De pie ──────────────────────────────────────────────────────────────
  Stretch(
    id: 'pecho_puerta',
    name: 'Pecho en el marco de la puerta',
    groups: [AppConstants.muscleChest, AppConstants.muscleShoulders],
    seconds: 30,
    perSide: true,
    how: 'Antebrazo apoyado en el marco con el codo a la altura del hombro. '
        'Da un paso adelante con la pierna del mismo lado y gira suave el '
        'pecho hacia el lado contrario.',
    cue: 'Notas el estiramiento en el pecho, no dolor en el hombro.',
  ),
  Stretch(
    id: 'deltoide_anterior',
    name: 'Hombro delantero con manos atrás',
    groups: [AppConstants.muscleShoulders, AppConstants.muscleChest, AppConstants.muscleBiceps],
    seconds: 30,
    how: 'Entrelaza las manos detrás de la espalda con los brazos estirados. '
        'Junta las escápulas y sube las manos un poco sin inclinarte hacia delante.',
    cue: 'Pecho abierto y cuello largo.',
  ),
  Stretch(
    id: 'hombro_cruzado',
    name: 'Hombro cruzado',
    groups: [AppConstants.muscleShoulders, AppConstants.muscleBack],
    seconds: 30,
    perSide: true,
    how: 'Cruza un brazo estirado por delante del pecho y acércalo con el otro '
        'brazo, sujetando por encima del codo.',
    cue: 'Hombro abajo, lejos de la oreja.',
  ),
  Stretch(
    id: 'triceps_cabeza',
    name: 'Tríceps por encima de la cabeza',
    groups: [AppConstants.muscleTriceps, AppConstants.muscleShoulders],
    seconds: 30,
    perSide: true,
    how: 'Sube un brazo, dobla el codo y lleva la mano a la espalda. Con la '
        'otra mano empuja suave el codo hacia atrás y hacia la cabeza.',
    cue: 'Sin arquear la zona lumbar: aprieta un poco el abdomen.',
  ),
  Stretch(
    id: 'biceps_pared',
    name: 'Bíceps en la pared',
    groups: [AppConstants.muscleBiceps, AppConstants.muscleForearms, AppConstants.muscleChest],
    seconds: 30,
    perSide: true,
    how: 'Palma apoyada en la pared a la altura del hombro, brazo estirado y '
        'pulgar hacia arriba. Gira despacio el cuerpo hacia el lado contrario.',
    cue: 'Codo estirado pero sin bloquearlo.',
  ),
  Stretch(
    id: 'antebrazo',
    name: 'Flexores del antebrazo',
    groups: [AppConstants.muscleForearms, AppConstants.muscleBiceps],
    seconds: 30,
    perSide: true,
    how: 'Brazo estirado al frente con la palma hacia arriba. Con la otra mano '
        'tira de los dedos hacia abajo y hacia ti.',
    cue: 'Ideal después de curls y dominadas.',
  ),
  Stretch(
    id: 'lateral_pie',
    name: 'Dorsal y costado de pie',
    groups: [AppConstants.muscleBack, AppConstants.muscleCore],
    seconds: 30,
    perSide: true,
    how: 'De pie, cruza una pierna por detrás de la otra. Sube el brazo del '
        'lado de la pierna de atrás y dóblate hacia el lado contrario.',
    cue: 'Imagina que te alargas hacia arriba antes de inclinarte.',
  ),
  Stretch(
    id: 'cuadriceps_pie',
    name: 'Cuádriceps de pie',
    groups: [AppConstants.muscleQuads, AppConstants.muscleLegs],
    seconds: 30,
    perSide: true,
    how: 'Apoyado en la pared, coge el empeine y lleva el talón al glúteo. '
        'Rodillas juntas y pelvis hacia delante.',
    cue: 'Aprieta el glúteo de la pierna que estiras: lo notarás más.',
  ),
  // ── Pared ───────────────────────────────────────────────────────────────
  Stretch(
    id: 'gemelo_pared',
    name: 'Gemelo en la pared (rodilla estirada)',
    groups: [AppConstants.muscleCalves, AppConstants.muscleLegs],
    seconds: 30,
    perSide: true,
    how: 'Manos en la pared, una pierna atrás estirada con el talón en el '
        'suelo y la punta mirando al frente. Lleva la cadera hacia la pared.',
    cue: 'El talón de atrás no se levanta.',
  ),
  Stretch(
    id: 'soleo_pared',
    name: 'Sóleo y tobillo (rodilla doblada)',
    groups: [AppConstants.muscleCalves, AppConstants.musclePower],
    seconds: 30,
    perSide: true,
    how: 'Igual que el anterior pero con la rodilla de atrás doblada y el pie '
        'más cerca de la pared. Lleva la rodilla hacia delante.',
    cue: 'Clave para la batida y la recepción de los saltos.',
  ),
  // ── Suelo ───────────────────────────────────────────────────────────────
  Stretch(
    id: 'flexor_cadera',
    name: 'Flexor de cadera en zancada',
    groups: [AppConstants.muscleQuads, AppConstants.muscleGlutes, AppConstants.musclePower, AppConstants.muscleLegs],
    seconds: 40,
    perSide: true,
    how: 'Rodilla de atrás en el suelo (sobre un cojín), pie de delante '
        'adelantado. Mete la pelvis, aprieta el glúteo de atrás y adelanta '
        'la cadera sin arquear la espalda.',
    cue: 'Si subes el brazo del lado de atrás, llega al psoas.',
  ),
  Stretch(
    id: 'isquios_toalla',
    name: 'Isquiotibiales tumbado con toalla',
    groups: [AppConstants.muscleHams, AppConstants.muscleLegs, AppConstants.musclePower],
    seconds: 40,
    perSide: true,
    how: 'Boca arriba, toalla en la planta del pie. Sube la pierna estirada '
        'hasta notar tensión detrás del muslo. La otra pierna, estirada en el suelo.',
    cue: 'Mejor la rodilla un poco doblada que la espalda despegada.',
  ),
  Stretch(
    id: 'figura_4',
    name: 'Glúteo en figura 4',
    groups: [AppConstants.muscleGlutes, AppConstants.muscleLegs],
    seconds: 40,
    perSide: true,
    how: 'Boca arriba, cruza un tobillo sobre la rodilla contraria y tira del '
        'muslo de abajo hacia el pecho.',
    cue: 'Empuja suave la rodilla cruzada hacia fuera.',
  ),
  Stretch(
    id: 'mariposa',
    name: 'Aductores en mariposa',
    groups: [AppConstants.muscleGlutes, AppConstants.muscleLegs, AppConstants.musclePower],
    seconds: 45,
    how: 'Sentado, plantas de los pies juntas y talones cerca del cuerpo. '
        'Espalda recta e inclínate un poco hacia delante desde la cadera.',
    cue: 'No empujes las rodillas con las manos: deja que caigan solas.',
  ),
  Stretch(
    id: 'tibial',
    name: 'Tibial sentado sobre los talones',
    groups: [AppConstants.muscleCalves, AppConstants.musclePower],
    seconds: 30,
    how: 'De rodillas con los empeines en el suelo, siéntate sobre los talones. '
        'Para más intensidad, apoya las manos detrás y levanta un poco las rodillas.',
    cue: 'Si molesta, pon una toalla doblada bajo los tobillos.',
  ),
  Stretch(
    id: 'nino',
    name: 'Postura del niño con brazos largos',
    groups: [AppConstants.muscleBack, AppConstants.muscleShoulders, AppConstants.muscleTriceps],
    seconds: 45,
    how: 'De rodillas, siéntate hacia los talones y estira los brazos al frente '
        'con las palmas en el suelo. Lleva las manos a un lado y luego al otro.',
    cue: 'Respira hacia la espalda: se abre con cada exhalación.',
  ),
  Stretch(
    id: 'gato_camello',
    name: 'Gato-camello',
    groups: [AppConstants.muscleBack, AppConstants.muscleCore],
    seconds: 40,
    how: 'A cuatro patas, alterna redondear la espalda (mirando al ombligo) y '
        'hundirla (mirando al frente) despacio, unas 8-10 veces.',
    cue: 'Movimiento lento y siguiendo la respiración.',
  ),
  Stretch(
    id: 'libro_abierto',
    name: 'Rotación torácica (libro abierto)',
    groups: [AppConstants.muscleBack, AppConstants.muscleChest, AppConstants.muscleCore],
    seconds: 40,
    perSide: true,
    how: 'Tumbado de lado, rodillas dobladas a 90° y brazos estirados al frente. '
        'Abre el brazo de arriba hacia el otro lado siguiéndolo con la mirada.',
    cue: 'Las rodillas no se separan: gira solo la parte de arriba.',
  ),
  Stretch(
    id: 'cobra',
    name: 'Cobra suave',
    groups: [AppConstants.muscleCore],
    seconds: 30,
    how: 'Boca abajo, manos bajo los hombros. Estira los brazos y sube el pecho '
        'dejando la pelvis en el suelo.',
    cue: 'Hasta donde no moleste la zona lumbar; codos un poco doblados vale.',
  ),
  // ── Final ───────────────────────────────────────────────────────────────
  Stretch(
    id: 'piernas_pared',
    name: 'Piernas en la pared y respiración',
    groups: [],
    seconds: 60,
    how: 'Tumbado boca arriba con los glúteos cerca de la pared y las piernas '
        'apoyadas en ella. Respira lento: 4 segundos dentro, 6 fuera.',
    cue: 'Para bajar pulsaciones antes de dormir.',
  ),
];

/// Lo que siempre entra por el voleibol: cadera y tobillos.
const _always = ['flexor_cadera', 'soleo_pared'];

/// Para días de descanso o si no hay grupos: rutina general de 10 minutos.
const _general = [
  'pecho_puerta', 'lateral_pie', 'cuadriceps_pie', 'gemelo_pared',
  'soleo_pared', 'flexor_cadera', 'isquios_toalla', 'figura_4', 'nino',
  'libro_abierto',
];

class StretchRoutine {
  final String title;
  final List<String> groups;
  final List<Stretch> stretches;
  const StretchRoutine(this.title, this.groups, this.stretches);

  int get totalSeconds =>
      stretches.fold(0, (a, s) => a + s.totalSeconds + 8); // + transiciones
  String get durationLabel => '~${(totalSeconds / 60).ceil()} min';
}

/// Arma la rutina de la noche a partir de los grupos entrenados.
/// Cada grupo aporta sus estiramientos (como mucho [perGroup]) y se respeta
/// el orden de la biblioteca.
StretchRoutine buildStretchRoutine(String title, Iterable<String> groups,
    {int perGroup = 2}) {
  final g = groups
      .where((x) => x != AppConstants.muscleCardio && x != AppConstants.muscleMobility)
      .toSet();
  final chosen = <String>{};
  if (g.isEmpty) {
    chosen.addAll(_general);
  } else {
    for (final group in g) {
      final candidates = stretchLibrary
          .where((s) => s.groups.isNotEmpty && s.groups.first == group)
          .followedBy(stretchLibrary.where((s) => s.groups.contains(group)))
          .map((s) => s.id)
          .toSet()
          .take(perGroup);
      chosen.addAll(candidates);
    }
    chosen.addAll(_always);
  }
  chosen.add('piernas_pared');
  return StretchRoutine(
    title,
    g.toList(),
    [for (final s in stretchLibrary) if (chosen.contains(s.id)) s],
  );
}

/// Los estiramientos de las 00:20 son del día anterior: antes de las 5 de la
/// mañana cuenta como el día del entreno.
DateTime stretchDay([DateTime? now]) {
  final n = (now ?? DateTime.now()).subtract(const Duration(hours: 5));
  return DateTime(n.year, n.month, n.day);
}
