import '../repositories/location_repository.dart';

class StopTrackingUseCase {
  final LocationRepository repository;

  StopTrackingUseCase(this.repository);

  // Stop tracking cleanup operations if required
  void execute() {
    // Repository handles stream cancellation automatically
  }
}
