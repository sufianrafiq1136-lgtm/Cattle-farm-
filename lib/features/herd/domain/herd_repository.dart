import 'animal.dart';
import 'animal_history_event.dart';

abstract interface class HerdRepository {
  Future<List<Animal>> fetchAnimals(String farmId);

  Future<Animal?> fetchAnimalById({
    required String farmId,
    required String animalId,
  });

  Future<Animal> createAnimal({
    required String farmId,
    required String uid,
    required CreateAnimalInput input,
  });

  Future<Animal> updateAnimal({
    required String farmId,
    required String uid,
    required Animal existing,
    required CreateAnimalInput input,
  });

  Future<Animal> updateLifecycleStatus({
    required String farmId,
    required String uid,
    required Animal existing,
    required AnimalLifecycleStatus newStatus,
    String? reason,
  });

  Future<List<AnimalHistoryEvent>> fetchAnimalHistory({
    required String farmId,
    required String animalId,
  });
}
