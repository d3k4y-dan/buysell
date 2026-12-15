import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:provider/provider.dart';

import '../location.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';

const _riyadh = LatLng(24.7136, 46.6753);

/// Full-screen OpenStreetMap (free, no API key). Tap to drop a pin, search a place, or use
/// the device location. Returns the chosen point, or null if the user goes back.
class LocationPicker extends StatefulWidget {
  const LocationPicker({super.key, this.initial});
  final Coordinates? initial;

  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  final _map = MapController();
  final _search = TextEditingController();
  late LatLng? _pin = widget.initial == null
      ? null
      : LatLng(widget.initial!.latitude, widget.initial!.longitude);
  List<dynamic> _results = [];
  bool _searching = false;
  bool _locating = false;
  bool _ready = false;
  String? _tileProblem;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _moveTo(LatLng point, double zoom) {
    // The controller only works after the map has been laid out.
    if (_ready) _map.move(point, zoom);
  }

  void _select(LatLng point, {double? zoom}) {
    setState(() {
      _pin = point;
      _results = [];
    });
    _moveTo(point, zoom ?? (_ready ? _map.camera.zoom.clamp(15, 18) : 16));
  }

  void _zoom(double step) {
    if (!_ready) return;
    _moveTo(_map.camera.center, (_map.camera.zoom + step).clamp(3.0, 18.0));
  }

  /// Runs on submit only: the free search service does not allow search-as-you-type.
  Future<void> _find() async {
    final query = _search.text.trim();
    if (query.length < 3 || _searching) {
      if (query.length < 3) showMessage(context, 'Type at least 3 characters');
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    final api = context.read<Session>().api;
    setState(() => _searching = true);
    await guard(context, () async {
      final results = await api.places(query);
      if (!mounted) return;
      setState(() => _results = results);
      if (results.isEmpty) showMessage(context, 'No places found. Try adding the city name.');
    });
    if (mounted) setState(() => _searching = false);
  }

  Future<void> _locate() async {
    if (_locating) return;
    setState(() => _locating = true);
    final found = await currentLocation(context);
    if (!mounted) return;
    setState(() => _locating = false);
    if (found != null) _select(LatLng(found.latitude, found.longitude), zoom: 16);
  }

  void _tileFailed() {
    if (_tileProblem != null || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _tileProblem =
            'Map images could not load. Check your internet connection. You can still search or use your current location.');
      }
    });
  }

  static const _spinner =
      SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Choose the location')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _find(),
            decoration: InputDecoration(
              hintText: 'Search a place, then press enter',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searching
                  ? const Padding(padding: EdgeInsets.all(14), child: _spinner)
                  : IconButton(tooltip: 'Search', icon: const Icon(Icons.arrow_forward), onPressed: _find),
            ),
          ),
        ),
        Expanded(
          child: ClipRect(
            child: Stack(children: [
              FlutterMap(
                mapController: _map,
                options: MapOptions(
                  initialCenter: _pin ?? _riyadh,
                  initialZoom: _pin == null ? 11 : 16,
                  minZoom: 3,
                  maxZoom: 18,
                  interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
                  onMapReady: () => _ready = true,
                  onTap: (_, point) => _select(point),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.buysell.buysell',
                    maxNativeZoom: 19,
                    errorTileCallback: (tile, error, stackTrace) {
                      debugPrint('Map tile failed: $error');
                      _tileFailed();
                    },
                  ),
                  if (_pin != null)
                    MarkerLayer(markers: [
                      Marker(
                        point: _pin!,
                        width: 48,
                        height: 48,
                        alignment: Alignment.topCenter, // the pin's tip sits on the point
                        child: const Icon(Icons.location_on, size: 48, color: Brand.coral),
                      ),
                    ]),
                  const SimpleAttributionWidget(source: Text('OpenStreetMap contributors')),
                ],
              ),
              Positioned(
                right: 12,
                top: 12,
                child: Column(children: [
                  IconButton.filled(
                      tooltip: 'Use my current location',
                      onPressed: _locate,
                      icon: _locating ? _spinner : const Icon(Icons.my_location)),
                  const SizedBox(height: 6),
                  IconButton.filled(
                      tooltip: 'Zoom in', onPressed: () => _zoom(1), icon: const Icon(Icons.add)),
                  const SizedBox(height: 6),
                  IconButton.filled(
                      tooltip: 'Zoom out', onPressed: () => _zoom(-1), icon: const Icon(Icons.remove)),
                ]),
              ),
              if (_tileProblem != null)
                Positioned(
                  left: 12,
                  right: 64,
                  bottom: 28,
                  child: Material(
                    color: theme.colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(_tileProblem!,
                          style: TextStyle(color: theme.colorScheme.onErrorContainer)),
                    ),
                  ),
                ),
              if (_results.isNotEmpty)
                Positioned(
                  left: 12,
                  right: 12,
                  top: 0,
                  child: Card(
                    elevation: 8,
                    clipBehavior: Clip.antiAlias,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 280),
                      child: ListView(shrinkWrap: true, padding: EdgeInsets.zero, children: [
                        for (final place in _results)
                          ListTile(
                            leading: const Icon(Icons.place, color: Brand.coral),
                            title: Text(place['name'], maxLines: 2, overflow: TextOverflow.ellipsis),
                            onTap: () => _select(
                              LatLng((place['latitude'] as num).toDouble(),
                                  (place['longitude'] as num).toDouble()),
                              zoom: 16,
                            ),
                          ),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: _pin == null
                ? null
                : () => Navigator.pop<Coordinates>(
                    context, (latitude: _pin!.latitude, longitude: _pin!.longitude)),
            icon: const Icon(Icons.check),
            label: Text(_pin == null ? 'Tap the map to drop a pin' : 'Use this location'),
          ),
        ),
      ),
    );
  }
}
