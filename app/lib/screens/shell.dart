import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../session.dart';
import '../widgets.dart';
import 'admin_screen.dart';
import 'home_screen.dart';
import 'listing_form.dart';
import 'my_screens.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.select<Session, bool>((s) => s.user?.isAdmin ?? false);
    final pages = <(String, IconData, IconData, Widget)>[
      ('Explore', Icons.storefront_outlined, Icons.storefront, const HomeScreen()),
      ('Saved', Icons.favorite_border, Icons.favorite, const SavedScreen()),
      ('My items', Icons.sell_outlined, Icons.sell, const MyListingsScreen()),
      ('Profile', Icons.person_outline, Icons.person, const ProfileScreen()),
      if (isAdmin)
        ('Admin', Icons.shield_outlined, Icons.shield, const AdminScreen()),
    ];
    final index = _index.clamp(0, pages.length - 1);
    final wide = MediaQuery.sizeOf(context).width >= 800;
    // IndexedStack keeps each tab's scroll position, search and filters.
    final body = IndexedStack(index: index, children: [for (final p in pages) p.$4]);
    void select(int i) => setState(() => _index = i);

    return Scaffold(
      body: wide
          ? Row(children: [
              NavigationRail(
                selectedIndex: index,
                onDestinationSelected: select,
                labelType: NavigationRailLabelType.all,
                leading: const Padding(padding: EdgeInsets.all(12), child: Logo(size: 48)),
                destinations: [
                  for (final p in pages)
                    NavigationRailDestination(
                        icon: Icon(p.$2), selectedIcon: Icon(p.$3), label: Text(p.$1)),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: body),
            ])
          : body,
      floatingActionButton: index == 0 || index == 2
          ? FloatingActionButton.extended(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const ListingForm())),
              icon: const Icon(Icons.add),
              label: const Text('Sell item'),
            )
          : null,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: index,
              onDestinationSelected: select,
              destinations: [
                for (final p in pages)
                  NavigationDestination(icon: Icon(p.$2), selectedIcon: Icon(p.$3), label: p.$1),
              ],
            ),
    );
  }
}
