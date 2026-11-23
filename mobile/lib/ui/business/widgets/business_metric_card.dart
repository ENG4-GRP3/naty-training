import 'package:flutter/material.dart';

/// One of the four coloured cards at the top of Empresas. Tapping it filters
/// the list below, and [selected] says that it is the filter in force.
class BusinessMetricCard extends StatelessWidget {
  const BusinessMetricCard({
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String title;
  final int value;
  final Color color;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);

    return Semantics(
      button: true,
      selected: selected,
      label: 'Filtrar: $title, $value',
      excludeSemantics: true,
      child: Material(
        color: color,
        borderRadius: radius,
        elevation: selected ? 4 : 1,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Container(
            // Grows with the user's text size, so a larger font never
            // overflows the card
            height: MediaQuery.textScalerOf(context).scale(100),
            padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: selected ? Colors.white : Colors.transparent,
                width: 2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.2,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$value',
                      style: const TextStyle(
                        fontSize: 24,
                        height: 1,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    Icon(icon, size: 30, color: Colors.white),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
