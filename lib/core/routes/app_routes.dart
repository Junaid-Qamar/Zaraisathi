/// Route names and paths, kept in one place to avoid typos.
abstract final class AppRoutes {
  static const splash = 'splash';
  static const welcome = 'welcome';
  static const login = 'login';
  static const forgotPassword = 'forgotPassword';
  static const registerFarmer = 'registerFarmer';
  static const applyAdvisor = 'applyAdvisor';
  static const applyFacilitator = 'applyFacilitator';

  static const farms = 'farms';
  static const farmNew = 'farmNew';
  static const farmDetail = 'farmDetail';
  static const farmEdit = 'farmEdit';
  static const farmLocation = 'farmLocation';
  static const crops = 'crops';
  static const cropNew = 'cropNew';
  static const cropDetail = 'cropDetail';
  static const cropEdit = 'cropEdit';

  static const irrigation = 'irrigation';
  static const scheduleNew = 'scheduleNew';
  static const recordNew = 'recordNew';
  static const water = 'water';
  static const waterIntelligence = 'waterIntelligence';
  static const villageWater = 'villageWater';
  static const waterAlerts = 'waterAlerts';
  static const advisorAlerts = 'advisorAlerts';

  static const askAdvisor = 'askAdvisor';
  static const farmerRequest = 'farmerRequest';
  static const guidance = 'guidance';
  static const community = 'community';
  static const advisorRequest = 'advisorRequest';
  static const advisorFarmer = 'advisorFarmer';
  static const registerManaged = 'registerManaged';

  static const ai = 'ai';
  static const adminUser = 'adminUser';

  static const splashPath = '/';
  static const welcomePath = '/welcome';
  static const verifyEmailPath = '/verify-email';
  static const completeProfilePath = '/complete-profile';
  static const pendingPath = '/pending';
  static const suspendedPath = '/suspended';

  // Each role has its own area: /farmer, /advisor, /facilitator, /admin.
  static String homeName(String role) => '${role}Home';
  static String profileName(String role) => '${role}Profile';
  static String passwordName(String role) => '${role}Password';
}
