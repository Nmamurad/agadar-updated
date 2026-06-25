import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_earth_globe/flutter_earth_globe.dart';
import 'package:flutter_earth_globe/flutter_earth_globe_controller.dart';
import 'package:flutter_earth_globe/globe_coordinates.dart';
import 'package:flutter_earth_globe/point.dart';

import '../config/app_theme.dart';
import 'kurdistan_map_screen.dart';

/// Entry point for the Kurdistan live overview: a 3D rotating Earth that the
/// user "flies into" toward Kurdistan, then crossfades into the flat
/// [KurdistanMapScreen] with live weather/fire/earthquake data.
///
/// Requires two texture assets (see assets/globe/ in pubspec.yaml):
///   assets/globe/earth_day.jpg
///   assets/globe/stars_bg.jpg
class KurdistanGlobeScreen extends StatefulWidget {
  const KurdistanGlobeScreen({super.key});

  @override
  State<KurdistanGlobeScreen> createState() => _KurdistanGlobeScreenState();
}

class _KurdistanGlobeScreenState extends State<KurdistanGlobeScreen> {
  late final FlutterEarthGlobeController _controller;

  // Center of the Kurdistan region (roughly Erbil).
  static const GlobeCoordinates _kurdistanCoords = GlobeCoordinates(36.19, 44.01);

  bool _isFlying = false;
  bool _showMap = false;
  bool _globeLoaded = false;
  bool _readyToFly = false;

  static const Duration _freeSpinDuration = Duration(seconds: 4);
  Timer? _freeSpinTimer;

  @override
  void initState() {
    super.initState();
    _controller = FlutterEarthGlobeController(
      rotationSpeed: 0.06,
      isRotating: true,
      zoom: 0.0,
      minZoom: -1.0,
      maxZoom: 5.0,
      isBackgroundFollowingSphereRotation: true,
      background: const AssetImage('assets/globe/stars_bg.jpg'),
      surface: const AssetImage('assets/globe/earth_day.jpg'),
      showAtmosphere: true,
      atmosphereColor: Colors.lightBlueAccent,
      atmosphereOpacity: 0.55,
      atmosphereThickness: 0.15,
    );

    _controller.onLoaded = () {
      if (!mounted) return;
      setState(() => _globeLoaded = true);
      _addKurdistanPoint();

      // Let the globe spin freely for a few seconds before offering the
      // "fly to Kurdistan" action, so the rotation is actually visible.
      _freeSpinTimer = Timer(_freeSpinDuration, () {
        if (!mounted) return;
        setState(() => _readyToFly = true);
      });
    };
  }

  void _addKurdistanPoint() {
    _controller.addPoint(
      Point(
        id: 'kurdistan',
        coordinates: _kurdistanCoords,
        label: 'Kurdistan',
        isLabelVisible: true,
        style: const PointStyle(color: AppTheme.primaryColor, size: 7),
        onTap: () {
          if (_readyToFly) _flyToKurdistan();
        },
      ),
    );
  }

  Future<void> _flyToKurdistan() async {
    if (_isFlying || !_readyToFly) return;
    _freeSpinTimer?.cancel();
    setState(() => _isFlying = true);

    // Stop the idle spin by zeroing rotation speed (confirmed settable property).
    _controller.rotationSpeed = 0;

    // Smoothly rotate the globe so Kurdistan faces the camera, then zoom in.
    _controller.focusOnCoordinates(_kurdistanCoords, animate: true);

    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;

    _controller.setZoom(3.2);

    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    setState(() => _showMap = true);
  }

  @override
  void dispose() {
    _freeSpinTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Layer 1: the 3D globe ──────────────────────────────────────────
          Positioned.fill(
            child: FlutterEarthGlobe(
              controller: _controller,
              radius: 130,
            ),
          ),

          if (!_globeLoaded)
            const Positioned.fill(
              child: Center(
                child: CircularProgressIndicator(color: Colors.white70),
              ),
            ),

          // ── Top bar ─────────────────────────────────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const Text(
                      'Kurdistan — Live Earth',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Fly-in call to action ─────────────────────────────────────────────
          if (_readyToFly && !_isFlying)
            Positioned(
              left: 24,
              right: 24,
              bottom: 48,
              child: SafeArea(
                child: ElevatedButton.icon(
                  onPressed: _flyToKurdistan,
                  icon: const Icon(Icons.flight_takeoff),
                  label: const Text('Fly to Kurdistan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppTheme.borderRadiusMedium),
                    ),
                  ),
                ),
              ),
            ),

          if (_globeLoaded && !_readyToFly && !_isFlying)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 64,
              child: Center(
                child: Text(
                  'Exploring the globe…',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
            ),

          if (_isFlying && !_showMap)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 64,
              child: Center(
                child: Text(
                  'Flying to Kurdistan…',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
            ),

          // ── Layer 2: crossfade into the live flat map ─────────────────────────
          AnimatedOpacity(
            opacity: _showMap ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeIn,
            child: IgnorePointer(
              ignoring: !_showMap,
              child: const KurdistanMapScreen(),
            ),
          ),
        ],
      ),
    );
  }
}
