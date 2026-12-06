import 'package:geolocator/geolocator.dart';

class MeshLocationService {
  final Duration timeout;
  final LocationAccuracy accuracy;

  const MeshLocationService({
    this.timeout = const Duration(seconds: 5),
    this.accuracy = LocationAccuracy.high,
  });

  Future<Position?> fetchCurrentOrFallback({Position? cachedFallback}) async {
    try {
      final serviceOn = await Geolocator.isLocationServiceEnabled();
      if (!serviceOn) {
        return cachedFallback;
      }
      return await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: accuracy,
          timeLimit: timeout,
        ),
      );
    } catch (_) {
      try {
        final last = await Geolocator.getLastKnownPosition();
        return last ?? cachedFallback;
      } catch (_) {
        return cachedFallback;
      }
    }
  }
}
