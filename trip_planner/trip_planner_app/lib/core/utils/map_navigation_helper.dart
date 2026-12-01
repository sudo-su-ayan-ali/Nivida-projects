import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Helper for Option C Hybrid Navigation:
/// Redirects to the native Google Maps app (or universal web fallback)
/// for turn-by-turn driving directions to destination coordinates.
class MapNavigationHelper {
  const MapNavigationHelper._();

  static Future<void> launchGoogleMaps(
    BuildContext context, {
    required double latitude,
    required double longitude,
    String? destinationLabel,
  }) async {
    final universalGoogleMapsUri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude&travelmode=driving',
    );

    if (!kIsWeb) {
      final nativeNavUri = Uri.parse(
        'google.navigation:q=$latitude,$longitude&mode=d',
      );
      try {
        if (await launchUrl(nativeNavUri, mode: LaunchMode.externalApplication)) {
          return;
        }
      } catch (_) {}

      final geoUri = Uri.parse(
        'geo:$latitude,$longitude?q=$latitude,$longitude(${Uri.encodeComponent(destinationLabel ?? "Destination")})',
      );
      try {
        if (await launchUrl(geoUri, mode: LaunchMode.externalApplication)) {
          return;
        }
      } catch (_) {}
    }

    try {
      if (await launchUrl(
        universalGoogleMapsUri,
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {}

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not open Google Maps for ${destinationLabel ?? "destination"} ($latitude, $longitude)',
          ),
        ),
      );
    }
  }
}
