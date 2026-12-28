import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarai_saathi/core/localization/generated/app_localizations.dart';
import 'package:zarai_saathi/core/theme/app_theme.dart';
import 'package:zarai_saathi/models/user_model.dart';
import 'package:zarai_saathi/repositories/auth_repository.dart';
import 'package:zarai_saathi/repositories/user_repository.dart';
import 'package:zarai_saathi/services/connectivity_service.dart';
import 'package:zarai_saathi/viewmodels/auth_viewmodel.dart';
import 'package:zarai_saathi/viewmodels/connectivity_viewmodel.dart';
import 'package:zarai_saathi/viewmodels/settings_viewmodel.dart';
import 'package:zarai_saathi/views/settings/profile_view.dart';

const profile = UserModel(uid:'u',name:'Jamal Farmer',email:'farmer@example.test',
  phone:'03001234567',village:'Chak 10',district:'Sahiwal',role:UserRole.farmer,status:AccountStatus.active);
class _Auth extends FirebaseAuthRepository {
  @override
  Stream<AuthUser?> get userChanges => Stream.value(const AuthUser(uid:'u',email:'farmer@example.test',emailVerified:true));
}
class _Users extends FirestoreUserRepository {
  ProfileDetails? saved;
  @override
  Stream<UserModel?> watchProfile(String uid) => Stream.value(profile);
  @override
  Future<void> updateProfile(String uid, ProfileDetails details) async { saved = details; }
}
class _Online implements ConnectivityService {
  @override
  Stream<bool> get changes => const Stream.empty();
  @override
  Future<bool> isConnected() async => true;
}

void main() {
  for (final size in [const Size(320,780),const Size(1280,900)]) {
    testWidgets('profile edit uses modular responsive layout and saves at ${size.width}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      SharedPreferences.setMockInitialValues({});
      final settings = SettingsViewModel(await SharedPreferences.getInstance());
      final users = _Users();
      final auth = AuthViewModel(_Auth(), users)..start();
      final connectivity = ConnectivityViewModel(_Online());
      addTearDown(() { auth.dispose(); settings.dispose(); connectivity.dispose(); });
      await tester.pumpWidget(MultiProvider(providers:[
        ChangeNotifierProvider.value(value:auth),
        ChangeNotifierProvider.value(value:settings),
        ChangeNotifierProvider.value(value:connectivity),
      ], child: MaterialApp(theme:AppTheme.light,
        localizationsDelegates:AppLocalizations.localizationsDelegates,
        supportedLocales:AppLocalizations.supportedLocales,
        home:Consumer<AuthViewModel>(builder:(context,vm,_) =>
          vm.profile == null ? const Scaffold() : const ProfileView()))));
      await tester.pumpAndSettle();
      expect(find.text('farmer@example.test'), findsOneWidget);
      final name = find.byType(TextFormField).first;
      await tester.ensureVisible(name);
      await tester.enterText(name,'Jamal Khan');
      final save = find.widgetWithText(FilledButton,lookupAppLocalizations(const Locale('en')).save);
      await tester.ensureVisible(save); await tester.tap(save); await tester.pumpAndSettle();
      expect(users.saved?.name,'Jamal Khan');
      expect(tester.takeException(),isNull);
    });
  }
}
