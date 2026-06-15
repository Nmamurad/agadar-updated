import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../services/api_service.dart';
import '../services/language_service.dart';
import '../services/location_service.dart';
import 'safe_zone_map_screen.dart';

IconData _categoryIcon(String category) {
  switch (category) {
    case 'Hospital':
      return Icons.local_hospital;
    case 'Police':
      return Icons.security;
    case 'Shelter':
      return Icons.home;
    case 'Fire':
      return Icons.local_fire_department;
    default:
      return Icons.place;
  }
}

class SafeZonesScreen extends StatefulWidget {
  const SafeZonesScreen({super.key});

  @override
  State<SafeZonesScreen> createState() => _SafeZonesScreenState();
}

class _SafeZonesScreenState extends State<SafeZonesScreen> {
  String _searchQuery = '';
  String _selectedCategory = 'All';
  Position? _userPosition;
  List<Map<String, dynamic>> _zones = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final api = context.read<ApiService>();
    final locService = context.read<LocationService>();

    final results = await Future.wait([
      api.getSafeZones(),
      locService.getCurrentLocation(),
    ]);

    if (!mounted) return;
    setState(() {
      _zones = results[0] as List<Map<String, dynamic>>;
      _userPosition = results[1] as Position?;
      _loading = false;
    });
  }

  String _distanceLabel(Map<String, dynamic> zone) {
    if (_userPosition == null) return '—';
    final meters = Geolocator.distanceBetween(
      _userPosition!.latitude,
      _userPosition!.longitude,
      (zone['lat'] as num).toDouble(),
      (zone['lng'] as num).toDouble(),
    );
    return meters >= 1000
        ? '${(meters / 1000).toStringAsFixed(1)} km'
        : '${meters.round()} m';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageService>(
      builder: (context, lang, _) {
        final categories = <String>[
          lang.tr('all'),
          ..._zones
              .map((z) => z['category'] as String? ?? 'Other')
              .toSet(),
        ];

        final filteredZones = _zones.where((zone) {
          final name = (zone['name'] as String? ?? '').toLowerCase();
          final address = (zone['address'] as String? ?? '').toLowerCase();
          final query = _searchQuery.toLowerCase();
          final cat = zone['category'] as String? ?? '';
          final selectedIsAll = _selectedCategory == lang.tr('all');

          final matchesQuery =
              query.isEmpty || name.contains(query) || address.contains(query);
          final matchesCategory = selectedIsAll || cat == _selectedCategory;

          return matchesQuery && matchesCategory;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: Text(lang.tr('safe_zones')),
            elevation: 0,
            backgroundColor: AppTheme.surfaceColor,
          ),
          body: _loading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppTheme.primaryColor,
                  ),
                )
              : Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.all(AppTheme.md),
                      padding: const EdgeInsets.all(AppTheme.md),
                      decoration: BoxDecoration(
                        color: AppTheme.infoColor.withValues(alpha: 0.1),
                        borderRadius:
                            BorderRadius.circular(AppTheme.borderRadiusMedium),
                        border: Border.all(
                          color: AppTheme.infoColor.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.infoColor.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.location_on,
                              color: AppTheme.infoColor,
                            ),
                          ),
                          const SizedBox(width: AppTheme.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lang.tr('nearby_safe'),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textDark,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  lang.tr('hospitals_shelters'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.md),
                      child: TextField(
                        onChanged: (value) =>
                            setState(() => _searchQuery = value),
                        decoration: InputDecoration(
                          hintText: lang.tr('search_safe_zones'),
                          prefixIcon: const Icon(Icons.search),
                          filled: true,
                          fillColor: AppTheme.surfaceColor,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                                AppTheme.borderRadiusMedium),
                            borderSide:
                                BorderSide(color: AppTheme.dividerColor),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                                AppTheme.borderRadiusMedium),
                            borderSide:
                                BorderSide(color: AppTheme.dividerColor),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTheme.md),
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.md),
                        scrollDirection: Axis.horizontal,
                        itemCount: categories.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final category = categories[index];
                          return ChoiceChip(
                            label: Text(category),
                            selected: _selectedCategory == category,
                            onSelected: (_) => setState(
                                () => _selectedCategory = category),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppTheme.md),
                    Container(
                      margin: const EdgeInsets.symmetric(
                          horizontal: AppTheme.md),
                      height: 200,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(
                            AppTheme.borderRadiusMedium),
                        border: Border.all(color: AppTheme.dividerColor),
                      ),
                      child: SafeZoneMapScreen(zones: _zones),
                    ),
                    const SizedBox(height: AppTheme.md),
                    Expanded(
                      child: filteredZones.isEmpty
                          ? Center(
                              child: Text(
                                lang.tr('no_alerts_area'),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: AppTheme.md),
                              itemCount: filteredZones.length,
                              itemBuilder: (context, index) =>
                                  _buildSafeZoneCard(
                                      filteredZones[index], lang),
                            ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildSafeZoneCard(
      Map<String, dynamic> zone, LanguageService lang) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.md),
      padding: const EdgeInsets.all(AppTheme.md),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius:
            BorderRadius.circular(AppTheme.borderRadiusMedium),
        border: Border.all(color: AppTheme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _categoryIcon(zone['category'] as String? ?? ''),
              color: AppTheme.primaryColor,
              size: 24,
            ),
          ),
          const SizedBox(width: AppTheme.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  zone['name'] as String? ?? '',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  zone['address'] as String? ?? '',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textLight,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.successColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  zone['category'] as String? ?? '',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.successColor,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _distanceLabel(zone),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryColor,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: lang.tr('copy_address'),
                    onPressed: () => _copyText(
                      zone['address'] as String? ?? '',
                      lang.tr('address_copied'),
                    ),
                    icon: const Icon(Icons.copy, size: 18),
                  ),
                  IconButton(
                    tooltip: lang.tr('copy_phone'),
                    onPressed: () => _copyText(
                      zone['phone'] as String? ?? '',
                      lang.tr('phone_copied'),
                    ),
                    icon: const Icon(Icons.call, size: 18),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _copyText(String value, String message) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
