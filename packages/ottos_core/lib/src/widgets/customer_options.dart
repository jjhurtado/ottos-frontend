import 'package:flutter/material.dart';

import '../models/customer.dart';
import '../theme/ottos_menu_theme.dart';

/// The suggestions of a sender's search, with the phone: two customers may
/// share a name.
class CustomerOptions extends StatelessWidget {
  const CustomerOptions({super.key, required this.options, required this.onSelected, this.maxWidth = 672});

  final Iterable<Customer> options;
  final ValueChanged<Customer> onSelected;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topLeft,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: OttosMenuSurface(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: 280, maxWidth: maxWidth),
          child: ListView(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            children: [
              for (final customer in options)
                ListTile(
                  title: Text(customer.fullName),
                  subtitle: Text(customer.contactLine),
                  onTap: () => onSelected(customer),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
