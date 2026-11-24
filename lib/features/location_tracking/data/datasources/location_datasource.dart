import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';
import '../models/location_point_model.dart';
import '../../domain/entities/location_point.dart';

abstract class LocationDataSource {
  Stream<LocationPointModel> getLocationStream();
}

class SimulatedLocationDataSource implements LocationDataSource {
  final Uuid _uuid = const Uuid();
  Timer? _timer;
  StreamController<LocationPointModel>? _controller;

  // Base coordinates (San Francisco City Center demo trajectory)
  double _lat = 37.7749;
  double _lng = -122.4194;
  double _speed = 12.5; // ~45 km/h

  @override
  Stream<LocationPointModel> getLocationStream() {
    _controller = StreamController<LocationPointModel>.broadcast(
      onListen: _startSimulation,
      onCancel: _stopSimulation,
    );
    return _controller!.stream;
  }

  void _startSimulation() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (_controller == null || _controller!.isClosed) return;

      // Simulate movement along trajectory
      _lat += 0.00015;
      _lng += 0.00012;
      _speed = 10.0 + (timer.tick % 5) * 1.5;

      final point = LocationPointModel(
        id: _uuid.v4(),
        latitude: _lat,
        longitude: _lng,
        altitude: 15.0,
        speed: _speed,
        accuracy: 4.5,
        timestamp: DateTime.now(),
        syncStatus: SyncStatus.pending,
      );

      _controller?.add(point);
    });
  }

  void _stopSimulation() {
    _timer?.cancel();
    _timer = null;
    _controller?.close();
  }
}

class GpsLocationDataSource implements LocationDataSource {
  final Uuid _uuid = const Uuid();

  @override
  Stream<LocationPointModel> getLocationStream() async* {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('GPS Location service is disabled on device');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permission denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permissions are permanently denied');
    }

    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10,
    );

    yield* Geolocator.getPositionStream(locationSettings: locationSettings)
        .map((Position position) {
      return LocationPointModel(
        id: _uuid.v4(),
        latitude: position.latitude,
        longitude: position.longitude,
        altitude: position.altitude,
        speed: position.speed,
        accuracy: position.accuracy,
        timestamp: position.timestamp,
        syncStatus: SyncStatus.pending,
      );
    });
  }
}
