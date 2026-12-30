import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../config/app_constants.dart';
import '../errors/app_failure.dart';

abstract interface class FirebaseInitializer {
  Future<FirebaseApp> initialize();
}

class AndroidFirebaseInitializer implements FirebaseInitializer {
  @override
  Future<FirebaseApp> initialize() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      throw const AppFailure(
        FailureKind.configuration,
        'This foundation build is configured for Android only.',
      );
    }
    try {
      // Read native resources produced from google-services.json by Gradle.
      final app = Firebase.apps.isEmpty
          ? await Firebase.initializeApp()
          : Firebase.app();
      if (app.options.projectId != AppConstants.firebaseProjectId ||
          app.options.appId != AppConstants.firebaseAndroidAppId) {
        throw const AppFailure(
          FailureKind.configuration,
          'The Android Firebase configuration does not match this app.',
        );
      }
      return app;
    } catch (error) {
      throw AppFailure.from(error);
    }
  }
}
