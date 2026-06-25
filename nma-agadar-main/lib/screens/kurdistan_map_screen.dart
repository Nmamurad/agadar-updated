import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../config/app_theme.dart';
import '../services/api_service.dart';

/// Live overview of the Kurdistan region: weather, active fires, and recent
/// earthquakes, layered on a map. Data refreshes automatically so it stays
/// close to real-time without the user having to pull-to-refresh.
class KurdistanMapScreen extends StatefulWidget {
  const KurdistanMapScreen({super.key});

  @override
  State<KurdistanMapScreen> createState() => _KurdistanMapScreenState();
}

class _KurdistanMapScreenState extends State<KurdistanMapScreen> {
  final _apiService = ApiService();
  final _mapController = MapController();
  Timer? _refreshTimer;

  Map<String, dynamic>? _overview;
  bool _loading = true;
  String? _errorMessage;
  DateTime? _lastUpdated;

  bool _showWeather = true;
  bool _showFires = true;
  bool _showEarthquakes = true;

  // Roughly centers the map over Iraqi Kurdistan / the wider Kurdistan region.
  static const LatLng _regionCenter = LatLng(36.5, 43.5);

  static const Duration _refreshInterval = Duration(minutes: 5);

  @override
  void initState() {
    super.initState();
    _loadData();
    _refreshTimer = Timer.periodic(_refreshInterval, (_) => _loadData(silent: true));
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadData({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    final data = await _apiService.getKurdistanOverview();
    if (!mounted) return;
    setState(() {
      _overview = data;
      _loading = false;
      _lastUpdated = DateTime.now();
      _errorMessage = data['error'] as String?;
    });
  }

  @override
  Widget build(BuildContext context) {
    final weather = (_overview?['weather'] as List?) ?? [];
    final fires = (_overview?['fires'] as List?) ?? [];
    final earthquakes = (_overview?['earthquakes'] as List?) ?? [];
    final firesEnabled = _overview?['firesEnabled'] == true;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Kurdistan — Live Overview'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh now',
            onPressed: () => _loadData(),
          ),
        ],
      ),
      body: _loading && _overview == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildStatusBar(weather, fires, earthquakes, firesEnabled),
                Expanded(
                  child: Stack(
                    children: [
                      FlutterMap(
                        mapController: _mapController,
                        options: const MapOptions(
                          initialCenter: _regionCenter,
                          initialZoom: 6.4,
                          minZoom: 4,
                          maxZoom: 14,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
                            userAgentPackageName: 'com.example.nma',
                            maxNativeZoom: 17,
                          ),
                          if (_showEarthquakes)
                            MarkerLayer(
                              markers: earthquakes
                                  .map<Marker>((q) => _earthquakeMarker(q))
                                  .toList(),
                            ),
                          if (_showFires)
                            MarkerLayer(
                              markers:
                                  fires.map<Marker>((f) => _fireMarker(f)).toList(),
                            ),
                          if (_showWeather)
                            MarkerLayer(
                              markers: weather
                                  .map<Marker>((w) => _weatherMarker(w))
                                  .toList(),
                            ),
                        ],
                      ),
                      Positioned(
                        right: 12,
                        top: 12,
                        child: _buildLayerToggle(firesEnabled),
                      ),
                      Positioned(
                        left: 12,
                        bottom: 12,
                        child: _buildLegend(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  // ── Status bar ─────────────────────────────────────────────────────────────
  Widget _buildStatusBar(
      List weather, List fires, List earthquakes, bool firesEnabled) {
    final updatedLabel = _lastUpdated == null
        ? 'Loading…'
        : 'Updated ${_formatAgo(_lastUpdated!)}';

    return Container(
      width: double.infinity,
      color: Colors.black87,
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.md, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.sensors, size: 14, color: AppTheme.successColor),
              const SizedBox(width: 6),
              Text(
                updatedLabel,
                style: const TextStyle(fontSize: 12, color: Colors.white70),
              ),
              const Spacer(),
              Text(
                'Auto-refresh every 5 min',
                style: const TextStyle(fontSize: 11, color: Colors.white54),
              ),
            ],
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 4),
            Text(
              'Some data may be stale — connection issue.',
              style: const TextStyle(fontSize: 11, color: AppTheme.errorColor),
            ),
          ],
          if (!firesEnabled) ...[
            const SizedBox(height: 4),
            Text(
              'Fire layer needs a NASA FIRMS key on the server — see backend .env.example.',
              style: const TextStyle(fontSize: 11, color: AppTheme.warningColor),
            ),
          ],
        ],
      ),
    );
  }

  // ── Layer toggle panel ───────────────────────────────────────────────────────
  Widget _buildLayerToggle(bool firesEnabled) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        border: Border.all(color: Colors.white24, width: 0.5),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _layerSwitch('Weather', Icons.cloud, _showWeather,
                (v) => setState(() => _showWeather = v)),
            _layerSwitch('Fires', Icons.local_fire_department, _showFires,
                firesEnabled ? (v) => setState(() => _showFires = v) : null),
            _layerSwitch('Earthquakes', Icons.vibration, _showEarthquakes,
                (v) => setState(() => _showEarthquakes = v)),
          ],
        ),
      ),
    );
  }

  Widget _layerSwitch(
      String label, IconData icon, bool value, ValueChanged<bool>? onChanged) {
    final disabled = onChanged == null;
    return InkWell(
      onTap: disabled ? null : () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 16, color: disabled ? Colors.white38 : Colors.white),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: disabled ? Colors.white38 : Colors.white,
              ),
            ),
            const SizedBox(width: 8),
            Switch(
              value: value,
              onChanged: onChanged,
              activeColor: AppTheme.primaryColor,
            ),
          ],
        ),
      ),
    );
  }

  // ── Legend ───────────────────────────────────────────────────────────────────
  Widget _buildLegend() {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _LegendRow(color: Colors.blue, label: 'Weather station'),
            _LegendRow(color: Colors.deepOrange, label: 'Active fire'),
            _LegendRow(color: Colors.purple, label: 'Earthquake'),
          ],
        ),
      ),
    );
  }

  // ── Marker builders ───────────────────────────────────────────────────────────
  Color _tempColor(num? temp) {
    if (temp == null) return Colors.grey;
    final t = temp.toDouble();
    if (t >= 40) return const Color(0xFFE53935); // hot red
    if (t >= 33) return const Color(0xFFFB8C00); // orange
    if (t >= 25) return const Color(0xFFFBC02D); // yellow
    return const Color(0xFF42A5F5); // cool blue
  }

  Marker _weatherMarker(Map w) {
    final lat = (w['latitude'] as num?)?.toDouble() ?? 0;
    final lon = (w['longitude'] as num?)?.toDouble() ?? 0;
    final temp = w['temperatureC'] as num?;
    final name = w['name'] ?? '';
    final pillColor = _tempColor(temp);

    return Marker(
      point: LatLng(lat, lon),
      width: 90,
      height: 50,
      child: GestureDetector(
        onTap: () => _showWeatherDetail(w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              name,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                shadows: [Shadow(color: Colors.black, blurRadius: 4)],
              ),
            ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: pillColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white, width: 1.2),
                boxShadow: const [
                  BoxShadow(color: Colors.black45, blurRadius: 3),
                ],
              ),
              child: Text(
                temp == null ? '--°' : '${temp.round()}°',
                style: const TextStyle(
                    color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Marker _fireMarker(Map f) {
    final lat = (f['latitude'] as num?)?.toDouble() ?? 0;
    final lon = (f['longitude'] as num?)?.toDouble() ?? 0;
    return Marker(
      point: LatLng(lat, lon),
      width: 30,
      height: 30,
      child: GestureDetector(
        onTap: () => _showFireDetail(f),
        child: const Icon(Icons.local_fire_department,
            color: Colors.deepOrange, size: 26),
      ),
    );
  }

  Marker _earthquakeMarker(Map q) {
    final lat = (q['latitude'] as num?)?.toDouble() ?? 0;
    final lon = (q['longitude'] as num?)?.toDouble() ?? 0;
    final mag = (q['magnitude'] as num?)?.toDouble() ?? 0;
    final size = (18 + mag * 4).clamp(18, 46).toDouble();

    return Marker(
      point: LatLng(lat, lon),
      width: size,
      height: size,
      child: GestureDetector(
        onTap: () => _showEarthquakeDetail(q),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.purple.withValues(alpha: 0.35),
            border: Border.all(color: Colors.purple, width: 2),
          ),
          alignment: Alignment.center,
          child: Text(
            mag.toStringAsFixed(1),
            style: const TextStyle(
                fontSize: 10, fontWeight: FontWeight.w700, color: Colors.purple),
          ),
        ),
      ),
    );
  }

  // ── Detail bottom sheets ─────────────────────────────────────────────────────
  void _showWeatherDetail(Map w) {
    showModalBottomSheet(
      context: context,
      builder: (_) => _DetailSheet(
        icon: Icons.cloud,
        iconColor: AppTheme.infoColor,
        title: w['name'] ?? 'Weather',
        rows: {
          'Temperature': '${w['temperatureC'] ?? '—'} °C',
          'Feels like': '${w['apparentTemperatureC'] ?? '—'} °C',
          'Humidity': '${w['humidityPct'] ?? '—'} %',
          'Wind': '${w['windSpeedKmh'] ?? '—'} km/h',
          'Precipitation': '${w['precipitationMm'] ?? '—'} mm',
          'Observed at': '${w['observedAt'] ?? '—'}',
        },
      ),
    );
  }

  void _showFireDetail(Map f) {
    showModalBottomSheet(
      context: context,
      builder: (_) => _DetailSheet(
        icon: Icons.local_fire_department,
        iconColor: Colors.deepOrange,
        title: 'Active Fire Detection',
        rows: {
          'Detected': '${f['acquiredDate'] ?? '—'} ${f['acquiredTime'] ?? ''} UTC',
          'Satellite': '${f['satellite'] ?? '—'}',
          'Confidence': '${f['confidence'] ?? '—'}',
          'Fire radiative power': '${f['frp'] ?? '—'} MW',
          'Coordinates':
              '${(f['latitude'] as num?)?.toStringAsFixed(3)}, ${(f['longitude'] as num?)?.toStringAsFixed(3)}',
        },
      ),
    );
  }

  void _showEarthquakeDetail(Map q) {
    showModalBottomSheet(
      context: context,
      builder: (_) => _DetailSheet(
        icon: Icons.vibration,
        iconColor: Colors.purple,
        title: q['place'] ?? 'Earthquake',
        rows: {
          'Magnitude': '${q['magnitude'] ?? '—'}',
          'Depth': '${q['depthKm'] ?? '—'} km',
          'Occurred': '${q['occurredAt'] ?? '—'}',
        },
      ),
    );
  }

  String _formatAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }
}

class _LegendRow extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendRow({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11)),
        ],
      ),
    );
  }
}

class _DetailSheet extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final Map<String, String> rows;

  const _DetailSheet({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: iconColor, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.md),
            ...rows.entries.map(
              (e) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(e.key, style: const TextStyle(color: AppTheme.textLight)),
                    Text(e.value, style: const TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTheme.sm),
          ],
        ),
      ),
    );
  }
}
