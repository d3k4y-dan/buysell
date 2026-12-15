import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'api.dart';
import 'models.dart';
import 'screens/detail_screen.dart';
import 'session.dart';
import 'theme.dart';

class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 64});
  final double size;

  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/logo/logo.png', width: size, height: size, semanticLabel: 'BuySell');
}

/// Keeps forms and text comfortable to read on wide macOS windows.
class Narrow extends StatelessWidget {
  const Narrow({super.key, required this.child, this.width = 620});
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: width), child: child),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.action});
  final IconData icon;
  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.secondary),
            const SizedBox(height: 16),
            Text(title, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ]),
        ),
      );
}

void showMessage(BuildContext context, Object message) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$message')));

/// Runs a server action and shows its error, if any. Returns true on success.
Future<bool> guard(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
    return true;
  } on ApiError catch (e) {
    if (context.mounted) showMessage(context, e.message);
    return false;
  }
}

Future<bool> confirm(BuildContext context, String title, String action) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
        ],
      ),
    ) ??
    false;

/// Infinite-scrolling, pull-to-refresh list or grid. Give it a new key to reload from the start.
class PagedView<T> extends StatefulWidget {
  const PagedView({
    super.key,
    required this.load,
    required this.itemBuilder,
    required this.emptyText,
    this.grid = false,
  });

  final Future<Paged<T>> Function(int page) load;
  final Widget Function(BuildContext context, T item, VoidCallback reload) itemBuilder;
  final String emptyText;
  final bool grid;

  @override
  State<PagedView<T>> createState() => _PagedViewState<T>();
}

class _PagedViewState<T> extends State<PagedView<T>> {
  final _items = <T>[];
  int _page = 0;
  int _generation = 0;
  bool _hasMore = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _next();
  }

  Future<void> _reload() {
    _generation++;
    _page = 0;
    _hasMore = true;
    _busy = false;
    if (mounted) setState(() => _error = null);
    return _next(replace: true);
  }

  Future<void> _next({bool replace = false}) async {
    if (_busy || !_hasMore) return;
    _busy = true;
    final generation = _generation;
    try {
      final result = await widget.load(_page);
      if (!mounted || generation != _generation) return;
      setState(() {
        if (replace) _items.clear();
        _items.addAll(result.items);
        _hasMore = result.hasMore;
        _page++;
        _error = null;
        _busy = false;
      });
    } on ApiError catch (e) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = e.message;
        _busy = false;
      });
    }
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.extentAfter < 500 && _error == null) _next();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) {
      if (_error != null) {
        return EmptyState(
          icon: Icons.cloud_off_outlined,
          title: _error!,
          action: FilledButton(onPressed: _reload, child: const Text('Try again')),
        );
      }
      if (_hasMore) return const Center(child: CircularProgressIndicator());
      return EmptyState(
        icon: Icons.inventory_2_outlined,
        title: widget.emptyText,
        action: TextButton(onPressed: _reload, child: const Text('Refresh')),
      );
    }
    // A short first page may not fill a large window, so fetch more until it can scroll.
    if (_hasMore && !_busy && _error == null && _items.length < 40) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _next());
    }
    const padding = EdgeInsets.fromLTRB(16, 8, 16, 96);
    Widget item(BuildContext context, int i) => widget.itemBuilder(context, _items[i], _reload);
    return RefreshIndicator(
      onRefresh: _reload,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: widget.grid
            ? GridView.builder(
                padding: padding,
                physics: const AlwaysScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 260,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 0.68,
                ),
                itemCount: _items.length,
                itemBuilder: item,
              )
            : ListView.builder(
                padding: padding,
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: _items.length,
                itemBuilder: item,
              ),
      ),
    );
  }
}

class ListingPhoto extends StatelessWidget {
  const ListingPhoto(this.url, {super.key, this.fit = BoxFit.cover});
  final String? url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: scheme.primaryContainer,
      child: Center(child: Icon(Icons.image_outlined, size: 32, color: scheme.onPrimaryContainer)),
    );
    if (url == null) return placeholder;
    return Image.network(Api.imageUrl(url!), fit: fit, errorBuilder: (_, __, ___) => placeholder);
  }
}

class ListingCard extends StatelessWidget {
  const ListingCard(this.listing, {super.key, required this.onChanged});
  final Listing listing;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final badge = listing.status != 'ACTIVE'
        ? listing.status
        : listing.featured
            ? 'FEATURED'
            : null;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: listing.featured ? Brand.yellow : theme.colorScheme.outlineVariant,
          width: listing.featured ? 2 : 1,
        ),
        boxShadow: cardShadow(context, listing.featured ? Brand.yellow : null),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () async {
            await Navigator.push(
                context, MaterialPageRoute(builder: (_) => DetailScreen(listing.id)));
            if (context.mounted) onChanged();
          },
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: Stack(fit: StackFit.expand, children: [
                ListingPhoto(listing.images.isEmpty ? null : listing.images.first.url),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: CircleAvatar(
                    radius: 15,
                    backgroundColor: categoryStyle(listing.category).$1,
                    child: Icon(categoryStyle(listing.category).$2,
                        size: 16, color: Colors.white, semanticLabel: listing.category),
                  ),
                ),
                if (badge != null)
                  Positioned(
                    left: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: badge == 'FEATURED' ? Brand.yellow : Brand.ink,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(badge,
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                              color: badge == 'FEATURED' ? Brand.ink : Colors.white)),
                    ),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(listing.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(listing.priceText,
                    style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800, color: dark ? Brand.yellow : Brand.green)),
                const SizedBox(height: 4),
                Text('${conditions[listing.condition]} · ${listing.city}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class ThemePicker extends StatelessWidget {
  const ThemePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    return SegmentedButton<ThemeMode>(
      segments: const [
        ButtonSegment(value: ThemeMode.system, label: Text('Auto')),
        ButtonSegment(value: ThemeMode.light, label: Text('Light')),
        ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
      ],
      selected: {session.themeMode},
      onSelectionChanged: (s) => session.setTheme(s.first),
    );
  }
}
