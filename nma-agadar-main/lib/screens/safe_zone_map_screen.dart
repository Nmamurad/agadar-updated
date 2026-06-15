import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_theme.dart';
import '../services/location_service.dart';

class SafeZoneMapScreen extends StatefulWidget {
  final List<Map<String, dynamic>> zones;

  const SafeZoneMapScreen({super.key, this.zones = const []});

  @override
  State<SafeZoneMapScreen> createState() => _SafeZoneMapScreenState();
}

class _SafeZoneMapScreenState extends State<SafeZoneMapScreen> {
  final _locationService = LocationService();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Position?>(
      future: _locationService.getCurrentLocation(),
      builder: (context, snapshot) {
        final currentLocation = snapshot.data;
        final firstZone = widget.zones.isNotEmpty ? widget.zones.first : null;
        final center = LatLng(
          currentLocation?.latitude ??
              (firstZone != null
                  ? (firstZone['lat'] as num).toDouble()
                  : 36.19),
          currentLocation?.longitude ??
              (firstZone != null
                  ? (firstZone['lng'] as num).toDouble()
                  : 44.01),
        );

        final markers = <Marker>[
          if (currentLocation != null)
            Marker(
              point: LatLng(
                  currentLocation.latitude, currentLocation.longitude),
              width: 44,
              height: 44,
              child: const Icon(
                Icons.my_location,
                color: AppTheme.primaryColor,
                size: 32,
              ),
            ),
          ...widget.zones.map(
            (zone) => Marker(
              point: LatLng(
                (zone['lat'] as num).toDouble(),
                (zone['lng'] as num).toDouble(),
              ),
              width: 54,
              height: 54,
              child: _buildZoneMarker(zone),
            ),
          ),
        ];

        final polylines = currentLocation == null
            ? <Polyline>[]
            : widget.zones
                .map(
                  (zone) => Polyline(
                    points: [
                      LatLng(currentLocation.latitude,
                          currentLocation.longitude),
                      LatLng(
                        (zone['lat'] as num).toDouble(),
                        (zone['lng'] as num).toDouble(),
                      ),
                    ],
                    color: AppTheme.primaryColor.withValues(alpha: 0.25),
                    strokeWidth: 3,
                  ),
                )
                .toList();

        return ClipRRect(
          borderRadius:
              BorderRadius.circular(AppTheme.borderRadiusMedium),
          child: Stack(
            children: [
              FlutterMap(
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: 13,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.nma',
                  ),
                  if (polylines.isNotEmpty)
                    PolylineLayer(polylines: polylines),
                  MarkerLayer(markers: markers),
                ],
              ),
              Positioned(
                left: 12,
                top: 12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    child: Text(
                      snapshot.connectionState == ConnectionState.waiting
                          ? 'Locating you...'
                          : currentLocation == null
                              ? 'Using safe-zone center'
                              : 'Live location enabled',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildZoneMarker(Map<String, dynamic> zone) {
    return GestureDetector(
      onTap: () => _openDirections(
        (zone['lat'] as num).toDouble(),
        (zone['lng'] as num).toDouble(),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Icon(
              _iconForType(zone['category'] as String? ?? ''),
              color: AppTheme.primaryColor,
              size: 20,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            zone['name'] as String? ?? '',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w600,
              shadows: [Shadow(color: Colors.black87, blurRadius: 4)],
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'Hospital':
        return Icons.local_hospital;
      case 'Police':
        return Icons.security;
      case 'Fire':
        return Icons.local_fire_department;
      default:
        return Icons.home;
    }
  }

  Future<void> _openDirections(double lat, double lng) async {
    final url = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }
}
