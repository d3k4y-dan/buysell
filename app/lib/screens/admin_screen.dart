import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../models.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';
import 'detail_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  Map<String, dynamic> _stats = {};
  List<dynamic> _reports = [];
  String _q = '';
  int _version = 0;
  Timer? _debounce;

  Api get _api => context.read<Session>().api;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _refresh() => guard(context, () async {
        final stats = await _api.stats();
        final reports = await _api.reports();
        if (mounted) {
          setState(() {
            _stats = stats;
            _reports = reports;
          });
        }
      });

  Future<void> _act(Future<void> Function() action) async {
    final session = context.read<Session>();
    if (!await guard(context, action) || !mounted) return;
    setState(() => _version++);
    session.listingsChanged();
    await _refresh();
  }

  void _search(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _q = v.trim());
    });
  }

  Future<void> _view(int id) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(id)));
  }

  Widget _stat(String label, String key, Color color) => Expanded(
        child: Container(
          margin: const EdgeInsets.all(4),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: color,
            boxShadow: cardShadow(context, color),
          ),
          child: Column(children: [
            Text('${_stats[key] ?? '–'}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white)),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
          ]),
        ),
      );

  Widget _userTile(BuildContext context, AppUser u, VoidCallback reload) => ListTile(
        leading: CircleAvatar(child: Text(u.fullName.characters.first.toUpperCase())),
        title: Text(u.fullName),
        subtitle: Text('${u.email}\n${u.phone}${u.city?.isNotEmpty == true ? ' · ${u.city}' : ''}'),
        isThreeLine: true,
        trailing: u.isAdmin
            ? const Chip(label: Text('Admin'))
            : TextButton(
                onPressed: () async {
                  if (!u.blocked &&
                      !await confirm(
                          context, 'Block ${u.fullName} and remove their live posts?', 'Block')) {
                    return;
                  }
                  await _act(() => _api.setBlocked(u.id, !u.blocked));
                },
                child: Text(u.blocked ? 'Unblock' : 'Block'),
              ),
      );

  Widget _postTile(BuildContext context, Listing l, VoidCallback reload) => ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox.square(
              dimension: 52,
              child: ListingPhoto(l.images.isEmpty ? null : l.images.first.url)),
        ),
        title: Text(l.name),
        subtitle: Text('${l.priceText} · ${l.sellerName} · ${l.status}'),
        onTap: () => _view(l.id),
        trailing: PopupMenuButton<String>(
          onSelected: (action) async {
            switch (action) {
              case 'feature':
                await _act(() => _api.setFeatured(l.id, !l.featured));
              case 'remove':
                await _act(() => _api.setRemoved(l.id, l.status != 'REMOVED'));
              case 'delete':
                if (await confirm(context, 'Delete "${l.name}" permanently?', 'Delete')) {
                  await _act(() => _api.deleteListing(l.id));
                }
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(value: 'feature', child: Text(l.featured ? 'Unfeature' : 'Feature')),
            PopupMenuItem(value: 'remove', child: Text(l.status == 'REMOVED' ? 'Restore' : 'Remove')),
            const PopupMenuItem(value: 'delete', child: Text('Delete permanently')),
          ],
        ),
      );

  Widget _searchable(String hint, Widget list) => Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextFormField(
            initialValue: _q,
            onChanged: _search,
            decoration: InputDecoration(hintText: hint, prefixIcon: const Icon(Icons.search)),
          ),
        ),
        Expanded(child: list),
      ]);

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin'),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh),
              onPressed: () {
                setState(() => _version++);
                _refresh();
              },
            ),
          ],
          bottom: TabBar(tabs: [
            const Tab(text: 'Users'),
            const Tab(text: 'Posts'),
            Tab(text: 'Reports (${_reports.length})'),
          ]),
        ),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(children: [
              _stat('Users', 'users', Brand.violet),
              _stat('Live', 'active', Brand.green),
              _stat('Sold', 'sold', const Color(0xFF2563EB)),
              _stat('Reports', 'openReports', Brand.coral),
            ]),
          ),
          Expanded(
            child: TabBarView(children: [
              _searchable(
                'Search name or email',
                PagedView<AppUser>(
                  key: ValueKey('u$_q$_version'),
                  emptyText: 'No users found',
                  load: (page) => _api.adminUsers(_q, page),
                  itemBuilder: _userTile,
                ),
              ),
              _searchable(
                'Search posts',
                PagedView<Listing>(
                  key: ValueKey('p$_q$_version'),
                  emptyText: 'No posts found',
                  load: (page) => _api.adminListings(_q, page),
                  itemBuilder: _postTile,
                ),
              ),
              _reports.isEmpty
                  ? const EmptyState(icon: Icons.verified_outlined, title: 'No open reports')
                  : ListView(children: [
                      for (final r in _reports)
                        ListTile(
                          title: Text(r['listingName']),
                          subtitle: Text('${r['reason']}\nReported by ${r['reporter']}'),
                          isThreeLine: true,
                          onTap: () => _view(r['listingId']),
                          trailing: Wrap(children: [
                            IconButton(
                              tooltip: 'Remove post',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _act(() async {
                                await _api.setRemoved(r['listingId'], true);
                                await _api.resolveReport(r['id']);
                              }),
                            ),
                            IconButton(
                              tooltip: 'Dismiss',
                              icon: const Icon(Icons.check),
                              onPressed: () => _act(() => _api.resolveReport(r['id'])),
                            ),
                          ]),
                        ),
                    ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
