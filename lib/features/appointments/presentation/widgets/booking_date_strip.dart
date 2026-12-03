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

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return SizedBox(
      height: 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: dates.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final date = dates[index];
          final isSelected = _isSameDay(date, selectedDate);

          final bgColor = isSelected ? scheme.primary : scheme.surface;
          final fgColor = isSelected ? scheme.onPrimary : scheme.onSurface;
          final subColor = isSelected ? scheme.onPrimary : scheme.onSurfaceVariant;
          final borderColor = isSelected ? scheme.primary : Brand.secondary;

          return Semantics(
            button: true,
            selected: isSelected,
            label: '${Formatters.weekdayShort(date)} ${date.day} de ${Formatters.monthName(date)}',
            excludeSemantics: true,
            child: InkWell(
              onTap: () => onSelectDate(date),
              borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
              child: Container(
                width: 64,
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                  border: Border.all(
                    color: borderColor,
                    width: isSelected ? 1.5 : 1,
                  ),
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
                    ),
                    const SizedBox(height: 2),
                    Text(
                      Formatters.monthName(date).substring(0, 3),
                      style: textTheme.bodySmall?.copyWith(color: subColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}