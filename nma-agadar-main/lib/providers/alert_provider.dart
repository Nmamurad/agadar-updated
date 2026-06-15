import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';
import '../models/alert_model.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';

class AlertProvider extends ChangeNotifier {
  final ApiService _apiService;
  final LocationService _locationService;

  List<Alert> _alerts = [];
  List<Alert> _filteredAlerts = [];
  bool _isLoading = false;
  String? _error;
  String? _selectedCategory;
  String? _selectedSeverity;

  AlertProvider({
    required ApiService apiService,
    required LocationService locationService,
  })  : _apiService = apiService,
        _locationService = locationService;

  // Getters
  List<Alert> get alerts => _filteredAlerts.isEmpty ? _alerts : _filteredAlerts;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get unreadAlertsCount => _alerts.where((a) => a.status == AlertStatus.active).length;

  Future<void> fetchAlerts({
    double? radiusKm = 50,
    bool useLocation = false,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      Position? location;
      if (useLocation) {
        location = await _locationService.getCurrentLocation();
      }

      final alertsList = await _apiService.getAlerts(
        latitude: location?.latitude,
        longitude: location?.longitude,
        radiusKm: radiusKm,
        category: _selectedCategory,
        severity: _selectedSeverity,
      );

      _alerts = alertsList
          .whereType<Map<String, dynamic>>()
          .map((json) => Alert.fromJson(json as Map<String, dynamic>))
          .toList();
      
      if (_alerts.isEmpty && alertsList.isNotEmpty) {
        debugPrint('Warning: No valid alerts parsed from ${alertsList.length} items');
      }

      _applyFilters();
    } catch (e) {
      _error = 'Failed to load alerts: $e';
      debugPrint(_error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void filterByCategory(String? category) {
    _selectedCategory = category;
    _applyFilters();
  }

  void filterBySeverity(String? severity) {
    _selectedSeverity = severity;
    _applyFilters();
  }

  void _applyFilters() {
    _filteredAlerts = _alerts.where((alert) {
      if (_selectedCategory != null && alert.category.name != _selectedCategory) {
        return false;
      }
      if (_selectedSeverity != null && alert.severity.name != _selectedSeverity) {
        return false;
      }
      return true;
    }).toList();

    // Sort by severity and date
    _filteredAlerts.sort((a, b) {
      final severityCompare = b.severity.index.compareTo(a.severity.index);
      if (severityCompare != 0) return severityCompare;
      return b.timestamp.compareTo(a.timestamp);
    });

    notifyListeners();
  }

  void clearFilters() {
    _selectedCategory = null;
    _selectedSeverity = null;
    _filteredAlerts = [];
    notifyListeners();
  }

  List<Alert> getAlertsNearby(double radiusKm) {
    return _alerts.where((alert) {
      final distance = _locationService.getDistanceInMeters(
        _locationService.currentPosition.latitude,
        _locationService.currentPosition.longitude,
        alert.latitude,
        alert.longitude,
      );
      return distance <= (radiusKm * 1000);
    }).toList();
  }

  Future<Alert?> getAlertById(String alertId) async {
    try {
      final localMatch = _alerts.where((alert) => alert.id == alertId).toList();
      if (localMatch.isNotEmpty) {
        return localMatch.first;
      }

      final json = await _apiService.getAlertById(alertId);
      if (json is Map<String, dynamic>) {
        final alert = Alert.fromJson(json);
        _alerts = [alert, ..._alerts.where((item) => item.id != alert.id)];
        _applyFilters();
        return alert;
      }
      return null;
    } catch (e) {
      debugPrint('Failed to fetch alert by id ($alertId): $e');
      return null;
    }
  }
}
