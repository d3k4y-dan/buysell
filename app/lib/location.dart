import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import 'widgets.dart';

typedef Coordinates = ({double latitude, double longitude});

/// Returns the device's position, or null after telling the user why it is unavailable.
Future<Coordinates?> currentLocation(BuildContext context) async {
  void explain(String message) {
    if (context.mounted) showMessage(context, message);
  }

  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      explain('Turn on location services, then try again');
      return null;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      explain('Allow location access for BuySell in your device settings');
      return null;
    }
    const limit = Duration(seconds: 20);
    final position = await Geolocator.getCurrentPosition(
      locationSettings: defaultTargetPlatform == TargetPlatform.android
          // Android's own location service rather than Google Play services.
          ? AndroidSettings(forceLocationManager: true, timeLimit: limit)
          : const LocationSettings(timeLimit: limit),
    );
    return (latitude: position.latitude, longitude: position.longitude);
  } catch (e) {
    debugPrint('Location failed: $e');
    explain('Could not get your location. Please try again.');
    return null;
  }
}

/// Google Maps links need no API key. They open the app if installed, otherwise the browser.
Future<void> _openGoogleMaps(
    BuildContext context, String path, Map<String, String> query) async {
  final opened = await launchUrl(Uri.https('www.google.com', path, query),
      mode: LaunchMode.externalApplication);
  if (!opened && context.mounted) showMessage(context, 'Could not open Google Maps');
}

Future<void> showOnMap(BuildContext context, double latitude, double longitude) =>
    _openGoogleMaps(context, '/maps/search/', {'api': '1', 'query': '$latitude,$longitude'});

Future<void> directionsTo(BuildContext context, double latitude, double longitude) =>
    _openGoogleMaps(context, '/maps/dir/', {'api': '1', 'destination': '$latitude,$longitude'});
