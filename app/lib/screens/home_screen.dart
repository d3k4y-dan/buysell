import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../category_chip.dart';
import '../models.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Category> _categories = [];
  String _q = '';
  int? _categoryId;
  String? _condition;
  String _city = '';
  String _min = '';
  String _max = '';
  String _sort = 'newest';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final result = await context.read<Session>().api.categories();
      if (mounted) setState(() => _categories = result);
    } on ApiError {
      // The listing grid shows the connection error and offers a retry.
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _filters() async {
    var condition = _condition;
    var sort = _sort;
    var city = _city, min = _min, max = _max;
    final apply = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Refine', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final s in const {
                    'newest': 'Newest',
                    'price_asc': 'Price: low to high',
                    'price_desc': 'Price: high to low',
                  }.entries)
                    ChoiceChip(
                      label: Text(s.value),
                      selected: sort == s.key,
                      onSelected: (_) => setSheet(() => sort = s.key),
                    ),
                ]),
                const Divider(height: 32),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final c in conditions.entries)
                    ChoiceChip(
                      label: Text(c.value),
                      selected: condition == c.key,
                      onSelected: (on) => setSheet(() => condition = on ? c.key : null),
                    ),
                ]),
                const SizedBox(height: 16),
                TextFormField(
                  initialValue: city,
                  onChanged: (v) => city = v,
                  decoration: const InputDecoration(labelText: 'City'),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: min,
                      onChanged: (v) => min = v,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Min SAR'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      initialValue: max,
                      onChanged: (v) => max = v,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Max SAR'),
                    ),
                  ),
                ]),
                const SizedBox(height: 16),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true), child: const Text('Show results')),
                TextButton(
                  onPressed: () {
                    condition = null;
                    sort = 'newest';
                    city = min = max = '';
                    Navigator.pop(context, true);
                  },
                  child: const Text('Clear filters'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (apply != true || !mounted) return;
    String number(String v) => double.tryParse(v.trim()) == null ? '' : v.trim();
    setState(() {
      _condition = condition;
      _sort = sort;
      _city = city.trim();
      _min = number(min);
      _max = number(max);
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final query = <String, String?>{
      'q': _q,
      'categoryId': _categoryId?.toString(),
      'condition': _condition,
      'city': _city,
      'minPrice': _min,
      'maxPrice': _max,
      'sort': _sort,
    };
    return SafeArea(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF0B7A52), Color(0xFF5B21B6)]),
            borderRadius: BorderRadius.circular(24),
            boxShadow: cardShadow(context),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Discover',
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(color: Colors.white)),
            const Text('Buy and sell near you',
                style: TextStyle(color: Brand.yellow, fontWeight: FontWeight.w700)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Expanded(
              child: TextField(
                decoration: const InputDecoration(
                    hintText: 'Search items or brands', prefixIcon: Icon(Icons.search)),
                onChanged: (v) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 400), () {
                    if (mounted) setState(() => _q = v.trim());
                  });
                },
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
                tooltip: 'Filters', onPressed: _filters, icon: const Icon(Icons.tune)),
          ]),
        ),
        SizedBox(
          height: 60,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            children: [
              for (final c in <(int?, String)>[
                (null, 'All'),
                for (final c in _categories) (c.id, c.name),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: CategoryChip(
                    c.$2,
                    selected: _categoryId == c.$1,
                    onTap: () => setState(() => _categoryId = c.$1),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: PagedView<Listing>(
            key: ValueKey('$query-${session.revision}'),
            grid: true,
            emptyText: 'Nothing here yet. Be the first to list an item.',
            load: (page) {
              if (_categories.isEmpty) _loadCategories();
              return session.api.listings({...query, 'page': '$page'});
            },
            itemBuilder: (context, item, reload) => ListingCard(item, onChanged: reload),
          ),
        ),
      ]),
    );
  }
}
