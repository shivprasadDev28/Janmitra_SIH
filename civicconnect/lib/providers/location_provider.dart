import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:permission_handler/permission_handler.dart';

class LocationProvider extends ChangeNotifier {
  Position? _currentPosition;
  String? _currentAddress;
  bool _isLoading = false;
  String? _errorMessage;
  bool _locationPermissionGranted = false;
  
  Position? get currentPosition => _currentPosition;
  String? get currentAddress => _currentAddress;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get locationPermissionGranted => _locationPermissionGranted;
  
  // Check and request location permission
  Future<bool> checkLocationPermission() async {
    try {
      final permission = await Permission.location.status;
      
      if (permission == PermissionStatus.granted) {
        _locationPermissionGranted = true;
        notifyListeners();
        return true;
      } else if (permission == PermissionStatus.denied) {
        final result = await Permission.location.request();
        _locationPermissionGranted = result == PermissionStatus.granted;
        notifyListeners();
        return _locationPermissionGranted;
      } else if (permission == PermissionStatus.permanentlyDenied) {
        _setError('Location permission is permanently denied. Please enable it in settings.');
        return false;
      }
      
      return false;
    } catch (e) {
      _setError('Failed to check location permission.');
      return false;
    }
  }
  
  // Get current location
  Future<bool> getCurrentLocation() async {
    try {
      _setLoading(true);
      _clearError();
      
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        // Try to use a default location (Ranchi) if location services are disabled
        _setDefaultLocation();
        _setError('Location services disabled. Using default location.');
        return true;
      }
      
      // Check location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          // Use default location if permission denied
          _setDefaultLocation();
          _setError('Location permission denied. Using default location.');
          return true;
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        // Use default location if permission permanently denied
        _setDefaultLocation();
        _setError('Location permission denied. Using default location.');
        return true;
      }
      
      // Try multiple location strategies
      Position? position;
      
      // Strategy 1: Try last known position first (faster)
      try {
        position = await Geolocator.getLastKnownPosition();
        if (position != null) {
          // Check if last known position is recent (within 5 minutes)
          final timeDiff = DateTime.now().difference(position.timestamp);
          if (timeDiff.inMinutes < 5) {
            _currentPosition = position;
          } else {
            position = null; // Too old, get fresh location
          }
        }
      } catch (e) {
        print('Last known position error: $e');
      }
      
