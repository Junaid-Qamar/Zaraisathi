// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get zoomIn => "Zoom in";

  @override
  String get zoomOut => "Zoom out";

  @override
  String get signInWelcome => "Welcome back";

  @override
  String get signInSubtitle => "Sign in to manage your farms and stay on top of your season.";

  @override
  String get signUpTitle => "Start growing smarter";

  @override
  String get signUpSubtitle => "Create your account and bring all your farming records together.";

  @override
  String get signInTab => "Sign in";

  @override
  String get signUpTab => "Sign up";

  @override
  String get joinTeam => "Join as a farming professional";

  @override
  String get partnerTitle => "Make a difference in agriculture";

  @override
  String get partnerSubtitle => "Apply to support farmers. Your application will be reviewed by an administrator.";

  @override
  String get authPhotoHeadline => "Grow with confidence.";

  @override
  String get authPhotoSubtitle => "Your fields, crops and decisions — all in one place.";

  @override
  String get dashboardIntro => "Here is how your farm is doing today.";

  @override
  String get waterTrend => "Water usage";

  @override
  String get last7Days => "7 days";

  @override
  String get last30Days => "30 days";

  @override
  String get waterTrendHelp => "Recorded and estimated water use";

  @override
  String get cropMix => "Crop portfolio";

  @override
  String get cropMixHelp => "Active crops by type";

  @override
  String get noWaterTrend => "Record an irrigation to start seeing your water usage.";

  @override
  String get geminiAdvisor => "Gemini crop advisor";

  @override
  String get geminiPowered => "Powered by Google Gemini";

  @override
  String get askGemini => "Ask Gemini";

  @override
  String get farmLocation => "Farm location";

  @override
  String get locationDescription => "Save the coordinates of your field to inspect its surroundings and satellite imagery.";

  @override
  String get locationNotSet => "No location saved yet";

  @override
  String get locationSavedLabel => "Location selected";

  @override
  String get useCurrentLocation => "Use current location";

  @override
  String get locating => "Getting location…";

  @override
  String get locationPermission => "Allow location access to use your device position, or enter coordinates manually.";

  @override
  String get locationUnavailable => "Device location is unavailable. Turn on location services or enter coordinates manually.";

  @override
  String get locationOffline => "Map imagery requires an internet connection. You can still save coordinates.";

  @override
  String get openSatellite => "Open satellite map";

  @override
  String get openMapSearch => "Find farm on map";

  @override
  String get satelliteHelp => "Explore your field in Google Maps satellite view. Copy coordinates back here to save them.";

  @override
  String get coordinatePairRequired => "Enter both latitude and longitude, or leave both empty.";

  @override
  String get copyCoordinates => "Copy coordinates";

  @override
  String get coordinatesCopied => "Coordinates copied";

  @override
  String get mapOpenFailed => "Could not open the map. Check your browser or connection.";

  @override
  String get mapIllustration => "Illustrative field photo, not satellite imagery.";

  @override
  String get viewSatellite => "Satellite view";

  @override
  String get locationPrivacy => "Location is requested only when you tap the button. Opening the map sends the selected location to Google Maps.";

  @override
  String get farmDashboard => "Farm overview";

  @override
  String get farmLocationManage => "Locate your fields";

  @override
  String get farmLocationDesc => "Save field coordinates and explore satellite imagery.";

  @override
  String get fieldMapSetup => "Field mapping";

  @override
  String get locationAccuracy => "Device location is an estimate, not a surveyed boundary.";

  @override
  String get editLocation => "Edit location";

  @override
  String get locationInputHint => "Paste coordinates or full Maps link";

  @override
  String get locationUseCoordinates => "Use coordinates";

  @override
  String get locationInvalid => "Enter valid latitude and longitude.";

  @override
  String get farmAnalytics => "Farm analytics";

  @override
  String get fieldCount => "Mapped fields";

  @override
  String get upcomingIrrigation => "Next irrigation";

  @override
  String get farmMapNoKey => "Open Google Maps for satellite imagery. No map API key is required.";

  @override
  String get authPartnerApply => "Apply for a professional role";

  @override
  String get appName => 'ZaraiSaathi';

  @override
  String get tagline => 'Smart Farming, Better Future.';

  @override
  String get welcomeMessage =>
      'Manage your farms, plan irrigation and talk to agriculture advisors.';

  @override
  String get login => 'Log in';

  @override
  String get registerFarmer => 'Register as farmer';

  @override
  String get applyAdvisor => 'Apply as advisor';

  @override
  String get applyFacilitator => 'Apply as village facilitator';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get language => 'Language';

  @override
  String get offlineNotice => 'No network connection.';

  @override
  String get startingUp => 'Starting ZaraiSaathi';

  @override
  String get startupFailed =>
      'Could not connect to Firebase. Check the setup steps in docs/FIREBASE_SETUP.md.';

  @override
  String get retry => 'Retry';

  @override
  String get pageNotFound => 'Page not found';

  @override
  String get backHome => 'Back to home';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get currentPassword => 'Current password';

  @override
  String get newPassword => 'New password';

  @override
  String get fullName => 'Full name';

  @override
  String get phone => 'Mobile number';

  @override
  String get village => 'Village';

  @override
  String get district => 'District';

  @override
  String get createAccount => 'Create account';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get sendResetLink => 'Send reset link';

  @override
  String get resetSent =>
      'If an account exists for this email, a reset link has been sent.';

  @override
  String get verifyEmail => 'Verify your email';

  @override
  String get verifyEmailMessage =>
      'Open the link we emailed you, then come back here. Check the spam folder too.';

  @override
  String get iHaveVerified => 'I have verified';

  @override
  String get resendEmail => 'Send email again';

  @override
  String get verificationSent => 'Verification email sent.';

  @override
  String get completeProfile => 'Complete your profile';

  @override
  String get accountType => 'Account type';

  @override
  String get approvalPending => 'Waiting for approval';

  @override
  String get pendingMessage =>
      'An administrator must approve your application.';

  @override
  String get accountSuspended => 'Account suspended';

  @override
  String get suspendedMessage => 'Please contact the administrator.';

  @override
  String get welcomeUser => 'Welcome';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get changePassword => 'Change password';

  @override
  String get logout => 'Log out';

  @override
  String get logoutQuestion => 'Do you want to log out?';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get saved => 'Saved.';

  @override
  String get roleFarmer => 'Farmer';

  @override
  String get roleAdvisor => 'Agriculture advisor';

  @override
  String get roleFacilitator => 'Village facilitator';

  @override
  String get roleAdmin => 'Administrator';

  @override
  String get errorRequired => 'This field is required.';

  @override
  String get errorInvalidEmail => 'Enter a valid email address.';

  @override
  String get errorWeakPassword =>
      'Use 8 or more characters with a capital letter, a small letter and a number.';

  @override
  String get errorPasswordMismatch => 'Passwords do not match.';

  @override
  String get errorInvalidPhone => 'Enter a mobile number like 03001234567.';

  @override
  String get errorCredentials => 'Email or password is incorrect.';

  @override
  String get errorEmailInUse => 'An account with this email already exists.';

  @override
  String get errorUserDisabled => 'This account is disabled.';

  @override
  String get errorTooManyRequests => 'Too many attempts. Try again later.';

  @override
  String get errorNetwork => 'Network error. Check your connection.';

  @override
  String get errorUnknown => 'Something went wrong. Try again.';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get farms => 'Farms';

  @override
  String get crops => 'Crops';

  @override
  String get addFarm => 'Add farm';

  @override
  String get addCrop => 'Add crop';

  @override
  String get totalFarms => 'Total farms';

  @override
  String get cultivatedArea => 'Cultivated area';

  @override
  String get activeCrops => 'Active crops';

  @override
  String get recentActivity => 'Recent activity';

  @override
  String get noActivity => 'No activity yet. Add your first farm.';

  @override
  String get searchFarms => 'Search by name or village';

  @override
  String get all => 'All';

  @override
  String get noFarms => 'No farms found.';

  @override
  String get noCrops => 'No crops here yet.';

  @override
  String get addFarmFirst => 'Add a farm before adding a crop.';

  @override
  String get notFound => 'This record was not found.';

  @override
  String get farmName => 'Farm';

  @override
  String get province => 'Province';

  @override
  String get landArea => 'Land area';

  @override
  String get landUnit => 'Land unit';

  @override
  String get soilType => 'Soil type';

  @override
  String get waterSource => 'Irrigation source';

  @override
  String get latitude => 'Latitude (optional)';

  @override
  String get longitude => 'Longitude (optional)';

  @override
  String get coordinates => 'Location';

  @override
  String get createdOn => 'Added on';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String get deleteFarmQuestion =>
      'Delete this farm and all its crops? This cannot be undone.';

  @override
  String get deleteCropQuestion => 'Delete this crop? This cannot be undone.';

  @override
  String get cropLabel => 'Crop';

  @override
  String get customName => 'Variety or name (optional)';

  @override
  String get growthStage => 'Growth stage';

  @override
  String get plantingDate => 'Planting date';

  @override
  String get harvestDate => 'Expected harvest date';

  @override
  String get irrigationNeeds => 'Irrigation requirements';

  @override
  String get notes => 'Notes';

  @override
  String get history => 'History';

  @override
  String get moveTo => 'Move to';

  @override
  String get unitAcre => 'acre';

  @override
  String get unitKanal => 'kanal';

  @override
  String get unitHectare => 'hectare';

  @override
  String get soilLoam => 'Loam';

  @override
  String get soilClay => 'Clay';

  @override
  String get soilSandy => 'Sandy';

  @override
  String get soilSilt => 'Silt';

  @override
  String get soilSaline => 'Saline';

  @override
  String get soilUnknown => 'Not sure';

  @override
  String get sourceCanal => 'Canal';

  @override
  String get sourceTubewell => 'Tubewell';

  @override
  String get sourceRain => 'Rain';

  @override
  String get sourceRiver => 'River';

  @override
  String get sourceOther => 'Other';

  @override
  String get cropWheat => 'Wheat';

  @override
  String get cropRice => 'Rice';

  @override
  String get cropCotton => 'Cotton';

  @override
  String get cropSugarcane => 'Sugarcane';

  @override
  String get cropMaize => 'Maize';

  @override
  String get cropPotato => 'Potato';

  @override
  String get cropVegetables => 'Vegetables';

  @override
  String get cropOther => 'Other';

  @override
  String get stageSowing => 'Sowing';

  @override
  String get stageGermination => 'Germination';

  @override
  String get stageVegetative => 'Vegetative growth';

  @override
  String get stageFlowering => 'Flowering';

  @override
  String get stageMaturity => 'Maturity';

  @override
  String get stageHarvested => 'Harvested';

  @override
  String get errorInvalidNumber => 'Enter a valid number.';

  @override
  String get errorAreaTooLarge =>
      'The crop area cannot be larger than the farm.';

  @override
  String get errorHarvestDate => 'Harvest date must be after planting date.';

  @override
  String get irrigation => 'Irrigation';

  @override
  String get water => 'Water';

  @override
  String get scheduleIrrigation => 'Schedule irrigation';

  @override
  String get recordWater => 'Record water';

  @override
  String get upcoming => 'Next irrigation';

  @override
  String get nothingScheduled => 'Nothing scheduled.';

  @override
  String get overdue => 'Overdue';

  @override
  String get markDone => 'Mark as done (use estimate)';

  @override
  String get reschedule => 'Reschedule';

  @override
  String get estimated => 'Estimated';

  @override
  String get recorded => 'Entered by you';

  @override
  String get litres => 'litres';

  @override
  String get thousandLitres => '(thousand litres)';

  @override
  String get noWaterData => 'No water records for this period.';

  @override
  String get deleteRecordQuestion => 'Delete this water record?';

  @override
  String get deletedItem => 'Deleted item';

  @override
  String get addCropFirst => 'Add an active crop first.';

  @override
  String get estimate => 'Estimate';

  @override
  String get lastIrrigation => 'Last irrigation (or planting)';

  @override
  String get intervalDays => 'Suggested gap in days';

  @override
  String get nextSuggested => 'Suggested date';

  @override
  String get estimateWarning =>
      'This is only an estimate from sample rules, not expert advice. Check your soil and ask an agriculture advisor.';

  @override
  String get tipClay => 'Tip: clay holds water. Avoid standing water.';

  @override
  String get tipSandy =>
      'Tip: sandy soil drains fast. Give less water more often.';

  @override
  String get tipGeneral =>
      'Tip: irrigate in the early morning or evening, and check soil moisture first.';

  @override
  String get date => 'Date';

  @override
  String get usePump => 'Calculate from pump';

  @override
  String get pumpFlow => 'Pump flow (litres per second)';

  @override
  String get hoursRun => 'Hours run';

  @override
  String get waterLitres => 'Water (litres)';

  @override
  String get daily => 'Daily';

  @override
  String get weekly => 'Weekly';

  @override
  String get monthly => 'Monthly';

  @override
  String get byFarm => 'By farm';

  @override
  String get water30Days => 'Water, last 30 days';

  @override
  String get reminderNotice =>
      'A reminder appears on your dashboard when irrigation is due.';

  @override
  String get askAdvisor => 'Ask advisor';

  @override
  String get guidance => 'Guidance';

  @override
  String get backToFarmers => 'Back to my farmers';

  @override
  String get requests => 'Questions';

  @override
  String get farmers => 'Farmers';

  @override
  String get search => 'Search';

  @override
  String get publish => 'Publish';

  @override
  String get details => 'Details';

  @override
  String get titleLabel => 'Title';

  @override
  String get nothingYet => 'Nothing here yet.';

  @override
  String get question => 'Question';

  @override
  String get reply => 'Reply';

  @override
  String get startReview => 'Start review';

  @override
  String get closeQuestion => 'Close question';

  @override
  String get chooseAdvisor => 'Your advisor';

  @override
  String get advisorConsent =>
      'The advisor you choose can see your farms, crops and irrigation.';

  @override
  String get noAdvisors => 'No approved advisor yet.';

  @override
  String get advisorNote => 'Advisor note';

  @override
  String get consent =>
      'The farmer has agreed that I record their information.';

  @override
  String get users => 'Users';

  @override
  String get content => 'Content';

  @override
  String get logs => 'Activity';

  @override
  String get activate => 'Approve / reactivate';

  @override
  String get suspend => 'Suspend';

  @override
  String get assignTo => 'Assign to';

  @override
  String get announcements => 'Announcements';

  @override
  String get villages => 'Villages';

  @override
  String get categories => 'Categories';

  @override
  String get addVillage => 'Add village';

  @override
  String get addCategory => 'Add category';

  @override
  String get categoryPest => 'Pests and disease';

  @override
  String get categorySoil => 'Soil';

  @override
  String get categoryFertilizer => 'Fertilizer';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusUnderReview => 'Under review';

  @override
  String get statusAnswered => 'Answered';

  @override
  String get statusClosed => 'Closed';

  @override
  String get syncDone => 'All changes are saved';

  @override
  String get syncing => 'Syncing...';

  @override
  String get syncWaiting => 'Waiting to sync';

  @override
  String get irrigationDue => 'Irrigation due today or overdue';

  @override
  String get predictionTitle => 'Predicted water use next week';

  @override
  String get predictionNeedsData =>
      'Record water in at least 3 different weeks to see a prediction.';

  @override
  String get predictionNote =>
      'Linear regression on your recorded water. It is an estimate only.';

  @override
  String get aiAdvisor => 'AI crop advisor';

  @override
  String get aiIntro => 'Ask about your crops or send a photo of a sick plant.';

  @override
  String get aiPromptWeek => 'What should I do this week?';

  @override
  String get aiPromptWater => 'When should I irrigate?';

  @override
  String get aiPromptPest => 'Which pests should I watch for?';

  @override
  String get aiCheckPhoto => 'What is wrong with this plant?';

  @override
  String get camera => 'Take photo';

  @override
  String get gallery => 'Choose photo';

  @override
  String get askAi => 'Get AI advice';

  @override
  String get aiError =>
      'The AI is not available. Check your internet, or ask the administrator to enable AI in Firebase.';

  @override
  String get aiSetupRequired => "Gemini could not verify this app. For local development, reuse your registered App Check debug token. For a published app, ask the administrator to check App Check.";

  @override
  String get aiDisclaimer =>
      'AI can be wrong. Your question, photo and farm details are sent to Google\'s AI. Confirm important decisions with an agriculture officer.';

  @override
  String get startHere => 'Start here: add your first farm.';

  @override
  String get areaHelp =>
      'First choose the unit, then type the area. 1 acre (killa) = 8 kanal = 160 marla = 43,560 sq ft = 4,047 sq m. Here 1 marla = 272.25 sq ft; if your area uses 225 sq ft marla, enter square feet.';

  @override
  String get areaExample => 'Example: 2.5';

  @override
  String get unitMarla => 'Marla';

  @override
  String get unitSquareFoot => 'Square feet';

  @override
  String get unitSquareMeter => 'Square metres';

  @override
  String get roleLabel => 'Role';

  @override
  String get manageFarm => 'Manage farms, crops and water';

  @override
  String get deleteUserData => 'Delete this user\'s data';

  @override
  String get deleteAccount => 'Delete my account';

  @override
  String get deleteAccountWarning =>
      'This permanently deletes your account and records.';

  @override
  String get accountDeleted => 'Account deleted';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get privacyText => "ZaraiSaathi stores your name, email, phone, village, district and your farm, crop, irrigation and question records in Google Firebase, to run the app. An advisor you choose, your village facilitator and the administrator can see your records. When you use the AI advisor, your question, any photo you attach and farm details (without your name, phone or GPS) are sent to Google's Gemini service. We do not sell your data or show adverts. You can delete your account and records from your profile screen. Activity log entries kept by administrators may remain. Farm locations are optional and are saved with farm records. Device location is requested only on your action. Opening Google Maps or the optional MapTiler preview shares the selected location with that provider.";

  @override
  String get quickActions => 'Quick actions';

  @override
  String get viewAll => 'View all';

  @override
  String get aiOffline => 'The AI advisor needs internet. Your question and photo can wait until you reconnect.';

  @override
  String get aiPhotoTooLarge => 'Choose a photo smaller than 8 MB.';

  @override
  String get aiPhotoUnsupported => 'Choose a readable JPG, PNG or WebP image.';

  @override
  String get removePhoto => 'Remove photo';
  @override
  String get waterIntelligence => "Water intelligence";

  @override
  String get waterIntelligenceIntro => "Forecasts, crop water demand and conservation in one place.";

  @override
  String get weatherForecast => "Farm weather forecast";

  @override
  String get weatherConsent => "Load the forecast using a rounded location (about 1 km precision). No name or account details are sent to Open-Meteo.";

  @override
  String get weatherNoLocation => "Add a farm location to get a local forecast.";

  @override
  String get weatherFailed => "Forecast unavailable. Please check your connection and retry.";

  @override
  String get weatherForecastNote => "Forecast: Open-Meteo • Pakistan time • not a field measurement.";

  @override
  String get weatherUpdated => "Fetched";

  @override
  String get weatherRain => "Rain";

  @override
  String get weatherRainChance => "Rain chance";

  @override
  String get weatherWind => "Wind";

  @override
  String get weatherET => "Reference ET₀";

  @override
  String get weatherClear => "Clear";

  @override
  String get weatherCloudy => "Cloudy";

  @override
  String get weatherFog => "Fog";

  @override
  String get weatherSnow => "Snow";

  @override
  String get weatherThunder => "Thunderstorms";

  @override
  String get weatherRainy => "Rainy";

  @override
  String get waterDemandTitle => "3-day crop water balance";

  @override
  String get waterCropET => "Estimated crop demand";

  @override
  String get waterRainContribution => "Assumed rain contribution";

  @override
  String get waterNetDemand => "Indicative net demand";

  @override
  String get waterDemandNote => "Planning estimate only: crop-stage coefficients and 50% of predicted rain are assumptions. Actual irrigation depends on soil moisture, losses, local conditions and advisor guidance. Do not skip or change irrigation on this estimate alone.";

  @override
  String get waterUnsupported => "A reliable estimate is unavailable for this crop or area. Ask your advisor.";

  @override
  String get waterRainReview => "Rain forecast: check soil and review the irrigation plan with your advisor.";

  @override
  String get waterDryReview => "Review soil moisture and the next planned irrigation.";

  @override
  String get waterComparison => "Recorded water comparison";

  @override
  String get waterPrevious14 => "Previous 14 days";

  @override
  String get waterRecent14 => "Latest 14 completed days";

  @override
  String get waterComparisonNote => "Same crop, recorded water only. A difference is not proven savings: weather, growth and missing records can change totals.";

  @override
  String get waterComparisonEmpty => "Record actual water in both 14-day periods to compare.";

  @override
  String get waterRecordedLower => "Lower recorded use";

  @override
  String get waterRecordedHigher => "Higher recorded use";

  @override
  String get waterAlerts => "Water alerts";

  @override
  String get waterAlertsIntro => "Daily checks can run on the server when the app is closed. Enable alerts to consent to sending rounded farm coordinates to the weather service.";

  @override
  String get waterAlertsEnable => "Enable daily irrigation alerts";

  @override
  String get waterEmailEnable => "Send important alerts to my verified email";

  @override
  String get waterEmailNote => "Email delivery requires administrator setup. SMS and sensor integration are not enabled yet.";

  @override
  String get waterAlertEmpty => "No alerts yet. Enable daily checks and ask your administrator to deploy the scheduler.";

  @override
  String get waterAlertRain => "Rain expected — review irrigation";

  @override
  String get waterAlertDue => "Irrigation plan needs review";

  @override
  String get waterAlertAdvisor => "Advisor replied to your question";

  @override
  String get waterAlertQuestion => "New question from a farmer";

  @override
  String get waterAlertTurn => "Upcoming shared water turn";

  @override
  String get waterMarkRead => "Mark as read";

  @override
  String get waterVillage => "Village water coordination";

  @override
  String get waterVillageIntro => "Coordinate your assigned water turns and report shortages or leakage to your facilitator.";

  @override
  String get waterTurn => "Water turn";

  @override
  String get waterAddTurn => "Add water turn";

  @override
  String get waterTurnCompleted => "Turn completed";

  @override
  String get waterReport => "Report water issue";

  @override
  String get waterIssueShortage => "Water shortage";

  @override
  String get waterIssueLeak => "Leakage / damaged channel";

  @override
  String get waterIssueOther => "Other water issue";

  @override
  String get waterReports => "Water issue reports";

  @override
  String get waterResolved => "Resolved";

  @override
  String get waterResolve => "Mark resolved";

  @override
  String get waterTurnNote => "A coordination record, not a legal change to canal allocation. Confirm your turn locally.";

  @override
  String get waterFacilitatorOnly => "Your facilitator records and confirms shared turns.";

  @override
  String get waterIot => "Soil moisture sensors";

  @override
  String get waterIotSoon => "Coming soon";

  @override
  String get waterIotNote => "Optional smart sensors will help measure field moisture. No hardware is needed for current tools.";

  @override
  String get waterSat => "Satellite field view";

  @override
  String get waterSatNote => "Open your saved location in satellite view. It does not measure soil moisture or crop health.";

  @override
  String get waterAskIntro => "Ask an advisor to review your crop and forecast.";

  @override
  String get waterAlertPreferences => "Notification preferences";

  @override
  String get waterAdvisorOpen => "Open water alerts";

  @override
  String get waterNoFarm => "Add a farm to get started.";

  @override
  String get waterAlertReview => "Daily crop water review";

  @override
  String get waterGeminiReview => "Explain this forecast with Gemini";

  @override
  String get waterForecastPrivacy => "Review the generated prompt before sending it.";

  @override
  String get locationWait => "Wait for GPS before saving.";

  @override
  String get locationDraft => "Selected location · press Save to confirm";

  @override
  String get locationReview => "Check the selected location before saving.";

  @override
  String get locationSaveAction => "Save farm location";

  @override
  String get locationSaving => "Saving…";

  @override
  String get locationConfirmed => "Farm location saved to Firebase.";

  @override
  String get locationSaveFailed => "Location was not confirmed. Check your connection or permissions and try again.";

  @override
  String get locationSaveHint => "Select a pin or use GPS, then press Save. Confirming a new location requires internet access.";

  @override
  String get farmRequiredDetails => "Complete the required farm details before saving.";

  @override
  String get dashboardWaterTitle => "Every drop counts.";

  @override
  String get dashboardWaterSubtitle => "Plan irrigation around your fields and the weather.";

  @override
  String get dashboardWeatherTitle => "Field weather";

  @override
  String get dashboardWeatherEmpty => "Add a farm location to see a local forecast.";

  @override
  String get dashboardWeatherReady => "Seven-day field forecast";

  @override
  String get dashboardWeatherToday => "Today’s forecast";

  @override
  String get dashboardWeatherOpen => "Weather & water";

  @override
  String get dashboardWeatherFarm => "Select field";

  @override
  String get dashboardPlan => "Plan irrigation";

  @override
  String get weatherRainChanceLabel => "Rain chance";

  @override
  String get weatherRainAmountLabel => "Expected rain";

  @override
  String get farmPortfolio => "Your fields";

  @override
  String get farmPortfolioIntro => "Manage field locations, soil and local forecasts.";

  @override
  String get mappedFields => "Location saved";

  @override
  String get searchFields => "Search farm, village or district";

  @override
  String get fieldsWithoutLocation => "Without location";

  @override
  String get clearFilters => "Clear filters";

  @override
  String get noFilterResults => "No records match your filters.";

  @override
  String get cropPortfolio => "Crop portfolio";

  @override
  String get cropPortfolioIntro => "Track growth stages and harvest dates for each field.";

  @override
  String get searchCrops => "Search crops or stages";

  @override
  String get irrigationWorkspace => "Irrigation planner";

  @override
  String get irrigationWorkspaceIntro => "Plan watering, then record exactly how much water was used.";

  @override
  String get dueTodayOrEarlier => "Due today or earlier";

  @override
  String get recordActualWater => "Record actual water";

  @override
  String get completeWithEstimate => "Complete using estimate";

  @override
  String get completeEstimateNote => "This will complete the plan with an estimated amount, not a measured water record.";

  @override
  String get deleteScheduleConfirm => "Delete this irrigation plan?";

  @override
  String get irrigationCompleted => "Water saved and irrigation plan completed.";

  @override
  String get linkedRecordFailed => "The plan was not completed. Check the connection or refresh if it was already completed.";

  @override
  String get linkedRecordOnline => "Connect to the internet to complete or reschedule a plan.";

  @override
  String get linkedRecordIntro => "Enter the water actually used. Saving also completes this plan.";

  @override
  String get recordWaterIntro => "Enter litres directly, or calculate from pump flow and running time.";

  @override
  String get planIrrigationIntro => "Choose a crop, date and planned water amount.";

  @override
  String get plannedWaterAmount => "Planned water (litres)";

  @override
  String get plannedAmountOptional => "Leave empty to use the recommendation, or enter your own amount.";

  @override
  String get plannedAmountRequired => "Enter a positive amount to plan irrigation.";

  @override
  String get waterReportTitle => "Water usage report";

  @override
  String get waterReportIntro => "Compare your entered amounts with estimates and review trends.";

  @override
  String get lastSevenDays => "7 days";

  @override
  String get lastThirtyDays => "30 days";

  @override
  String get lastNinetyDays => "90 days";

  @override
  String get waterUsageTrend => "Water use over time";

  @override
  String get advisorReplies => "Advisor responses";

  @override
  String get noAdvisorReplies => "No responses yet. Replies will appear here.";

  @override
  String get advisorReplyHint => "Write a practical recommendation";

  @override
  String get closeQuestionConfirm => "Close this question? The advisor will no longer be able to reply.";

  @override
  String get advisorFieldReview => "Field review";

  @override
  String get advisorFieldReviewIntro => "Review assigned farms, crop stages, weather and irrigation plans.";

  @override
  String get contentDraftRetry => "Not saved. Your draft is still here; check the connection and try again.";

  @override
  String get confirmRoleChange => "Confirm account role change";


  @override
  String get staffRequestBreakdown => "Request breakdown";

  @override
  String get staffOldestFirst => "Oldest first";

  @override
  String get staffNewestFirst => "Newest first";

  @override
  String get staffPendingFirst => "Pending first";

  @override
  String get staffNameOrder => "Name A–Z";

  @override
  String get staffSelectField => "Select a farm";

  @override
  String get staffSearchContent => "Search content";

  @override
  String get staffSearchFarmers => "Search farmers";

  @override
  String get staffAssignedFarmers => "Assigned farmers";

  @override
  String get staffManagedFarmers => "Village farmer services";

  @override
  String get staffContentDetail => "Content details";


  @override
  String get chatConversation => "Conversation";

  @override
  String get chatConversations => "Messages";

  @override
  String get chatMessageHint => "Write a message…";

  @override
  String get chatSend => "Send message";

  @override
  String get chatYou => "You";

  @override
  String get chatActivity => "Conversation activity";

  @override
  String get chatNoActivity => "No incoming conversations yet.";

  @override
  String get chatNotifications => "Notifications";

  @override
  String get chatRetry => "Try again";

  @override
  String get navFarmWorkspace => "Farm workspace";

  @override
  String get navSupport => "Support & tools";

  @override
  String get facilitatorIntro => "Manage assigned farmers, shared water turns and advisor conversations from one place.";

}
