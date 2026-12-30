import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'firebase_initializer.dart';

final firebaseInitializerProvider = Provider<FirebaseInitializer>(
  (ref) => AndroidFirebaseInitializer(),
);
final firebaseInitializationProvider = FutureProvider<FirebaseApp>(
  (ref) => ref.watch(firebaseInitializerProvider).initialize(),
);
final firebaseAuthProvider = FutureProvider<FirebaseAuth>((ref) async {
  final app = await ref.watch(firebaseInitializationProvider.future);
  return FirebaseAuth.instanceFor(app: app);
});
// Lazy: Phase 1 does not start Firestore reads, writes or listeners.
final firestoreProvider = FutureProvider<FirebaseFirestore>((ref) async {
  final app = await ref.watch(firebaseInitializationProvider.future);
  return FirebaseFirestore.instanceFor(app: app);
});