      // Strategy 2: Get current position if last known is not available or too old
      if (position == null) {
        try {
          position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.medium,
            timeLimit: const Duration(seconds: 15),
          );
        } catch (e) {
          print('Current position error: $e');
          // Try with lower accuracy
          try {
            position = await Geolocator.getCurrentPosition(
              desiredAccuracy: LocationAccuracy.low,
              timeLimit: const Duration(seconds: 10),
            );
          } catch (e2) {
            print('Low accuracy position error: $e2');
          }
        }
      }
      
      // If still no position, use default location
      if (position == null) {
        _setDefaultLocation();
        _setError('Unable to get GPS location. Using default location.');
        return true;
      }
      
      _currentPosition = position;
      
      // Get address from coordinates
      if (_currentPosition != null) {
        await _getAddressFromPosition(_currentPosition!);
      }
      
      _locationPermissionGranted = true;
      notifyListeners();
      return true;
    } catch (e) {
      // Use default location on any error
      _setDefaultLocation();
      _setError('Using default location. Tap refresh to try again.');
      return true;
    } finally {
      _setLoading(false);
    }
  }

  // Set default location (Ranchi, India)
  void _setDefaultLocation() {
    _currentPosition = Position(
      latitude: 23.3441,
      longitude: 85.3096,
      timestamp: DateTime.now(),
      accuracy: 0,
      altitude: 0,
      heading: 0,
      speed: 0,
      speedAccuracy: 0,
      altitudeAccuracy: 0,
      headingAccuracy: 0,
    );
    _currentAddress = 'Ranchi, Jharkhand, India';
    _locationPermissionGranted = true;
    notifyListeners();
  }
  
  // Get address from position
  Future<void> _getAddressFromPosition(Position position) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        _currentAddress = _formatAddress(place);
      }
    } catch (e) {
      _currentAddress = 'Unknown location';
    }
  }
  
  // Format address from placemark
  String _formatAddress(Placemark place) {
    List<String> addressParts = [];
    
    if (place.street != null && place.street!.isNotEmpty) {
      addressParts.add(place.street!);
    }
    if (place.subLocality != null && place.subLocality!.isNotEmpty) {
      addressParts.add(place.subLocality!);
    }
    if (place.locality != null && place.locality!.isNotEmpty) {
      addressParts.add(place.locality!);
    }
    if (place.administrativeArea != null && place.administrativeArea!.isNotEmpty) {
      addressParts.add(place.administrativeArea!);
    }
    if (place.country != null && place.country!.isNotEmpty) {
      addressParts.add(place.country!);
    }
    
    return addressParts.join(', ');
  }
  
  // Get address from coordinates
  Future<String?> getAddressFromCoordinates(double latitude, double longitude) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(latitude, longitude);
      
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        return _formatAddress(place);
      }
      return null;
    } catch (e) {
      return null;
    }
  }
  
  // Calculate distance between two points
  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
  }
  
  // Check if location is within city bounds (for Ranchi)
  bool isWithinCityBounds(double latitude, double longitude) {
    // Approximate bounds for Ranchi city
    const double minLat = 23.2;
    const double maxLat = 23.5;
    const double minLng = 85.1;
    const double maxLng = 85.5;
    
    return latitude >= minLat && 
           latitude <= maxLat && 
           longitude >= minLng && 
           longitude <= maxLng;
  }
  
  // Get nearby issues within radius
  List<dynamic> getNearbyIssues(List<dynamic> issues, double radiusInMeters) {
    if (_currentPosition == null) return [];
    
    return issues.where((issue) {
      if (issue['latitude'] == null || issue['longitude'] == null) return false;
      
      double distance = calculateDistance(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        issue['latitude'],
        issue['longitude'],
      );
      
      return distance <= radiusInMeters;
    }).toList();
  }
  
  // Clear location data
  void clearLocation() {
    _currentPosition = null;
    _currentAddress = null;
    _locationPermissionGranted = false;
    notifyListeners();
  }

  // Clear error message
  void clearError() {
    _clearError();
  }

  // Check GPS status and provide debugging info
  Future<Map<String, dynamic>> checkGPSStatus() async {
    Map<String, dynamic> status = {};
    
    try {
      // Check location services
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      status['locationServicesEnabled'] = serviceEnabled;
      
      // Check permissions
      LocationPermission permission = await Geolocator.checkPermission();
      status['permission'] = permission.toString();
      
      // Check last known position
      Position? lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        status['lastKnownPosition'] = {
          'latitude': lastKnown.latitude,
          'longitude': lastKnown.longitude,
          'accuracy': lastKnown.accuracy,
          'timestamp': lastKnown.timestamp.toString(),
          'ageMinutes': DateTime.now().difference(lastKnown.timestamp).inMinutes,
        };
      } else {
        status['lastKnownPosition'] = null;
      }
      
      // Check if we can get current position
      try {
        Position current = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.low,
          timeLimit: const Duration(seconds: 5),
        );
        status['currentPosition'] = {
          'latitude': current.latitude,
          'longitude': current.longitude,
          'accuracy': current.accuracy,
          'timestamp': current.timestamp.toString(),
        };
      } catch (e) {
        status['currentPositionError'] = e.toString();
      }
      
    } catch (e) {
      status['error'] = e.toString();
    }
    
    return status;
  }

  // Try to get location without fallback (for refresh attempts)
  Future<bool> tryGetLocation() async {
    try {
      _setLoading(true);
      _clearError();
      
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _setError('Location services are disabled. Please enable them in settings.');
        return false;
      }
      
      // Check location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _setError('Location permission denied. Please allow location access.');
          return false;
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        _setError('Location permission permanently denied. Please enable in settings.');
        return false;
      }
      
      // Try multiple location strategies
      Position? position;
      
      // Strategy 1: Try last known position first (faster)
      try {
        position = await Geolocator.getLastKnownPosition();
        if (position != null) {
          // Check if last known position is recent (within 5 minutes)
          final timeDiff = DateTime.now().difference(position.timestamp);
          if (timeDiff.inMinutes < 5) {
            _currentPosition = position;
          } else {
            position = null; // Too old, get fresh location
          }
        }
      } catch (e) {
        print('Last known position error: $e');
      }
      
      // Strategy 2: Get current position if last known is not available or too old
      if (position == null) {
        try {
          position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.medium, // Changed from high to medium
            timeLimit: const Duration(seconds: 20), // Increased timeout
          );
        } catch (e) {
          print('Current position error: $e');
          // Try with lower accuracy
          try {
            position = await Geolocator.getCurrentPosition(
              desiredAccuracy: LocationAccuracy.low,
              timeLimit: const Duration(seconds: 15),
            );
          } catch (e2) {
            print('Low accuracy position error: $e2');
          }
        }
      }
      
      if (position == null) {
        _setError('Unable to get GPS location. Please check your GPS signal and try again.');
        return false;
      }
      
      // Validate position accuracy
      if (position.accuracy > 100) { // Accuracy worse than 100 meters
        _setError('GPS signal is weak. Location accuracy: ${position.accuracy.toStringAsFixed(0)}m. Try moving to an open area.');
        return false;
      }
      
      _currentPosition = position;
      
      // Get address from coordinates
      await _getAddressFromPosition(_currentPosition!);
      
      _locationPermissionGranted = true;
      _clearError(); // Clear any previous error messages
      notifyListeners();
      return true;
    } catch (e) {
      print('Location error: $e');
      _setError('GPS error: ${e.toString()}. Please check your GPS and try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  // Helper methods
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
  
  void _setError(String error) {
    _errorMessage = error;
    notifyListeners();
  }
  
  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
