import 'package:flutter/material.dart';

import '../../../../core/config/brand.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';

class BookingDateStrip extends StatelessWidget {
  const BookingDateStrip({
    super.key,
    required this.dates,
    required this.selectedDate,
    required this.onSelectDate,
  });

  final List<DateTime> dates;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelectDate;

  static const _fullWeekdays = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final stripHeight =
        MediaQuery.textScalerOf(context).scale(92).clamp(88.0, 176.0);

    return SizedBox(
      height: stripHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: dates.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final date = dates[index];
          final isSelected = _isSameDay(date, selectedDate);
          final weekdayFull = _fullWeekdays[date.weekday - 1];

          final bgColor = isSelected ? scheme.primary : scheme.surface;
          final fgColor = isSelected ? scheme.onPrimary : scheme.onSurface;
          final subColor =
              isSelected ? scheme.onPrimary : scheme.onSurfaceVariant;
          final borderColor = isSelected ? scheme.primary : scheme.outlineVariant;

          return Semantics(
            button: true,
            selected: isSelected,
            label:
                '$weekdayFull ${date.day} de ${Formatters.monthName(date)}${isSelected ? ', seleccionado' : ''}',
            excludeSemantics: true,
            child: Material(
              color: bgColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                side: BorderSide(
                  color: borderColor,
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: InkWell(
                onTap: () => onSelectDate(date),
                borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 64,
                    minHeight: AppSpacing.minTap,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 10,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          Formatters.weekdayShort(date),
                          style: textTheme.labelSmall?.copyWith(color: subColor),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${date.day}',
                          style: textTheme.titleMedium?.copyWith(color: fgColor),
                          maxLines: 1,
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected
                                ? Brand.tertiary
                                : scheme.surface.withAlpha(0),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
