import '../entities/location_point.dart';
import '../repositories/location_repository.dart';

class StartTrackingUseCase {
  final LocationRepository repository;

  StartTrackingUseCase(this.repository);

  Stream<LocationPoint> execute({bool useSimulator = true}) {
    return repository.getLocationStream(useSimulator: useSimulator);
  }
}
