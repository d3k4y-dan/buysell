import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../location.dart';
import '../models.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';
import 'auth_screen.dart';
import 'map_screen.dart';

const _maxImages = 6;

class ListingForm extends StatefulWidget {
  const ListingForm({super.key, this.existing});
  final Listing? existing;

  @override
  State<ListingForm> createState() => _ListingFormState();
}

class _ListingFormState extends State<ListingForm> {
  final _form = GlobalKey<FormState>();
  final _text = <String, TextEditingController>{};
  final _newPhotos = <XFile>[];
  late final List<ListingImage> _oldPhotos = [...?widget.existing?.images];
  final _removedPhotos = <int>[];
  List<Category> _categories = [];
  int? _categoryId;
  Coordinates? _location;
  String _condition = 'GOOD';
  bool _negotiable = false;
  bool _whatsapp = true;
  bool _busy = false;
  int? _savedId;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final user = context.read<Session>().user!;
    final initial = {
      'name': e?.name,
      'itemType': e?.itemType,
      'brand': e?.brand,
      'usageDetails': e?.usageDetails,
      'description': e?.description,
      'price': e?.price.toStringAsFixed(2),
      'city': e?.city ?? user.city,
      'contactPhone': e?.contactPhone ?? user.phone,
      'contactEmail': e == null ? user.email : e.contactEmail,
    };
    initial.forEach((k, v) => _text[k] = TextEditingController(text: v ?? ''));
    _savedId = e?.id;
    _categoryId = e?.categoryId;
    final lat = e?.latitude, lng = e?.longitude;
    if (lat != null && lng != null) _location = (latitude: lat, longitude: lng);
    _condition = e?.condition ?? 'GOOD';
    _negotiable = e?.negotiable ?? false;
    _whatsapp = e?.whatsapp ?? true;
    _loadCategories();
  }

  Future<void> _loadCategories() => guard(context, () async {
        final result = await context.read<Session>().api.categories();
        if (mounted) setState(() => _categories = result);
      });

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick() async {
    if (_maxImages - _oldPhotos.length - _newPhotos.length <= 0) return;
    final picker = ImagePicker();
    var source = ImageSource.gallery;
    // macOS has no camera support in image_picker, so it goes straight to the file chooser.
    if (picker.supportsImageSource(ImageSource.camera)) {
      final choice = await showModalBottomSheet<ImageSource>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: const Icon(Icons.photo_camera, color: Brand.coral),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Brand.violet),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ]),
        ),
      );
      if (choice == null) return;
      source = choice;
    }
    try {
      final List<XFile> picked;
      if (source == ImageSource.camera) {
        final photo = await picker.pickImage(source: source, maxWidth: 1600, imageQuality: 85);
        picked = [if (photo != null) photo];
      } else {
        picked = await picker.pickMultiImage(maxWidth: 1600, imageQuality: 85);
      }
      final room = _maxImages - _oldPhotos.length - _newPhotos.length;
      if (mounted) setState(() => _newPhotos.addAll(picked.take(room)));
    } on PlatformException {
      if (mounted) {
        showMessage(context, 'Could not open the camera or photos. Check the app permissions.');
      }
    }
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final session = context.read<Session>();
    final api = session.api;
    String value(String k) => _text[k]!.text.trim();
    setState(() => _busy = true);
    final ok = await guard(context, () async {
      final saved = await api.saveListing(_savedId, {
        'categoryId': _categoryId,
        'condition': _condition,
        'negotiable': _negotiable,
        'whatsapp': _whatsapp,
        'latitude': _location?.latitude,
        'longitude': _location?.longitude,
        for (final k in _text.keys) k: value(k).isEmpty ? null : value(k),
      });
      // Remembered so that retrying after a failed upload does not create a duplicate.
      _savedId = saved.id;
      while (_removedPhotos.isNotEmpty) {
        await api.deleteImage(saved.id, _removedPhotos.first);
        _removedPhotos.removeAt(0);
      }
      while (_newPhotos.isNotEmpty) {
        final photo = _newPhotos.first;
        await api.addImage(saved.id, await photo.readAsBytes(), photo.name);
        _newPhotos.removeAt(0);
      }
    });
    if (_savedId != null) session.listingsChanged();
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.pop(context);
  }

  Future<void> _pickLocation() async {
    final point = await Navigator.push<Coordinates>(
        context, MaterialPageRoute(builder: (_) => LocationPicker(initial: _location)));
    if (point != null && mounted) setState(() => _location = point);
  }

  Widget _field(String key, String label,
          {bool optional = false,
          int lines = 1,
          int? max,
          String? Function(String?)? validator,
          TextInputType? keyboard}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: _text[key],
          maxLines: lines,
          maxLength: max,
          keyboardType: keyboard,
          validator: validator ?? (optional ? null : requiredRule),
          decoration: InputDecoration(labelText: label, counterText: ''),
        ),
      );

  Widget _thumb(Widget image, VoidCallback onRemove) => SizedBox(
        width: 96,
        height: 96,
        child: Stack(fit: StackFit.expand, children: [
          ClipRRect(borderRadius: BorderRadius.circular(16), child: image),
          Positioned(
            right: 0,
            top: 0,
            child: IconButton.filledTonal(
              tooltip: 'Remove photo',
              iconSize: 16,
              visualDensity: VisualDensity.compact,
              onPressed: _busy ? null : onRemove,
              icon: const Icon(Icons.close),
            ),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final knownCategory = _categories.any((c) => c.id == _categoryId);
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'Sell an item' : 'Edit listing')),
      body: Narrow(
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Wrap(spacing: 10, runSpacing: 10, children: [
                for (final image in _oldPhotos)
                  _thumb(
                      ListingPhoto(image.url),
                      () => setState(() {
                            _oldPhotos.remove(image);
                            _removedPhotos.add(image.id);
                          })),
                for (final photo in _newPhotos)
                  _thumb(
                    FutureBuilder(
                      key: ValueKey(photo.path),
                      future: photo.readAsBytes(),
                      builder: (_, s) => s.hasData
                          ? Image.memory(s.data!, fit: BoxFit.cover)
                          : const ListingPhoto(null),
                    ),
                    () => setState(() => _newPhotos.remove(photo)),
                  ),
                if (_oldPhotos.length + _newPhotos.length < _maxImages)
                  SizedBox(
                    width: 96,
                    height: 96,
                    child: OutlinedButton(
                      onPressed: _busy ? null : _pick,
                      child: const Icon(Icons.add_a_photo_outlined, semanticLabel: 'Add photos'),
                    ),
                  ),
              ]),
              const SizedBox(height: 20),
              _field('name', 'Item name', max: 120),
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: DropdownButtonFormField<int>(
                  dropdownColor: menuColor(context),
                  borderRadius: BorderRadius.circular(16),
                  elevation: 12,
                  isExpanded: true,
                  key: ValueKey(knownCategory),
                  initialValue: knownCategory ? _categoryId : null,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    for (final c in _categories)
                      DropdownMenuItem(
                        value: c.id,
                        child: Row(children: [
                          Icon(categoryStyle(c.name).$2, color: categoryStyle(c.name).$1, size: 20),
                          const SizedBox(width: 12),
                          Text(c.name),
                        ]),
                      ),
                  ],
                  onChanged: (v) => _categoryId = v,
                  validator: (v) => v == null ? 'Choose a category' : null,
                ),
              ),
              if (_categories.isEmpty)
                TextButton(onPressed: _loadCategories, child: const Text('Reload categories')),
              _field('itemType', 'Type (e.g. Laptop, Sofa)', max: 60),
              _field('brand', 'Brand', optional: true, max: 60),
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: DropdownButtonFormField<String>(
                  dropdownColor: menuColor(context),
                  borderRadius: BorderRadius.circular(16),
                  elevation: 12,
                  isExpanded: true,
                  initialValue: _condition,
                  decoration: const InputDecoration(labelText: 'Condition'),
                  items: [
                    for (final c in conditions.entries)
                      DropdownMenuItem(value: c.key, child: Text(c.value)),
                  ],
                  onChanged: (v) => _condition = v!,
                ),
              ),
              _field('usageDetails', 'Usage (e.g. used 8 months)', optional: true, max: 200),
              _field('price', 'Price (SAR)',
                  keyboard: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) => RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(v?.trim() ?? '')
                      ? null
                      : 'Enter a price such as 250 or 99.50'),
              SwitchListTile(
                title: const Text('Price is negotiable'),
                value: _negotiable,
                onChanged: (v) => setState(() => _negotiable = v),
              ),
              _field('description', 'Description', optional: true, lines: 4, max: 2000),
              const SizedBox(height: 8),
              Text('Contact details', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 14),
              _field('city', 'City', max: 80),
              Card(
                margin: const EdgeInsets.only(bottom: 14),
                child: ListTile(
                  leading: const Icon(Icons.location_on, color: Brand.coral),
                  title: Text(_location == null ? 'Choose location on map (optional)' : 'Location chosen'),
                  subtitle: Text(_location == null
                      ? 'Buyers can get directions. A public meeting spot is safest.'
                      : '${_location!.latitude.toStringAsFixed(5)}, '
                          '${_location!.longitude.toStringAsFixed(5)} · tap to change'),
                  trailing: _location == null
                      ? const Icon(Icons.chevron_right)
                      : IconButton(
                          tooltip: 'Remove location',
                          icon: const Icon(Icons.close),
                          onPressed: _busy ? null : () => setState(() => _location = null),
                        ),
                  onTap: _busy ? null : _pickLocation,
                ),
              ),
              _field('contactPhone', 'Phone with country code',
                  validator: phoneRule, keyboard: TextInputType.phone),
              SwitchListTile(
                title: const Text('This number is on WhatsApp'),
                value: _whatsapp,
                onChanged: (v) => setState(() => _whatsapp = v),
              ),
              _field('contactEmail', 'Email (optional)',
                  validator: (v) => (v?.trim().isEmpty ?? true) ? null : emailRule(v),
                  keyboard: TextInputType.emailAddress),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: Text(_busy
                    ? 'Saving…'
                    : widget.existing == null
                        ? 'Publish listing'
                        : 'Save changes'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
