import '../../models/user_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import 'app_routes.dart';

/// Decides where the router should send the user.
/// Returns null to stay on the requested page.
///
/// A pure function, so it can be unit tested without any widgets.
/// This is for navigation only: Firestore rules are what protect the data.
String? appRedirect({
  required bool isReady,
  required SessionStatus session,
  required UserRole? role,
  required Uri location,
  bool actingForFarmer = false,
}) {
  final onSplash = location.path == AppRoutes.splashPath;

  if (!isReady ||
      session == SessionStatus.unknown ||
      session == SessionStatus.loadingProfile) {
    if (onSplash) return null;
    // Remember the requested page, so a browser refresh returns to it.
    return Uri(
      path: AppRoutes.splashPath,
      queryParameters: {'from': location.toString()},
    ).toString();
  }

  String? only(String path) => location.path == path ? null : path;

  /// Allows [area] and its sub-pages; otherwise goes to [area].
  String? within(String area) {
    final wanted = onSplash
        ? Uri.tryParse(location.queryParameters['from'] ?? '')
        : location;
    final allowed = wanted != null &&
        !wanted.hasAuthority &&
        (wanted.path == area || wanted.path.startsWith('$area/'));
    if (!allowed) return area;
    return onSplash ? wanted.toString() : null;
  }

  // A facilitator or admin may use the farmer pages for a chosen farmer.
  if (session == SessionStatus.active &&
      (role == UserRole.facilitator || role == UserRole.admin) &&
      actingForFarmer &&
      (location.path == '/farmer' || location.path.startsWith('/farmer/'))) {
    return null;
  }

  return switch (session) {
    SessionStatus.signedOut => within(AppRoutes.welcomePath),
    SessionStatus.unverified => only(AppRoutes.verifyEmailPath),
    SessionStatus.needsProfile => only(AppRoutes.completeProfilePath),
    SessionStatus.pending => only(AppRoutes.pendingPath),
    SessionStatus.suspended => only(AppRoutes.suspendedPath),
    SessionStatus.active => within('/${role!.name}'),
    SessionStatus.unknown || SessionStatus.loadingProfile => null,
  };
}
