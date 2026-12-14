import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';

/// Una serie temporal para [TimeLineChart].
class TimeSeries {
  final String label;
  final Color color;
  final List<(DateTime, double)> points;
  final bool dashed;
  final bool showDots;
  const TimeSeries(this.label, this.color, this.points,
      {this.dashed = false, this.showDots = true});
}

/// Gráfica de líneas con eje X temporal. Sin datos muestra [empty].
class TimeLineChart extends StatelessWidget {
  final List<TimeSeries> series;
  final String unit;
  final double height;
  final String empty;
  final double? targetY;
  final int decimals;

  const TimeLineChart({
    super.key,
    required this.series,
    this.unit = '',
    this.height = 200,
    this.empty = 'Aún no hay datos',
    this.targetY,
    this.decimals = 1,
  });

  @override
  Widget build(BuildContext context) {
    final all = series.expand((s) => s.points).toList();
    if (all.isEmpty) {
      return SizedBox(
        height: height * 0.6,
        child: Center(
          child: Text(empty,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.darkMuted, fontSize: 13)),
        ),
      );
    }
    final t0 = all.map((p) => p.$1).reduce((a, b) => a.isBefore(b) ? a : b);
    final t0d = DateTime(t0.year, t0.month, t0.day);
    double x(DateTime d) =>
        DateTime(d.year, d.month, d.day).difference(t0d).inDays.toDouble();
    final xs = all.map((p) => x(p.$1));
    final maxX = math.max(1.0, xs.reduce(math.max));
    var minY = all.map((p) => p.$2).reduce(math.min);
    var maxY = all.map((p) => p.$2).reduce(math.max);
    if (targetY != null) {
      minY = math.min(minY, targetY!);
      maxY = math.max(maxY, targetY!);
    }
    final pad = math.max((maxY - minY) * 0.15, maxY.abs() * 0.02 + 0.5);
    minY = minY - pad;
    maxY = maxY + pad;
    final fmt = DateFormat('d MMM', 'es_ES');

    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: maxX,
          minY: minY,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: AppTheme.darkBorder, strokeWidth: 0.6),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (v, meta) {
                  if (v == meta.min || v == meta.max) return const SizedBox();
                  return SideTitleWidget(
                    axisSide: meta.axisSide,
                    child: Text(v.toStringAsFixed(v.abs() >= 100 ? 0 : decimals == 0 ? 0 : 1),
                        style: const TextStyle(
                            fontSize: 10, color: AppTheme.darkMuted)),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 22,
                interval: math.max(1, (maxX / 4).ceilToDouble()),
                getTitlesWidget: (v, meta) => SideTitleWidget(
                  axisSide: meta.axisSide,
                  child: Text(fmt.format(t0d.add(Duration(days: v.round()))),
                      style: const TextStyle(
                          fontSize: 10, color: AppTheme.darkMuted)),
                ),
              ),
            ),
          ),
          extraLinesData: ExtraLinesData(horizontalLines: [
            if (targetY != null)
              HorizontalLine(
                y: targetY!,
                color: Colors.white30,
                strokeWidth: 1,
                dashArray: [6, 4],
              ),
          ]),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => AppTheme.darkSurface,
              getTooltipItems: (spots) => spots.map((s) {
                final serie = series[s.barIndex];
                final d = t0d.add(Duration(days: s.x.round()));
                return LineTooltipItem(
                  '${serie.label}\n${s.y.toStringAsFixed(decimals)} $unit · ${fmt.format(d)}',
                  TextStyle(
                      color: serie.color,
                      fontSize: 11,
                      fontWeight: FontWeight.w600),
                );
              }).toList(),
            ),
          ),
          lineBarsData: [
            for (final s in series)
              LineChartBarData(
                spots: [for (final p in s.points) FlSpot(x(p.$1), p.$2)],
                isCurved: s.points.length > 2,
                curveSmoothness: 0.2,
                preventCurveOverShooting: true,
                color: s.color,
                barWidth: s.dashed ? 1.5 : 2.5,
                dashArray: s.dashed ? [4, 4] : null,
                dotData: FlDotData(
                  show: s.showDots,
                  getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                    radius: 3,
                    color: s.color,
                    strokeWidth: 0,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Leyenda horizontal para gráficas con varias series.
class ChartLegend extends StatelessWidget {
  final List<(String, Color)> items;
  const ChartLegend(this.items, {super.key});

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 14,
        runSpacing: 4,
        children: [
          for (final (label, color) in items)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                        color: color, borderRadius: BorderRadius.circular(3))),
                const SizedBox(width: 5),
                Text(label,
                    style: const TextStyle(
                        fontSize: 11, color: AppTheme.darkMuted)),
              ],
            ),
        ],
      );
}

