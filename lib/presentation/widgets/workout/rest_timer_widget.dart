import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';

/// Barra de descanso fija abajo del entreno: cuenta atrás, ±15 s y saltar.
class RestTimerBanner extends StatelessWidget {
  final int remainingSeconds;
  final int totalSeconds;
  final String? nextLabel;
  final VoidCallback onSkip;
  final ValueChanged<int> onAdjust;

  const RestTimerBanner({
    super.key,
    required this.remainingSeconds,
    required this.totalSeconds,
    required this.onSkip,
    required this.onAdjust,
    this.nextLabel,
  });

  Color get _color {
    final ratio = totalSeconds > 0 ? remainingSeconds / totalSeconds : 0.0;
    if (ratio > 0.5) return AppTheme.secondary;
    if (ratio > 0.2) return Colors.orange;
    return AppTheme.errorColor;
  }

  @override
  Widget build(BuildContext context) {
    final progress = totalSeconds > 0 ? remainingSeconds / totalSeconds : 0.0;
    return Material(
      color: AppTheme.darkSurface,
      elevation: 12,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LinearProgressIndicator(
              value: progress,
              minHeight: 3,
              backgroundColor: AppTheme.darkBorder,
              valueColor: AlwaysStoppedAnimation(_color),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          AppDateUtils.formatChrono(remainingSeconds),
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: _color,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (nextLabel != null && nextLabel!.isNotEmpty)
                          Text('Luego: $nextLabel',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 11, color: AppTheme.darkMuted)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _Btn(label: '−15', onTap: () => onAdjust(-15)),
                  const SizedBox(width: 6),
                  _Btn(label: '+15', onTap: () => onAdjust(15)),
                  const SizedBox(width: 6),
                  _Btn(label: 'Saltar', onTap: onSkip, strong: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool strong;
  const _Btn({required this.label, required this.onTap, this.strong = false});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: strong ? AppTheme.primary.withValues(alpha: 0.25) : AppTheme.darkBorder,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: strong ? Colors.white : Colors.white70)),
        ),
      ),
    );
  }
}
