import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/user_model.dart';
import '../../repositories/crop_repository.dart';
import '../../repositories/farm_repository.dart';
import '../../repositories/irrigation_repository.dart';
import '../../viewmodels/acting_farmer.dart';
import '../../viewmodels/app_startup_viewmodel.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/crop_viewmodel.dart';
import '../../viewmodels/farm_viewmodel.dart';
import '../../viewmodels/irrigation_viewmodel.dart';
import '../../views/admin/admin_home_view.dart';
import '../../views/admin/admin_user_view.dart';
import '../../views/farmer/ai_advisor_view.dart';
import '../../views/advisor/advisor_farmer_view.dart';
import '../../views/advisor/advisor_home_view.dart';
import '../../views/auth/account_status_view.dart';
import '../../views/auth/complete_profile_view.dart';
import '../../views/auth/forgot_password_view.dart';
import '../../views/auth/login_view.dart';
import '../../views/auth/register_view.dart';
import '../../views/auth/splash_view.dart';
import '../../views/auth/verify_email_view.dart';
import '../../views/auth/welcome_view.dart';
import '../../views/common/not_found_view.dart';
import '../../views/facilitator/facilitator_home_view.dart';
import '../../views/facilitator/register_managed_view.dart';
import '../../views/farmer/ask_advisor_view.dart';
import '../../views/farmer/guidance_view.dart';
import '../../views/farmer/community_view.dart';
import '../../views/shared/request_view.dart';
import '../../views/farmer/crop_detail_view.dart';
import '../../views/farmer/crop_form_view.dart';
import '../../views/farmer/crop_list_view.dart';
import '../../views/farmer/farm_detail_view.dart';
import '../../views/farmer/farm_form_view.dart';
import '../../views/farmer/farm_list_view.dart';
import '../../views/farmer/farmer_dashboard_view.dart';
import '../../views/farmer/irrigation_form_view.dart';
import '../../views/farmer/irrigation_view.dart';
import '../../views/farmer/water_view.dart';
import '../../views/farmer/water_intelligence_view.dart';
import '../../views/farmer/village_water_view.dart';
import '../../views/shared/water_alerts_view.dart';
import '../../views/settings/change_password_view.dart';
import '../../views/settings/profile_view.dart';
import '../di/service_locator.dart';
import 'app_routes.dart';
import 'startup_redirect.dart';

Page<void> _authTransition(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 250),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      transitionsBuilder: (context, animation, secondary, page) {
        final curve = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curve,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0.035, 0), end: Offset.zero).animate(curve),
            child: page,
          ),
        );
      },
    );

