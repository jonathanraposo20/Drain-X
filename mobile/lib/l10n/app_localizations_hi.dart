// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appName => 'ड्रेन-एक्स';

  @override
  String get welcome => 'स्वागत है';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get save => 'सहेजें';

  @override
  String get retry => 'पुनः प्रयास करें';

  @override
  String get loading => 'लोड हो रहा है...';

  @override
  String get error => 'त्रुटि';

  @override
  String get success => 'सफल';

  @override
  String get settings => 'सेटिंग्स';

  @override
  String get language => 'भाषा';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageKonkani => 'कोंकणी';

  @override
  String get languageHindi => 'हिन्दी';

  @override
  String get languageMarathi => 'मराठी';

  @override
  String get statusReported => 'रिपोर्ट किया गया';

  @override
  String get statusVerified => 'सत्यापित';

  @override
  String get statusAssigned => 'सौंपा गया';

  @override
  String get statusInvestigating => 'जांच जारी';

  @override
  String get statusResolved => 'समाधान हुआ';

  @override
  String get statusRejected => 'अस्वीकृत';

  @override
  String get severityCritical => 'अतिगंभीर';

  @override
  String get severityHigh => 'उच्च';

  @override
  String get severityMedium => 'मध्यम';

  @override
  String get severityLow => 'निम्न';

  @override
  String get categoryDrainBlockage => 'नाला अवरोध';

  @override
  String get categoryFlooding => 'जलभराव / बाढ़';

  @override
  String get categoryWaterContamination => 'जल प्रदूषण';

  @override
  String get categoryInfrastructureDamage => 'बुनियादी ढांचा क्षति';

  @override
  String get categoryOther => 'अन्य';

  @override
  String get syncStatusPending => 'सिंक लंबित';

  @override
  String get syncStatusInProgress => 'सिंक हो रहा है';

  @override
  String get syncStatusSynced => 'सिंक पूर्ण';

  @override
  String get syncStatusConflict => 'टकराव';

  @override
  String get syncStatusAuthRequired => 'साइन-इन आवश्यक';

  @override
  String get syncStatusFailed => 'विफल';

  @override
  String get alertSeverityCritical => 'अतिगंभीर';

  @override
  String get alertSeverityHigh => 'उच्च';

  @override
  String get alertSeverityWarning => 'चेतावनी';

  @override
  String get alertSeverityInfo => 'सूचना';

  @override
  String get alertStatusActive => 'सक्रिय';

  @override
  String get alertStatusResolved => 'सुलझाया गया';

  @override
  String get alertUnknownSection => 'अज्ञात क्षेत्र';

  @override
  String get alertSystemTitle => 'सिस्टम चेतावनी';

  @override
  String alertIssuedAt(String time) {
    return 'जारी: $time';
  }

  @override
  String alertIssuedAndResolvedAt(String issuedTime, String resolvedTime) {
    return 'जारी: $issuedTime • समाधान: $resolvedTime';
  }

  @override
  String get alertResolving => 'सुलझाया जा रहा है...';

  @override
  String get alertResolve => 'समाधान करें';

  @override
  String get sourceDemoSeed => 'डेमो';

  @override
  String get sourceSensor => 'सेंसर';

  @override
  String get sourceCitizen => 'नागरिक';

  @override
  String get locationUnavailable => 'स्थान उपलब्ध नहीं';

  @override
  String locationDemoSuffix(String coords) {
    return '$coords (अनुरूपित)';
  }

  @override
  String get syncQueueTitle => 'ऑफ़लाइन सिंक कतार';

  @override
  String syncQueueIncidentTitle(String incidentId) {
    return 'लंबित सिंक ($incidentId)';
  }

  @override
  String get syncNow => 'अभी सिंक करें';

  @override
  String get syncing => 'सिंक हो रहा है';

  @override
  String get syncOnline => 'ऑनलाइन';

  @override
  String get syncOffline => 'ऑफ़लाइन';

  @override
  String get syncNever => 'कभी नहीं';

  @override
  String syncSummaryLine(String network, String lastSync, int ops, int photos) {
    return '$network • अंतिम सिंक: $lastSync • लंबित: $ops कार्य, $photos फ़ोटो';
  }

  @override
  String get syncQueueEmpty =>
      'सभी लंबित अपडेट और साक्ष्य फ़ोटो सिंक हो चुके हैं।';

  @override
  String get syncOpStatusUpdate => 'स्थिति अपडेट';

  @override
  String get syncOpEvidenceUpload => 'साक्ष्य अपलोड';

  @override
  String syncFilesAwaiting(String files) {
    return 'अपलोड के लिए लंबित फ़ाइलें: $files';
  }

  @override
  String get syncRetryAfterSignIn => 'साइन-इन के बाद पुनः प्रयास करें';

  @override
  String get mapLoading => 'मानचित्र लोड हो रहा है…';

  @override
  String get mapTilesUnavailable => 'मानचित्र टाइल्स उपलब्ध नहीं हैं';

  @override
  String get mapAttribution => '© OpenStreetMap';

  @override
  String get validatorDescriptionRequired => 'विवरण आवश्यक है';

  @override
  String get validatorDescriptionMinLength =>
      'विवरण कम से कम 3 अक्षरों का होना चाहिए';

  @override
  String get validatorDescriptionMaxLength =>
      'विवरण 1000 अक्षरों से अधिक नहीं हो सकता';

  @override
  String get validatorLatitudeRequired => 'अक्षांश आवश्यक है';

  @override
  String get validatorLongitudeRequired => 'देशांतर आवश्यक है';

  @override
  String get validatorInvalidNumber => 'मान्य संख्या दर्ज करें';

  @override
  String get validatorLatitudeRange => 'अक्षांश -90 और 90 के बीच होना चाहिए';

  @override
  String get validatorLongitudeRange => 'देशांतर -180 और 180 के बीच होना चाहिए';

  @override
  String get validatorFullNameRequired => 'अपना पूरा नाम दर्ज करें';

  @override
  String get validatorFullNameMinLength =>
      'पूरा नाम कम से कम 2 अक्षरों का होना चाहिए';

  @override
  String get validatorEmailRequired => 'अपना ईमेल पता दर्ज करें';

  @override
  String get validatorEmailInvalid => 'मान्य ईमेल पता दर्ज करें';

  @override
  String get validatorPasswordRequired => 'अपना पासवर्ड दर्ज करें';

  @override
  String get validatorPasswordMinLength =>
      'पासवर्ड कम से कम 8 अक्षरों का होना चाहिए';

  @override
  String get validatorConfirmPasswordRequired => 'अपना पासवर्ड पुष्टि करें';

  @override
  String get validatorPasswordsDoNotMatch => 'पासवर्ड मेल नहीं खाते';

  @override
  String get locationGpsDisabled =>
      'डिवाइस की लोकेशन सेवा (GPS) बंद है। कृपया सेटिंग्स में लोकेशन चालू करें।';

  @override
  String get locationPermissionDenied =>
      'लोकेशन अनुमति अस्वीकृत हुई। आप निर्देशांक स्वयं दर्ज कर सकते हैं या पुनः प्रयास करें।';

  @override
  String get locationPermissionDeniedForever =>
      'सिस्टम सेटिंग्स में लोकेशन अनुमति स्थायी रूप से बंद है। ऐप सेटिंग्स में अनुमति दें या निर्देशांक स्वयं दर्ज करें।';

  @override
  String get locationTimeout =>
      'GPS सिग्नल प्राप्त करने में समय समाप्त हो गया। कृपया पुनः प्रयास करें या निर्देशांक स्वयं दर्ज करें।';

  @override
  String locationFailed(String details) {
    return 'स्थान प्राप्त करने में विफल: $details';
  }

  @override
  String get welcomeSubtitle => 'एकीकृत शहरी बाढ़ बुद्धिमत्ता';

  @override
  String get welcomeDescription =>
      'तटीय शहरी जल निकासी प्रबंधन के लिए नागरिक पूर्व-चेतावनी रिपोर्टिंग और नगरपालिका क्षेत्रीय संचालन मंच।';

  @override
  String get welcomeSettingsTooltip => 'बैकएंड API URL कॉन्फ़िगर करें';

  @override
  String get welcomeApiDialogTitle => 'DRAIN-X API कॉन्फ़िगरेशन';

  @override
  String get welcomeApiDialogHint =>
      'इस डिवाइस से पहुंचने योग्य FastAPI बैकएंड पता सेट करें:';

  @override
  String get welcomeApiBaseUrlLabel => 'बेस URL';

  @override
  String get welcomeApiPresetsLabel => 'प्रीसेट:';

  @override
  String welcomeApiUrlSet(String url) {
    return 'API बेस URL सेट किया गया: $url';
  }

  @override
  String welcomeActiveSession(String name) {
    return 'सक्रिय: $name';
  }

  @override
  String get welcomeResume => 'जारी रखें';

  @override
  String get welcomeLogoutTooltip => 'लॉगआउट';

  @override
  String get welcomeSignInAccount => 'DRAIN-X खाते से साइन इन करें';

  @override
  String welcomeApiTarget(String url) {
    return 'API लक्ष्य: $url';
  }

  @override
  String get portalCitizenTitle => 'नागरिक पोर्टल';

  @override
  String get portalCitizenDesc =>
      'नाला अवरोध, जलभराव की रिपोर्ट करें और नगरपालिका समाधान ट्रैक करें।';

  @override
  String get portalMunicipalTitle => 'नगरपालिका संचालन';

  @override
  String get portalMunicipalDesc =>
      'क्षेत्रीय टीम जांच, कार्य आदेश और घटना जीवनचक्र प्रबंधन।';

  @override
  String get portalWorkerTitle => 'क्षेत्रीय कर्मचारी पोर्टल';

  @override
  String get portalWorkerDesc =>
      'जल निकासी रखरखाव टीम, कार्य जांच, निरीक्षण लॉग और साइट साक्ष्य।';

  @override
  String get roleCitizen => 'नागरिक रिपोर्टर';

  @override
  String get roleMunicipality => 'नगरपालिका अधिकारी';

  @override
  String get roleFieldWorker => 'क्षेत्रीय कर्मचारी';

  @override
  String get roleGuest => 'अप्रमाणीकृत / अतिथि';

  @override
  String get rolePrivileged => 'विशेषाधिकार भूमिका';

  @override
  String get signInAppBarTitle => 'DRAIN-X खाता साइन इन';

  @override
  String get signInHeading => 'DRAIN-X में साइन इन करें';

  @override
  String get signInSubheading =>
      'अपना पंजीकृत खाता उपयोग करें। आपका पहुँच स्तर सर्वर द्वारा सुरक्षित रूप से निर्धारित होता है।';

  @override
  String get emailLabel => 'ईमेल पता';

  @override
  String get passwordLabel => 'पासवर्ड';

  @override
  String get showPassword => 'पासवर्ड दिखाएं';

  @override
  String get hidePassword => 'पासवर्ड छिपाएं';

  @override
  String get forgotPasswordLink => 'पासवर्ड भूल गए?';

  @override
  String get signingIn => 'साइन इन हो रहा है…';

  @override
  String get signInButton => 'साइन इन';

  @override
  String get openingGoogle => 'Google खुल रहा है…';

  @override
  String get continueWithGoogle => 'Google के साथ जारी रखें';

  @override
  String get createCitizenAccount => 'नागरिक खाता बनाएं';

  @override
  String get demoAccessNote =>
      'नागरिक, नगरपालिका और कर्मचारी पोर्टल से डेमो प्रवेश अभी भी उपलब्ध है।';

  @override
  String get signInFailedGeneric =>
      'साइन इन करने में असमर्थ। कृपया पुनः प्रयास करें।';

  @override
  String get googleSignInBrowserPrompt =>
      'DRAIN-X पर लौटने के लिए अपने ब्राउज़र में Google साइन-इन पूरा करें।';

  @override
  String get googleSignInCancelled => 'Google साइन-इन रद्द कर दिया गया।';

  @override
  String get googleSignInFailedGeneric =>
      'Google साइन-इन शुरू करने में असमर्थ। कृपया पुनः प्रयास करें।';

  @override
  String get registerAppBarTitle => 'नागरिक पंजीकरण';

  @override
  String get registerHeading => 'नागरिक खाता बनाएं';

  @override
  String get registerSubheading =>
      'जल निकासी समस्याएं रिपोर्ट करने और लाइव बाढ़ अलर्ट देखने के लिए पंजीकरण करें।';

  @override
  String get fullNameLabel => 'पूरा नाम';

  @override
  String get passwordHelperMin8 => 'न्यूनतम 8 अक्षर';

  @override
  String get confirmPasswordLabel => 'पासवर्ड पुष्टि करें';

  @override
  String get showConfirmPassword => 'पुष्टि पासवर्ड दिखाएं';

  @override
  String get hideConfirmPassword => 'पुष्टि पासवर्ड छिपाएं';

  @override
  String get creatingAccount => 'खाता बन रहा है…';

  @override
  String get alreadyHaveAccountSignIn => 'पहले से खाता है? साइन इन करें';

  @override
  String get registerFailedGeneric =>
      'खाता बनाने में असमर्थ। कृपया पुनः प्रयास करें।';

  @override
  String get verifyEmailHeading => 'अपना ईमेल पता सत्यापित करें';

  @override
  String get verifyEmailSentTo => 'सत्यापन लिंक भेजा गया है:';

  @override
  String get verifyEmailInstructions =>
      'अपना नागरिक खाता सक्रिय करने के लिए इस डिवाइस पर सत्यापन लिंक खोलें, फिर साइन इन करें।';

  @override
  String get resendVerificationSuccess =>
      'सत्यापन ईमेल पुनः भेजने का अनुरोध स्वीकार हो गया। कृपया इनबॉक्स और स्पैम फ़ोल्डर जांचें।';

  @override
  String get resendVerificationFailedGeneric =>
      'अभी पुनः भेजने का अनुरोध संसाधित नहीं हो सका। कृपया पुनः प्रयास करें।';

  @override
  String get requestingResend => 'पुनः अनुरोध हो रहा है…';

  @override
  String resendAvailableIn(int seconds) {
    return '$seconds सेकंड में पुनः उपलब्ध';
  }

  @override
  String get resendVerificationButton => 'सत्यापन ईमेल पुनः भेजें';

  @override
  String get backToSignIn => 'साइन इन पर वापस जाएं';

  @override
  String get resetPasswordAppBarTitle => 'पासवर्ड रीसेट करें';

  @override
  String get resetPasswordHeading => 'पासवर्ड भूल गए?';

  @override
  String get resetPasswordSubheading =>
      'पासवर्ड रीसेट लिंक प्राप्त करने के लिए अपना ईमेल पता दर्ज करें।';

  @override
  String get resetPasswordSubmittedNotice =>
      'यदि उस ईमेल पते से खाता मौजूद है, तो पासवर्ड रीसेट लिंक का अनुरोध किया गया है। कृपया अपना इनबॉक्स जांचें।';

  @override
  String get sendingRequest => 'अनुरोध भेजा जा रहा है…';

  @override
  String get sendResetLink => 'रीसेट लिंक भेजें';

  @override
  String get resetPasswordFailedGeneric =>
      'अभी पासवर्ड रीसेट नहीं हो सका। कृपया पुनः प्रयास करें।';

  @override
  String get accessDeniedTitle => 'प्रवेश अस्वीकृत';

  @override
  String get roleAuthRequiredHeading => 'भूमिका-आधारित प्राधिकरण आवश्यक';

  @override
  String get yourActiveRoleLabel => 'आपकी सक्रिय भूमिका:';

  @override
  String get requiredRoleLabel => 'आवश्यक भूमिका:';

  @override
  String get antiPrivilegeEscalationNotice =>
      'अधिकार-वृद्धि रोकथाम सूचना:\nक्लाइंट-साइड भूमिका हेरफेर और अनधिकृत पैरामीटर परिवर्तन बैकएंड सुरक्षा नीतियों द्वारा अस्वीकृत किए जाते हैं।';

  @override
  String get returnToWelcomePortal => 'स्वागत पोर्टल पर लौटें';

  @override
  String get citizenDemoAppBarTitle => 'नागरिक डेमो लॉगिन';

  @override
  String get citizenDemoHeading => 'नागरिक रिपोर्टिंग पहचान';

  @override
  String get citizenDemoSubheading => 'परीक्षण के लिए एक डेमो पहचान चुनें';

  @override
  String get citizenDemoNotice =>
      'परीक्षण MVP सूचना: वास्तविक उपयोगकर्ता पंजीकरण उत्पादन चरण में है। डेमो मोड में रिपोर्ट मेमोरी में सहेजी जाती हैं और GIS मानचित्र पर लाइव दिखती हैं।';

  @override
  String get predefinedDemoIdentities => 'पूर्व-निर्धारित डेमो पहचान';

  @override
  String get customReporterName => 'कस्टम रिपोर्टर नाम';

  @override
  String get yourNameOrHandleLabel => 'आपका नाम या निवासी पहचान';

  @override
  String get yourNameOrHandleHint => 'उदा. मारिया फर्नांडिस';

  @override
  String get enterCitizenPortal => 'नागरिक पोर्टल में प्रवेश करें';

  @override
  String get citizenAnonymous => 'अज्ञात नागरिक';

  @override
  String get municipalDemoAppBarTitle => 'नगरपालिका डेमो लॉगिन';

  @override
  String get municipalDemoHeading => 'नगरपालिका क्षेत्रीय कंसोल';

  @override
  String get municipalDemoSubheading => 'शहर जल निकासी कार्य और प्रेषण संचालन';

  @override
  String get municipalDemoNotice =>
      'डेमो मोड: मूल्यांकन के लिए पासवर्ड प्रमाणीकरण अक्षम है। अधिकारी भूमिका चुनने से जांच और टिकट स्थिति बदलने का अधिकार मिलता है।';

  @override
  String get municipalIdentityHeading => 'क्षेत्रीय अधिकारी / पर्यवेक्षक पहचान';

  @override
  String get enterMunicipalOperations => 'नगरपालिका संचालन में प्रवेश करें';

  @override
  String get workerDemoAppBarTitle => 'क्षेत्रीय कर्मचारी डेमो लॉगिन';

  @override
  String get workerDemoHeading => 'क्षेत्रीय रखरखाव टीम कंसोल';

  @override
  String get workerDemoSubheading => 'स्थल पर जल निकासी जांच और साक्ष्य प्रेषण';

  @override
  String get workerDemoNotice =>
      'डेमो मोड: मूल्यांकन के लिए पासवर्ड प्रमाणीकरण अक्षम है। क्षेत्रीय टीम पहचान चुनने से जांच लॉग, स्थिति अपडेट और फ़ोटो साक्ष्य उस इकाई से जुड़ते हैं।';

  @override
  String get workerIdentityHeading => 'क्षेत्रीय टीम / तकनीशियन पहचान';

  @override
  String get enterWorkerConsole => 'कर्मचारी कंसोल खोलें';

  @override
  String get categoryDrainOverflow => 'नाला ओवरफ़्लो';

  @override
  String get categoryWaterlogging => 'सड़क जलभराव';

  @override
  String get categoryManholeDamage => 'मैनहोल ढक्कन क्षति';

  @override
  String get categoryOtherDrainage => 'अन्य जल निकासी समस्या';

  @override
  String get categoryDescDrainBlockage =>
      'कचरा या गाद से पुलिया, जाली या पाइप अवरुद्ध';

  @override
  String get categoryDescFlooding => 'सड़कों या संपत्तियों पर गंभीर जलभराव';

  @override
  String get categoryDescWaterlogging => 'स्थानीय जलभराव और धीमी जल निकासी';

  @override
  String get categoryDescDrainOverflow =>
      'वर्षा जल अधिक होने से नाले से बाहर बहना';

  @override
  String get categoryDescManholeDamage =>
      'टूटा, खिसका या गायब मैनहोल ढक्कन खतरा';

  @override
  String get categoryDescInfrastructureDamage =>
      'टूटी नाली की दीवार, क्षतिग्रस्त पुलिया या किनारा कटाव';

  @override
  String get categoryDescOther => 'अन्य वर्षा जल या शहरी जल निकासी दोष';

  @override
  String get severitySubtitleLow =>
      'हल्का पानी जमाव, वाहनों या पैदल चलने वालों को तत्काल बाधा नहीं';

  @override
  String get severitySubtitleMedium =>
      'धीमी जल निकासी, किनारे तक पानी या जाली अवरोध दिख रहा है';

  @override
  String get severitySubtitleHigh => 'अधिक जल गहराई, यातायात बाधा या लेन बंद';

  @override
  String get severitySubtitleCritical =>
      'जलमग्न सड़कें, खुला मैनहोल या संरचनात्मक खतरा';

  @override
  String get citizenPortalTitle => 'DRAIN-X नागरिक पोर्टल';

  @override
  String get citizenAlertsTooltip => 'बाढ़ अलर्ट और सलाह';

  @override
  String get citizenRefreshReportsTooltip => 'रिपोर्ट ताज़ा करें';

  @override
  String get citizenReportHazardFab => 'खतरा रिपोर्ट करें';

  @override
  String citizenWelcomeUser(String name) {
    return 'स्वागत है, $name';
  }

  @override
  String get citizenDefaultRoleLabel => 'नागरिक';

  @override
  String get citizenBasinSubtitle =>
      'पणजी नगरपालिका क्षेत्र • नागरिक बाढ़ प्रहरी';

  @override
  String get citizenLiveSentinelBadge => 'लाइव प्रहरी';

  @override
  String get citizenKpiActiveHazards => 'सक्रिय खतरे';

  @override
  String get citizenKpiCrewAssigned => 'टीम नियुक्त';

  @override
  String get citizenKpiResolved => 'समाधान';

  @override
  String citizenSyncWarningCached(String error) {
    return 'सिंक चेतावनी: $error। कैश किया गया डेटा दिखाया जा रहा है।';
  }

  @override
  String get citizenSearchHint => 'ID (INC-XXXX) या विवरण से खोजें...';

  @override
  String get citizenFilterAllReports => 'सभी रिपोर्ट';

  @override
  String citizenFilterAllReportsCount(int count) {
    return 'सभी रिपोर्ट ($count)';
  }

  @override
  String get citizenFilterActiveHazards => 'सक्रिय खतरे';

  @override
  String citizenFilterActiveHazardsCount(int count) {
    return 'सक्रिय खतरे ($count)';
  }

  @override
  String get citizenFilterResolved => 'सुलझाए गए';

  @override
  String citizenFilterResolvedCount(int count) {
    return 'सुलझाए गए ($count)';
  }

  @override
  String get citizenFilterMySubmissions => 'मेरी रिपोर्ट';

  @override
  String get citizenFeedHeader => 'घटना लॉग और फ़ीड';

  @override
  String citizenFeedShownCount(int count) {
    return '$count दिखाए गए';
  }

  @override
  String get citizenRetryConnection => 'कनेक्शन पुनः प्रयास करें';

  @override
  String get citizenEmptySearchTitle => 'कोई मेल खाती रिपोर्ट नहीं';

  @override
  String citizenEmptySearchDesc(String query) {
    return '\"$query\" से मेल खाने वाली कोई जल निकासी रिपोर्ट नहीं है। अपना संदर्भ ID या खोज शब्द जांचें।';
  }

  @override
  String get citizenEmptyAnonTitle => 'अज्ञात रिपोर्ट जुड़ी नहीं हैं';

  @override
  String get citizenEmptyAnonDesc =>
      'नागरिक गोपनीयता के लिए अज्ञात रिपोर्ट व्यक्तिगत खाते से नहीं जुड़तीं। यदि आपने अज्ञात रिपोर्ट दर्ज की है, तो ऊपर खोज बार में ट्रैकिंग ID (जैसे INC-XXXXXXXX) खोजें।';

  @override
  String get citizenEmptyMineTitle => 'कोई रिपोर्ट नहीं मिली';

  @override
  String citizenEmptyMineDesc(String name) {
    return 'आपने \"$name\" नाम से कोई घटना दर्ज नहीं की है। नीचे दिए गए बटन से नया जल निकासी खतरा रिपोर्ट कर सकते हैं।';
  }

  @override
  String get citizenEmptyActiveTitle => 'कोई सक्रिय खतरा नहीं';

  @override
  String get citizenEmptyActiveDesc =>
      'इस समय क्षेत्र में कोई सक्रिय नाला अवरोध या बाढ़ खतरा रिपोर्ट नहीं है।';

  @override
  String get citizenEmptyResolvedTitle => 'कोई सुलझाई गई घटना नहीं';

  @override
  String get citizenEmptyResolvedDesc =>
      'इस रिपोर्टिंग चक्र में अभी तक कोई घटना सुलझी हुई चिह्नित नहीं हुई है।';

  @override
  String get citizenEmptyAllTitle => 'सिस्टम में कोई घटना नहीं';

  @override
  String get citizenEmptyAllDesc =>
      'सभी नगरपालिका नाले और पुलिया सामान्य क्षमता के भीतर काम कर रहे हैं।';

  @override
  String get citizenLogoutTitle => 'नागरिक लॉगआउट की पुष्टि करें';

  @override
  String get citizenLogoutContent =>
      'क्या आप वाकई अपना सक्रिय रिपोर्टिंग सत्र समाप्त करना चाहते हैं?';

  @override
  String get citizenLogoutButton => 'लॉगआउट';

  @override
  String get citizenAlertsTitle => 'बाढ़ अलर्ट और सलाह';

  @override
  String get citizenAlertsRefreshTooltip => 'अलर्ट ताज़ा करें';

  @override
  String get citizenAlertsActiveChip => 'सक्रिय अलर्ट';

  @override
  String get citizenAlertsAllChip => 'सभी अलर्ट';

  @override
  String get citizenAlertsLoadErrorTitle => 'अलर्ट लोड करने में असमर्थ';

  @override
  String get citizenAlertsEmptyActiveTitle => 'कोई सक्रिय अलर्ट नहीं';

  @override
  String get citizenAlertsEmptyActiveDesc =>
      'इस समय कोई सक्रिय जल निकासी या बाढ़ सलाह नहीं है।';

  @override
  String get citizenAlertsEmptyAllTitle => 'कोई अलर्ट दर्ज नहीं';

  @override
  String get citizenAlertsEmptyAllDesc =>
      'अभी तक कोई सिस्टम अलर्ट जारी नहीं किया गया है।';

  @override
  String get citizenReportTitle => 'जल निकासी खतरा रिपोर्ट करें';

  @override
  String get citizenReportSectionCategory => '1. खतरे की श्रेणी चुनें *';

  @override
  String get citizenReportSectionSeverity => '2. अनुमानित गंभीरता *';

  @override
  String get citizenReportSectionLocation => '3. घटना का स्थान *';

  @override
  String get citizenReportSectionObservations => '4. खतरे का विवरण *';

  @override
  String get citizenReportSectionPhotos => '5. फ़ोटो साक्ष्य';

  @override
  String get citizenReportLocationUnset =>
      'स्थान सेट नहीं है (मानचित्र पर टैप करें, GPS लें या प्रीसेट चुनें)';

  @override
  String citizenReportMapPinSelected(String lat, String lng) {
    return 'मानचित्र पिन चयनित ($lat°, $lng°)';
  }

  @override
  String get citizenReportAcquiringGps =>
      'डिवाइस सेंसर से GPS स्थान प्राप्त हो रहा है...';

  @override
  String get citizenReportGpsFixed => 'डिवाइस GPS तय हो गया';

  @override
  String citizenReportGpsFixedAccuracy(String meters) {
    return 'डिवाइस GPS तय (सटीकता: ±${meters}m)';
  }

  @override
  String get citizenReportGpsFailed => 'GPS प्राप्त करने में विफल';

  @override
  String get citizenReportEnableAction => 'सक्षम करें';

  @override
  String get citizenReportAcquireGps => 'GPS प्राप्त करें';

  @override
  String get citizenReportMapTapHint =>
      'सटीक घटना स्थान पिन करने के लिए मानचित्र पर कहीं भी टैप करें।';

  @override
  String get citizenReportLatitudeLabel => 'अक्षांश (°N)';

  @override
  String get citizenReportLongitudeLabel => 'देशांतर (°E)';

  @override
  String get citizenReportLandmarkLabel => 'वैकल्पिक लैंडमार्क / क्रॉस स्ट्रीट';

  @override
  String get citizenReportLandmarkHint =>
      'लैंडमार्क संदर्भ (जैसे सां. इनेज़ ब्रिज के पास)';

  @override
  String get citizenReportPresetsTitle =>
      'संदर्भ स्थान प्रीसेट (पणजी बेसिन हॉटस्पॉट):';

  @override
  String get citizenReportPresetsDisclaimer =>
      'प्रीसेट चुनने से संदर्भ हॉटस्पॉट निर्देशांक भरते हैं (लाइव GPS रीडिंग नहीं)।';

  @override
  String citizenReportPresetSelected(String name) {
    return 'संदर्भ प्रीसेट: $name (मैन्युअल चयन)';
  }

  @override
  String get citizenReportDescriptionHint =>
      'अवरोध, कचरा, अनुमानित जल गहराई (जैसे 20cm), पुलिया स्थिति या घरों/वाहनों को तत्काल खतरे का वर्णन करें...';

  @override
  String citizenReportPhotoLimitBadge(int count) {
    return '$count/3 फ़ोटो (अधिकतम 5MB प्रत्येक)';
  }

  @override
  String get citizenReportMaxPhotosError =>
      'प्रति घटना अधिकतम 3 फ़ोटो साक्ष्य फ़ाइलों की अनुमति है।';

  @override
  String citizenReportPhotoTooLarge(String mb) {
    return 'चयनित छवि 5 MB सीमा से अधिक है ($mb MB)। कृपया छोटी फ़ोटो चुनें।';
  }

  @override
  String citizenReportPhotoAttached(String filename, String kb) {
    return 'फ़ोटो संलग्न: $filename ($kb KB)';
  }

  @override
  String citizenReportMediaAccessFailed(String error) {
    return 'डिवाइस कैमरा/गैलरी खोलने में विफल: $error';
  }

  @override
  String get citizenReportCaptureCamera => 'कैमरा से लें';

  @override
  String get citizenReportDeviceGallery => 'डिवाइस गैलरी';

  @override
  String citizenReportPhotoKbMeta(String kb, String format) {
    return '$kb KB • $format';
  }

  @override
  String get citizenReportSubmitButton => 'जल निकासी रिपोर्ट सबमिट करें';

  @override
  String get citizenReportSubmitting => 'रिपोर्ट सबमिट हो रही है...';

  @override
  String get citizenReportRegisteringStatus =>
      'DRAIN-X में खतरा रिपोर्ट दर्ज हो रही है...';

  @override
  String citizenReportUploadingPhotosStatus(int count) {
    return '$count फ़ोटो साक्ष्य फ़ाइलें अपलोड हो रही हैं...';
  }

  @override
  String citizenReportRetryingPhotosStatus(int count) {
    return '$count फ़ोटो पुनः अपलोड हो रही हैं...';
  }

  @override
  String get citizenReportSubmissionFailedTitle => 'सबमिशन विफल';

  @override
  String get commonOk => 'ठीक है';

  @override
  String get citizenReportPhotoWarningTitle =>
      'फ़ोटो चेतावनी के साथ रिपोर्ट दर्ज हुई';

  @override
  String citizenReportPhotoWarningBody(String incidentId) {
    return 'आपकी घटना ट्रैकिंग ID $incidentId के रूप में सफलतापूर्वक दर्ज हो गई, लेकिन संलग्न फ़ोटो अपलोड नहीं हो सकीं:';
  }

  @override
  String get citizenReportPhotoWarningReassurance =>
      'आपको रिपोर्ट दोबारा सबमिट करने की आवश्यकता नहीं है। नगरपालिका टीम आपकी रिपोर्ट देख सकती है।';

  @override
  String get citizenReportReturnDashboard => 'डैशबोर्ड पर लौटें';

  @override
  String get citizenReportRetryPhotoUpload => 'फ़ोटो अपलोड पुनः प्रयास करें';

  @override
  String get citizenReportSuccessTitle => 'घटना सफलतापूर्वक रिपोर्ट हुई';

  @override
  String get citizenReportSuccessBody =>
      'आपकी जल निकासी खतरा रिपोर्ट दर्ज कर ली गई है और नगरपालिका जांच व टीम प्रेषण के लिए कतार में है।';

  @override
  String get citizenReportTrackingRefLabel => 'ट्रैकिंग संदर्भ:';

  @override
  String get citizenReportCopyTrackingTooltip => 'ट्रैकिंग ID कॉपी करें';

  @override
  String citizenReportTrackingCopied(String incidentId) {
    return 'ट्रैकिंग ID $incidentId क्लिपबोर्ड पर कॉपी हो गई।';
  }

  @override
  String citizenReportSummaryCategory(String category) {
    return 'श्रेणी: $category';
  }

  @override
  String citizenReportSummarySeverity(String severity) {
    return 'गंभीरता: $severity';
  }

  @override
  String citizenReportSummaryCoords(String lat, String lng) {
    return 'निर्देशांक: $lat° N, $lng° E';
  }

  @override
  String citizenReportSummaryEvidence(int count) {
    return 'साक्ष्य: $count फ़ोटो संलग्न';
  }

  @override
  String get citizenReportAnonNotice =>
      'सूचना: अज्ञात रिपोर्ट उपयोगकर्ता खाते से नहीं जुड़तीं। नागरिक पोर्टल में प्रगति देखने के लिए अपना ट्रैकिंग संदर्भ सुरक्षित रखें।';

  @override
  String get citizenReportDashboardButton => 'डैशबोर्ड';

  @override
  String get citizenReportViewTicketButton => 'टिकट देखें';

  @override
  String get citizenReportDiscardTitle => 'अधूरी रिपोर्ट छोड़ें?';

  @override
  String get citizenReportDiscardContent =>
      'आपके पास सहेजे न गए विवरण हैं। क्या आप वाकई यह रिपोर्ट छोड़ना चाहते हैं?';

  @override
  String get citizenReportContinueEditing => 'संपादन जारी रखें';

  @override
  String get citizenReportDiscardButton => 'छोड़ें';

  @override
  String citizenDetailTicketTitle(String id) {
    return 'टिकट: $id';
  }

  @override
  String get citizenDetailFallbackTitle => 'घटना विवरण';

  @override
  String get citizenDetailRefreshTooltip => 'स्थिति ताज़ा करें';

  @override
  String get citizenDetailNotFound => 'घटना नहीं मिली';

  @override
  String citizenDetailCoordsCopied(String coords) {
    return 'निर्देशांक \"$coords\" क्लिपबोर्ड पर कॉपी किए गए।';
  }

  @override
  String citizenDetailPhotoDialogTitle(int number) {
    return 'साक्ष्य फ़ोटो #$number';
  }

  @override
  String citizenDetailPhotoSource(String path) {
    return 'स्रोत: $path';
  }

  @override
  String get citizenDetailRejectedTitle => 'स्थिति: पर्यवेक्षक द्वारा अस्वीकृत';

  @override
  String get citizenDetailRejectedDesc =>
      'नगरपालिका जांच में यह रिपोर्ट कार्यक्षेत्र से बाहर या अमान्य पाई गई।';

  @override
  String get citizenDetailLifecycleTitle => 'नगरपालिका कार्यप्रवाह चरण';

  @override
  String citizenDetailStageLabel(String stage) {
    return 'चरण: $stage';
  }

  @override
  String citizenDetailReportedByAt(String reporter, String timestamp) {
    return 'रिपोर्टर: $reporter • $timestamp';
  }

  @override
  String get citizenDetailObservationsTitle => 'नागरिक अवलोकन';

  @override
  String get citizenDetailCopyCoords => 'निर्देशांक कॉपी';

  @override
  String get citizenDetailEvidenceTitle => 'फ़ोटो साक्ष्य';

  @override
  String citizenDetailImageCount(int count) {
    return '$count छवि(याँ)';
  }

  @override
  String get citizenDetailNoPhotos =>
      'इस रिपोर्ट में कोई फ़ोटो साक्ष्य संलग्न नहीं है।';

  @override
  String get citizenDetailMunicipalResponseTitle =>
      'नगरपालिका क्षेत्रीय प्रतिक्रिया';

  @override
  String get citizenDetailAssignedCrewLabel => 'नियुक्त प्रतिक्रिया टीम:';

  @override
  String get citizenDetailAwaitingCrew =>
      'नगरपालिका टीम नियुक्ति की प्रतीक्षा में';

  @override
  String get citizenDetailDispatchNotesLabel => 'नगरपालिका प्रेषण नोट्स:';

  @override
  String get citizenDetailNoNotes => 'अभी तक कोई नगरपालिका नोट दर्ज नहीं है।';

  @override
  String get municipalOperationsTitle => 'नगरपालिका संचालन';

  @override
  String get municipalGisMapTooltip => 'GIS संचालन मानचित्र';

  @override
  String get municipalDuplicateQueueTooltip => 'डुप्लिकेट समीक्षा कतार';

  @override
  String get municipalManageAlertsTooltip => 'सिस्टम अलर्ट प्रबंधन';

  @override
  String get municipalRefreshQueueTooltip => 'कतार ताज़ा करें';

  @override
  String get municipalPanajiBasinBadge => 'पणजी बेसिन';

  @override
  String get municipalKpiTotalTickets => 'कुल टिकट';

  @override
  String get municipalKpiActiveOpen => 'सक्रिय खुले';

  @override
  String get municipalKpiCriticalHigh => 'अतिगंभीर / उच्च';

  @override
  String get municipalKpiCrewsDispatched => 'टीम भेजी गईं';

  @override
  String get municipalKpiResolved => 'सुलझाए गए';

  @override
  String municipalGenuineCount(int count) {
    return 'वास्तविक: $count';
  }

  @override
  String municipalDemoSeedsCount(int count) {
    return 'डेमो प्रविष्टियाँ: $count';
  }

  @override
  String get municipalSearchHint => 'टिकट ID, विवरण, टीम खोजें...';

  @override
  String get municipalFilterAll => 'सभी';

  @override
  String get municipalFilterAllSeverities => 'सभी गंभीरताएँ';

  @override
  String get municipalFilterAllSources => 'सभी स्रोत';

  @override
  String get municipalFilterDemoSeeds => 'डेमो प्रविष्टियाँ';

  @override
  String get municipalQueueHeader => 'क्षेत्रीय घटना कतार';

  @override
  String get municipalSessionExpiredTitle => 'सत्र समाप्त (HTTP 401)';

  @override
  String get municipalSessionExpiredBody =>
      'आपका प्रमाणीकरण टोकन समाप्त हो गया है। कृपया पुनः साइन इन करें।';

  @override
  String get municipalReturnToLogin => 'लॉगिन पर लौटें';

  @override
  String get municipalAccessRestrictedTitle =>
      'नगरपालिका पहुँच प्रतिबंधित (HTTP 403)';

  @override
  String get municipalAccessRestrictedBody =>
      'इस संचालन कतार के लिए नगरपालिका अधिकारी या प्रशासक अधिकार आवश्यक है। नागरिक और कर्मचारी भूमिकाएँ सर्वर द्वारा अस्वीकृत हैं।';

  @override
  String get municipalNoMatchingTickets => 'कोई मेल खाता टिकट नहीं';

  @override
  String get municipalNoMatchingTicketsDesc =>
      'निर्दिष्ट फ़िल्टर से मेल खाने वाली कोई नगरपालिका घटना नहीं मिली।';

  @override
  String get municipalAlertsTitle => 'नगरपालिका अलर्ट प्रबंधन';

  @override
  String get municipalCreateAlert => 'अलर्ट बनाएं';

  @override
  String get municipalAlertsDemoBanner =>
      'डेमो मोड केवल पढ़ने के लिए है। अलर्ट बनाने या सुलझाने के लिए प्रमाणित नगरपालिका खाता आवश्यक है।';

  @override
  String get municipalAlertsDemoSnack =>
      'लाइव अलर्ट बनाने और सुलझाने के लिए प्रमाणित DRAIN-X नगरपालिका खाता आवश्यक है।';

  @override
  String municipalAlertIssuedSnack(String type, String section) {
    return '$section के लिए $type अलर्ट जारी किया गया।';
  }

  @override
  String get municipalResolveAlertTitle => 'अलर्ट सुलझाएं';

  @override
  String municipalResolveAlertConfirm(String type, String section) {
    return 'क्या $type ($section) को सुलझाया हुआ चिह्नित करें?';
  }

  @override
  String municipalAlertResolvedSnack(String type) {
    return '$type अलर्ट सुलझाया गया।';
  }

  @override
  String get municipalPermissionDenied =>
      'अनुमति अस्वीकृत: नगरपालिका या प्रशासक अधिकार आवश्यक है।';

  @override
  String municipalResolveAlertFailed(String error) {
    return 'अलर्ट सुलझाने में विफल: $error';
  }

  @override
  String municipalAlertsSummary(int total, int active, int highCritical) {
    return 'दिखाए गए: $total • सक्रिय: $active • उच्च/गंभीर: $highCritical';
  }

  @override
  String get municipalAlertsEmptyActiveDesc =>
      'सभी सिस्टम अलर्ट वर्तमान में सुलझाए जा चुके हैं।';

  @override
  String get municipalAlertsEmptyAllDesc =>
      'नया सिस्टम परामर्श जारी करने के लिए अलर्ट बनाएं का उपयोग करें।';

  @override
  String get municipalIssueAlertTitle => 'सिस्टम अलर्ट जारी करें';

  @override
  String get municipalSectionIdLabel => 'अनुभाग ID *';

  @override
  String get municipalSectionIdHint => 'जैसे SEC_INFLOW';

  @override
  String get municipalSectionIdRequired => 'अनुभाग ID आवश्यक है।';

  @override
  String get municipalAlertTypeLabel => 'अलर्ट प्रकार *';

  @override
  String get municipalAlertTypeHint => 'जैसे HIGH_SURGE';

  @override
  String get municipalAlertTypeLength =>
      'अलर्ट प्रकार 2 से 64 अक्षरों का होना चाहिए।';

  @override
  String get municipalSeverityRequiredLabel => 'गंभीरता *';

  @override
  String get municipalAlertMessageLabel => 'संदेश *';

  @override
  String get municipalAlertMessageHint =>
      'जल निकासी स्थिति या सलाह का वर्णन करें';

  @override
  String get municipalAlertMessageRequired => 'अलर्ट संदेश आवश्यक है।';

  @override
  String get municipalContextDataLabel => 'संदर्भ डेटा JSON (वैकल्पिक)';

  @override
  String get municipalContextDataObjectError =>
      'संदर्भ डेटा एक JSON ऑब्जेक्ट होना चाहिए।';

  @override
  String get municipalContextDataInvalidJson =>
      'मान्य JSON ऑब्जेक्ट दर्ज करें।';

  @override
  String get municipalCreatingAlert => 'बन रहा है...';

  @override
  String get dupQueueTitle => 'डुप्लिकेट समीक्षा कतार';

  @override
  String dupQueueCountsSummary(int suspected, int confirmed, int dismissed) {
    return 'संदिग्ध: $suspected • पुष्ट: $confirmed • खारिज: $dismissed';
  }

  @override
  String get dupStatusSuspected => 'संदिग्ध';

  @override
  String get dupStatusConfirmed => 'पुष्ट';

  @override
  String get dupStatusDismissed => 'खारिज';

  @override
  String get dupPrevious => 'पिछला';

  @override
  String get dupNext => 'अगला';

  @override
  String dupPageRange(int start, int end, int total) {
    return '$total में से $start–$end';
  }

  @override
  String dupPageEmpty(int total) {
    return '$total में से 0';
  }

  @override
  String get dupLoadErrorTitle => 'डुप्लिकेट कतार लोड करने में असमर्थ';

  @override
  String get dupEmptyTitle => 'कोई डुप्लिकेट उम्मीदवार नहीं';

  @override
  String get dupEmptySuspectedDesc =>
      'समीक्षा के लिए कोई संदिग्ध डुप्लिकेट जोड़ी लंबित नहीं है।';

  @override
  String dupEmptyFilteredDesc(String status) {
    return '$status फ़िल्टर से कोई डुप्लिकेट लिंक मेल नहीं खाता।';
  }

  @override
  String dupDistanceTimeApart(String meters, String time) {
    return '${meters}m • $time अंतराल';
  }

  @override
  String dupSummaryPhotos(String time, int count) {
    return '$time • $count फ़ोटो';
  }

  @override
  String dupReviewTitle(String linkId) {
    return 'समीक्षा $linkId';
  }

  @override
  String get dupPhotoRestricted =>
      'इस घटना के लिए फ़ोटो साक्ष्य प्रतिबंधित है।';

  @override
  String get dupPhotoLoadError => 'फ़ोटो साक्ष्य लोड करने में असमर्थ।';

  @override
  String get dupReviewDemoSnack =>
      'डेमो मोड केवल पढ़ने के लिए है। डुप्लिकेट समीक्षा के लिए प्रमाणित नगरपालिका खाता आवश्यक है।';

  @override
  String get dupReviewDemoBanner =>
      'डेमो मोड केवल पढ़ने के लिए है। डुप्लिकेट की पुष्टि या अस्वीकृति के लिए प्रमाणित नगरपालिका खाता आवश्यक है।';

  @override
  String get dupConfirmDialogTitle => 'डुप्लिकेट लिंक की पुष्टि करें';

  @override
  String get dupDismissDialogTitle => 'डुप्लिकेट लिंक खारिज करें';

  @override
  String dupConfirmDialogBody(String lowId, String highId, String primaryId) {
    return 'क्या पुष्टि करें कि $lowId और $highId डुप्लिकेट हैं तथा $primaryId मुख्य घटना है?';
  }

  @override
  String dupDismissDialogBody(String lowId, String highId) {
    return 'क्या $lowId और $highId को अलग घटनाओं के रूप में चिह्नित करें?';
  }

  @override
  String get dupConfirmAction => 'पुष्टि करें';

  @override
  String get dupDismissAction => 'खारिज करें';

  @override
  String get dupConflictReloaded =>
      'यह डुप्लिकेट लिंक बदल गया या पहले ही समीक्षित हो चुका है। नवीनतम स्थिति पुनः लोड की गई।';

  @override
  String get dupIncidentALabel => 'घटना A (निम्न ID)';

  @override
  String get dupIncidentBLabel => 'घटना B (उच्च ID)';

  @override
  String dupHeaderStatus(String status) {
    return 'स्थिति: $status';
  }

  @override
  String dupHeaderConfidence(String band, int percent) {
    return 'विश्वसनीयता: $band ($percent%)';
  }

  @override
  String dupHeaderDistance(String meters) {
    return 'दूरी: ${meters}m';
  }

  @override
  String dupHeaderTimeDelta(int seconds) {
    return 'समय अंतर: ${seconds}s';
  }

  @override
  String dupHeaderVersion(int version) {
    return 'संस्करण: v$version';
  }

  @override
  String dupHeaderReasons(String reasons) {
    return 'कारण: $reasons';
  }

  @override
  String get dupSummaryUnavailable => 'घटना सारांश उपलब्ध नहीं है।';

  @override
  String dupCardSource(String source) {
    return 'स्रोत: $source';
  }

  @override
  String dupCardCoordinates(String lat, String lng) {
    return 'निर्देशांक: $lat, $lng';
  }

  @override
  String dupCardCreated(String time) {
    return 'निर्मित: $time';
  }

  @override
  String dupCardUpdated(String time) {
    return 'अद्यतन: $time';
  }

  @override
  String dupCardPhotos(int count) {
    return 'फ़ोटो: $count';
  }

  @override
  String get dupDecisionHeading => 'डुप्लिकेट समीक्षा निर्णय';

  @override
  String get dupPrimaryPrompt =>
      'मुख्य घटना (यदि डुप्लिकेट की पुष्टि कर रहे हैं):';

  @override
  String get dupReasonLabel => 'समीक्षा कारण *';

  @override
  String get dupReasonHint => 'औचित्य दर्ज करें (3–500 अक्षर)';

  @override
  String get dupReasonLengthError => 'कारण 3 से 500 अक्षरों के बीच होना चाहिए।';

  @override
  String get dupInternalNotesLabel => 'आंतरिक नोट्स (वैकल्पिक)';

  @override
  String get dupSubmitting => 'सबमिट हो रहा है...';

  @override
  String get dupConfirmButton => 'डुप्लिकेट पुष्टि करें';

  @override
  String get dupDismissButton => 'खारिज करें (अलग)';

  @override
  String dupCompletedHeading(String status) {
    return 'समीक्षा पूर्ण ($status)';
  }

  @override
  String dupOutcomePrimary(String id) {
    return 'मुख्य घटना: $id';
  }

  @override
  String dupOutcomeDuplicate(String id) {
    return 'डुप्लिकेट घटना: $id';
  }

  @override
  String dupOutcomeReviewedBy(String actor, String role) {
    return 'समीक्षक: $actor ($role)';
  }

  @override
  String dupOutcomeReviewedAt(String time) {
    return 'समीक्षा समय: $time';
  }

  @override
  String dupOutcomeReason(String reason) {
    return 'कारण: $reason';
  }

  @override
  String get gisMapTitle => 'नगरपालिका GIS संचालन मानचित्र';

  @override
  String get gisRefreshMapTooltip => 'मानचित्र ताज़ा करें';

  @override
  String get gisDemoBanner =>
      'डेमो मोड: केवल पढ़ने योग्य मानचित्र। डेमो मोड में ऐतिहासिक हॉटस्पॉट अक्षम हैं।';

  @override
  String get gisHotspotsUnavailable => 'ऐतिहासिक हॉटस्पॉट अभी उपलब्ध नहीं हैं।';

  @override
  String get gisAggregationDefaultNote =>
      'केवल सत्यापित/सुलझाई गई वास्तविक ऐतिहासिक घटनाओं से संकलित; यह बाढ़ पूर्वानुमान नहीं है।';

  @override
  String gisLoadMapError(String error) {
    return 'मानचित्र घटनाएं लोड करने में असमर्थ: $error';
  }

  @override
  String get gisInspectTriageButton => 'घटना जांचें और ट्रायज करें';

  @override
  String gisHotspotTitle(String id) {
    return 'ऐतिहासिक घटना हॉटस्पॉट ($id)';
  }

  @override
  String gisHotspotStats(int count, int meters) {
    return 'सत्यापित/सुलझाई गई घटनाएं: $count (ग्रिड: ${meters}m)';
  }

  @override
  String get gisHotspotCategories => 'श्रेणियाँ:';

  @override
  String get gisHotspotSeverities => 'गंभीरताएँ:';

  @override
  String gisFilterStatus(String value) {
    return 'स्थिति: $value';
  }

  @override
  String gisFilterCategory(String value) {
    return 'श्रेणी: $value';
  }

  @override
  String gisFilterSeverity(String value) {
    return 'गंभीरता: $value';
  }

  @override
  String get gisFilterHotspots => 'हॉटस्पॉट';

  @override
  String gisFilterMinCount(int count) {
    return 'न्यूनतम: $count';
  }

  @override
  String get gisFilterReset => 'रीसेट';

  @override
  String get gisEmptyViewport =>
      'वर्तमान दृश्य क्षेत्र और फ़िल्टर से कोई घटना या हॉटस्पॉट मेल नहीं खाता।';

  @override
  String gisLiveIncidentsCount(int count) {
    return 'लाइव घटनाएं: $count';
  }

  @override
  String gisHotspotCellsCount(int count) {
    return 'ऐतिहासिक हॉटस्पॉट सेल: $count';
  }

  @override
  String get munDetailTriageTitle => 'घटना ट्रायज';

  @override
  String get munDetailVerifiedSuccess => 'घटना सफलतापूर्वक सत्यापित हुई।';

  @override
  String get munDetailVerificationFailed => 'सत्यापन विफल';

  @override
  String munDetailAssignedSuccess(String team) {
    return '$team को सफलतापूर्वक सौंपा गया।';
  }

  @override
  String get munDetailAssignmentFailed => 'नियुक्ति विफल';

  @override
  String get munDetailReassignTitle => 'क्षेत्रीय टीम पुनः सौंपें';

  @override
  String munDetailReassignTarget(String team) {
    return 'टिकट पुनः सौंपा जा रहा है: $team';
  }

  @override
  String get munDetailMandatoryReason => 'अनिवार्य संचालन कारण:';

  @override
  String get munDetailReassignHint => 'जैसे यातायात देरी, अधिक निकटता...';

  @override
  String get munDetailReassignAction => 'पुनः सौंपें';

  @override
  String munDetailReassignedSuccess(String team) {
    return '$team को पुनः सौंपा गया।';
  }

  @override
  String get munDetailReassignmentFailed => 'पुनः नियुक्ति विफल';

  @override
  String get munDetailUnassignTitle => 'टीम नियुक्ति हटाएं';

  @override
  String get munDetailUnassignWarning =>
      'इससे वर्तमान टीम हट जाएगी और स्थिति VERIFIED पर लौट जाएगी।';

  @override
  String get munDetailUnassignHint =>
      'जैसे टीम वापस बुलाई गई, अन्य आपात स्थिति...';

  @override
  String get munDetailUnassignAction => 'हटाएं';

  @override
  String get munDetailUnassignedSuccess => 'टीम नियुक्ति हटाई गई।';

  @override
  String get munDetailUnassignmentFailed => 'नियुक्ति हटाना विफल';

  @override
  String get munDetailRejectTitle => 'घटना रिपोर्ट अस्वीकार करें';

  @override
  String get munDetailRejectWarning =>
      'अस्वीकृति इस टिकट को अमान्य या कार्यक्षेत्र से बाहर मानकर अंतिम रूप से बंद करती है।';

  @override
  String get munDetailRejectReasonLabel => 'अनिवार्य अस्वीकृति कारण:';

  @override
  String get munDetailRejectHint =>
      'जैसे डुप्लिकेट रिपोर्ट, झूठी सूचना, निजी नाली...';

  @override
  String get munDetailRejectConfirm => 'अस्वीकृति पुष्टि करें';

  @override
  String get munDetailRejectedSuccess => 'घटना अस्वीकृत की गई।';

  @override
  String get munDetailRejectionFailed => 'अस्वीकृति विफल';

  @override
  String get munDetailWorkflowSaved =>
      'टिकट कार्यप्रवाह अपडेट सफलतापूर्वक सहेजे गए।';

  @override
  String get munDetailWorkflowFailed => 'कार्यप्रवाह अपडेट विफल';

  @override
  String get munDetailNoPhotos =>
      'इस घटना से कोई फ़ोटो साक्ष्य संलग्न नहीं है।';

  @override
  String munDetailTerminalBanner(String status) {
    return 'अंतिम स्थिति: $status';
  }

  @override
  String get munDetailTerminalResolvedDesc =>
      'यह घटना पूरी तरह सुलझाई और बंद कर दी गई है। आगे के स्थिति परिवर्तन और टीम नियुक्तियाँ लॉक हैं।';

  @override
  String munDetailTerminalRejectedDesc(String reason) {
    return 'यह घटना अस्वीकृत की गई थी। अस्वीकृति कारण: $reason';
  }

  @override
  String get munDetailNoReasonRecorded => 'कोई कारण दर्ज नहीं।';

  @override
  String get munDetailActionsHeading => 'नगरपालिका ट्रायज और कार्रवाइयाँ';

  @override
  String get munDetailVerificationHeading => 'घटना सत्यापन';

  @override
  String get munDetailVerificationDesc =>
      'क्षेत्रीय टीम सौंपने से पहले पुष्टि करें कि यह नागरिक रिपोर्ट वैध नगरपालिका जल निकासी खतरा है।';

  @override
  String get munDetailVerifyButton => 'घटना टिकट सत्यापित करें';

  @override
  String munDetailVerifiedAt(String time) {
    return 'सत्यापित: $time';
  }

  @override
  String get munDetailAssignmentHeading => 'क्षेत्रीय टीम नियुक्ति';

  @override
  String get munDetailCrewDemoNotice =>
      'सूचना: पंजीकृत क्षेत्रीय प्रतिक्रिया टीमें संचालन मॉडलिंग के लिए डेमो इकाइयाँ हैं।';

  @override
  String munDetailAssignedCrew(String team) {
    return 'नियुक्त टीम: $team';
  }

  @override
  String get munDetailSelectTargetCrew => 'लक्ष्य टीम चुनें';

  @override
  String get munDetailReassignCrewBtn => 'टीम बदलें';

  @override
  String get munDetailUnassignCrewBtn => 'नियुक्ति हटाएं';

  @override
  String get munDetailSelectCrewHint => 'अधिकृत क्षेत्रीय टीम चुनें...';

  @override
  String get munDetailSelectCrewPlaceholder => '-- टीम चुनें --';

  @override
  String get munDetailAssignCrewBtn => 'चयनित टीम सौंपें';

  @override
  String get munDetailLifecycleHeading => 'जीवनचक्र स्थिति परिवर्तन';

  @override
  String get munDetailStateMachineHelper =>
      'स्थिति क्रम: REPORTED ➔ VERIFIED ➔ ASSIGNED ➔ INVESTIGATING ➔ RESOLVED';

  @override
  String munDetailStatusCurrent(String status) {
    return '$status (वर्तमान)';
  }

  @override
  String munDetailStatusTransition(String status) {
    return '→ $status पर बदलें';
  }

  @override
  String get munDetailDispatchNotesHeading => 'नगरपालिका प्रेषण और जांच नोट्स';

  @override
  String get munDetailDispatchNotesHint =>
      'भेजे गए उपकरण, सक्शन पंप उपयोग, स्थल निष्कर्ष या समाधान सारांश दर्ज करें...';

  @override
  String get munDetailSaving => 'सहेजा जा रहा है...';

  @override
  String get munDetailSaveUpdates => 'अपडेट सहेजें';

  @override
  String get munDetailRejectBtn => 'अस्वीकार करें';

  @override
  String get munDetailInternalNotesHeading => 'आंतरिक स्टाफ नोट्स';

  @override
  String get munDetailConfidentialBadge => 'केवल गोपनीय स्टाफ';

  @override
  String get munDetailAuditHeading => 'संचालन ऑडिट ट्रेल';

  @override
  String get munDetailRefreshAuditTooltip => 'ऑडिट ट्रेल ताज़ा करें';

  @override
  String get munDetailNoAudits => 'इस घटना के लिए कोई ऑडिट रिकॉर्ड नहीं मिला।';

  @override
  String munDetailAuditActor(String actor, String role) {
    return 'कर्ता: $actor ($role)';
  }

  @override
  String munDetailAuditReason(String reason) {
    return 'कारण: $reason';
  }

  @override
  String get munDetailSimulatedBanner =>
      'अनुरूपित डेमो घटना: पूर्व-सहेजा गया प्रदर्शन रिकॉर्ड। निर्देशांक और रिपोर्ट वास्तविक भौतिक घटना नहीं हैं।';

  @override
  String munDetailReportedByMeta(
      String reporter, String source, String timestamp) {
    return 'रिपोर्टर: $reporter ($source) • $timestamp';
  }

  @override
  String get munDetailHazardDetailsHeading => 'खतरा रिपोर्ट विवरण';

  @override
  String munDetailLocationLabel(String location) {
    return 'स्थान: $location';
  }

  @override
  String munDetailPhotosAttachedCount(int count) {
    return '$count संलग्न';
  }

  @override
  String get workerLogoutTitle => 'कर्मचारी लॉगआउट की पुष्टि करें';

  @override
  String get workerLogoutConfirm =>
      'क्या आप वाकई अपना फील्ड क्रू सत्र समाप्त करना चाहते हैं?';

  @override
  String get workerConsoleTitle => 'कर्मचारी फील्ड कंसोल';

  @override
  String get workerRefreshTasksTooltip => 'कार्य ताज़ा करें';

  @override
  String get workerNoCrewAssigned => 'कोई क्रू असाइन नहीं (व्यक्तिगत पहुंच)';

  @override
  String get workerFieldCrewBadge => 'फील्ड क्रू';

  @override
  String get workerCachedBadge => 'कैश्ड';

  @override
  String get workerQueueButton => 'कतार';

  @override
  String workerSyncSummaryLine(String lastSync, int ops, int photos) {
    return 'अंतिम सिंक: $lastSync • लंबित: $ops कार्य, $photos फ़ोटो';
  }

  @override
  String workerSyncConflictsSuffix(int count) {
    return ' • विवाद: $count';
  }

  @override
  String get workerKpiMyTasks => 'मेरे कार्य';

  @override
  String get workerKpiInvestigating => 'जांच जारी';

  @override
  String get workerKpiResolved => 'हल किया गया';

  @override
  String workerFilterMyCrew(int count) {
    return 'मेरा क्रू ($count)';
  }

  @override
  String get workerFilterAllActive => 'सभी सक्रिय';

  @override
  String get workerEmptyMyCrewTitle => 'अभी तक कोई कार्य असाइन नहीं';

  @override
  String get workerEmptyAllActiveTitle => 'कोई सक्रिय जल निकासी घटना नहीं';

  @override
  String workerEmptyMyCrewWithTeamDesc(String team) {
    return 'आपके क्रू ($team) के पास इस समय कोई लंबित कार्य असाइन नहीं है।';
  }

  @override
  String get workerEmptyMyCrewNoTeamDesc =>
      'आपके कर्मचारी खाते में अभी कोई कार्य असाइन नहीं है।';

  @override
  String get workerEmptyAllActiveDesc =>
      'सभी दर्ज जल निकासी घटनाएं हल हो चुकी हैं।';

  @override
  String workerTaskTitle(String id) {
    return 'कार्य $id';
  }

  @override
  String get workerRefreshIncidentTooltip => 'घटना ताज़ा करें';

  @override
  String get workerNoIncidentData => 'कोई घटना डेटा उपलब्ध नहीं है।';

  @override
  String get workerErrorSessionExpired =>
      'सत्र समाप्त या अनधिकृत। कृपया फिर से साइन इन करें।';

  @override
  String get workerErrorAccessDenied =>
      'पहुंच अस्वीकृत: आपको इस घटना को देखने या अपडेट करने की अनुमति नहीं है।';

  @override
  String get workerErrorStatusConflict =>
      'स्थिति विवाद: यह घटना कहीं और अपडेट की गई थी। नवीनतम स्थिति लोड की जा रही है।';

  @override
  String workerErrorNotFound(String id) {
    return 'घटना $id नहीं मिल सकी।';
  }

  @override
  String get workerSavedLocallyPendingSync =>
      'स्थानीय रूप से सहेजा गया — सिंक लंबित';

  @override
  String workerUnableToSaveOffline(String error) {
    return 'ऑफ़लाइन अपडेट सहेजने में असमर्थ: $error';
  }

  @override
  String workerStatusUpdatedSnack(String status) {
    return 'घटना की स्थिति $status पर अपडेट की गई।';
  }

  @override
  String workerStatusUpdatedRefreshWarning(String status) {
    return 'स्थिति $status पर अपडेट हो गई, लेकिन नवीनतम विवरण ताज़ा नहीं हो सके।';
  }

  @override
  String workerCoordsCopiedSnack(String coords) {
    return 'निर्देशांक \"$coords\" क्लिपबोर्ड पर कॉपी किए गए।';
  }

  @override
  String get workerNoMapAppSnack =>
      'दिशा-निर्देश खोलने के लिए कोई मानचित्र या ब्राउज़र ऐप उपलब्ध नहीं है।';

  @override
  String workerMaxPhotosReached(int max) {
    return 'प्रति घटना अधिकतम $max फ़ोटो की सीमा पूरी हो गई।';
  }

  @override
  String workerUnsupportedImageType(String mimeType) {
    return 'असमर्थित छवि प्रकार \"$mimeType\"। अनुमत प्रकार: JPEG, PNG, WebP।';
  }

  @override
  String get workerEmptyImageError => 'चयनित छवि खाली है।';

  @override
  String workerImageExceedsLimit(String filename) {
    return 'छवि \"$filename\" 5 MB प्रति-फ़ाइल सीमा से अधिक है।';
  }

  @override
  String workerUnableToSelectImage(String error) {
    return 'छवि चुनने में असमर्थ: $error';
  }

  @override
  String get workerEvidenceSavedLocallySnack =>
      'साक्ष्य स्थानीय रूप से सहेजा गया — सिंक लंबित (अभी अपलोड नहीं)।';

  @override
  String workerUnableToSaveEvidence(String error) {
    return 'साक्ष्य स्थानीय रूप से सहेजने में असमर्थ: $error';
  }

  @override
  String get workerEvidenceUploadedSnack =>
      'साक्ष्य फ़ोटो सफलतापूर्वक अपलोड किए गए।';

  @override
  String get workerUploadAccessDenied =>
      'पहुंच अस्वीकृत: आप केवल उन्हीं घटनाओं के लिए साक्ष्य अपलोड कर सकते हैं जो आपको असाइन हैं।';

  @override
  String workerUploadFailed(String error) {
    return 'अपलोड विफल: $error';
  }

  @override
  String get workerAssignmentRemovedTitle => 'असाइनमेंट हटाया गया';

  @override
  String get workerAssignmentRemovedShort =>
      'यह घटना अब आपको या आपके क्रू को असाइन नहीं है।';

  @override
  String get workerAssignmentRemovedLong =>
      'यह घटना अब आपको या आपके क्रू को असाइन नहीं है। फील्ड नियंत्रण अक्षम हैं।';

  @override
  String get workerUploadEvidenceTitle => 'फील्ड साक्ष्य अपलोड करें';

  @override
  String get workerUploadDemoReadOnly =>
      'डेमो मोड केवल पढ़ने के लिए है। फील्ड साक्ष्य अपलोड करने के लिए प्रमाणित DRAIN-X कर्मचारी खाता आवश्यक है।';

  @override
  String workerUploadDisabledTerminal(String status) {
    return 'साक्ष्य अपलोड अक्षम हैं क्योंकि यह घटना $status है।';
  }

  @override
  String workerUploadEvidenceSlots(int slots) {
    return 'फील्ड साक्ष्य अपलोड करें ($slots स्लॉट शेष)';
  }

  @override
  String get workerCapturePhoto => 'फ़ोटो लें';

  @override
  String get workerChooseFromGallery => 'गैलरी से चुनें';

  @override
  String workerUploadingPhotosProgress(int count) {
    return '$count साक्ष्य फ़ोटो अपलोड हो रहे हैं...';
  }

  @override
  String get workerRetryUpload => 'पुनः अपलोड करें';

  @override
  String get workerUploading => 'अपलोड हो रहा है...';

  @override
  String workerUploadEvidenceCount(int count) {
    return 'साक्ष्य अपलोड करें ($count)';
  }

  @override
  String workerEvidencePhotoNumber(int index) {
    return 'साक्ष्य फ़ोटो #$index';
  }

  @override
  String get workerDemoReadOnlyTitle => 'डेमो मोड — केवल पढ़ने के लिए';

  @override
  String get workerDemoReadOnlyMessage =>
      'लाइव घटना अपडेट के लिए प्रमाणित DRAIN-X कर्मचारी खाता आवश्यक है। डेमो मोड केवल पढ़ने के लिए है।';

  @override
  String get workerFieldActionTitle => 'फील्ड कार्रवाई';

  @override
  String get workerStartInvestigationDesc =>
      'साइट पर निरीक्षण शुरू करें और स्थिति जांच जारी पर अपडेट करें।';

  @override
  String get workerUpdating => 'अपडेट हो रहा है...';

  @override
  String get workerStartInvestigationBtn => 'जांच शुरू करें';

  @override
  String get workerReturnToAssignedDesc =>
      'जांच सक्रिय है। कतार में वापस सौंपने के लिए असाइन किया गया पर लौटें।';

  @override
  String get workerReturnToAssignedBtn => 'असाइन किए गए पर लौटें';

  @override
  String workerReadOnlyIncidentTitle(String status) {
    return 'केवल पढ़ने के लिए घटना ($status)';
  }

  @override
  String workerReadOnlyIncidentDesc(String status) {
    return 'यह घटना $status है और अपरिवर्तनीय है। आगे कोई फील्ड स्थिति परिवर्तन अनुमत नहीं है।';
  }

  @override
  String get workerVerifiedAwaitingTitle => 'सत्यापित — असाइनमेंट की प्रतीक्षा';

  @override
  String get workerVerifiedAwaitingDesc =>
      'नगर निगम ट्रायज द्वारा यह घटना सत्यापित है। असाइन होने पर फील्ड स्थिति कार्रवाइयां उपलब्ध होंगी।';

  @override
  String workerStatusTitle(String status) {
    return 'स्थिति: $status';
  }

  @override
  String get workerNoTransitionAvailable =>
      'इस स्थिति के लिए कोई फील्ड कर्मचारी स्थिति परिवर्तन उपलब्ध नहीं है।';

  @override
  String get workerCachedSnapshotTitle => 'कैश्ड — ऑफ़लाइन स्नैपशॉट';

  @override
  String workerCachedSnapshotWithTime(String time) {
    return '$time से स्थानीय रूप से कैश्ड डेटा दिखाया जा रहा है। परिवर्तन सिंक के लिए कतारबद्ध होंगे।';
  }

  @override
  String get workerCachedSnapshotFallback =>
      'स्थानीय रूप से कैश्ड घटना डेटा दिखाया जा रहा है।';

  @override
  String get workerPendingSyncTapHint =>
      'कतारबद्ध अपडेट, विवाद देखने या पुनः प्रयास करने के लिए टैप करें।';

  @override
  String get workerIncidentDescriptionTitle => 'घटना का विवरण';

  @override
  String get workerLocationCoordsTitle => 'स्थान और निर्देशांक';

  @override
  String get workerCopyCoordsTooltip => 'निर्देशांक कॉपी करें';

  @override
  String get workerOpenDirections => 'दिशा-निर्देश खोलें';

  @override
  String get workerAssignmentTimelineTitle => 'असाइनमेंट और समयरेखा';

  @override
  String get workerAssignedCrewLabel => 'असाइन किया गया क्रू';

  @override
  String get workerUnassigned => 'असाइन नहीं';

  @override
  String get workerTeamIdLabel => 'टीम ID';

  @override
  String get workerAssignmentTypeLabel => 'असाइनमेंट प्रकार';

  @override
  String get workerReportedLabel => 'रिपोर्ट किया गया';

  @override
  String get workerLastUpdatedLabel => 'अंतिम अपडेट';

  @override
  String workerIncidentPhotosTitle(int count) {
    return 'घटना फ़ोटो ($count)';
  }
}
