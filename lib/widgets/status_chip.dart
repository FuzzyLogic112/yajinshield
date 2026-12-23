import 'package:flutter/material.dart';

import '../models/inspection.dart';
import '../theme/app_theme.dart';

Color conditionFg(ItemCondition c) => switch (c) {
      ItemCondition.good => AppColors.good,
      ItemCondition.worn => AppColors.worn,
      ItemCondition.damaged => AppColors.damaged,
      ItemCondition.na => AppColors.na,
    };

Color conditionBg(ItemCondition c) => switch (c) {
      ItemCondition.good => AppColors.goodSoft,
      ItemCondition.worn => AppColors.wornSoft,
      ItemCondition.damaged => AppColors.damagedSoft,
      ItemCondition.na => AppColors.naSoft,
    };

class ConditionSelector extends StatelessWidget {
  const ConditionSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final ItemCondition value;
  final ValueChanged<ItemCondition> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: ItemCondition.values.map((condition) {
        final selected = condition == value;
        final fg = selected ? conditionFg(condition) : AppColors.muted;
        final bg = selected ? conditionBg(condition) : AppColors.canvas;
        final border = selected ? fg.withAlpha(110) : AppColors.hairline;

        return InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: enabled ? () => onChanged(condition) : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: border, width: 1),
            ),
            child: Text(
              condition.label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: enabled ? fg : AppColors.subtle,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class ConditionBadge extends StatelessWidget {
  const ConditionBadge({super.key, required this.condition, this.prefix});

  final ItemCondition condition;
  final String? prefix;

  @override
  Widget build(BuildContext context) {
    final fg = conditionFg(condition);
    final bg = conditionBg(condition);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        prefix == null ? condition.label : '$prefix: ${condition.label}',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: fg,
        ),
      ),
    );
  }
}
