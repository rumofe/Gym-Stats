import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/program_calc.dart';
import '../../../domain/entities/tracking.dart';
import '../../providers/program_provider.dart';
import '../../providers/providers.dart';
import '../../widgets/common/ui.dart';

/// Evaluación de salto con el protocolo del programa: alcance de pie, tres
/// intentos de cada salto, mejor resultado. Altura = alcance − alcance de pie.
class JumpTestScreen extends ConsumerStatefulWidget {
  const JumpTestScreen({super.key});

  @override
  ConsumerState<JumpTestScreen> createState() => _JumpTestScreenState();
}

class _JumpTestScreenState extends ConsumerState<JumpTestScreen> {
  final _standing = TextEditingController();
  final Map<JumpType, List<TextEditingController>> _attempts = {
    for (final t in JumpType.values)
      t: List.generate(3, (_) => TextEditingController()),
  };
  final _notes = TextEditingController();
  String _method = 'pared';
  String? _lastMethod;
  int? _rpe;
  int? _fatigue;
  DateTime _date = AppDateUtils.today();
  bool _protocolOpen = true;

  @override
  void initState() {
    super.initState();
    for (final l in _attempts.values) {
      for (final c in l) {
        c.addListener(() => setState(() {}));
      }
    }
    _standing.addListener(() => setState(() {}));
    ref.read(trackingRepositoryProvider).getJumpTests().then((tests) {
      if (!mounted || tests.isEmpty) return;
      setState(() {
        _standing.text = fmtNum(tests.last.standingReach);
        _method = tests.last.method;
        _lastMethod = tests.last.method;
        _protocolOpen = false;
      });
    });
  }

  @override
  void dispose() {
    _standing.dispose();
    _notes.dispose();
    for (final l in _attempts.values) {
      for (final c in l) {
        c.dispose();
      }
    }
    super.dispose();
  }

  double? _best(JumpType t) {
    final vals = _attempts[t]!.map((c) => parseNum(c.text)).whereType<double>();
    if (vals.isEmpty) return null;
    return vals.reduce((a, b) => a > b ? a : b);
  }

  @override
  Widget build(BuildContext context) {
    final standing = parseNum(_standing.text);
    return Scaffold(
      appBar: AppBar(title: const Text('Evaluación de salto')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          _protocol(),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2025),
                      lastDate: AppDateUtils.today(),
                    );
                    if (d != null) setState(() => _date = d);
                  },
                  icon: const Icon(Icons.event_rounded, size: 18),
                  label: Text(AppDateUtils.formatMed(_date)),
                ),
              ),
            ],
          ),
          const FieldLabel('Método de medición'),
          Wrap(
            spacing: 6,
            children: [
              for (final m in const ['pared', 'plataforma', 'app'])
                ChoiceChip(
                  label: Text(m),
                  selected: _method == m,
                  onSelected: (_) => setState(() => _method = m),
                ),
            ],
          ),
          if (_lastMethod != null && _lastMethod != _method)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'Ojo: la última vez usaste otro método. No compares resultados de métodos distintos.',
                style: TextStyle(fontSize: 12, color: Colors.orangeAccent),
              ),
            ),
          const SizedBox(height: 12),
          NumberField(
            controller: _standing,
            label: 'Alcance de pie (brazo extendido, pies apoyados)',
            suffix: 'cm',
          ),
          for (final t in JumpType.values) _jumpBlock(t, standing),
          const FieldLabel('Esfuerzo percibido de la sesión (1-10)'),
          ScalePicker(
              min: 1, max: 10, value: _rpe, onChanged: (v) => setState(() => _rpe = v)),
          const FieldLabel('Fatiga de piernas antes de empezar (1 fresco · 5 cargado)'),
          ScalePicker(
              min: 1,
              max: 5,
              value: _fatigue,
              color: Colors.orangeAccent,
              onChanged: (v) => setState(() => _fatigue = v)),
          const FieldLabel('Notas'),
          TextField(
            controller: _notes,
            decoration: const InputDecoration(
                isDense: true, hintText: 'Zapatillas, superficie, brazo usado…'),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: standing == null ? null : _save,
            child: const Text('Guardar evaluación'),
          ),
        ],
      ),
    );
  }

  Widget _jumpBlock(JumpType t, double? standing) {
    final best = _best(t);
    final height = best != null && standing != null ? best - standing : null;
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.darkBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(t.label,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              if (height != null)
                Text('${fmtNum(height)} cm',
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.prColor)),
            ],
          ),
          Text(_hint(t),
              style: const TextStyle(fontSize: 11, color: AppTheme.darkMuted)),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < 3; i++)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: i < 2 ? 8 : 0),
                    child: NumberField(
                      controller: _attempts[t]![i],
                      label: 'Intento ${i + 1}',
                      suffix: 'cm',
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _hint(JumpType t) => switch (t) {
        JumpType.cmj => 'Desde parado, sin carrera. Alcance máximo tocado.',
        JumpType.attack => 'Con tu aproximación habitual de ataque (siempre la misma).',
        JumpType.block => 'Desde parado, a dos pies, como en bloqueo.',
      };

  Widget _protocol() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.prColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.prColor.withValues(alpha: 0.3)),
      ),
      child: ExpansionTile(
        initiallyExpanded: _protocolOpen,
        key: ValueKey(_protocolOpen),
        shape: const Border(),
        title: const Text('Protocolo',
            style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.prColor)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: const [
          Text(
            '1. Mide tu alcance de pie con el brazo extendido y los pies apoyados.\n'
            '2. Marca el punto más alto que tocas en la pared.\n'
            '3. Calienta 10-15 minutos.\n'
            '4. Tres intentos de cada salto, 60-90 s de descanso entre ellos.\n'
            '5. Se guarda el mejor de cada prueba.\n\n'
            'Siempre el mismo brazo, superficie y protocolo. Evaluaciones en las '
            'semanas 0, 4, 8 y 12.',
            style: TextStyle(fontSize: 13, color: Colors.white70, height: 1.4),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final standing = parseNum(_standing.text)!;
    final program = ref.read(programProvider).value;
    final attempts = {
      for (final t in JumpType.values)
        t: _attempts[t]!.map((c) => parseNum(c.text)).whereType<double>().toList(),
    };
    await ref.read(trackingRepositoryProvider).saveJumpTest(JumpTest(
          date: _date,
          programWeek: program == null ? null : ProgramCalc.weekFor(program, _date),
          standingReach: standing,
          cmjReach: _best(JumpType.cmj),
          attackReach: _best(JumpType.attack),
          blockReach: _best(JumpType.block),
          attempts: JumpTest.encodeAttempts(attempts),
          rpe: _rpe,
          fatigue: _fatigue,
          method: _method,
          notes: _notes.text.trim(),
        ));
    ref.dataChanged();
    if (mounted) Navigator.pop(context, true);
  }
}
