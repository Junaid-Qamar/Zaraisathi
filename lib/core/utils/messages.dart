import '../../models/user_model.dart';
import '../../repositories/auth_repository.dart';
import '../localization/generated/app_localizations.dart';
import 'validators.dart';

/// Turns codes into text in the chosen language.
extension Messages on AppLocalizations {
  String? validation(ValidationError? error) => switch (error) {
        null => null,
        ValidationError.required => errorRequired,
        ValidationError.invalidEmail => errorInvalidEmail,
        ValidationError.weakPassword => errorWeakPassword,
        ValidationError.passwordMismatch => errorPasswordMismatch,
        ValidationError.invalidPhone => errorInvalidPhone,
        ValidationError.invalidNumber => errorInvalidNumber,
        ValidationError.areaTooLarge => errorAreaTooLarge,
      };

  String failure(AuthFailure? failure) => switch (failure) {
        AuthFailure.invalidCredentials => errorCredentials,
        AuthFailure.emailInUse => errorEmailInUse,
        AuthFailure.invalidEmail => errorInvalidEmail,
        AuthFailure.weakPassword => errorWeakPassword,
        AuthFailure.userDisabled => errorUserDisabled,
        AuthFailure.tooManyRequests => errorTooManyRequests,
        AuthFailure.network => errorNetwork,
        AuthFailure.unknown || null => errorUnknown,
      };

  String role(UserRole role) => switch (role) {
        UserRole.farmer => roleFarmer,
        UserRole.advisor => roleAdvisor,
        UserRole.facilitator => roleFacilitator,
        UserRole.admin => roleAdmin,
      };
}
