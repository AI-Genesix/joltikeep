import 'package:flutter/material.dart';
import 'package:joltikeep/features/tournaments/presentation/formatters.dart';

class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.date,
    required this.onTap,
  });

  final String label;
  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Text(formatDate(date)),
      trailing: const Icon(Icons.calendar_today),
      onTap: onTap,
    );
  }
}
