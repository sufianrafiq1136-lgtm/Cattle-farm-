import '../../herd/domain/animal.dart';
import 'milk_record.dart';

abstract interface class MilkRepository {
  Future<List<MilkRecord>> fetchFarmMilkRecords(String farmId);

  Future<List<MilkRecord>> fetchAnimalMilkRecords({
    required String farmId,
    required String animalId,
  });

  Future<MilkRecord> createMilkRecord({
    required String farmId,
    required String uid,
    required Animal animal,
    required MilkRecordInput input,
  });

  Future<MilkRecord> updateMilkRecord({
    required String farmId,
    required String uid,
    required MilkRecord existing,
    required Animal animal,
    required MilkRecordInput input,
  });

  Future<void> softDeleteMilkRecord({
    required String farmId,
    required String uid,
    required MilkRecord existing,
  });
}
