import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ur.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ur'),
  ];

  /// No description provided for @farmOverview.
  ///
  /// In en, this message translates to:
  /// **'Farm overview'**
  String get farmOverview;

  /// No description provided for @quickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get quickActions;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAll;

  /// No description provided for @aiOffline.
  ///
  /// In en, this message translates to:
  /// **'The AI advisor needs internet. Your question and photo can wait until you reconnect.'**
  String get aiOffline;

  /// No description provided for @aiPhotoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo smaller than 8 MB.'**
  String get aiPhotoTooLarge;

  /// No description provided for @aiPhotoUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Choose a readable JPG, PNG or WebP image.'**
  String get aiPhotoUnsupported;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// No description provided for @zoomIn.
  String get zoomIn;

  /// No description provided for @zoomOut.
  String get zoomOut;

  /// No description provided for @signInWelcome.
  ///
  /// In en, this message translates to:
  /// **"Welcome back"**
  String get signInWelcome;

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **"Sign in to manage your farms and stay on top of your season."**
  String get signInSubtitle;

  /// No description provided for @signUpTitle.
  ///
  /// In en, this message translates to:
  /// **"Start growing smarter"**
  String get signUpTitle;

  /// No description provided for @signUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **"Create your account and bring all your farming records together."**
  String get signUpSubtitle;

  /// No description provided for @signInTab.
  ///
  /// In en, this message translates to:
  /// **"Sign in"**
  String get signInTab;

  /// No description provided for @signUpTab.
  ///
  /// In en, this message translates to:
  /// **"Sign up"**
  String get signUpTab;

  /// No description provided for @joinTeam.
  ///
  /// In en, this message translates to:
  /// **"Join as a farming professional"**
  String get joinTeam;

  /// No description provided for @partnerTitle.
  ///
  /// In en, this message translates to:
  /// **"Make a difference in agriculture"**
  String get partnerTitle;

  /// No description provided for @partnerSubtitle.
  ///
  /// In en, this message translates to:
  /// **"Apply to support farmers. Your application will be reviewed by an administrator."**
  String get partnerSubtitle;

  /// No description provided for @authPhotoHeadline.
  ///
  /// In en, this message translates to:
  /// **"Grow with confidence."**
  String get authPhotoHeadline;

  /// No description provided for @authPhotoSubtitle.
  ///
  /// In en, this message translates to:
  /// **"Your fields, crops and decisions — all in one place."**
  String get authPhotoSubtitle;

  /// No description provided for @dashboardIntro.
  ///
  /// In en, this message translates to:
  /// **"Here is how your farm is doing today."**
  String get dashboardIntro;

  /// No description provided for @waterTrend.
  ///
  /// In en, this message translates to:
  /// **"Water usage"**
  String get waterTrend;

  /// No description provided for @last7Days.
  ///
  /// In en, this message translates to:
  /// **"7 days"**
  String get last7Days;

  /// No description provided for @last30Days.
  ///
  /// In en, this message translates to:
  /// **"30 days"**
  String get last30Days;

  /// No description provided for @waterTrendHelp.
  ///
  /// In en, this message translates to:
  /// **"Recorded and estimated water use"**
  String get waterTrendHelp;

  /// No description provided for @cropMix.
  ///
  /// In en, this message translates to:
  /// **"Crop portfolio"**
  String get cropMix;

  /// No description provided for @cropMixHelp.
  ///
  /// In en, this message translates to:
  /// **"Active crops by type"**
  String get cropMixHelp;

  /// No description provided for @noWaterTrend.
  ///
  /// In en, this message translates to:
  /// **"Record an irrigation to start seeing your water usage."**
  String get noWaterTrend;

  /// No description provided for @geminiAdvisor.
  ///
  /// In en, this message translates to:
  /// **"Gemini crop advisor"**
  String get geminiAdvisor;

  /// No description provided for @geminiPowered.
  ///
  /// In en, this message translates to:
  /// **"Powered by Google Gemini"**
  String get geminiPowered;

  /// No description provided for @askGemini.
  ///
  /// In en, this message translates to:
  /// **"Ask Gemini"**
  String get askGemini;

  /// No description provided for @farmLocation.
  ///
  /// In en, this message translates to:
  /// **"Farm location"**
  String get farmLocation;

  /// No description provided for @locationDescription.
  ///
  /// In en, this message translates to:
  /// **"Save the coordinates of your field to inspect its surroundings and satellite imagery."**
  String get locationDescription;

  /// No description provided for @locationNotSet.
  ///
  /// In en, this message translates to:
  /// **"No location saved yet"**
  String get locationNotSet;

  /// No description provided for @locationSavedLabel.
  ///
  /// In en, this message translates to:
  /// **"Location selected"**
  String get locationSavedLabel;

  /// No description provided for @useCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **"Use current location"**
  String get useCurrentLocation;

  /// No description provided for @locating.
  ///
  /// In en, this message translates to:
  /// **"Getting location…"**
  String get locating;

  /// No description provided for @locationPermission.
  ///
  /// In en, this message translates to:
  /// **"Allow location access to use your device position, or enter coordinates manually."**
  String get locationPermission;

  /// No description provided for @locationUnavailable.
  ///
  /// In en, this message translates to:
  /// **"Device location is unavailable. Turn on location services or enter coordinates manually."**
  String get locationUnavailable;

  /// No description provided for @locationOffline.
  ///
  /// In en, this message translates to:
  /// **"Map imagery requires an internet connection. You can still save coordinates."**
  String get locationOffline;

  /// No description provided for @openSatellite.
  ///
  /// In en, this message translates to:
  /// **"Open satellite map"**
  String get openSatellite;

  /// No description provided for @openMapSearch.
  ///
  /// In en, this message translates to:
  /// **"Find farm on map"**
  String get openMapSearch;

  /// No description provided for @satelliteHelp.
  ///
  /// In en, this message translates to:
  /// **"Explore your field in Google Maps satellite view. Copy coordinates back here to save them."**
  String get satelliteHelp;

  /// No description provided for @coordinatePairRequired.
  ///
  /// In en, this message translates to:
  /// **"Enter both latitude and longitude, or leave both empty."**
  String get coordinatePairRequired;

  /// No description provided for @copyCoordinates.
  ///
  /// In en, this message translates to:
  /// **"Copy coordinates"**
  String get copyCoordinates;

  /// No description provided for @coordinatesCopied.
  ///
  /// In en, this message translates to:
  /// **"Coordinates copied"**
  String get coordinatesCopied;

  /// No description provided for @mapOpenFailed.
  ///
  /// In en, this message translates to:
  /// **"Could not open the map. Check your browser or connection."**
  String get mapOpenFailed;

  /// No description provided for @mapIllustration.
  ///
  /// In en, this message translates to:
  /// **"Illustrative field photo, not satellite imagery."**
  String get mapIllustration;

  /// No description provided for @viewSatellite.
  ///
  /// In en, this message translates to:
  /// **"Satellite view"**
  String get viewSatellite;

  /// No description provided for @locationPrivacy.
  ///
  /// In en, this message translates to:
  /// **"Location is requested only when you tap the button. Opening the map sends the selected location to Google Maps."**
  String get locationPrivacy;

  /// No description provided for @farmDashboard.
  ///
  /// In en, this message translates to:
  /// **"Farm overview"**
  String get farmDashboard;

  /// No description provided for @farmLocationManage.
  ///
  /// In en, this message translates to:
  /// **"Locate your fields"**
  String get farmLocationManage;

  /// No description provided for @farmLocationDesc.
  ///
  /// In en, this message translates to:
  /// **"Save field coordinates and explore satellite imagery."**
  String get farmLocationDesc;

  /// No description provided for @fieldMapSetup.
  ///
  /// In en, this message translates to:
  /// **"Field mapping"**
  String get fieldMapSetup;

  /// No description provided for @locationAccuracy.
  ///
  /// In en, this message translates to:
  /// **"Device location is an estimate, not a surveyed boundary."**
  String get locationAccuracy;

  /// No description provided for @editLocation.
  ///
  /// In en, this message translates to:
  /// **"Edit location"**
  String get editLocation;

  /// No description provided for @locationInputHint.
  ///
  /// In en, this message translates to:
  /// **"Paste coordinates (latitude, longitude)"**
  String get locationInputHint;

  /// No description provided for @locationUseCoordinates.
  ///
  /// In en, this message translates to:
  /// **"Use coordinates"**
  String get locationUseCoordinates;

  /// No description provided for @locationInvalid.
  ///
  /// In en, this message translates to:
  /// **"Enter valid latitude and longitude."**
  String get locationInvalid;

  /// No description provided for @farmAnalytics.
  ///
  /// In en, this message translates to:
  /// **"Farm analytics"**
  String get farmAnalytics;

  /// No description provided for @fieldCount.
  ///
  /// In en, this message translates to:
  /// **"Mapped fields"**
  String get fieldCount;

  /// No description provided for @upcomingIrrigation.
  ///
  /// In en, this message translates to:
  /// **"Next irrigation"**
  String get upcomingIrrigation;

  /// No description provided for @farmMapNoKey.
  ///
  /// In en, this message translates to:
  /// **"Open Google Maps for satellite imagery. No map API key is required."**
  String get farmMapNoKey;

  /// No description provided for @authPartnerApply.
  ///
  /// In en, this message translates to:
  /// **"Apply for a professional role"**
  String get authPartnerApply;

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'ZaraiSaathi'**
  String get appName;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Smart Farming, Better Future.'**
  String get tagline;

  /// No description provided for @welcomeMessage.
  ///
  /// In en, this message translates to:
  /// **'Manage your farms, plan irrigation and talk to agriculture advisors.'**
  String get welcomeMessage;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get login;

  /// No description provided for @registerFarmer.
  ///
  /// In en, this message translates to:
  /// **'Register as farmer'**
  String get registerFarmer;

  /// No description provided for @applyAdvisor.
  ///
  /// In en, this message translates to:
  /// **'Apply as advisor'**
  String get applyAdvisor;

  /// No description provided for @applyFacilitator.
  ///
  /// In en, this message translates to:
  /// **'Apply as village facilitator'**
  String get applyFacilitator;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @offlineNotice.
  ///
  /// In en, this message translates to:
  /// **'No network connection.'**
  String get offlineNotice;

  /// No description provided for @startingUp.
  ///
  /// In en, this message translates to:
  /// **'Starting ZaraiSaathi'**
  String get startingUp;

  /// No description provided for @startupFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to Firebase. Check the setup steps in docs/FIREBASE_SETUP.md.'**
  String get startupFailed;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @pageNotFound.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get pageNotFound;

  /// No description provided for @backHome.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get backHome;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get phone;

  /// No description provided for @village.
  ///
  /// In en, this message translates to:
  /// **'Village'**
  String get village;

  /// No description provided for @district.
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get district;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get sendResetLink;

  /// No description provided for @resetSent.
  ///
  /// In en, this message translates to:
  /// **'If an account exists for this email, a reset link has been sent.'**
  String get resetSent;

  /// No description provided for @verifyEmail.
  ///
  /// In en, this message translates to:
  /// **'Verify your email'**
  String get verifyEmail;

  /// No description provided for @verifyEmailMessage.
  ///
  /// In en, this message translates to:
  /// **'Open the link we emailed you, then come back here. Check the spam folder too.'**
  String get verifyEmailMessage;

  /// No description provided for @iHaveVerified.
  ///
  /// In en, this message translates to:
  /// **'I have verified'**
  String get iHaveVerified;

  /// No description provided for @resendEmail.
  ///
  /// In en, this message translates to:
  /// **'Send email again'**
  String get resendEmail;

  /// No description provided for @verificationSent.
  ///
  /// In en, this message translates to:
  /// **'Verification email sent.'**
  String get verificationSent;

  /// No description provided for @completeProfile.
  ///
  /// In en, this message translates to:
  /// **'Complete your profile'**
  String get completeProfile;

  /// No description provided for @accountType.
  ///
  /// In en, this message translates to:
  /// **'Account type'**
  String get accountType;

  /// No description provided for @approvalPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get approvalPending;

  /// No description provided for @pendingMessage.
  ///
  /// In en, this message translates to:
  /// **'An administrator must approve your application.'**
  String get pendingMessage;

  /// No description provided for @accountSuspended.
  ///
  /// In en, this message translates to:
  /// **'Account suspended'**
  String get accountSuspended;

  /// No description provided for @suspendedMessage.
  ///
  /// In en, this message translates to:
  /// **'Please contact the administrator.'**
  String get suspendedMessage;

  /// No description provided for @welcomeUser.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get welcomeUser;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @logoutQuestion.
  ///
  /// In en, this message translates to:
  /// **'Do you want to log out?'**
  String get logoutQuestion;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get saved;

  /// No description provided for @roleFarmer.
  ///
  /// In en, this message translates to:
  /// **'Farmer'**
  String get roleFarmer;

  /// No description provided for @roleAdvisor.
  ///
  /// In en, this message translates to:
  /// **'Agriculture advisor'**
  String get roleAdvisor;

  /// No description provided for @roleFacilitator.
  ///
  /// In en, this message translates to:
  /// **'Village facilitator'**
  String get roleFacilitator;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Administrator'**
  String get roleAdmin;

  /// No description provided for @errorRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get errorRequired;

  /// No description provided for @errorInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get errorInvalidEmail;

  /// No description provided for @errorWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Use 8 or more characters with a capital letter, a small letter and a number.'**
  String get errorWeakPassword;

  /// No description provided for @errorPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get errorPasswordMismatch;

  /// No description provided for @errorInvalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a mobile number like 03001234567.'**
  String get errorInvalidPhone;

  /// No description provided for @errorCredentials.
  ///
  /// In en, this message translates to:
  /// **'Email or password is incorrect.'**
  String get errorCredentials;

  /// No description provided for @errorEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists.'**
  String get errorEmailInUse;

  /// No description provided for @errorUserDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account is disabled.'**
  String get errorUserDisabled;

  /// No description provided for @errorTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again later.'**
  String get errorTooManyRequests;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network error. Check your connection.'**
  String get errorNetwork;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get errorUnknown;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @farms.
  ///
  /// In en, this message translates to:
  /// **'Farms'**
  String get farms;

  /// No description provided for @crops.
  ///
  /// In en, this message translates to:
  /// **'Crops'**
  String get crops;

  /// No description provided for @addFarm.
  ///
  /// In en, this message translates to:
  /// **'Add farm'**
  String get addFarm;

  /// No description provided for @addCrop.
  ///
  /// In en, this message translates to:
  /// **'Add crop'**
  String get addCrop;

  /// No description provided for @totalFarms.
  ///
  /// In en, this message translates to:
  /// **'Total farms'**
  String get totalFarms;

  /// No description provided for @cultivatedArea.
  ///
  /// In en, this message translates to:
  /// **'Cultivated area'**
  String get cultivatedArea;

  /// No description provided for @activeCrops.
  ///
  /// In en, this message translates to:
  /// **'Active crops'**
  String get activeCrops;

  /// No description provided for @recentActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get recentActivity;

  /// No description provided for @noActivity.
  ///
  /// In en, this message translates to:
  /// **'No activity yet. Add your first farm.'**
  String get noActivity;

  /// No description provided for @searchFarms.
  ///
  /// In en, this message translates to:
  /// **'Search by name or village'**
  String get searchFarms;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @noFarms.
  ///
  /// In en, this message translates to:
  /// **'No farms found.'**
  String get noFarms;

  /// No description provided for @noCrops.
  ///
  /// In en, this message translates to:
  /// **'No crops here yet.'**
  String get noCrops;

  /// No description provided for @addFarmFirst.
  ///
  /// In en, this message translates to:
  /// **'Add a farm before adding a crop.'**
  String get addFarmFirst;

  /// No description provided for @notFound.
  ///
  /// In en, this message translates to:
  /// **'This record was not found.'**
  String get notFound;

  /// No description provided for @farmName.
  ///
  /// In en, this message translates to:
  /// **'Farm'**
  String get farmName;

  /// No description provided for @province.
  ///
  /// In en, this message translates to:
  /// **'Province'**
  String get province;

  /// No description provided for @landArea.
  ///
  /// In en, this message translates to:
  /// **'Land area'**
  String get landArea;

  /// No description provided for @landUnit.
  ///
  /// In en, this message translates to:
  /// **'Land unit'**
  String get landUnit;

  /// No description provided for @soilType.
  ///
  /// In en, this message translates to:
  /// **'Soil type'**
  String get soilType;

  /// No description provided for @waterSource.
  ///
  /// In en, this message translates to:
  /// **'Irrigation source'**
  String get waterSource;

  /// No description provided for @latitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude (optional)'**
  String get latitude;

  /// No description provided for @longitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude (optional)'**
  String get longitude;

  /// No description provided for @coordinates.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get coordinates;

  /// No description provided for @createdOn.
  ///
  /// In en, this message translates to:
  /// **'Added on'**
  String get createdOn;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteFarmQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete this farm and all its crops? This cannot be undone.'**
  String get deleteFarmQuestion;

  /// No description provided for @deleteCropQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete this crop? This cannot be undone.'**
  String get deleteCropQuestion;

  /// No description provided for @cropLabel.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get cropLabel;

  /// No description provided for @customName.
  ///
  /// In en, this message translates to:
  /// **'Variety or name (optional)'**
  String get customName;

  /// No description provided for @growthStage.
  ///
  /// In en, this message translates to:
  /// **'Growth stage'**
  String get growthStage;

  /// No description provided for @plantingDate.
  ///
  /// In en, this message translates to:
  /// **'Planting date'**
  String get plantingDate;

  /// No description provided for @harvestDate.
  ///
  /// In en, this message translates to:
  /// **'Expected harvest date'**
  String get harvestDate;

  /// No description provided for @irrigationNeeds.
  ///
  /// In en, this message translates to:
  /// **'Irrigation requirements'**
  String get irrigationNeeds;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @moveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to'**
  String get moveTo;

  /// No description provided for @unitAcre.
  ///
  /// In en, this message translates to:
  /// **'acre'**
  String get unitAcre;

  /// No description provided for @unitKanal.
  ///
  /// In en, this message translates to:
  /// **'kanal'**
  String get unitKanal;

  /// No description provided for @unitHectare.
  ///
  /// In en, this message translates to:
  /// **'hectare'**
  String get unitHectare;

  /// No description provided for @soilLoam.
  ///
  /// In en, this message translates to:
  /// **'Loam'**
  String get soilLoam;

  /// No description provided for @soilClay.
  ///
  /// In en, this message translates to:
  /// **'Clay'**
  String get soilClay;

  /// No description provided for @soilSandy.
  ///
  /// In en, this message translates to:
  /// **'Sandy'**
  String get soilSandy;

  /// No description provided for @soilSilt.
  ///
  /// In en, this message translates to:
  /// **'Silt'**
  String get soilSilt;

  /// No description provided for @soilSaline.
  ///
  /// In en, this message translates to:
  /// **'Saline'**
  String get soilSaline;

  /// No description provided for @soilUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not sure'**
  String get soilUnknown;

  /// No description provided for @sourceCanal.
  ///
  /// In en, this message translates to:
  /// **'Canal'**
  String get sourceCanal;

  /// No description provided for @sourceTubewell.
  ///
  /// In en, this message translates to:
  /// **'Tubewell'**
  String get sourceTubewell;

  /// No description provided for @sourceRain.
  ///
  /// In en, this message translates to:
  /// **'Rain'**
  String get sourceRain;

  /// No description provided for @sourceRiver.
  ///
  /// In en, this message translates to:
  /// **'River'**
  String get sourceRiver;

  /// No description provided for @sourceOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get sourceOther;

  /// No description provided for @cropWheat.
  ///
  /// In en, this message translates to:
  /// **'Wheat'**
  String get cropWheat;

  /// No description provided for @cropRice.
  ///
  /// In en, this message translates to:
  /// **'Rice'**
  String get cropRice;

  /// No description provided for @cropCotton.
  ///
  /// In en, this message translates to:
  /// **'Cotton'**
  String get cropCotton;

  /// No description provided for @cropSugarcane.
  ///
  /// In en, this message translates to:
  /// **'Sugarcane'**
  String get cropSugarcane;

  /// No description provided for @cropMaize.
  ///
  /// In en, this message translates to:
  /// **'Maize'**
  String get cropMaize;

  /// No description provided for @cropPotato.
  ///
  /// In en, this message translates to:
  /// **'Potato'**
  String get cropPotato;

  /// No description provided for @cropVegetables.
  ///
  /// In en, this message translates to:
  /// **'Vegetables'**
  String get cropVegetables;

  /// No description provided for @cropOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get cropOther;

  /// No description provided for @stageSowing.
  ///
  /// In en, this message translates to:
  /// **'Sowing'**
  String get stageSowing;

  /// No description provided for @stageGermination.
  ///
  /// In en, this message translates to:
  /// **'Germination'**
  String get stageGermination;

  /// No description provided for @stageVegetative.
  ///
  /// In en, this message translates to:
  /// **'Vegetative growth'**
  String get stageVegetative;

  /// No description provided for @stageFlowering.
  ///
  /// In en, this message translates to:
  /// **'Flowering'**
  String get stageFlowering;

  /// No description provided for @stageMaturity.
  ///
  /// In en, this message translates to:
  /// **'Maturity'**
  String get stageMaturity;

  /// No description provided for @stageHarvested.
  ///
  /// In en, this message translates to:
  /// **'Harvested'**
  String get stageHarvested;

  /// No description provided for @errorInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number.'**
  String get errorInvalidNumber;

  /// No description provided for @errorAreaTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The crop area cannot be larger than the farm.'**
  String get errorAreaTooLarge;

  /// No description provided for @errorHarvestDate.
  ///
  /// In en, this message translates to:
  /// **'Harvest date must be after planting date.'**
  String get errorHarvestDate;

  /// No description provided for @irrigation.
  ///
  /// In en, this message translates to:
  /// **'Irrigation'**
  String get irrigation;

  /// No description provided for @water.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get water;

  /// No description provided for @scheduleIrrigation.
  ///
  /// In en, this message translates to:
  /// **'Schedule irrigation'**
  String get scheduleIrrigation;

  /// No description provided for @recordWater.
  ///
  /// In en, this message translates to:
  /// **'Record water'**
  String get recordWater;

  /// No description provided for @upcoming.
  ///
  /// In en, this message translates to:
  /// **'Next irrigation'**
  String get upcoming;

  /// No description provided for @nothingScheduled.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled.'**
  String get nothingScheduled;

  /// No description provided for @overdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdue;

  /// No description provided for @markDone.
  ///
  /// In en, this message translates to:
  /// **'Mark as done (use estimate)'**
  String get markDone;

  /// No description provided for @reschedule.
  ///
  /// In en, this message translates to:
  /// **'Reschedule'**
  String get reschedule;

  /// No description provided for @estimated.
  ///
  /// In en, this message translates to:
  /// **'Estimated'**
  String get estimated;

  /// No description provided for @recorded.
  ///
  /// In en, this message translates to:
  /// **'Entered by you'**
  String get recorded;

  /// No description provided for @litres.
  ///
  /// In en, this message translates to:
  /// **'litres'**
  String get litres;

  /// No description provided for @thousandLitres.
  ///
  /// In en, this message translates to:
  /// **'(thousand litres)'**
  String get thousandLitres;

  /// No description provided for @noWaterData.
  ///
  /// In en, this message translates to:
  /// **'No water records for this period.'**
  String get noWaterData;

  /// No description provided for @deleteRecordQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete this water record?'**
  String get deleteRecordQuestion;

  /// No description provided for @deletedItem.
  ///
  /// In en, this message translates to:
  /// **'Deleted item'**
  String get deletedItem;

  /// No description provided for @addCropFirst.
  ///
  /// In en, this message translates to:
  /// **'Add an active crop first.'**
  String get addCropFirst;

  /// No description provided for @estimate.
  ///
  /// In en, this message translates to:
  /// **'Estimate'**
  String get estimate;

  /// No description provided for @lastIrrigation.
  ///
  /// In en, this message translates to:
  /// **'Last irrigation (or planting)'**
  String get lastIrrigation;

  /// No description provided for @intervalDays.
  ///
  /// In en, this message translates to:
  /// **'Suggested gap in days'**
  String get intervalDays;

  /// No description provided for @nextSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested date'**
  String get nextSuggested;

  /// No description provided for @estimateWarning.
  ///
  /// In en, this message translates to:
  /// **'This is only an estimate from sample rules, not expert advice. Check your soil and ask an agriculture advisor.'**
  String get estimateWarning;

  /// No description provided for @tipClay.
  ///
  /// In en, this message translates to:
  /// **'Tip: clay holds water. Avoid standing water.'**
  String get tipClay;

  /// No description provided for @tipSandy.
  ///
  /// In en, this message translates to:
  /// **'Tip: sandy soil drains fast. Give less water more often.'**
  String get tipSandy;

  /// No description provided for @tipGeneral.
  ///
  /// In en, this message translates to:
  /// **'Tip: irrigate in the early morning or evening, and check soil moisture first.'**
  String get tipGeneral;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @usePump.
  ///
  /// In en, this message translates to:
  /// **'Calculate from pump'**
  String get usePump;

  /// No description provided for @pumpFlow.
  ///
  /// In en, this message translates to:
  /// **'Pump flow (litres per second)'**
  String get pumpFlow;

  /// No description provided for @hoursRun.
  ///
  /// In en, this message translates to:
  /// **'Hours run'**
  String get hoursRun;

  /// No description provided for @waterLitres.
  ///
  /// In en, this message translates to:
  /// **'Water (litres)'**
  String get waterLitres;

  /// No description provided for @daily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daily;

  /// No description provided for @weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// No description provided for @monthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthly;

  /// No description provided for @byFarm.
  ///
  /// In en, this message translates to:
  /// **'By farm'**
  String get byFarm;

  /// No description provided for @water30Days.
  ///
  /// In en, this message translates to:
  /// **'Water, last 30 days'**
  String get water30Days;

  /// No description provided for @reminderNotice.
  ///
  /// In en, this message translates to:
  /// **'A reminder appears on your dashboard when irrigation is due.'**
  String get reminderNotice;

  /// No description provided for @askAdvisor.
  ///
  /// In en, this message translates to:
  /// **'Ask advisor'**
  String get askAdvisor;

  /// No description provided for @guidance.
  ///
  /// In en, this message translates to:
  /// **'Guidance'**
  String get guidance;

  /// No description provided for @backToFarmers.
  ///
  /// In en, this message translates to:
  /// **'Back to my farmers'**
  String get backToFarmers;

  /// No description provided for @requests.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get requests;

  /// No description provided for @farmers.
  ///
  /// In en, this message translates to:
  /// **'Farmers'**
  String get farmers;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @publish.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get publish;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @titleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get titleLabel;

  /// No description provided for @nothingYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet.'**
  String get nothingYet;

  /// No description provided for @question.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get question;

  /// No description provided for @reply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get reply;

  /// No description provided for @startReview.
  ///
  /// In en, this message translates to:
  /// **'Start review'**
  String get startReview;

  /// No description provided for @closeQuestion.
  ///
  /// In en, this message translates to:
  /// **'Close question'**
  String get closeQuestion;

  /// No description provided for @chooseAdvisor.
  ///
  /// In en, this message translates to:
  /// **'Your advisor'**
  String get chooseAdvisor;

  /// No description provided for @advisorConsent.
  ///
  /// In en, this message translates to:
  /// **'The advisor you choose can see your farms, crops and irrigation.'**
  String get advisorConsent;

  /// No description provided for @noAdvisors.
  ///
  /// In en, this message translates to:
  /// **'No approved advisor yet.'**
  String get noAdvisors;

  /// No description provided for @advisorNote.
  ///
  /// In en, this message translates to:
  /// **'Advisor note'**
  String get advisorNote;

  /// No description provided for @consent.
  ///
  /// In en, this message translates to:
  /// **'The farmer has agreed that I record their information.'**
  String get consent;

  /// No description provided for @users.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get users;

  /// No description provided for @content.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get content;

  /// No description provided for @logs.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get logs;

  /// No description provided for @activate.
  ///
  /// In en, this message translates to:
  /// **'Approve / reactivate'**
  String get activate;

  /// No description provided for @suspend.
  ///
  /// In en, this message translates to:
  /// **'Suspend'**
  String get suspend;

  /// No description provided for @assignTo.
  ///
  /// In en, this message translates to:
  /// **'Assign to'**
  String get assignTo;

  /// No description provided for @announcements.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get announcements;

  /// No description provided for @villages.
  ///
  /// In en, this message translates to:
  /// **'Villages'**
  String get villages;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @addVillage.
  ///
  /// In en, this message translates to:
  /// **'Add village'**
  String get addVillage;

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get addCategory;

  /// No description provided for @categoryPest.
  ///
  /// In en, this message translates to:
  /// **'Pests and disease'**
  String get categoryPest;

  /// No description provided for @categorySoil.
  ///
  /// In en, this message translates to:
  /// **'Soil'**
  String get categorySoil;

  /// No description provided for @categoryFertilizer.
  ///
  /// In en, this message translates to:
  /// **'Fertilizer'**
  String get categoryFertilizer;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// No description provided for @statusUnderReview.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get statusUnderReview;

  /// No description provided for @statusAnswered.
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get statusAnswered;

  /// No description provided for @statusClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get statusClosed;

  /// No description provided for @syncDone.
  ///
  /// In en, this message translates to:
  /// **'All changes are saved'**
  String get syncDone;

  /// No description provided for @syncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing...'**
  String get syncing;

  /// No description provided for @syncWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting to sync'**
  String get syncWaiting;

  /// No description provided for @irrigationDue.
  ///
  /// In en, this message translates to:
  /// **'Irrigation due today or overdue'**
  String get irrigationDue;

  /// No description provided for @predictionTitle.
  ///
  /// In en, this message translates to:
  /// **'Predicted water use next week'**
  String get predictionTitle;

  /// No description provided for @predictionNeedsData.
  ///
  /// In en, this message translates to:
  /// **'Record water in at least 3 different weeks to see a prediction.'**
  String get predictionNeedsData;

  /// No description provided for @predictionNote.
  ///
  /// In en, this message translates to:
  /// **'Linear regression on your recorded water. It is an estimate only.'**
  String get predictionNote;

  /// No description provided for @aiAdvisor.
  ///
  /// In en, this message translates to:
  /// **'AI crop advisor'**
  String get aiAdvisor;

  /// No description provided for @aiIntro.
  ///
  /// In en, this message translates to:
  /// **'Ask about your crops or send a photo of a sick plant.'**
  String get aiIntro;

  /// No description provided for @aiPromptWeek.
  ///
  /// In en, this message translates to:
  /// **'What should I do this week?'**
  String get aiPromptWeek;

  /// No description provided for @aiPromptWater.
  ///
  /// In en, this message translates to:
  /// **'When should I irrigate?'**
  String get aiPromptWater;

  /// No description provided for @aiPromptPest.
  ///
  /// In en, this message translates to:
  /// **'Which pests should I watch for?'**
  String get aiPromptPest;

  /// No description provided for @aiCheckPhoto.
  ///
  /// In en, this message translates to:
  /// **'What is wrong with this plant?'**
  String get aiCheckPhoto;

  /// No description provided for @camera.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get camera;

  /// No description provided for @gallery.
  ///
  /// In en, this message translates to:
  /// **'Choose photo'**
  String get gallery;

  /// No description provided for @askAi.
  ///
  /// In en, this message translates to:
  /// **'Get AI advice'**
  String get askAi;

  /// No description provided for @aiError.
  ///
  /// In en, this message translates to:
  /// **'The AI is not available. Check your internet, or ask the administrator to enable AI in Firebase.'**
  String get aiError;

  /// No description provided for @aiSetupRequired.
  ///
  /// In en, this message translates to:
  /// **'AI setup is incomplete. Ask the administrator to configure Firebase AI Logic and App Check.'**
  String get aiSetupRequired;

  /// No description provided for @aiDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'AI can be wrong. Your question, photo and farm details are sent to Google\'s AI. Confirm important decisions with an agriculture officer.'**
  String get aiDisclaimer;

  /// No description provided for @startHere.
  ///
  /// In en, this message translates to:
  /// **'Start here: add your first farm.'**
  String get startHere;

  /// No description provided for @areaHelp.
  ///
  /// In en, this message translates to:
  /// **'First choose the unit, then type the area. 1 acre (killa) = 8 kanal = 160 marla = 43,560 sq ft = 4,047 sq m. Here 1 marla = 272.25 sq ft; if your area uses 225 sq ft marla, enter square feet.'**
  String get areaHelp;

  /// No description provided for @areaExample.
  ///
  /// In en, this message translates to:
  /// **'Example: 2.5'**
  String get areaExample;

  /// No description provided for @unitMarla.
  ///
  /// In en, this message translates to:
  /// **'Marla'**
  String get unitMarla;

  /// No description provided for @unitSquareFoot.
  ///
  /// In en, this message translates to:
  /// **'Square feet'**
  String get unitSquareFoot;

  /// No description provided for @unitSquareMeter.
  ///
  /// In en, this message translates to:
  /// **'Square metres'**
  String get unitSquareMeter;

  /// No description provided for @roleLabel.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get roleLabel;

  /// No description provided for @manageFarm.
  ///
  /// In en, this message translates to:
  /// **'Manage farms, crops and water'**
  String get manageFarm;

  /// No description provided for @deleteUserData.
  ///
  /// In en, this message translates to:
  /// **'Delete this user\'s data'**
  String get deleteUserData;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountWarning.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your account and records.'**
  String get deleteAccountWarning;

  /// No description provided for @accountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Account deleted'**
  String get accountDeleted;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @privacyText.
  ///
  /// In en, this message translates to:
  /// **'ZaraiSaathi stores your name, email, phone, village, district and your farm, crop, irrigation and question records in Google Firebase, to run the app. An advisor you choose, your village facilitator and the administrator can see your records. When you use the AI advisor, your question, any photo you attach and farm details (without your name, phone or GPS) are sent to Google\'s Gemini service. We do not sell your data or show adverts. You can delete your account and records from your profile screen. Activity log entries kept by administrators may remain.'**
  String get privacyText;
  /// No description provided for @waterIntelligence.
  ///
  /// In en, this message translates to:
  /// **"Water intelligence"**
  String get waterIntelligence;

  /// No description provided for @waterIntelligenceIntro.
  ///
  /// In en, this message translates to:
  /// **"Forecasts, crop water demand and conservation in one place."**
  String get waterIntelligenceIntro;

  /// No description provided for @weatherForecast.
  ///
  /// In en, this message translates to:
  /// **"Farm weather forecast"**
  String get weatherForecast;

  /// No description provided for @weatherConsent.
  ///
  /// In en, this message translates to:
  /// **"Load the forecast using a rounded location (about 1 km precision). No name or account details are sent to Open-Meteo."**
  String get weatherConsent;

  /// No description provided for @weatherNoLocation.
  ///
  /// In en, this message translates to:
  /// **"Add a farm location to get a local forecast."**
  String get weatherNoLocation;

  /// No description provided for @weatherFailed.
  ///
  /// In en, this message translates to:
  /// **"Forecast unavailable. Please check your connection and retry."**
  String get weatherFailed;

  /// No description provided for @weatherForecastNote.
  ///
  /// In en, this message translates to:
  /// **"Forecast: Open-Meteo • Pakistan time • not a field measurement."**
  String get weatherForecastNote;

  /// No description provided for @weatherUpdated.
  ///
  /// In en, this message translates to:
  /// **"Fetched"**
  String get weatherUpdated;

  /// No description provided for @weatherRain.
  ///
  /// In en, this message translates to:
  /// **"Rain"**
  String get weatherRain;

  /// No description provided for @weatherRainChance.
  ///
  /// In en, this message translates to:
  /// **"Rain chance"**
  String get weatherRainChance;

  /// No description provided for @weatherWind.
  ///
  /// In en, this message translates to:
  /// **"Wind"**
  String get weatherWind;

  /// No description provided for @weatherET.
  ///
  /// In en, this message translates to:
  /// **"Reference ET₀"**
  String get weatherET;

  /// No description provided for @weatherClear.
  ///
  /// In en, this message translates to:
  /// **"Clear"**
  String get weatherClear;

  /// No description provided for @weatherCloudy.
  ///
  /// In en, this message translates to:
  /// **"Cloudy"**
  String get weatherCloudy;

  /// No description provided for @weatherFog.
  ///
  /// In en, this message translates to:
  /// **"Fog"**
  String get weatherFog;

  /// No description provided for @weatherSnow.
  ///
  /// In en, this message translates to:
  /// **"Snow"**
  String get weatherSnow;

  /// No description provided for @weatherThunder.
  ///
  /// In en, this message translates to:
  /// **"Thunderstorms"**
  String get weatherThunder;

  /// No description provided for @weatherRainy.
  ///
  /// In en, this message translates to:
  /// **"Rainy"**
  String get weatherRainy;

  /// No description provided for @waterDemandTitle.
  ///
  /// In en, this message translates to:
  /// **"3-day crop water balance"**
  String get waterDemandTitle;

  /// No description provided for @waterCropET.
  ///
  /// In en, this message translates to:
  /// **"Estimated crop demand"**
  String get waterCropET;

  /// No description provided for @waterRainContribution.
  ///
  /// In en, this message translates to:
  /// **"Assumed rain contribution"**
  String get waterRainContribution;

  /// No description provided for @waterNetDemand.
  ///
  /// In en, this message translates to:
  /// **"Indicative net demand"**
  String get waterNetDemand;

  /// No description provided for @waterDemandNote.
  ///
  /// In en, this message translates to:
  /// **"Planning estimate only: crop-stage coefficients and 50% of predicted rain are assumptions. Actual irrigation depends on soil moisture, losses, local conditions and advisor guidance. Do not skip or change irrigation on this estimate alone."**
  String get waterDemandNote;

  /// No description provided for @waterUnsupported.
  ///
  /// In en, this message translates to:
  /// **"A reliable estimate is unavailable for this crop or area. Ask your advisor."**
  String get waterUnsupported;

  /// No description provided for @waterRainReview.
  ///
  /// In en, this message translates to:
  /// **"Rain forecast: check soil and review the irrigation plan with your advisor."**
  String get waterRainReview;

  /// No description provided for @waterDryReview.
  ///
  /// In en, this message translates to:
  /// **"Review soil moisture and the next planned irrigation."**
  String get waterDryReview;

  /// No description provided for @waterComparison.
  ///
  /// In en, this message translates to:
  /// **"Recorded water comparison"**
  String get waterComparison;

  /// No description provided for @waterPrevious14.
  ///
  /// In en, this message translates to:
  /// **"Previous 14 days"**
  String get waterPrevious14;

  /// No description provided for @waterRecent14.
  ///
  /// In en, this message translates to:
  /// **"Latest 14 completed days"**
  String get waterRecent14;

  /// No description provided for @waterComparisonNote.
  ///
  /// In en, this message translates to:
  /// **"Same crop, recorded water only. A difference is not proven savings: weather, growth and missing records can change totals."**
  String get waterComparisonNote;

  /// No description provided for @waterComparisonEmpty.
  ///
  /// In en, this message translates to:
  /// **"Record actual water in both 14-day periods to compare."**
  String get waterComparisonEmpty;

  /// No description provided for @waterRecordedLower.
  ///
  /// In en, this message translates to:
  /// **"Lower recorded use"**
  String get waterRecordedLower;

  /// No description provided for @waterRecordedHigher.
  ///
  /// In en, this message translates to:
  /// **"Higher recorded use"**
  String get waterRecordedHigher;

  /// No description provided for @waterAlerts.
  ///
  /// In en, this message translates to:
  /// **"Water alerts"**
  String get waterAlerts;

  /// No description provided for @waterAlertsIntro.
  ///
  /// In en, this message translates to:
  /// **"Daily checks can run on the server when the app is closed. Enable alerts to consent to sending rounded farm coordinates to the weather service."**
  String get waterAlertsIntro;

  /// No description provided for @waterAlertsEnable.
  ///
  /// In en, this message translates to:
  /// **"Enable daily irrigation alerts"**
  String get waterAlertsEnable;

  /// No description provided for @waterEmailEnable.
  ///
  /// In en, this message translates to:
  /// **"Send important alerts to my verified email"**
  String get waterEmailEnable;

  /// No description provided for @waterEmailNote.
  ///
  /// In en, this message translates to:
  /// **"Email delivery requires administrator setup. SMS and sensor integration are not enabled yet."**
  String get waterEmailNote;

  /// No description provided for @waterAlertEmpty.
  ///
  /// In en, this message translates to:
  /// **"No alerts yet. Enable daily checks and ask your administrator to deploy the scheduler."**
  String get waterAlertEmpty;

  /// No description provided for @waterAlertRain.
  ///
  /// In en, this message translates to:
  /// **"Rain expected — review irrigation"**
  String get waterAlertRain;

  /// No description provided for @waterAlertDue.
  ///
  /// In en, this message translates to:
  /// **"Irrigation plan needs review"**
  String get waterAlertDue;

  /// No description provided for @waterAlertAdvisor.
  ///
  /// In en, this message translates to:
  /// **"Advisor replied to your question"**
  String get waterAlertAdvisor;

  /// No description provided for @waterAlertQuestion.
  ///
  /// In en, this message translates to:
  /// **"New question from a farmer"**
  String get waterAlertQuestion;

  /// No description provided for @waterAlertTurn.
  ///
  /// In en, this message translates to:
  /// **"Upcoming shared water turn"**
  String get waterAlertTurn;

  /// No description provided for @waterMarkRead.
  ///
  /// In en, this message translates to:
  /// **"Mark as read"**
  String get waterMarkRead;

  /// No description provided for @waterVillage.
  ///
  /// In en, this message translates to:
  /// **"Village water coordination"**
  String get waterVillage;

  /// No description provided for @waterVillageIntro.
  ///
  /// In en, this message translates to:
  /// **"Coordinate your assigned water turns and report shortages or leakage to your facilitator."**
  String get waterVillageIntro;

  /// No description provided for @waterTurn.
  ///
  /// In en, this message translates to:
  /// **"Water turn"**
  String get waterTurn;

  /// No description provided for @waterAddTurn.
  ///
  /// In en, this message translates to:
  /// **"Add water turn"**
  String get waterAddTurn;

  /// No description provided for @waterTurnCompleted.
  ///
  /// In en, this message translates to:
  /// **"Turn completed"**
  String get waterTurnCompleted;

  /// No description provided for @waterReport.
  ///
  /// In en, this message translates to:
  /// **"Report water issue"**
  String get waterReport;

  /// No description provided for @waterIssueShortage.
  ///
  /// In en, this message translates to:
  /// **"Water shortage"**
  String get waterIssueShortage;

  /// No description provided for @waterIssueLeak.
  ///
  /// In en, this message translates to:
  /// **"Leakage / damaged channel"**
  String get waterIssueLeak;

  /// No description provided for @waterIssueOther.
  ///
  /// In en, this message translates to:
  /// **"Other water issue"**
  String get waterIssueOther;

  /// No description provided for @waterReports.
  ///
  /// In en, this message translates to:
  /// **"Water issue reports"**
  String get waterReports;

  /// No description provided for @waterResolved.
  ///
  /// In en, this message translates to:
  /// **"Resolved"**
  String get waterResolved;

  /// No description provided for @waterResolve.
  ///
  /// In en, this message translates to:
  /// **"Mark resolved"**
  String get waterResolve;

  /// No description provided for @waterTurnNote.
  ///
  /// In en, this message translates to:
  /// **"A coordination record, not a legal change to canal allocation. Confirm your turn locally."**
  String get waterTurnNote;

  /// No description provided for @waterFacilitatorOnly.
  ///
  /// In en, this message translates to:
  /// **"Your facilitator records and confirms shared turns."**
  String get waterFacilitatorOnly;

  /// No description provided for @waterIot.
  ///
  /// In en, this message translates to:
  /// **"Soil moisture sensors"**
  String get waterIot;

  /// No description provided for @waterIotSoon.
  ///
  /// In en, this message translates to:
  /// **"Coming soon"**
  String get waterIotSoon;

  /// No description provided for @waterIotNote.
  ///
  /// In en, this message translates to:
  /// **"Optional smart sensors will help measure field moisture. No hardware is needed for current tools."**
  String get waterIotNote;

  /// No description provided for @waterSat.
  ///
  /// In en, this message translates to:
  /// **"Satellite field view"**
  String get waterSat;

  /// No description provided for @waterSatNote.
  ///
  /// In en, this message translates to:
  /// **"Open your saved location in satellite view. It does not measure soil moisture or crop health."**
  String get waterSatNote;

  /// No description provided for @waterAskIntro.
  ///
  /// In en, this message translates to:
  /// **"Ask an advisor to review your crop and forecast."**
  String get waterAskIntro;

  /// No description provided for @waterAlertPreferences.
  ///
  /// In en, this message translates to:
  /// **"Notification preferences"**
  String get waterAlertPreferences;

  /// No description provided for @waterAdvisorOpen.
  ///
  /// In en, this message translates to:
  /// **"Open water alerts"**
  String get waterAdvisorOpen;

  /// No description provided for @waterNoFarm.
  ///
  /// In en, this message translates to:
  /// **"Add a farm to get started."**
  String get waterNoFarm;

  /// No description provided for @waterAlertReview.
  ///
  /// In en, this message translates to:
  /// **"Daily crop water review"**
  String get waterAlertReview;

  /// No description provided for @waterGeminiReview.
  ///
  /// In en, this message translates to:
  /// **"Explain this forecast with Gemini"**
  String get waterGeminiReview;

  /// No description provided for @waterForecastPrivacy.
  ///
  /// In en, this message translates to:
  /// **"Review the generated prompt before sending it."**
  String get waterForecastPrivacy;

  /// Wait for GPS before saving.
  String get locationWait;

  /// Selected location · press Save to confirm
  String get locationDraft;

  /// Check the selected location before saving.
  String get locationReview;

  /// Save farm location
  String get locationSaveAction;

  /// Saving…
  String get locationSaving;

  /// Farm location saved to Firebase.
  String get locationConfirmed;

  /// Location was not confirmed. Check your connection or permissions and try again.
  String get locationSaveFailed;

  /// Select a pin or use GPS, then press Save. Confirming a new location requires internet access.
  String get locationSaveHint;

  /// Complete the required farm details before saving.
  String get farmRequiredDetails;

  /// Every drop counts.
  String get dashboardWaterTitle;

  /// Plan irrigation around your fields and the weather.
  String get dashboardWaterSubtitle;

  /// Field weather
  String get dashboardWeatherTitle;

  /// Add a farm location to see a local forecast.
  String get dashboardWeatherEmpty;

  /// Seven-day field forecast
  String get dashboardWeatherReady;

  /// Today’s forecast
  String get dashboardWeatherToday;

  /// Weather & water
  String get dashboardWeatherOpen;

  /// Select field
  String get dashboardWeatherFarm;

  /// Plan irrigation
  String get dashboardPlan;

  /// Rain chance
  String get weatherRainChanceLabel;

  /// Expected rain
  String get weatherRainAmountLabel;

  /// Your fields
  String get farmPortfolio;

  /// Manage field locations, soil and local forecasts.
  String get farmPortfolioIntro;

  /// Location saved
  String get mappedFields;

  /// Search farm, village or district
  String get searchFields;

  /// Without location
  String get fieldsWithoutLocation;

  /// Clear filters
  String get clearFilters;

  /// No records match your filters.
  String get noFilterResults;

  /// Crop portfolio
  String get cropPortfolio;

  /// Track growth stages and harvest dates for each field.
  String get cropPortfolioIntro;

  /// Search crops or stages
  String get searchCrops;

  /// Irrigation planner
  String get irrigationWorkspace;

  /// Plan watering, then record exactly how much water was used.
  String get irrigationWorkspaceIntro;

  /// Due today or earlier
  String get dueTodayOrEarlier;

  /// Record actual water
  String get recordActualWater;

  /// Complete using estimate
  String get completeWithEstimate;

  /// This will complete the plan with an estimated amount, not a measured water record.
  String get completeEstimateNote;

  /// Delete this irrigation plan?
  String get deleteScheduleConfirm;

  /// Water saved and irrigation plan completed.
  String get irrigationCompleted;

  /// The plan was not completed. Check the connection or refresh if it was already completed.
  String get linkedRecordFailed;

  /// Connect to the internet to complete or reschedule a plan.
  String get linkedRecordOnline;

  /// Enter the water actually used. Saving also completes this plan.
  String get linkedRecordIntro;

  /// Enter litres directly, or calculate from pump flow and running time.
  String get recordWaterIntro;

  /// Choose a crop, date and planned water amount.
  String get planIrrigationIntro;

  /// Planned water (litres)
  String get plannedWaterAmount;

  /// Leave empty to use the recommendation, or enter your own amount.
  String get plannedAmountOptional;

  /// Enter a positive amount to plan irrigation.
  String get plannedAmountRequired;

  /// Water usage report
  String get waterReportTitle;

  /// Compare your entered amounts with estimates and review trends.
  String get waterReportIntro;

  /// 7 days
  String get lastSevenDays;

  /// 30 days
  String get lastThirtyDays;

  /// 90 days
  String get lastNinetyDays;

  /// Water use over time
  String get waterUsageTrend;

  /// Advisor responses
  String get advisorReplies;

  /// No responses yet. Replies will appear here.
  String get noAdvisorReplies;

  /// Write a practical recommendation
  String get advisorReplyHint;

  /// Close this question? The advisor will no longer be able to reply.
  String get closeQuestionConfirm;

  /// Field review
  String get advisorFieldReview;

  /// Review assigned farms, crop stages, weather and irrigation plans.
  String get advisorFieldReviewIntro;

  /// Not saved. Your draft is still here; check the connection and try again.
  String get contentDraftRetry;

  /// Confirm account role change
  String get confirmRoleChange;

  /// Request breakdown
  String get staffRequestBreakdown;

  /// Oldest first
  String get staffOldestFirst;

  /// Newest first
  String get staffNewestFirst;

  /// Pending first
  String get staffPendingFirst;

  /// Name A–Z
  String get staffNameOrder;

  /// Select a farm
  String get staffSelectField;

  /// Search content
  String get staffSearchContent;

  /// Search farmers
  String get staffSearchFarmers;

  /// Assigned farmers
  String get staffAssignedFarmers;

  /// Village farmer services
  String get staffManagedFarmers;

  /// Content details
  String get staffContentDetail;


  /// Conversation
  String get chatConversation;

  /// Messages
  String get chatConversations;

  /// Write a message…
  String get chatMessageHint;

  /// Send message
  String get chatSend;

  /// You
  String get chatYou;

  /// Conversation activity
  String get chatActivity;

  /// No incoming conversations yet.
  String get chatNoActivity;

  /// Notifications
  String get chatNotifications;

  /// Try again
  String get chatRetry;

  /// Farm workspace
  String get navFarmWorkspace;

  /// Support & tools
  String get navSupport;

  /// Manage assigned farmers, shared water turns and advisor conversations from one place.
  String get facilitatorIntro;


}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ur'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ur':
      return AppLocalizationsUr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
