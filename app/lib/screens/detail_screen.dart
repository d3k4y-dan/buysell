import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../location.dart';
import '../models.dart';
import '../session.dart';
import '../widgets.dart';
import 'listing_form.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen(this.id, {super.key});
  final int id;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  Listing? _item;
  String? _error;
  int _photo = 0;

  Api get _api => context.read<Session>().api;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final item = await _api.listing(widget.id);
      if (mounted) {
        setState(() {
          _item = item;
          _photo = 0;
          _error = null;
        });
      }
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _open(Uri uri) async {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) showMessage(context, 'No app on this device can open that');
  }

  void _zoom(String url) => showDialog<void>(
        context: context,
        builder: (context) => Dialog.fullscreen(
          backgroundColor: Colors.black,
          child: SafeArea(
            child: Stack(children: [
              Positioned.fill(
                child: InteractiveViewer(
                    maxScale: 5, child: ListingPhoto(url, fit: BoxFit.contain)),
              ),
              Positioned(
                right: 12,
                top: 12,
                child: IconButton.filled(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close)),
              ),
            ]),
          ),
        ),
      );

  Future<void> _report() async {
    var reason = '';
    final send = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report this listing'),
        content: TextField(
          autofocus: true,
          maxLength: 500,
          maxLines: 3,
          onChanged: (v) => reason = v,
          decoration: const InputDecoration(hintText: 'What is wrong with it?'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Send')),
        ],
      ),
    );
    if (send != true || reason.trim().isEmpty || !mounted) return;
    if (await guard(context, () => _api.report(widget.id, reason)) && mounted) {
      showMessage(context, 'Thank you. An admin will review it.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    if (item == null) {
      return Scaffold(
        appBar: AppBar(),
        body: _error == null
            ? const Center(child: CircularProgressIndicator())
            : EmptyState(icon: Icons.error_outline, title: _error!),
      );
    }
    final session = context.watch<Session>();
    final theme = Theme.of(context);
    final mine = item.sellerId == session.user?.id;
    final phone = item.contactPhone;
    final details = <String, String?>{
      'Category': item.category,
      'Type': item.itemType,
      'Brand': item.brand,
      'Condition': conditions[item.condition],
      'Usage': item.usageDetails,
      'City': item.city,
      'Seller': item.sellerName,
      'Views': '${item.views}',
    };

    return Scaffold(
      appBar: AppBar(actions: [
        IconButton(
          tooltip: item.favorite ? 'Remove from saved' : 'Save',
          icon: Icon(item.favorite ? Icons.favorite : Icons.favorite_border,
              color: item.favorite ? Colors.redAccent : null),
          onPressed: () async {
            final value = !item.favorite;
            if (await guard(context, () => _api.setFavorite(item.id, value)) && mounted) {
              setState(() => item.favorite = value);
              session.listingsChanged();
            }
          },
        ),
        if (!mine)
          IconButton(tooltip: 'Report', icon: const Icon(Icons.flag_outlined), onPressed: _report),
      ]),
      body: Narrow(
        width: 760,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: item.images.isEmpty
                  ? const ListingPhoto(null)
                  : PageView(
                      onPageChanged: (i) => setState(() => _photo = i),
                      children: [
                        for (final image in item.images)
                          GestureDetector(
                            onTap: () => _zoom(image.url),
                            child: ListingPhoto(image.url, fit: BoxFit.contain),
                          ),
                      ],
                    ),
            ),
          ),
          if (item.images.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                  '${_photo + 1} of ${item.images.length} · swipe for more, tap to zoom',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall),
            ),
          const SizedBox(height: 20),
          Text(item.name, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 6),
          Text('${item.priceText}${item.negotiable ? '  ·  Negotiable' : ''}',
              style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.secondary)),
          if (item.status != 'ACTIVE') ...[
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerLeft, child: Chip(label: Text(item.status))),
          ],
          const Divider(height: 36),
          for (final d in details.entries)
            if (d.value != null && d.value!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: 110, child: Text(d.key, style: theme.textTheme.bodySmall)),
                  Expanded(child: Text(d.value!)),
                ]),
              ),
          if (item.description?.isNotEmpty ?? false) ...[
            const Divider(height: 36),
            Text(item.description!, style: const TextStyle(height: 1.6)),
          ],
          if (item.latitude != null && item.longitude != null) ...[
            const SizedBox(height: 24),
            FilledButton.icon(
              icon: const Icon(Icons.directions),
              label: const Text('Get directions'),
              onPressed: () => directionsTo(context, item.latitude!, item.longitude!),
            ),
          ],
          const SizedBox(height: 28),
          if (mine) ...[
            FilledButton.icon(
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit listing'),
              onPressed: () async {
                await Navigator.push(
                    context, MaterialPageRoute(builder: (_) => ListingForm(existing: item)));
                if (mounted) await _load();
              },
            ),
            const SizedBox(height: 10),
            if (item.status != 'REMOVED')
              OutlinedButton(
                onPressed: () async {
                  if (await guard(
                          context, () => _api.setSold(item.id, item.status != 'SOLD')) &&
                      mounted) {
                    session.listingsChanged();
                    await _load();
                  }
                },
                child: Text(item.status == 'SOLD' ? 'Mark as available' : 'Mark as sold'),
              ),
            TextButton(
              onPressed: () async {
                if (!await confirm(context, 'Delete this listing permanently?', 'Delete')) return;
                if (!context.mounted) return;
                if (await guard(context, () => _api.deleteListing(item.id)) && context.mounted) {
                  Navigator.pop(context);
                  session.listingsChanged();
                }
              },
              child: const Text('Delete listing'),
            ),
          ] else ...[
            FilledButton.icon(
              icon: const Icon(Icons.call),
              label: Text('Call $phone'),
              onPressed: () => _open(Uri(scheme: 'tel', path: phone)),
            ),
            if (item.whatsapp) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                icon: const Icon(Icons.chat_outlined),
                label: const Text('WhatsApp'),
                onPressed: () => _open(Uri.https('wa.me', '/${phone.replaceAll('+', '')}',
                    {'text': 'Hi, is "${item.name}" still available on BuySell?'})),
              ),
            ],
            if (item.contactEmail?.isNotEmpty ?? false) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                icon: const Icon(Icons.mail_outline),
                label: const Text('Email seller'),
                onPressed: () => _open(Uri(scheme: 'mailto', path: item.contactEmail)),
              ),
            ],
          ],
          const SizedBox(height: 32),
        ]),
      ),
    );
  }
}
