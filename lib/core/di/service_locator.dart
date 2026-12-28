import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../repositories/advisor_repository.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/content_repository.dart';
import '../../repositories/community_repository.dart';
import '../../repositories/crop_repository.dart';
import '../../repositories/farm_repository.dart';
import '../../repositories/irrigation_repository.dart';
import '../../repositories/notification_repository.dart';
import '../../repositories/user_repository.dart';
import '../../services/connectivity_service.dart';
import '../../services/conversation_activity.dart';
import '../../services/firebase/firebase_service.dart';
import '../../services/synchronization/sync_service.dart';
import '../../services/ai/ai_service.dart';
import '../../viewmodels/acting_farmer.dart';
import '../../viewmodels/sync_viewmodel.dart';
import '../../viewmodels/app_startup_viewmodel.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/connectivity_viewmodel.dart';
import '../../viewmodels/settings_viewmodel.dart';
import '../routes/app_router.dart';

final GetIt locator = GetIt.instance;

/// The one place where objects are created and wired together.
Future<void> setupDependencies() async {
  final preferences = await SharedPreferences.getInstance();

  // Services and repositories
  locator.registerSingleton<SharedPreferences>(preferences);
  locator.registerSingleton(ConversationReadState(preferences));
  locator.registerLazySingleton<FirebaseService>(() => FirebaseServiceImpl());
  locator.registerLazySingleton<ConnectivityService>(
    () => ConnectivityServiceImpl(),
  );
  locator.registerLazySingleton<AuthRepository>(
    () => FirebaseAuthRepository(),
  );
  locator.registerLazySingleton<UserRepository>(
    () => FirestoreUserRepository(),
  );

  locator.registerLazySingleton<FarmRepository>(
    () => FirestoreFarmRepository(),
  );
  locator.registerLazySingleton<CropRepository>(
    () => FirestoreCropRepository(),
  );

  locator.registerLazySingleton<IrrigationRepository>(
    () => FirestoreIrrigationRepository(),
  );

  locator.registerLazySingleton<AdvisorRepository>(
    () => FirestoreAdvisorRepository(),
  );
  locator.registerLazySingleton<NotificationRepository>(() => FirestoreNotificationRepository());
  locator.registerLazySingleton<CommunityRepository>(() => FirestoreCommunityRepository());
  locator.registerLazySingleton<ContentRepository>(
    () => FirestoreContentRepository(),
  );

  // ViewModels that live as long as the app
  locator.registerLazySingleton(() => SettingsViewModel(locator()));
  locator.registerLazySingleton(() => ConnectivityViewModel(locator()));
  locator.registerLazySingleton(() => AppStartupViewModel(locator()));
  locator.registerLazySingleton(() => AuthViewModel(locator(), locator()));

  locator.registerLazySingleton(() => ActingFarmer());
  locator.registerLazySingleton<AiService>(() => GeminiAiService());
  locator.registerLazySingleton<SyncService>(() => FirestoreSyncService());
  locator.registerLazySingleton(() => SyncViewModel(locator(), locator()));

  // Router
  locator.registerLazySingleton<GoRouter>(
    () => createRouter(locator(), locator(), locator()),
  );

  // Start listening for logins only after Firebase is ready.
  final startup = locator<AppStartupViewModel>();
  final auth = locator<AuthViewModel>();
  startup.addListener(() {
    if (startup.isReady) auth.start();
  });
  auth.addListener(() {
    if (auth.status == SessionStatus.signedOut) {
      locator<ActingFarmer>().select(null);
    }
  });
  startup.start();
}