GoRouter createRouter(
    AppStartupViewModel startup, AuthViewModel auth, ActingFarmer acting) {
  GoRoute register(String name, String path, UserRole role) => GoRoute(
        name: name,
        path: path,
        pageBuilder: (context, state) => _authTransition(state, RegisterView(role: role)),
      );

  GoRoute roleArea(UserRole role) => GoRoute(
        name: AppRoutes.homeName(role.name),
        path: '/${role.name}',
        builder: (context, state) => switch (role) {
          UserRole.farmer => const FarmerDashboardView(),
          UserRole.advisor => const AdvisorHomeView(),
          UserRole.facilitator => const FacilitatorHomeView(),
          UserRole.admin => const AdminHomeView(),
        },
        routes: [
          GoRoute(
            name: AppRoutes.profileName(role.name),
            path: 'profile',
            builder: (context, state) => const ProfileView(),
          ),
          GoRoute(
            name: AppRoutes.passwordName(role.name),
            path: 'password',
            builder: (context, state) => const ChangePasswordView(),
          ),
          if (role == UserRole.farmer) ..._farmRoutes(auth),
          if (role == UserRole.advisor) ...[
            GoRoute(name: AppRoutes.advisorAlerts, path: 'alerts',
              builder: (context, state) => const WaterAlertsView(advisor: true)),
            GoRoute(
              name: AppRoutes.advisorRequest,
              path: 'request/:requestId',
              builder: (context, state) => RequestView(
                requestId: state.pathParameters['requestId']!,
                field: 'advisorId',
                viewerId: auth.user?.uid ?? '',
              ),
            ),
            GoRoute(
              name: AppRoutes.advisorFarmer,
              path: 'farmer/:farmerId',
              builder: (context, state) => AdvisorFarmerView(
                  farmerId: state.pathParameters['farmerId']!),
            ),
          ],
          if (role == UserRole.admin)
            GoRoute(
              name: AppRoutes.adminUser,
              path: 'user/:userId',
              builder: (context, state) =>
                  AdminUserView(userId: state.pathParameters['userId']!),
            ),
          if (role == UserRole.facilitator)
            GoRoute(
              name: AppRoutes.registerManaged,
              path: 'register',
              builder: (context, state) => const RegisterManagedView(),
            ),
        ],
      );

  // Farm data lives only while a farmer is inside the farmer area,
  // so it is cleared on logout.
  final farmerArea = ShellRoute(
    builder: (context, state, child) {
      final userId = context.watch<ActingFarmer>().farmer?.uid ??
          context.watch<AuthViewModel>().user?.uid;
      if (userId == null) return const SizedBox.shrink();
      return MultiProvider(
      key: ValueKey(userId),
      providers: [
        ChangeNotifierProvider(
          create: (context) => FarmViewModel(
            locator<FarmRepository>(),
            userId,
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => CropViewModel(
            locator<CropRepository>(),
            userId,
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => IrrigationViewModel(
            locator<IrrigationRepository>(),
            userId,
          ),
        ),
      ],
      child: child,
    );
    },
    routes: [roleArea(UserRole.farmer)],
  );

  return GoRouter(
    initialLocation: AppRoutes.splashPath,
    // Re-runs "redirect" whenever startup or login state changes.
    refreshListenable: Listenable.merge([startup, auth, acting]),
    redirect: (context, state) => appRedirect(
      isReady: startup.isReady,
      session: auth.status,
      role: auth.profile?.role,
      location: state.uri,
      actingForFarmer: acting.farmer != null,
    ),
    errorBuilder: (context, state) => const NotFoundView(),
    routes: [
      GoRoute(
        name: AppRoutes.splash,
        path: AppRoutes.splashPath,
        builder: (context, state) => const SplashView(),
      ),
      // Public pages are children of welcome, so Back returns to it.
      GoRoute(
        name: AppRoutes.welcome,
        path: AppRoutes.welcomePath,
        builder: (context, state) => const WelcomeView(),
        routes: [
          GoRoute(
            name: AppRoutes.login,
            path: 'login',
            pageBuilder: (context, state) => _authTransition(state, const LoginView()),
          ),
          GoRoute(
            name: AppRoutes.forgotPassword,
            path: 'forgot-password',
            builder: (context, state) => const ForgotPasswordView(),
          ),
          register(AppRoutes.registerFarmer, 'register', UserRole.farmer),
          register(AppRoutes.applyAdvisor, 'apply-advisor', UserRole.advisor),
          register(AppRoutes.applyFacilitator, 'apply-facilitator',
              UserRole.facilitator),
        ],
      ),
      GoRoute(
        path: AppRoutes.verifyEmailPath,
        builder: (context, state) => const VerifyEmailView(),
      ),
      GoRoute(
        path: AppRoutes.completeProfilePath,
        builder: (context, state) => const CompleteProfileView(),
      ),
      GoRoute(
        path: AppRoutes.pendingPath,
        builder: (context, state) => const AccountStatusView(suspended: false),
      ),
      GoRoute(
        path: AppRoutes.suspendedPath,
        builder: (context, state) => const AccountStatusView(suspended: true),
      ),
      farmerArea,
      for (final role in UserRole.values)
        if (role != UserRole.farmer) roleArea(role),
    ],
  );
}

List<RouteBase> _farmRoutes(AuthViewModel auth) => [
      GoRoute(name: AppRoutes.community, path: 'community',
        builder: (context, state) => const CommunityView()),
      GoRoute(name: AppRoutes.waterIntelligence, path: 'water-intelligence',
        builder: (context, state) => WaterIntelligenceView(farmId: state.uri.queryParameters['farmId'])),
      GoRoute(name: AppRoutes.villageWater, path: 'village-water',
        builder: (context, state) => const VillageWaterView()),
      GoRoute(name: AppRoutes.waterAlerts, path: 'water-alerts',
        builder: (context, state) => const WaterAlertsView()),
      GoRoute(
        name: AppRoutes.ai,
        path: 'ai',
        builder: (context, state) => AiAdvisorView(initialQuestion: state.extra is String ? state.extra as String : null),
      ),
      GoRoute(
        name: AppRoutes.askAdvisor,
        path: 'advisor',
        builder: (context, state) => AskAdvisorView(initialQuestion: state.extra is String ? state.extra as String : null),
        routes: [
          GoRoute(
            name: AppRoutes.farmerRequest,
            path: ':requestId',
            builder: (context, state) => RequestView(
              requestId: state.pathParameters['requestId']!,
              field: 'farmerId',
              viewerId: context.read<ActingFarmer>().farmer?.uid ??
                  auth.user?.uid ??
                  '',
            ),
          ),
        ],
      ),
      GoRoute(
        name: AppRoutes.guidance,
        path: 'guidance',
        builder: (context, state) => const GuidanceView(),
      ),
      GoRoute(
        name: AppRoutes.irrigation,
        path: 'irrigation',
        builder: (context, state) => const IrrigationView(),
        routes: [
          GoRoute(
            name: AppRoutes.scheduleNew,
            path: 'schedule',
            builder: (context, state) => IrrigationFormView(
              isRecord: false,
              cropId: state.uri.queryParameters['cropId'],
            ),
          ),
          GoRoute(
            name: AppRoutes.recordNew,
            path: 'record',
            builder: (context, state) => IrrigationFormView(
              isRecord: true,
              cropId: state.uri.queryParameters['cropId'],
              scheduleId: state.uri.queryParameters['scheduleId'],
            ),
          ),
        ],
      ),
      GoRoute(
        name: AppRoutes.water,
        path: 'water',
        builder: (context, state) => const WaterView(),
      ),
      GoRoute(
        name: AppRoutes.farms,
        path: 'farms',
        builder: (context, state) => const FarmListView(),
        routes: [
          GoRoute(
            name: AppRoutes.farmNew,
            path: 'new',
            builder: (context, state) => const FarmFormView(),
          ),
          GoRoute(
            name: AppRoutes.farmDetail,
            path: ':farmId',
            builder: (context, state) =>
                FarmDetailView(farmId: state.pathParameters['farmId']!),
            routes: [
              GoRoute(
                name: AppRoutes.farmLocation,
                path: 'location',
                builder: (context, state) => FarmFormView(
                  farmId: state.pathParameters['farmId'],
                  locationOnly: true,
                  returnToWater: state.uri.queryParameters['returnTo'] == 'water',
                ),
              ),
              GoRoute(
                name: AppRoutes.farmEdit,
                path: 'edit',
                builder: (context, state) =>
                    FarmFormView(farmId: state.pathParameters['farmId']),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        name: AppRoutes.crops,
        path: 'crops',
        builder: (context, state) => const CropListView(),
        routes: [
          GoRoute(
            name: AppRoutes.cropNew,
            path: 'new',
            builder: (context, state) =>
                CropFormView(farmId: state.uri.queryParameters['farmId']),
          ),
          GoRoute(
            name: AppRoutes.cropDetail,
            path: ':cropId',
            builder: (context, state) =>
                CropDetailView(cropId: state.pathParameters['cropId']!),
            routes: [
              GoRoute(
                name: AppRoutes.cropEdit,
                path: 'edit',
                builder: (context, state) =>
                    CropFormView(cropId: state.pathParameters['cropId']),
              ),
            ],
          ),
        ],
      ),
    ];

