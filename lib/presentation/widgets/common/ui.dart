import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';

/// Piezas de interfaz compartidas por todas las pantallas.

String fmtKg(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

String fmtNum(double? v, {int decimals = 1}) {
  if (v == null) return '—';
  return v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(decimals);
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsets padding;

  const SectionHeader(this.title,
      {super.key,
      this.subtitle,
      this.trailing,
      this.padding = const EdgeInsets.fromLTRB(20, 24, 20, 8)});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(subtitle!,
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.darkMuted)),
                  ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Tarjeta con la cifra grande (KPI).
/// Rejilla de StatTiles de 2 columnas cuya altura se adapta al contenido
/// (las dos fichas de cada fila quedan igual de altas).
class StatGrid extends StatelessWidget {
  final List<Widget> children;
  final double spacing;
  const StatGrid({super.key, required this.children, this.spacing = 10});

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      if (i > 0) rows.add(SizedBox(height: spacing));
      rows.add(IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: children[i]),
            SizedBox(width: spacing),
            Expanded(
                child: i + 1 < children.length
                    ? children[i + 1]
                    : const SizedBox()),
          ],
        ),
      ));
    }
    return Column(children: rows);
  }
}

class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final String? sub;
  final Color color;
  final IconData? icon;
  final VoidCallback? onTap;

  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.sub,
    this.color = AppTheme.primary,
    this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.darkCard,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.darkBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 14, color: color),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.darkMuted)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value,
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: color)),
              ),
              if (sub != null)
                Text(sub!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11, color: AppTheme.darkMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Aviso con icono (evaluación pendiente, descarga, voleibol…).
class InfoBanner extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? body;
  final Color color;
  final VoidCallback? onTap;
  final String? action;

  const InfoBanner({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.color = AppTheme.secondary,
    this.onTap,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: color)),
                    if (body != null) ...[
                      const SizedBox(height: 2),
                      Text(body!,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.white70)),
                    ],
                  ],
                ),
              ),
              if (action != null) ...[
                const SizedBox(width: 8),
                Text(action!,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: color)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Fila de botones 1…N para escalas (RPE, fatiga, dolor, sensación).
class ScalePicker extends StatelessWidget {
  final int min;
  final int max;
  final int? value;
  final ValueChanged<int?> onChanged;
  final Color color;
  final List<String>? labels;

  const ScalePicker({
    super.key,
    required this.min,
    required this.max,
    required this.value,
    required this.onChanged,
    this.color = AppTheme.primary,
    this.labels,
  });

  @override
  Widget build(BuildContext context) {
    final n = max - min + 1;
    return Row(
      children: List.generate(n, (i) {
        final v = min + i;
        final sel = value == v;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i == n - 1 ? 0 : 4),
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                onChanged(sel ? null : v);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: sel ? color.withValues(alpha: 0.3) : AppTheme.darkBorder,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: sel ? color : Colors.transparent, width: 1.5),
                ),
                child: Text(labels != null ? labels![i] : '$v',
                    style: TextStyle(
                        fontSize: labels != null ? 18 : 13,
                        fontWeight: FontWeight.w700,
                        color: sel ? Colors.white : Colors.white60)),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// Campo numérico simple (teclado decimal) para formularios.
class NumberField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? suffix;
  final bool decimal;
  final String? hint;

  const NumberField({
    super.key,
    required this.controller,
    required this.label,
    this.suffix,
    this.decimal = true,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        hintText: hint,
        isDense: true,
      ),
    );
  }
}

double? parseNum(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

/// Contenedor de las hojas inferiores con asa y título.
class SheetScaffold extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Widget? footer;

  const SheetScaffold(
      {super.key, required this.title, required this.children, this.footer});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: AppTheme.darkBorder,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 14),
              Text(title,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              ...children,
              if (footer != null) ...[const SizedBox(height: 16), footer!],
            ],
          ),
        ),
      ),
    );
  }
}

Future<T?> showSheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.darkSurface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => child,
    );

class FieldLabel extends StatelessWidget {
  final String text;
  const FieldLabel(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 6),
        child: Text(text,
            style: const TextStyle(fontSize: 12, color: AppTheme.darkMuted)),
      );
}