/// Barras horizontales etiquetadas (volumen por grupo muscular).
class HBarList extends StatelessWidget {
  final List<(String, double)> items;
  final Color color;
  final String unit;
  /// Rango orientativo (p. ej. 10-20 series/semana) que se marca de fondo.
  final (double, double)? band;

  const HBarList(
      {super.key,
      required this.items,
      this.color = AppTheme.gymColor,
      this.unit = '',
      this.band});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
            child: Text('Sin series esta semana',
                style: TextStyle(color: AppTheme.darkMuted))),
      );
    }
    final maxV = math.max(
        items.map((e) => e.$2).reduce(math.max), band?.$2 ?? 0);
    return Column(
      children: [
        for (final (label, v) in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                SizedBox(
                  width: 82,
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Colors.white70)),
                ),
                Expanded(
                  child: LayoutBuilder(builder: (_, c) {
                    final w = c.maxWidth;
                    return Stack(
                      children: [
                        Container(
                          height: 16,
                          decoration: BoxDecoration(
                              color: AppTheme.darkBorder,
                              borderRadius: BorderRadius.circular(4)),
                        ),
                        if (band != null)
                          Positioned(
                            left: w * band!.$1 / maxV,
                            width: w * (band!.$2 - band!.$1) / maxV,
                            top: 0,
                            bottom: 0,
                            child: Container(color: Colors.white10),
                          ),
                        Container(
                          height: 16,
                          width: maxV == 0 ? 0 : w * v / maxV,
                          decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(4)),
                        ),
                      ],
                    );
                  }),
                ),
                SizedBox(
                  width: 34,
                  child: Text('${v.toInt()}$unit',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Columnas verticales simples (adherencia o cardio por semana).
class ColumnBars extends StatelessWidget {
  final List<(String, double)> items;
  final double maxValue;
  final Color color;
  final double? target;
  final String Function(double)? valueLabel;
  final double height;
  final int? highlightIndex;

  const ColumnBars({
    super.key,
    required this.items,
    required this.maxValue,
    this.color = AppTheme.primary,
    this.target,
    this.valueLabel,
    this.height = 120,
    this.highlightIndex,
  });

  @override
  Widget build(BuildContext context) {
    final maxV = math.max(maxValue, target ?? 0);
    return SizedBox(
      height: height + 40,
      child: Stack(
        children: [
          if (target != null && maxV > 0)
            Positioned(
              left: 0,
              right: 0,
              bottom: 18 + height * target! / maxV,
              child: Container(height: 1, color: Colors.white30),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          valueLabel?.call(items[i].$2) ??
                              items[i].$2.toStringAsFixed(0),
                          style: const TextStyle(
                              fontSize: 9, color: AppTheme.darkMuted),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          height: maxV == 0
                              ? 2
                              : math.max(2, height * items[i].$2 / maxV),
                          decoration: BoxDecoration(
                            color: (highlightIndex == i
                                    ? color
                                    : color.withValues(alpha: 0.55)),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(items[i].$1,
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: highlightIndex == i
                                    ? FontWeight.w800
                                    : FontWeight.w400,
                                color: highlightIndex == i
                                    ? Colors.white
                                    : AppTheme.darkMuted)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tarjeta contenedora de gráfica con título.
class ChartCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? trailing;

  const ChartCard(
      {super.key,
      required this.title,
      this.subtitle,
      required this.child,
      this.trailing});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.darkBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700)),
                    if (subtitle != null)
                      Text(subtitle!,
                          style: const TextStyle(
                              fontSize: 11, color: AppTheme.darkMuted)),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
