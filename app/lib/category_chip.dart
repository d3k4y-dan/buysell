import 'package:flutter/material.dart';

import 'theme.dart';

/// A category pill in its own colour. The selected one is filled, ticked and lifted.
class CategoryChip extends StatelessWidget {
  const CategoryChip(this.name, {super.key, required this.selected, required this.onTap});
  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = categoryStyle(name);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final soft = color.withValues(alpha: dark ? 0.32 : 0.12);
    final foreground = selected || dark ? Colors.white : color;
    return Semantics(
      button: true,
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: selected ? color : soft,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: selected ? Brand.yellow : color.withValues(alpha: 0.5),
            width: selected ? 2.5 : 1,
          ),
          boxShadow: selected ? cardShadow(context, color) : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(30),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                Icon(selected ? Icons.check_circle : icon, size: 18, color: foreground),
                const SizedBox(width: 8),
                Text(name, style: TextStyle(color: foreground, fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
