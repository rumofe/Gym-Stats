/// Zonas musculares que sabe pintar el diagrama.
enum Mus {
  chest, frontDelt, sideDelt, rearDelt, biceps, triceps, forearms, abs,
  obliques, traps, lats, midBack, lowerBack, glutes, gluteMed, quads, hams,
  adductors, calves, tibialis,
}

const musLabels = {
  Mus.chest: 'Pectoral',
  Mus.frontDelt: 'Deltoides anterior',
  Mus.sideDelt: 'Deltoides lateral',
  Mus.rearDelt: 'Deltoides posterior',
  Mus.biceps: 'Bíceps',
  Mus.triceps: 'Tríceps',
  Mus.forearms: 'Antebrazo',
  Mus.abs: 'Recto abdominal',
  Mus.obliques: 'Oblicuos',
  Mus.traps: 'Trapecio',
  Mus.lats: 'Dorsal ancho',
  Mus.midBack: 'Romboides y trapecio medio',
  Mus.lowerBack: 'Lumbares',
  Mus.glutes: 'Glúteo mayor',
  Mus.gluteMed: 'Glúteo medio',
  Mus.quads: 'Cuádriceps',
  Mus.hams: 'Isquiotibiales',
  Mus.adductors: 'Aductores',
  Mus.calves: 'Gemelos y sóleo',
  Mus.tibialis: 'Tibial anterior',
};
