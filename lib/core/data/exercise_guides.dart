import 'muscles.dart';
import '../constants/app_constants.dart';

/// Ficha de técnica de un ejercicio.
class ExerciseGuide {
  final Set<Mus> primary;
  final Set<Mus> secondary;
  final String setup;
  final List<String> steps;
  final List<String> cues;
  final String mistake;
  /// Término para buscar el vídeo (si difiere del nombre).
  final String? videoQuery;
  final bool generic;

  const ExerciseGuide({
    required this.primary,
    this.secondary = const {},
    required this.setup,
    required this.steps,
    this.cues = const [],
    this.mistake = '',
    this.videoQuery,
    this.generic = false,
  });
}

String _norm(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[áà]'), 'a')
    .replaceAll(RegExp('[éè]'), 'e')
    .replaceAll(RegExp('[íì]'), 'i')
    .replaceAll(RegExp('[óò]'), 'o')
    .replaceAll(RegExp('[úùü]'), 'u')
    .trim();

/// Ficha del ejercicio: la escrita si existe, si no una genérica a partir
/// del grupo muscular (con el vídeo como referencia).
ExerciseGuide guideFor(String name, String muscleGroup) {
  final g = _guides[_norm(name)];
  if (g != null) return g;
  final n = _norm(name);
  for (final e in _guides.entries) {
    if (n.length > 8 && (n.contains(e.key) || e.key.contains(n))) return e.value;
  }
  final m = _groupMuscles[muscleGroup] ?? const <Mus>{};
  return ExerciseGuide(
    primary: m,
    setup: 'Todavía no hay ficha escrita para este ejercicio.',
    steps: const [
      'Mira el vídeo de la técnica antes de cargar peso.',
      'Empieza ligero y controla la bajada (2-3 segundos).',
      'Recorrido completo sin dolor articular.',
    ],
    generic: true,
  );
}

const _groupMuscles = <String, Set<Mus>>{
  AppConstants.muscleChest: {Mus.chest},
  AppConstants.muscleBack: {Mus.lats, Mus.midBack},
  AppConstants.muscleShoulders: {Mus.frontDelt, Mus.sideDelt, Mus.rearDelt},
  AppConstants.muscleBiceps: {Mus.biceps},
  AppConstants.muscleTriceps: {Mus.triceps},
  AppConstants.muscleLegs: {Mus.quads, Mus.hams, Mus.glutes},
  AppConstants.muscleQuads: {Mus.quads},
  AppConstants.muscleHams: {Mus.hams},
  AppConstants.muscleGlutes: {Mus.glutes},
  AppConstants.muscleCalves: {Mus.calves},
  AppConstants.muscleCore: {Mus.abs, Mus.obliques},
  AppConstants.muscleForearms: {Mus.forearms},
  AppConstants.musclePower: {Mus.quads, Mus.glutes, Mus.calves},
};

final Map<String, ExerciseGuide> _guides = {
  for (final e in _raw.entries) _norm(e.key): e.value,
};

const _raw = <String, ExerciseGuide>{
  // ── PUSH ────────────────────────────────────────────────────────────────
  'Press inclinado con mancuernas': ExerciseGuide(
    primary: {Mus.chest, Mus.frontDelt},
    secondary: {Mus.triceps},
    setup: 'Banco a 30°. Sube las mancuernas apoyándolas en los muslos y '
        'túmbate. Escápulas juntas y hacia abajo, pies firmes en el suelo.',
    steps: [
      'Baja las mancuernas hacia la parte alta del pecho, codos a unos 45° del cuerpo.',
      'Para cuando notes estiramiento en el pecho (mancuernas a la altura del pecho).',
      'Empuja hacia arriba y un poco hacia dentro, sin chocar las mancuernas.',
    ],
    cues: ['Pecho alto todo el rato', 'Bajada de 2-3 s'],
    mistake: 'Abrir los codos a 90°: carga el hombro y le quita trabajo al pecho.',
  ),
  'Press de pecho en máquina': ExerciseGuide(
    primary: {Mus.chest},
    secondary: {Mus.frontDelt, Mus.triceps},
    setup: 'Ajusta el asiento para que las asas queden a la altura del pecho '
        'medio. Espalda pegada al respaldo y escápulas atrás.',
    steps: [
      'Empuja las asas hasta casi estirar los codos, sin bloquearlos.',
      'Vuelve despacio hasta notar el estiramiento del pecho.',
    ],
    cues: ['Los hombros no se despegan del respaldo'],
    mistake: 'Asiento demasiado bajo: el empuje se va a los hombros.',
  ),
  'Aperturas en polea': ExerciseGuide(
    primary: {Mus.chest},
    secondary: {Mus.frontDelt},
    setup: 'Poleas a la altura de los hombros o algo más altas. Un paso '
        'adelante, ligera inclinación del tronco y codos un poco doblados.',
    steps: [
      'Junta las manos delante del pecho en un arco amplio, como abrazando un árbol.',
      'Aprieta el pecho un segundo y abre despacio hasta notar estiramiento.',
    ],
    cues: ['El ángulo del codo no cambia', 'Piensa en juntar los bíceps'],
    mistake: 'Convertirlo en un press doblando los codos.',
  ),
  'Press de hombro en máquina': ExerciseGuide(
    primary: {Mus.frontDelt, Mus.sideDelt},
    secondary: {Mus.triceps, Mus.traps},
    setup: 'Asiento a una altura en la que las asas queden a la altura de las '
        'orejas o un poco por debajo. Espalda apoyada.',
    steps: [
      'Empuja hacia arriba hasta casi estirar los brazos.',
      'Baja controlando hasta que las manos queden a la altura de la barbilla.',
    ],
    cues: ['Costillas abajo, sin arquear la espalda'],
    mistake: 'Encoger los hombros hacia las orejas al empujar.',
  ),
  'Elevación lateral en polea': ExerciseGuide(
    primary: {Mus.sideDelt},
    secondary: {Mus.traps},
    setup: 'Polea baja, agarre con la mano contraria al lado de la polea '
        '(el cable pasa por delante del cuerpo). Ligera inclinación hacia la máquina.',
    steps: [
      'Sube el brazo hacia el lado, con el codo un poco doblado, hasta la altura del hombro.',
      'Baja despacio sin dejar que el peso toque abajo.',
    ],
    cues: ['Lleva el codo, no la mano', 'Meñique ligeramente arriba'],
    mistake: 'Subir con impulso del cuerpo o encogiendo el trapecio.',
  ),
  'Extensión de tríceps con cuerda': ExerciseGuide(
    primary: {Mus.triceps},
    setup: 'Polea alta con cuerda. Codos pegados a los costados y un poco '
        'inclinado hacia delante.',
    steps: [
      'Estira los codos llevando la cuerda hacia abajo.',
      'Al final separa los extremos de la cuerda hacia fuera.',
      'Sube despacio hasta que los antebrazos pasen de la horizontal.',
    ],
    cues: ['Los codos no se mueven'],
    mistake: 'Mover los hombros y empujar con el cuerpo.',
  ),
  'Extensión de tríceps sobre cabeza': ExerciseGuide(
    primary: {Mus.triceps},
    setup: 'De espaldas a la polea (o con mancuerna), brazos por encima de '
        'la cabeza y codos apuntando al frente.',
    steps: [
      'Deja que las manos bajen por detrás de la cabeza hasta notar estiramiento.',
      'Estira los codos sin que se abran hacia los lados.',
    ],
    cues: ['Abdomen apretado para no arquear', 'Estira bien abajo: es la gracia del ejercicio'],
    mistake: 'Abrir los codos y acortar el recorrido.',
  ),
  'Crunch en polea': ExerciseGuide(
    primary: {Mus.abs},
    secondary: {Mus.obliques},
    setup: 'De rodillas frente a la polea alta con la cuerda junto a la cabeza.',
    steps: [
      'Enrolla la columna llevando el pecho hacia la pelvis.',
      'Aprieta abajo un segundo y vuelve despacio.',
    ],
    cues: ['Las caderas no se mueven', 'Piensa en acercar costillas y pelvis'],
    mistake: 'Sentarse sobre los talones: trabaja la cadera, no el abdomen.',
  ),
  'Elevación de rodillas': ExerciseGuide(
    primary: {Mus.abs},
    secondary: {Mus.obliques},
    setup: 'En la silla de fondos (antebrazos apoyados) o colgado de una barra.',
    steps: [
      'Sube las rodillas hacia el pecho y al final redondea un poco la pelvis.',
      'Baja despacio sin balancearte.',
    ],
    cues: ['La pelvis se enrolla al final'],
    mistake: 'Balancearse y usar la inercia.',
  ),
  'Cardio suave (bicicleta o cinta)': ExerciseGuide(
    primary: {Mus.quads, Mus.calves},
    secondary: {Mus.glutes, Mus.hams},
    setup: 'Bicicleta o cinta a ritmo suave.',
    steps: [
      'Ritmo en el que puedes hablar en frases cortas (RPE 3-4/10).',
      '15-20 minutos al terminar la sesión.',
    ],
    mistake: 'Convertirlo en intervalos: hoy toca suave.',
    videoQuery: 'cardio zona 2 ritmo conversacional',
  ),

  'Aperturas en polea de abajo arriba': ExerciseGuide(
    primary: {Mus.chest, Mus.frontDelt},
    setup: 'Poleas en la posición más baja. Un paso adelante, codos un poco '
        'doblados y manos a los lados a la altura de la cadera.',
    steps: [
      'Sube las manos en arco hacia delante y arriba hasta juntarlas a la altura de la barbilla.',
      'Aprieta un segundo arriba y baja despacio hasta notar estiramiento en el pecho.',
    ],
    cues: ['Va al pecho superior', 'El ángulo del codo no cambia'],
    mistake: 'Subir con los hombros encogidos o doblar los codos como en un press.',
    videoQuery: 'low to high cable fly',
  ),

  // ── LEGS A ──────────────────────────────────────────────────────────────
  'Salto vertical desde parado': ExerciseGuide(
    primary: {Mus.quads, Mus.glutes, Mus.calves},
    secondary: {Mus.hams},
    setup: 'Pies a la anchura de las caderas, de lado a una pared si quieres medir.',
    steps: [
      'Contramovimiento rápido: baja a cuarto de sentadilla echando los brazos atrás.',
      'Explota hacia arriba lanzando los brazos y estirando tobillos, rodillas y cadera.',
      'Aterriza suave sobre la parte delantera del pie y amortigua.',
    ],
    cues: ['Calidad máxima: si la altura baja, para', 'Descansa 2-3 min'],
    mistake: 'Hacerlos cansado: se entrena la potencia, no el aguante.',
    videoQuery: 'salto vertical contramovimiento técnica',
  ),
  'Sentadilla goblet': ExerciseGuide(
    primary: {Mus.quads, Mus.glutes},
    secondary: {Mus.adductors, Mus.abs},
    setup: 'Mancuerna vertical pegada al pecho, pies algo más abiertos que la '
        'cadera y puntas un poco hacia fuera.',
    steps: [
      'Baja sentándote entre los talones con el pecho alto.',
      'Codos entre las rodillas abajo; las rodillas siguen la dirección de los pies.',
      'Sube empujando el suelo con todo el pie.',
    ],
    cues: ['Talones apoyados', 'Pecho orgulloso'],
    mistake: 'Que las rodillas se vayan hacia dentro al subir.',
  ),
  'Prensa inclinada': ExerciseGuide(
    primary: {Mus.quads, Mus.glutes},
    secondary: {Mus.adductors, Mus.hams},
    setup: 'Pies a la anchura de los hombros en el centro de la plataforma. '
        'Zona lumbar pegada al respaldo.',
    steps: [
      'Quita los seguros y baja hasta que las rodillas lleguen a unos 90° o algo más.',
      'Empuja con todo el pie sin bloquear las rodillas arriba.',
    ],
    cues: ['La pelvis no se despega abajo'],
    mistake: 'Bajar tanto que se levanta el culo y se redondea la lumbar.',
  ),
  'Peso muerto rumano': ExerciseGuide(
    primary: {Mus.hams, Mus.glutes},
    secondary: {Mus.lowerBack, Mus.forearms, Mus.traps},
    setup: 'Barra o mancuernas pegadas a los muslos, pies a la anchura de la '
        'cadera y rodillas un poco flexionadas.',
    steps: [
      'Lleva la cadera hacia atrás con la espalda recta; el peso baja rozando las piernas.',
      'Baja hasta notar estiramiento fuerte en los isquios (por debajo de las rodillas).',
      'Sube empujando la cadera hacia delante y apretando glúteos.',
    ],
    cues: ['Cierra una puerta con el culo', 'Espalda neutra todo el rato'],
    mistake: 'Redondear la espalda para bajar más.',
  ),
  'Peso muerto rumano con mancuernas': ExerciseGuide(
    primary: {Mus.hams, Mus.glutes},
    secondary: {Mus.lowerBack, Mus.forearms},
    setup: 'De pie con una mancuerna en cada mano delante de los muslos, pies '
        'a la anchura de la cadera y rodillas un poco flexionadas. Busca una esquina tranquila.',
    steps: [
      'Echa la cadera hacia atrás con la espalda recta; las mancuernas bajan rozando las piernas.',
      'Baja hasta notar estiramiento fuerte en los isquios (por debajo de las rodillas).',
      'Sube empujando la cadera hacia delante y aprieta los glúteos arriba.',
    ],
    cues: [
      'Cierra una puerta con el culo',
      'Las rodillas apenas se mueven',
      'Las dos primeras semanas, ligero: técnica',
    ],
    mistake: 'Redondear la espalda para bajar más, o convertirlo en una sentadilla doblando mucho las rodillas.',
    videoQuery: 'peso muerto rumano con mancuernas',
  ),
  'Hiperextensión 45°': ExerciseGuide(
    primary: {Mus.hams, Mus.glutes},
    secondary: {Mus.lowerBack},
    setup: 'Banco de hiperextensiones a 45°. El cojín justo debajo del hueso '
        'de la cadera (no en la barriga) y los tobillos enganchados.',
    steps: [
      'Con la espalda recta, baja doblándote por la cadera hasta notar estiramiento en los isquios.',
      'Sube hasta que el cuerpo quede en línea recta, sin arquearte hacia atrás.',
      'Cuando 15 repeticiones se queden cortas, sujeta un disco o una mancuerna contra el pecho.',
    ],
    cues: ['Puntas un poco hacia fuera y empuja con los talones: más isquio y glúteo'],
    mistake: 'Redondear y desenrollar la espalda: entonces trabaja la lumbar, no el isquio.',
    videoQuery: '45 degree hyperextension hamstrings glutes',
  ),
  'Extensión de cuádriceps': ExerciseGuide(
    primary: {Mus.quads},
    setup: 'Rodilla alineada con el eje de la máquina y rodillo sobre el tobillo.',
    steps: [
      'Estira las piernas por completo y aprieta un segundo arriba.',
      'Baja despacio hasta unos 90°.',
    ],
    cues: ['Agárrate a las asas para no levantarte'],
    mistake: 'Dar patadas con impulso.',
  ),
  'Gemelo de pie': ExerciseGuide(
    primary: {Mus.calves},
    setup: 'Parte delantera de los pies en el borde de un escalón o en la '
        'máquina, rodillas estiradas.',
    steps: [
      'Baja el talón todo lo que puedas y pausa un segundo abajo.',
      'Sube a puntillas lo más alto posible y aprieta arriba.',
    ],
    cues: ['Pausa abajo: quita el rebote', 'Rodillas estiradas'],
    mistake: 'Rebotar con recorridos cortos.',
  ),
  'Tibial anterior': ExerciseGuide(
    primary: {Mus.tibialis},
    setup: 'De espaldas a una pared, talones a un pie de distancia y apoyando '
        'la espalda (o en máquina de tibial).',
    steps: [
      'Levanta las puntas de los pies hacia las espinillas.',
      'Baja despacio sin tocar el suelo del todo.',
    ],
    cues: ['Protege rodillas y espinillas en los saltos'],
    mistake: 'Hacerlo rápido: el control es lo que cuenta.',
    videoQuery: 'tibialis raise pared',
  ),

  // ── PULL ────────────────────────────────────────────────────────────────
  'Dominadas o jalón al pecho': ExerciseGuide(
    primary: {Mus.lats},
    secondary: {Mus.biceps, Mus.midBack, Mus.rearDelt, Mus.forearms},
    setup: 'Agarre algo más ancho que los hombros. En jalón, muslos bien '
        'sujetos bajo el rodillo.',
    steps: [
      'Baja los hombros (lejos de las orejas) antes de tirar.',
      'Tira de los codos hacia los costados hasta que la barra llegue a la barbilla o la parte alta del pecho.',
      'Sube controlando hasta estirar los brazos.',
    ],
    cues: ['Los codos van hacia los bolsillos', 'Pecho hacia la barra'],
    mistake: 'Balancearse o echar el tronco muy atrás para bajar más peso.',
  ),
  'Remo con pecho apoyado': ExerciseGuide(
    primary: {Mus.midBack, Mus.lats},
    secondary: {Mus.rearDelt, Mus.biceps},
    setup: 'Pecho apoyado en el respaldo (máquina o banco inclinado con '
        'mancuernas). Brazos colgando y estirados.',
    steps: [
      'Tira llevando los codos atrás y junta las escápulas.',
      'Pausa un segundo y estira los brazos del todo al bajar.',
    ],
    cues: ['El pecho no se despega del apoyo'],
    mistake: 'Tirar con los brazos sin mover las escápulas.',
  ),
  'Jalón unilateral en polea': ExerciseGuide(
    primary: {Mus.lats},
    secondary: {Mus.biceps, Mus.midBack},
    setup: 'Polea alta con agarre de una mano, de rodillas o sentado, un poco '
        'inclinado hacia el lado del brazo que trabaja.',
    steps: [
      'Desde el brazo estirado, tira del codo hacia la cadera.',
      'Vuelve despacio dejando que el dorsal se estire arriba.',
    ],
    cues: ['Piensa en el codo, no en la mano'],
    mistake: 'Girar el tronco para ayudarte.',
  ),
  'Pullover en polea': ExerciseGuide(
    primary: {Mus.lats},
    secondary: {Mus.triceps, Mus.chest},
    setup: 'Polea alta con cuerda o barra. Un paso atrás, tronco inclinado '
        'y brazos casi estirados.',
    steps: [
      'Baja las manos en un arco hasta los muslos sin doblar los codos.',
      'Sube despacio hasta notar estiramiento en el dorsal.',
    ],
    cues: ['Codos fijos, un poco doblados'],
    mistake: 'Convertirlo en una extensión de tríceps doblando los codos.',
  ),
  'Reverse pec deck': ExerciseGuide(
    primary: {Mus.rearDelt},
    secondary: {Mus.midBack, Mus.traps},
    setup: 'Sentado mirando al respaldo, asas a la altura de los hombros y '
        'brazos casi estirados.',
    steps: [
      'Abre los brazos hacia atrás en un arco hasta que queden en línea con el cuerpo.',
      'Vuelve despacio sin que choquen las asas.',
    ],
    cues: ['Empuja hacia fuera, no hacia atrás', 'Sin juntar las escápulas del todo'],
    mistake: 'Usar demasiado peso y tirar con el trapecio.',
  ),
  'Curl de bíceps con barra EZ': ExerciseGuide(
    primary: {Mus.biceps},
    secondary: {Mus.forearms},
    setup: 'De pie, agarre en la parte inclinada de la barra a la anchura de '
        'los hombros, codos pegados.',
    steps: [
      'Sube la barra doblando los codos sin moverlos hacia delante.',
      'Aprieta arriba y baja en 2-3 segundos hasta estirar.',
    ],
    cues: ['Sin balanceo del tronco'],
    mistake: 'Acortar la bajada: la mitad del estímulo está ahí.',
  ),
  'Curl martillo': ExerciseGuide(
    primary: {Mus.biceps, Mus.forearms},
    setup: 'Mancuernas con agarre neutro (palmas mirándose), codos a los costados.',
    steps: [
      'Sube las mancuernas sin girar las muñecas.',
      'Baja despacio hasta estirar.',
    ],
    cues: ['Los pulgares apuntan arriba todo el rato'],
    mistake: 'Llevar los codos hacia delante para subir más.',
  ),

  // ── JUEVES ──────────────────────────────────────────────────────────────
  'Cinta inclinada o bicicleta': ExerciseGuide(
    primary: {Mus.glutes, Mus.calves},
    secondary: {Mus.hams, Mus.quads},
    setup: 'Cinta con 8-12 % de inclinación a 5-6 km/h, o bicicleta suave.',
    steps: [
      '25-30 minutos a ritmo conversacional.',
      'Sin agarrarte a la barandilla de la cinta.',
    ],
    cues: ['Si juegas al voleibol, el partido lo sustituye'],
    mistake: 'Agarrarse a la cinta: anula la inclinación.',
    videoQuery: 'incline treadmill walk técnica',
  ),
  'Movilidad de tobillos': ExerciseGuide(
    primary: {Mus.calves, Mus.tibialis},
    setup: 'Rodilla delante de una pared, pie a unos 10 cm.',
    steps: [
      'Lleva la rodilla a tocar la pared sin levantar el talón.',
      'Vuelve y repite; aleja el pie poco a poco. 2 × 10 por lado.',
    ],
    mistake: 'Levantar el talón o meter la rodilla hacia dentro.',
    videoQuery: 'knee to wall ankle mobility',
  ),
  'Movilidad de cadera': ExerciseGuide(
    primary: {Mus.glutes, Mus.adductors},
    secondary: {Mus.quads, Mus.gluteMed},
    setup: 'Sentado en el suelo en posición 90/90 (las dos rodillas a 90°).',
    steps: [
      'Gira las rodillas de un lado al otro sin usar las manos si puedes.',
      'Espalda alta durante el cambio. 2 × 10.',
    ],
    mistake: 'Hacerlo deprisa y con la espalda caída.',
    videoQuery: '90 90 hip switch',
  ),
  'Movilidad torácica': ExerciseGuide(
    primary: {Mus.midBack},
    secondary: {Mus.obliques, Mus.lats},
    setup: 'A cuatro patas con una mano detrás de la cabeza.',
    steps: [
      'Gira el codo hacia el techo siguiéndolo con la mirada.',
      'Vuelve llevando el codo hacia la mano de apoyo. 2 × 10 por lado.',
    ],
    mistake: 'Girar la cadera en vez de la parte alta de la espalda.',
    videoQuery: 'thoracic rotation quadruped',
  ),
  'Movilidad de hombros': ExerciseGuide(
    primary: {Mus.frontDelt, Mus.rearDelt},
    secondary: {Mus.chest, Mus.lats},
    setup: 'De pie con una goma o un palo agarrado ancho.',
    steps: [
      'Pasa el palo por encima de la cabeza hasta detrás del cuerpo con los brazos estirados.',
      'Vuelve por el mismo camino. 2 × 10. Junta las manos conforme ganes rango.',
    ],
    mistake: 'Doblar los codos o arquear la espalda para pasar.',
    videoQuery: 'shoulder dislocates palo',
  ),

  // ── LEGS B ──────────────────────────────────────────────────────────────
  'Saltos de ataque': ExerciseGuide(
    primary: {Mus.quads, Mus.glutes, Mus.calves},
    secondary: {Mus.hams, Mus.abs},
    setup: 'Tu aproximación habitual de ataque, siempre la misma.',
    steps: [
      'Aproximación de 3-4 pasos acelerando en los dos últimos.',
      'Batida con los dos pies, brazos atrás y luego arriba con fuerza.',
      'Recepción con las dos piernas amortiguando.',
    ],
    cues: ['2 saltos por serie, calidad máxima', 'Para si la altura baja'],
    mistake: 'Hacer muchos seguidos: se pierde la potencia y suben las molestias de rodilla.',
    videoQuery: 'volleyball spike approach técnica',
  ),
  'Saltos de bloqueo': ExerciseGuide(
    primary: {Mus.quads, Mus.glutes, Mus.calves},
    secondary: {Mus.frontDelt, Mus.triceps},
    setup: 'De cara a la red (o pared), pies a la anchura de los hombros y '
        'manos a la altura de los hombros.',
    steps: [
      'Flexión rápida y salto vertical subiendo las manos juntas por delante.',
      'Penetra con las manos arriba y aterriza en el mismo sitio.',
    ],
    cues: ['No te lances hacia delante'],
    mistake: 'Bajar demasiado antes de saltar: el bloqueo es rápido.',
    videoQuery: 'volleyball block jump técnica',
  ),
  'Hip thrust': ExerciseGuide(
    primary: {Mus.glutes},
    secondary: {Mus.hams, Mus.quads, Mus.adductors},
    setup: 'Parte alta de la espalda en un banco, barra con almohadilla en la '
        'cadera y pies apoyados a la anchura de la cadera.',
    steps: [
      'Sube la cadera hasta que el tronco quede horizontal; aprieta los glúteos 1-2 s.',
      'Baja controlando sin tocar el suelo del todo.',
    ],
    cues: ['Barbilla al pecho y costillas abajo', 'Espinillas verticales arriba'],
    mistake: 'Arquear la lumbar para subir más.',
  ),
  'Curl femoral sentado': ExerciseGuide(
    primary: {Mus.hams},
    secondary: {Mus.calves},
    setup: 'Rodilla alineada con el eje, rodillo por encima del tobillo y '
        'sujeción de muslos bien ajustada.',
    steps: [
      'Dobla las rodillas llevando los talones hacia abajo y atrás.',
      'Pausa abajo y vuelve despacio hasta casi estirar.',
    ],
    cues: ['Inclina un poco el tronco hacia delante para estirar más los isquios'],
    mistake: 'Levantar la cadera del asiento.',
  ),
  'Hack squat': ExerciseGuide(
    primary: {Mus.quads},
    secondary: {Mus.glutes, Mus.adductors},
    setup: 'Espalda y hombros apoyados, pies a la anchura de la cadera en el '
        'centro de la plataforma.',
    steps: [
      'Baja hasta que los muslos queden paralelos o algo más.',
      'Empuja con todo el pie sin bloquear las rodillas.',
    ],
    cues: ['Rodillas hacia delante: es normal que pasen las puntas'],
    mistake: 'Rebotar abajo con cargas que no controlas.',
  ),
  'Sentadilla búlgara': ExerciseGuide(
    primary: {Mus.quads, Mus.glutes},
    secondary: {Mus.adductors, Mus.gluteMed},
    setup: 'Empeine de atrás en un banco, pie de delante a un paso largo. '
        'Mancuernas a los lados.',
    steps: [
      'Baja recto hasta que la rodilla de atrás casi toque el suelo.',
      'Sube empujando con el pie de delante.',
      'Haz todas las de un lado y cambia.',
    ],
    cues: ['Tronco un poco inclinado = más glúteo; recto = más cuádriceps'],
    mistake: 'Pie de delante demasiado cerca del banco: el talón se levanta.',
  ),
  'Aductores en máquina': ExerciseGuide(
    primary: {Mus.adductors},
    setup: 'Sentado en la máquina de aductores, espalda apoyada y las '
        'almohadillas en la cara interna de las rodillas. Abre hasta un estiramiento cómodo.',
    steps: [
      'Cierra las piernas apretando la cara interna del muslo.',
      'Pausa un segundo y abre despacio hasta notar el estiramiento.',
    ],
    cues: ['Los aductores son buena parte del volumen del muslo'],
    mistake: 'Abrir de más el primer día: el estiramiento se gana poco a poco.',
    videoQuery: 'hip adduction machine',
  ),
  'Gemelo sentado': ExerciseGuide(
    primary: {Mus.calves},
    setup: 'Sentado en la máquina con las rodillas a 90° bajo el rodillo y '
        'la parte delantera del pie en el borde.',
    steps: [
      'Baja los talones todo lo posible y pausa.',
      'Sube a puntillas y aprieta arriba.',
    ],
    cues: ['Trabaja el sóleo: importante para la batida'],
    mistake: 'Rebotar sin pausa abajo.',
  ),
  'Abducción de cadera': ExerciseGuide(
    primary: {Mus.gluteMed},
    secondary: {Mus.glutes},
    setup: 'En la máquina, espalda apoyada o tronco algo inclinado hacia '
        'delante (más glúteo).',
    steps: [
      'Abre las piernas hasta donde llegues sin mover la cadera.',
      'Pausa un segundo y cierra despacio.',
    ],
    cues: ['Estabiliza las rodillas en los aterrizajes'],
    mistake: 'Cerrar de golpe dejando caer el peso.',
  ),

  // ── SÁBADO ──────────────────────────────────────────────────────────────
  'Press inclinado en máquina': ExerciseGuide(
    primary: {Mus.chest, Mus.frontDelt},
    secondary: {Mus.triceps},
    setup: 'Asas a la altura de la parte alta del pecho. Escápulas atrás y '
        'espalda apoyada.',
    steps: [
      'Empuja hacia arriba y adelante sin bloquear los codos.',
      'Vuelve despacio hasta notar el estiramiento.',
    ],
    cues: ['Busca la parte alta del pectoral'],
    mistake: 'Despegar los hombros del respaldo al final.',
  ),
  'Remo sentado en máquina': ExerciseGuide(
    primary: {Mus.midBack, Mus.lats},
    secondary: {Mus.rearDelt, Mus.biceps},
    setup: 'Pecho en el apoyo (si lo tiene), brazos estirados y espalda recta.',
    steps: [
      'Tira de los codos hacia atrás y junta las escápulas.',
      'Estira los brazos del todo dejando que las escápulas se separen.',
    ],
    cues: ['Pausa de un segundo atrás'],
    mistake: 'Echar el tronco hacia atrás para mover más peso.',
  ),
  'Elevaciones laterales en máquina': ExerciseGuide(
    primary: {Mus.sideDelt},
    secondary: {Mus.traps},
    setup: 'Hombros alineados con el eje de la máquina y almohadillas en la '
        'parte exterior de los brazos.',
    steps: [
      'Sube los brazos hacia los lados hasta la altura de los hombros.',
      'Baja despacio sin dejar caer el peso.',
    ],
    cues: ['Hombros abajo, cuello largo'],
    mistake: 'Encoger el trapecio al subir.',
  ),
  'Aperturas en contractor': ExerciseGuide(
    primary: {Mus.chest},
    secondary: {Mus.frontDelt},
    setup: 'Asiento con las asas a la altura del pecho, codos un poco doblados.',
    steps: [
      'Junta las asas delante del pecho en un arco.',
      'Abre despacio hasta notar estiramiento sin pasarte.',
    ],
    cues: ['Pecho alto, escápulas atrás'],
    mistake: 'Abrir demasiado y forzar el hombro.',
  ),
  'Jalón agarre neutro': ExerciseGuide(
    primary: {Mus.lats},
    secondary: {Mus.biceps, Mus.midBack},
    setup: 'Agarre neutro (palmas mirándose) estrecho o medio, muslos sujetos.',
    steps: [
      'Baja los hombros y tira de los codos hacia los costados.',
      'Lleva el agarre a la parte alta del pecho y sube controlando.',
    ],
    cues: ['Pecho hacia el agarre'],
    mistake: 'Tirar con los bíceps sin bajar los hombros primero.',
  ),
  'Pájaros en máquina': ExerciseGuide(
    primary: {Mus.rearDelt},
    secondary: {Mus.midBack},
    setup: 'Igual que el reverse pec deck: sentado mirando al respaldo.',
    steps: [
      'Abre los brazos hacia los lados en un arco.',
      'Vuelve despacio.',
    ],
    cues: ['Peso moderado y muchas repeticiones'],
    mistake: 'Tirar con el trapecio encogiendo los hombros.',
    videoQuery: 'reverse pec deck rear delt',
  ),
  'Curl de bíceps en polea': ExerciseGuide(
    primary: {Mus.biceps},
    secondary: {Mus.forearms},
    setup: 'Polea baja con barra o cuerda, codos pegados a los costados.',
    steps: [
      'Dobla los codos sin moverlos hacia delante.',
      'Baja despacio hasta estirar: la polea mantiene la tensión abajo.',
    ],
    mistake: 'Inclinarse hacia atrás para subir.',
  ),
  'Extensión de tríceps en polea': ExerciseGuide(
    primary: {Mus.triceps},
    setup: 'Polea alta con barra recta o en V, codos pegados.',
    steps: [
      'Estira los codos llevando la barra a los muslos.',
      'Sube despacio hasta que los antebrazos pasen de la horizontal.',
    ],
    cues: ['Los codos no se mueven'],
    mistake: 'Echar el cuerpo encima de la barra para empujar.',
  ),
  'Crunch en máquina': ExerciseGuide(
    primary: {Mus.abs},
    setup: 'Ajusta el asiento para que las asas queden a la altura del pecho.',
    steps: [
      'Enrolla la columna acercando el pecho a la pelvis.',
      'Vuelve despacio sin dejar caer el peso.',
    ],
    cues: ['Exhala al cerrar'],
    mistake: 'Tirar con los brazos.',
  ),
  'Pallof press': ExerciseGuide(
    primary: {Mus.obliques, Mus.abs},
    secondary: {Mus.gluteMed},
    setup: 'De lado a la polea a la altura del pecho, agarre con las dos '
        'manos pegado al esternón, pies a la anchura de los hombros.',
    steps: [
      'Estira los brazos al frente sin dejar que la polea te gire.',
      'Aguanta 2 segundos y vuelve al pecho.',
      'Haz todas las de un lado y cambia.',
    ],
    cues: ['Es un ejercicio de no moverse'],
    mistake: 'Girar el tronco hacia la polea.',
  ),
  'Crunch inverso en banco': ExerciseGuide(
    primary: {Mus.abs},
    secondary: {Mus.obliques},
    setup: 'Tumbado boca arriba en un banco plano (o declinado), agarrado al '
        'banco por detrás de la cabeza, rodillas dobladas a 90°.',
    steps: [
      'Lleva las rodillas hacia el pecho y despega la cadera del banco enrollando la pelvis.',
      'Baja despacio hasta que la cadera vuelva a apoyarse, sin estirar del todo las piernas.',
    ],
    cues: ['El movimiento está en la pelvis, no en las piernas'],
    mistake: 'Balancear las piernas con impulso sin llegar a enrollar la pelvis.',
    videoQuery: 'reverse crunch bench',
  ),
  'Cardio suave opcional': ExerciseGuide(
    primary: {Mus.quads, Mus.calves},
    secondary: {Mus.glutes},
    setup: 'Solo si estás recuperado y no has jugado al voleibol.',
    steps: ['15 minutos suaves en bicicleta o cinta.'],
    videoQuery: 'cardio zona 2 ritmo conversacional',
  ),
};
