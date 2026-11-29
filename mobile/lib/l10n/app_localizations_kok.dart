// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Konkani (`kok`).
class AppLocalizationsKok extends AppLocalizations {
  AppLocalizationsKok([String locale = 'kok']) : super(locale);

  @override
  String get appName => 'ड्रेन-एक्स';

  @override
  String get welcome => 'येवकार';

  @override
  String get cancel => 'रद्द करात';

  @override
  String get save => 'जतन करात';

  @override
  String get retry => 'परतून यत्न करात';

  @override
  String get loading => 'लोड जाता...';

  @override
  String get error => 'चूक';

  @override
  String get success => 'यशस्वी';

  @override
  String get settings => 'सेटिंग्ज';

  @override
  String get language => 'भास';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageKonkani => 'कोंकणी';

  @override
  String get languageHindi => 'हिन्दी';

  @override
  String get languageMarathi => 'मराठी';

  @override
  String get statusReported => 'नोंद केलां';

  @override
  String get statusVerified => 'तपासलां';

  @override
  String get statusAssigned => 'नेमिल्लें';

  @override
  String get statusInvestigating => 'तपास चालू';

  @override
  String get statusResolved => 'सोडयलां';

  @override
  String get statusRejected => 'नकारलां';

  @override
  String get severityCritical => 'गंभीर';

  @override
  String get severityHigh => 'उंच';

  @override
  String get severityMedium => 'मध्यम';

  @override
  String get severityLow => 'उणें';

  @override
  String get categoryDrainBlockage => 'गटार बंद';

  @override
  String get categoryFlooding => 'हुंवार / उदक साचप';

  @override
  String get categoryWaterContamination => 'उदक इबाड';

  @override
  String get categoryInfrastructureDamage => 'पायाभूत नुकसान';

  @override
  String get categoryOther => 'हेर';

  @override
  String get syncStatusPending => 'सिंक बाक़ी';

  @override
  String get syncStatusInProgress => 'सिंक जाता';

  @override
  String get syncStatusSynced => 'सिंक जालें';

  @override
  String get syncStatusConflict => 'संघर्ष';

  @override
  String get syncStatusAuthRequired => 'साइन-इन जाय';

  @override
  String get syncStatusFailed => 'अयशस्वी';

  @override
  String get alertSeverityCritical => 'अतिगंभीर';

  @override
  String get alertSeverityHigh => 'उंच';

  @override
  String get alertSeverityWarning => 'शिटकावणी';

  @override
  String get alertSeverityInfo => 'म्हायती';

  @override
  String get alertStatusActive => 'सक्रिय';

  @override
  String get alertStatusResolved => 'सोडयल्लें';

  @override
  String get alertUnknownSection => 'अज्ञात विभाग';

  @override
  String get alertSystemTitle => 'प्रणाली शिटकावणी';

  @override
  String alertIssuedAt(String time) {
    return 'जारी: $time';
  }

  @override
  String alertIssuedAndResolvedAt(String issuedTime, String resolvedTime) {
    return 'जारी: $issuedTime • सोडयलें: $resolvedTime';
  }

  @override
  String get alertResolving => 'सोडयता...';

  @override
  String get alertResolve => 'सोडयात';

  @override
  String get sourceDemoSeed => 'डेमो';

  @override
  String get sourceSensor => 'सेन्सर';

  @override
  String get sourceCitizen => 'नागरीक';

  @override
  String get locationUnavailable => 'ठिकाण मेळना';

  @override
  String locationDemoSuffix(String coords) {
    return '$coords (नक्कल)';
  }

  @override
  String get syncQueueTitle => 'ऑफलाइन सिंक रांग';

  @override
  String syncQueueIncidentTitle(String incidentId) {
    return 'सिंक बाक़ी ($incidentId)';
  }

  @override
  String get syncNow => 'आतां सिंक करात';

  @override
  String get syncing => 'सिंक जाता';

  @override
  String get syncOnline => 'ऑनलाइन';

  @override
  String get syncOffline => 'ऑफलाइन';

  @override
  String get syncNever => 'केन्नाच ना';

  @override
  String syncSummaryLine(String network, String lastSync, int ops, int photos) {
    return '$network • निमणें सिंक: $lastSync • बाक़ी: $ops कामां, $photos फोटो';
  }

  @override
  String get syncQueueEmpty =>
      'सगळीं कामगार अद्यतनां आनी पुराव्याचे फोटो सिंक जाल्यात.';

  @override
  String get syncOpStatusUpdate => 'स्थिती अद्यतन';

  @override
  String get syncOpEvidenceUpload => 'पुरावो अपलोड';

  @override
  String syncFilesAwaiting(String files) {
    return 'अपलोड करपाचीं फायली: $files';
  }

  @override
  String get syncRetryAfterSignIn => 'साइन-इन उपरांत परतून यत्न करात';

  @override
  String get mapLoading => 'नकासो लोड जाता…';

  @override
  String get mapTilesUnavailable => 'नकासो टायल्स उपलब्ध नात';

  @override
  String get mapAttribution => '© OpenStreetMap';

  @override
  String get validatorDescriptionRequired => 'वर्णन गरजेचें आसा';

  @override
  String get validatorDescriptionMinLength =>
      'वर्णन उण्यांत उणें 3 अक्षरांचें आसचें';

  @override
  String get validatorDescriptionMaxLength =>
      'वर्णन 1000 अक्षरां परस चड आसूं नजो';

  @override
  String get validatorLatitudeRequired => 'अक्षांश गरजेचो आसा';

  @override
  String get validatorLongitudeRequired => 'रेखांश गरजेचो आसा';

  @override
  String get validatorInvalidNumber => 'वैध आंकडो आसचो';

  @override
  String get validatorLatitudeRange => 'अक्षांश -90 आनी 90 मदीं आसचो';

  @override
  String get validatorLongitudeRange => 'रेखांश -180 आनी 180 मदीं आसचो';

  @override
  String get validatorFullNameRequired => 'तुमचें पूर्ण नांव घालात';

  @override
  String get validatorFullNameMinLength =>
      'पूर्ण नांव उण्यांत उणें 2 अक्षरांचें आसचें';

  @override
  String get validatorEmailRequired => 'तुमचो ईमेल पत्तो घालात';

  @override
  String get validatorEmailInvalid => 'वैध ईमेल पत्तो घालात';

  @override
  String get validatorPasswordRequired => 'तुमचो पासवर्ड घालात';

  @override
  String get validatorPasswordMinLength =>
      'पासवर्ड उण्यांत उणें 8 अक्षरांचो आसचो';

  @override
  String get validatorConfirmPasswordRequired => 'पासवर्ड खात्री करात';

  @override
  String get validatorPasswordsDoNotMatch => 'पासवर्ड जुळनात';

  @override
  String get locationGpsDisabled =>
      'डिव्हायसाची लोकेशन सेवा (GPS) बंद आसा. उपकार करून सेटिंग्जांत लोकेशन सुरू करात.';

  @override
  String get locationPermissionDenied =>
      'लोकेशन परवानगी नकारली. तुमी निर्देशांक हातान घालूंक शकतात वा परतून यत्न करूं शकतात.';

  @override
  String get locationPermissionDeniedForever =>
      'सेटिंग्जांत लोकेशन परवानगी कायमची बंद आसा. अॅप सेटिंग्जांत परवानगी दियात वा निर्देशांक हातान घालात.';

  @override
  String get locationTimeout =>
      'GPS सिग्नल मेळपाक वेळ जालो. परतून यत्न करात वा निर्देशांक हातान घालात.';

  @override
  String locationFailed(String details) {
    return 'लोकेशन मेळपाक अयशस्वी: $details';
  }

  @override
  String get welcomeSubtitle => 'संकलित शारी हुंवार बुद्धिमत्ता';

  @override
  String get welcomeDescription =>
      'दर्यादेगेवयल्या शारी गटार व्यवस्थापना खातीर नागरीक पूर्व-शिटकावणी आनी नगरपालिका क्षेत्रीय कामकाज मंच.';

  @override
  String get welcomeSettingsTooltip => 'बॅकएंड API URL सेट करात';

  @override
  String get welcomeApiDialogTitle => 'DRAIN-X API संयोजन';

  @override
  String get welcomeApiDialogHint =>
      'ह्या डिव्हायसांतल्यान मेळपी FastAPI बॅकएंड पत्तो सेट करात:';

  @override
  String get welcomeApiBaseUrlLabel => 'मूळ URL';

  @override
  String get welcomeApiPresetsLabel => 'प्रीसेट:';

  @override
  String welcomeApiUrlSet(String url) {
    return 'API मूळ URL सेट केलें: $url';
  }

  @override
  String welcomeActiveSession(String name) {
    return 'सक्रिय: $name';
  }

  @override
  String get welcomeResume => 'पुढें वचात';

  @override
  String get welcomeLogoutTooltip => 'लॉगआउट';

  @override
  String get welcomeSignInAccount => 'DRAIN-X खात्यान साइन इन करात';

  @override
  String welcomeApiTarget(String url) {
    return 'API लक्ष्य: $url';
  }

  @override
  String get portalCitizenTitle => 'नागरीक पोर्टल';

  @override
  String get portalCitizenDesc =>
      'गटार बंद जावप, उदक साचप नोंद करात आनी नगरपालिका कामाचेर नदर दवरात.';

  @override
  String get portalMunicipalTitle => 'नगरपालिका कामकाज';

  @override
  String get portalMunicipalDesc =>
      'क्षेत्रीय पंगड तपासणी, कामाचे आदेश आनी घटना व्यवस्थापन.';

  @override
  String get portalWorkerTitle => 'क्षेत्रीय कामगार पोर्टल';

  @override
  String get portalWorkerDesc =>
      'गटार देखभाल पंगड, कामाची तपासणी, नोंदी आनी थळावयलो पुरावो.';

  @override
  String get roleCitizen => 'नागरीक तक्रारदार';

  @override
  String get roleMunicipality => 'नगरपालिका अधिकारी';

  @override
  String get roleFieldWorker => 'क्षेत्रीय कामगार';

  @override
  String get roleGuest => 'अनाधिकृत / सोयरो';

  @override
  String get rolePrivileged => 'विशेषाधिकार भूमिका';

  @override
  String get signInAppBarTitle => 'DRAIN-X खातें साइन इन';

  @override
  String get signInHeading => 'DRAIN-X त साइन इन करात';

  @override
  String get signInSubheading =>
      'तुमचें नोंदणीकृत खातें वापरात. तुमची प्रवेश पातळी सर्व्हर सुरक्षा प्रणाली ठरयता.';

  @override
  String get emailLabel => 'ईमेल पत्तो';

  @override
  String get passwordLabel => 'पासवर्ड';

  @override
  String get showPassword => 'पासवर्ड दाखयात';

  @override
  String get hidePassword => 'पासवर्ड लिपयात';

  @override
  String get forgotPasswordLink => 'पासवर्ड विसरले?';

  @override
  String get signingIn => 'साइन इन जाता…';

  @override
  String get signInButton => 'साइन इन';

  @override
  String get openingGoogle => 'Google उगडटा…';

  @override
  String get continueWithGoogle => 'Google वरवीं चालू दवरात';

  @override
  String get createCitizenAccount => 'नागरीक खातें तयार करात';

  @override
  String get demoAccessNote =>
      'नागरीक, नगरपालिका आनी कामगार पोर्टलांत डेमो प्रवेश अजून उपलब्ध आसा.';

  @override
  String get signInFailedGeneric =>
      'साइन इन करपाक जमलें ना. उपकार करून परतून यत्न करात.';

  @override
  String get googleSignInBrowserPrompt =>
      'DRAIN-X कडेन परत येवपाक ब्राउझरांत Google साइन-इन पुराय करात.';

  @override
  String get googleSignInCancelled => 'Google साइन-इन रद्द केलें.';

  @override
  String get googleSignInFailedGeneric =>
      'Google साइन-इन सुरू करपाक जमलें ना. परतून यत्न करात.';

  @override
  String get registerAppBarTitle => 'नागरीक नोंदणी';

  @override
  String get registerHeading => 'नागरीक खातें तयार करात';

  @override
  String get registerSubheading =>
      'गटाराच्यो अडचणी नोंद करपाक आनी थेट हुंवार शिटकावण्यो पळोवपाक नोंदणी करात.';

  @override
  String get fullNameLabel => 'पूर्ण नांव';

  @override
  String get passwordHelperMin8 => 'उण्यांत उणें 8 अक्षरां';

  @override
  String get confirmPasswordLabel => 'पासवर्ड खात्री करात';

  @override
  String get showConfirmPassword => 'खात्री पासवर्ड दाखयात';

  @override
  String get hideConfirmPassword => 'खात्री पासवर्ड लिपयात';

  @override
  String get creatingAccount => 'खातें तयार जाता…';

  @override
  String get alreadyHaveAccountSignIn => 'पयलींच खातें आसा? साइन इन करात';

  @override
  String get registerFailedGeneric =>
      'खातें तयार करपाक जमलें ना. परतून यत्न करात.';

  @override
  String get verifyEmailHeading => 'तुमचो ईमेल पत्तो पडताळात';

  @override
  String get verifyEmailSentTo => 'पडताळणी लिंक धाडल्या:';

  @override
  String get verifyEmailInstructions =>
      'तुमचें नागरीक खातें सक्रिय करपाक ह्या डिव्हायसार पडताळणी लिंक उगडात, उपरांत साइन इन करात.';

  @override
  String get resendVerificationSuccess =>
      'पडताळणी ईमेल परतून धाडपाची विनंती मान्य जाली. इनबॉक्स आनी स्पॅम फोल्डर तपासात.';

  @override
  String get resendVerificationFailedGeneric =>
      'आतां परतून धाडपाची विनंती करपाक जमना. परतून यत्न करात.';

  @override
  String get requestingResend => 'परतून मागता…';

  @override
  String resendAvailableIn(int seconds) {
    return '$seconds से. भितर परतून उपलब्ध';
  }

  @override
  String get resendVerificationButton => 'पडताळणी ईमेल परतून धाडात';

  @override
  String get backToSignIn => 'साइन इन कडेन परत';

  @override
  String get resetPasswordAppBarTitle => 'पासवर्ड रीसेट करात';

  @override
  String get resetPasswordHeading => 'तुमचो पासवर्ड विसरले?';

  @override
  String get resetPasswordSubheading =>
      'पासवर्ड रीसेट लिंक मागपाक तुमचो ईमेल पत्तो घालात.';

  @override
  String get resetPasswordSubmittedNotice =>
      'जर त्या ईमेल पत्त्याचें खातें आसा जाल्यार, पासवर्ड रीसेट लिंक मागयल्या. तुमचो इनबॉक्स तपासात.';

  @override
  String get sendingRequest => 'विनंती धाडटा…';

  @override
  String get sendResetLink => 'रीसेट लिंक धाडात';

  @override
  String get resetPasswordFailedGeneric =>
      'आतां पासवर्ड रीसेट करपाक जमना. परतून यत्न करात.';

  @override
  String get accessDeniedTitle => 'प्रवेश नाकारलो';

  @override
  String get roleAuthRequiredHeading => 'भूमिका-आधारित अधिकार गरजेचो';

  @override
  String get yourActiveRoleLabel => 'तुमची सक्रिय भूमिका:';

  @override
  String get requiredRoleLabel => 'गरजेची भूमिका:';

  @override
  String get antiPrivilegeEscalationNotice =>
      'अधिकार-वाढ प्रतिबंध सूचना:\nक्लायंट-बाजूची भूमिका बदलप वा अनधिकृत बदल बॅकएंड सुरक्षा धोरणां वरवीं नकारले जातात.';

  @override
  String get returnToWelcomePortal => 'येवकार पोर्टलांत परत वचात';

  @override
  String get citizenDemoAppBarTitle => 'नागरीक डेमो लॉगिन';

  @override
  String get citizenDemoHeading => 'नागरीक तक्रार ओळख';

  @override
  String get citizenDemoSubheading => 'चाचणे खातीर एक डेमो ओळख निवडात';

  @override
  String get citizenDemoNotice =>
      'चाचणी MVP सूचना: खरी नोंदणी उत्पादन टप्प्यांत दवरल्या. डेमो मोडांत नोंदी मेमरींत साठयतात आनी GIS नकाशाचेर थेट दिसतात.';

  @override
  String get predefinedDemoIdentities => 'आधींच ठरयिल्ल्यो डेमो ओळखी';

  @override
  String get customReporterName => 'स्वताचें तक्रारदार नांव';

  @override
  String get yourNameOrHandleLabel => 'तुमचें नांव वा ओळख';

  @override
  String get yourNameOrHandleHint => 'देखीक: मारिया फर्नांडिस';

  @override
  String get enterCitizenPortal => 'नागरीक पोर्टलांत प्रवेश करात';

  @override
  String get citizenAnonymous => 'अज्ञात नागरीक';

  @override
  String get municipalDemoAppBarTitle => 'नगरपालिका डेमो लॉगिन';

  @override
  String get municipalDemoHeading => 'नगरपालिका क्षेत्रीय कन्सोल';

  @override
  String get municipalDemoSubheading => 'शार गटार कामां आनी पाठवण कामकाज';

  @override
  String get municipalDemoNotice =>
      'डेमो मोड: मुल्यांकना खातीर पासवर्ड तपासणी बंद आसा. अधिकारी भूमिका निवडल्यार तपासणी आनी तिकीट स्थिती बदलपाचो अधिकार मेळटा.';

  @override
  String get municipalIdentityHeading => 'क्षेत्रीय अधिकारी / पर्यवेक्षक ओळख';

  @override
  String get enterMunicipalOperations => 'नगरपालिका कामकाजांत प्रवेश करात';

  @override
  String get workerDemoAppBarTitle => 'क्षेत्रीय कामगार डेमो लॉगिन';

  @override
  String get workerDemoHeading => 'क्षेत्रीय देखभाल पंगड कन्सोल';

  @override
  String get workerDemoSubheading => 'थळावयली गटार तपासणी आनी पुरावो पाठवण';

  @override
  String get workerDemoNotice =>
      'डेमो मोड: मुल्यांकना खातीर पासवर्ड तपासणी बंद आसा. कामगार ओळख निवडल्यार तपास नोंदी आनी फोटो पुरावो त्या पंगडाकडेन जोडटा.';

  @override
  String get workerIdentityHeading => 'क्षेत्रीय पंगड / तंत्रज्ञ ओळख';

  @override
  String get enterWorkerConsole => 'कामगार कन्सोल उगडात';

  @override
  String get categoryDrainOverflow => 'गटार उथळप / ओव्हरफ्लो';

  @override
  String get categoryWaterlogging => 'रस्त्यार उदक साचप';

  @override
  String get categoryManholeDamage => 'मॅनहोल झाकण नुकसान';

  @override
  String get categoryOtherDrainage => 'हेर गटार अडचण';

  @override
  String get categoryDescDrainBlockage =>
      'कचरो वा गाळ साचून नळी, जाळी वा मोरी बंद जाल्या';

  @override
  String get categoryDescFlooding =>
      'रस्त्यांचेर वा मालमत्तेचेर गंभीर उदक साचलें आसा';

  @override
  String get categoryDescWaterlogging =>
      'थळाव्या भागांत उदक साचून निचरो हळू जाला';

  @override
  String get categoryDescDrainOverflow =>
      'पावसाचें उदक चड जावन गटारांतल्यान भायर व्हांवता';

  @override
  String get categoryDescManholeDamage =>
      'मॅनहोलाचें झाकण तुटलां, हाल्लां वा ना';

  @override
  String get categoryDescInfrastructureDamage =>
      'गटाराची वणत कोसळ्ळ्या, मोरी तुटल्या वा कडा झिजल्यात';

  @override
  String get categoryDescOther => 'हेर पावसाळी उदक वा शारी गटार अडचण';

  @override
  String get severitySubtitleLow =>
      'थोडें उदक साचलां, वाहनांक वा पादचाऱ्यांक तात्काळ अडथळो ना';

  @override
  String get severitySubtitleMedium =>
      'निचरो हळू आसा, कडेक उदक वा जाळी बंद दिसता';

  @override
  String get severitySubtitleHigh => 'चड उदक आसा, येरादारीक अडथळो वा रस्तो बंद';

  @override
  String get severitySubtitleCritical =>
      'रस्ते उदकांत बुडल्यात, मॅनहोल उगडो आसा वा गंभीर धोको';

  @override
  String get citizenPortalTitle => 'DRAIN-X नागरीक पोर्टल';

  @override
  String get citizenAlertsTooltip => 'हुंवार शिटकावण्यो आनी सूचना';

  @override
  String get citizenRefreshReportsTooltip => 'नोंदी ताज्यो करात';

  @override
  String get citizenReportHazardFab => 'धोको नोंद करात';

  @override
  String citizenWelcomeUser(String name) {
    return 'येवकार, $name';
  }

  @override
  String get citizenDefaultRoleLabel => 'नागरीक';

  @override
  String get citizenBasinSubtitle =>
      'पणजी नगरपालिका क्षेत्र • नागरीक हुंवार राखणदार';

  @override
  String get citizenLiveSentinelBadge => 'थेट राखणदार';

  @override
  String get citizenKpiActiveHazards => 'सक्रिय धोके';

  @override
  String get citizenKpiCrewAssigned => 'पंगड नेमला';

  @override
  String get citizenKpiResolved => 'सोडयलें';

  @override
  String citizenSyncWarningCached(String error) {
    return 'सिंक शिटकावणी: $error. साठयल्ली म्हायती दाखयता.';
  }

  @override
  String get citizenSearchHint => 'ID (INC-XXXX) वा वर्णनान सोदात...';

  @override
  String get citizenFilterAllReports => 'सगळ्यो नोंदी';

  @override
  String citizenFilterAllReportsCount(int count) {
    return 'सगळ्यो नोंदी ($count)';
  }

  @override
  String get citizenFilterActiveHazards => 'सक्रिय धोके';

  @override
  String citizenFilterActiveHazardsCount(int count) {
    return 'सक्रिय धोके ($count)';
  }

  @override
  String get citizenFilterResolved => 'सोडयल्ल्यो';

  @override
  String citizenFilterResolvedCount(int count) {
    return 'सोडयल्ल्यो ($count)';
  }

  @override
  String get citizenFilterMySubmissions => 'म्हज्यो नोंदी';

  @override
  String get citizenFeedHeader => 'घटना नोंद आनी यादी';

  @override
  String citizenFeedShownCount(int count) {
    return '$count दाखयलां';
  }

  @override
  String get citizenRetryConnection => 'जोडणी परतून यत्न करात';

  @override
  String get citizenEmptySearchTitle => 'जुळपी नोंदी नात';

  @override
  String citizenEmptySearchDesc(String query) {
    return '\"$query\" कडेन जुळपी गटार धोको नोंद मेळना. तुमचो घटना संदर्भ ID वा सोद शब्द तपासात.';
  }

  @override
  String get citizenEmptyAnonTitle => 'अज्ञात नोंदी जोडिल्ल्यो नात';

  @override
  String get citizenEmptyAnonDesc =>
      'नागरीक गुप्तताय राखपाक अज्ञात घटना नोंदी वैयक्तिक खात्याक जोडिल्ल्यो नात. तुमी अज्ञात नोंद केल्यार वयर सोद पट्टींत संदर्भ ID (देखीक INC-XXXXXXXX) सोदात.';

  @override
  String get citizenEmptyMineTitle => 'तुमच्यो नोंदी मेळनात';

  @override
  String citizenEmptyMineDesc(String name) {
    return '\"$name\" ह्या नांवान तुमी खंयचीच घटना नोंद करूंक ना. सकयल्या बटनान तुमी नवो गटार धोको नोंद करूं शकतात.';
  }

  @override
  String get citizenEmptyActiveTitle => 'सक्रिय धोके नात';

  @override
  String get citizenEmptyActiveDesc =>
      'सध्या ह्या क्षेत्रांत खंयचोच सक्रिय गटार बंद वा हुंवार धोको नोंद ना.';

  @override
  String get citizenEmptyResolvedTitle => 'सोडयल्ल्यो घटना नात';

  @override
  String get citizenEmptyResolvedDesc =>
      'ह्या टप्प्यांत अजून खंयचीच घटना सोडयल्ली म्हणून नोंद ना.';

  @override
  String get citizenEmptyAllTitle => 'प्रणालींत घटना नात';

  @override
  String get citizenEmptyAllDesc =>
      'सगळे नगरपालिका गटार आनी मोऱ्यो नेहमीचे क्षमतेन चलता.';

  @override
  String get citizenLogoutTitle => 'नागरीक लॉगआउट खात्री करात';

  @override
  String get citizenLogoutContent =>
      'तुमचें सक्रिय तक्रार सत्र बंद करपाक तुमची खात्री आसा?';

  @override
  String get citizenLogoutButton => 'लॉगआउट';

  @override
  String get citizenAlertsTitle => 'हुंवार शिटकावण्यो आनी सूचना';

  @override
  String get citizenAlertsRefreshTooltip => 'शिटकावण्यो ताज्यो करात';

  @override
  String get citizenAlertsActiveChip => 'सक्रिय शिटकावण्यो';

  @override
  String get citizenAlertsAllChip => 'सगळ्यो शिटकावण्यो';

  @override
  String get citizenAlertsLoadErrorTitle => 'शिटकावण्यो लोड करपाक जमलें ना';

  @override
  String get citizenAlertsEmptyActiveTitle => 'सक्रिय शिटकावण्यो नात';

  @override
  String get citizenAlertsEmptyActiveDesc =>
      'सध्या खंयचीच सक्रिय गटार वा हुंवार शिटकावणी ना.';

  @override
  String get citizenAlertsEmptyAllTitle => 'खंयचीच शिटकावणी नोंद ना';

  @override
  String get citizenAlertsEmptyAllDesc =>
      'अजून खंयचीच प्रणाली शिटकावणी जारी करूंक ना.';

  @override
  String get citizenReportTitle => 'गटार धोको नोंद करात';

  @override
  String get citizenReportSectionCategory => '1. धोक्याचो प्रकार निवडात *';

  @override
  String get citizenReportSectionSeverity => '2. जाणवपी गंभीरताय *';

  @override
  String get citizenReportSectionLocation => '3. घटनेचें ठिकाण *';

  @override
  String get citizenReportSectionObservations => '4. धोक्याचें निरीक्षण *';

  @override
  String get citizenReportSectionPhotos => '5. फोटो पुरावो';

  @override
  String get citizenReportLocationUnset =>
      'ठिकाण सेट ना (नकाशाचेर टॅप करात, GPS घेयात वा प्रीसेट निवडात)';

  @override
  String citizenReportMapPinSelected(String lat, String lng) {
    return 'नकाशा पिन निवडली ($lat°, $lng°)';
  }

  @override
  String get citizenReportAcquiringGps =>
      'डिव्हायस सेन्सरांतल्यान GPS ठिकाण घेता...';

  @override
  String get citizenReportGpsFixed => 'डिव्हायस GPS निश्चित जालें';

  @override
  String citizenReportGpsFixedAccuracy(String meters) {
    return 'डिव्हायस GPS निश्चित (अचूकताय: ±${meters}m)';
  }

  @override
  String get citizenReportGpsFailed => 'GPS घेवपाक अयशस्वी';

  @override
  String get citizenReportEnableAction => 'सुरू करात';

  @override
  String get citizenReportAcquireGps => 'GPS घेयात';

  @override
  String get citizenReportMapTapHint =>
      'घटनेचें अचूक ठिकाण खूण करपाक नकाशाचेर खंयय टॅप करात.';

  @override
  String get citizenReportLatitudeLabel => 'अक्षांश (°N)';

  @override
  String get citizenReportLongitudeLabel => 'रेखांश (°E)';

  @override
  String get citizenReportLandmarkLabel => 'पर्यायी खूण / क्रॉस रस्तो';

  @override
  String get citizenReportLandmarkHint =>
      'खूण संदर्भ (देखीक: सां. इनेज पुला लागीं, बँके मुखार)';

  @override
  String get citizenReportPresetsTitle =>
      'संदर्भ ठिकाण प्रीसेट (पणजी क्षेत्रांतले प्रमुख केंद्रे):';

  @override
  String get citizenReportPresetsDisclaimer =>
      'प्रीसेट निवडल्यार संदर्भ केंद्राचे निर्देशांक भरतात (थेट GPS वाचन न्हय).';

  @override
  String citizenReportPresetSelected(String name) {
    return 'संदर्भ प्रीसेट: $name (हातान निवड)';
  }

  @override
  String get citizenReportDescriptionHint =>
      'अडथळो, कचरो, अंदाजे उदकाची खोलाय (देखीक 20cm), मोरी स्थिती वा घरां-वाहनांक आसपी तात्काळ धोको वर्णयात...';

  @override
  String citizenReportPhotoLimitBadge(int count) {
    return '$count/3 फोटो (कमाल 5MB प्रत्येकी)';
  }

  @override
  String get citizenReportMaxPhotosError =>
      'दर घटनेक कमाल 3 फोटो पुरावे फायली परवानगी आसा.';

  @override
  String citizenReportPhotoTooLarge(String mb) {
    return 'निवडिल्लो फोटो 5 MB मर्यादे परस चड आसा ($mb MB). ल्हान फोटो निवडात.';
  }

  @override
  String citizenReportPhotoAttached(String filename, String kb) {
    return 'फोटो जोडला: $filename ($kb KB)';
  }

  @override
  String citizenReportMediaAccessFailed(String error) {
    return 'कॅमेरा वा गॅलरी उगडपाक जमलें ना: $error';
  }

  @override
  String get citizenReportCaptureCamera => 'कॅमेरा काडात';

  @override
  String get citizenReportDeviceGallery => 'डिव्हायस गॅलरी';

  @override
  String citizenReportPhotoKbMeta(String kb, String format) {
    return '$kb KB • $format';
  }

  @override
  String get citizenReportSubmitButton => 'गटार तक्रार सादर करात';

  @override
  String get citizenReportSubmitting => 'तक्रार सादर जाता...';

  @override
  String get citizenReportRegisteringStatus => 'DRAIN-X कडेन धोको नोंद जाता...';

  @override
  String citizenReportUploadingPhotosStatus(int count) {
    return '$count फोटो पुरावो फायली अपलोड जातात...';
  }

  @override
  String citizenReportRetryingPhotosStatus(int count) {
    return '$count फोटो परतून अपलोड जातात...';
  }

  @override
  String get citizenReportSubmissionFailedTitle => 'सादर करप अयशस्वी';

  @override
  String get commonOk => 'ठीक';

  @override
  String get citizenReportPhotoWarningTitle =>
      'फोटो शिटकावणे सयत तक्रार नोंद जाली';

  @override
  String citizenReportPhotoWarningBody(String incidentId) {
    return 'तुमची घटना संदर्भ ID $incidentId म्हणून यशस्वी नोंद जाली, पूण जोडिल्ले फोटो अपलोड करपाक जमलें ना:';
  }

  @override
  String get citizenReportPhotoWarningReassurance =>
      'तुमकां तक्रार परतून सादर करपाची गरज ना. नगरपालिका पंगड तुमची तक्रार पळोवंक शकता.';

  @override
  String get citizenReportReturnDashboard => 'डॅशबोर्डार परत वचात';

  @override
  String get citizenReportRetryPhotoUpload => 'फोटो अपलोड परतून करात';

  @override
  String get citizenReportSuccessTitle => 'घटना यशस्वी नोंद जाली';

  @override
  String get citizenReportSuccessBody =>
      'तुमची गटार धोको तक्रार नोंद जाली आनी नगरपालिका तपासणे व पंगड पाठवणे खातीर रांगेंत दवरल्या.';

  @override
  String get citizenReportTrackingRefLabel => 'ट्रॅकिंग संदर्भ:';

  @override
  String get citizenReportCopyTrackingTooltip => 'ट्रॅकिंग ID कॉपी करात';

  @override
  String citizenReportTrackingCopied(String incidentId) {
    return 'ट्रॅकिंग ID $incidentId क्लिपबोर्डार कॉपी जालें.';
  }

  @override
  String citizenReportSummaryCategory(String category) {
    return 'प्रकार: $category';
  }

  @override
  String citizenReportSummarySeverity(String severity) {
    return 'गंभीरताय: $severity';
  }

  @override
  String citizenReportSummaryCoords(String lat, String lng) {
    return 'निर्देशांक: $lat° N, $lng° E';
  }

  @override
  String citizenReportSummaryEvidence(int count) {
    return 'पुरावो: $count फोटो जोडले';
  }

  @override
  String get citizenReportAnonNotice =>
      'सूचना: अज्ञात नोंदी वापरप्याच्या खात्याक जोडिल्ल्यो नात. नागरीक पोर्टलांत प्रगती पळोवपाक तुमचो ट्रॅकिंग संदर्भ सांभाळून दवरात.';

  @override
  String get citizenReportDashboardButton => 'डॅशबोर्ड';

  @override
  String get citizenReportViewTicketButton => 'तिकीट पळयात';

  @override
  String get citizenReportDiscardTitle => 'अपूर्ण तक्रार रद्द करची?';

  @override
  String get citizenReportDiscardContent =>
      'तुमच्या तक्रारींत जतन न केल्ली माहिती आसा. तुमकां ही तक्रार रद्द करपाची खात्री आसा?';

  @override
  String get citizenReportContinueEditing => 'संपादन चालू दवरात';

  @override
  String get citizenReportDiscardButton => 'रद्द करात';

  @override
  String citizenDetailTicketTitle(String id) {
    return 'तिकीट: $id';
  }

  @override
  String get citizenDetailFallbackTitle => 'घटनेचो तपशील';

  @override
  String get citizenDetailRefreshTooltip => 'स्थिती ताजी करात';

  @override
  String get citizenDetailNotFound => 'घटना मेळूंक ना';

  @override
  String citizenDetailCoordsCopied(String coords) {
    return 'निर्देशांक \"$coords\" क्लिपबोर्डार कॉपी जालें.';
  }

  @override
  String citizenDetailPhotoDialogTitle(int number) {
    return 'पुरावो फोटो #$number';
  }

  @override
  String citizenDetailPhotoSource(String path) {
    return 'स्रोत: $path';
  }

  @override
  String get citizenDetailRejectedTitle => 'स्थिती: पर्यवेक्षकान नकारलां';

  @override
  String get citizenDetailRejectedDesc =>
      'नगरपालिका तपासणेंत ही तक्रार कार्यक्षेत्रा भायली वा अवैध थरयली.';

  @override
  String get citizenDetailLifecycleTitle => 'नगरपालिका कार्यप्रवाह टप्पे';

  @override
  String citizenDetailStageLabel(String stage) {
    return 'टप्पो: $stage';
  }

  @override
  String citizenDetailReportedByAt(String reporter, String timestamp) {
    return 'तक्रारदार: $reporter • $timestamp';
  }

  @override
  String get citizenDetailObservationsTitle => 'नागरीक निरीक्षण';

  @override
  String get citizenDetailCopyCoords => 'निर्देशांक कॉपी';

  @override
  String get citizenDetailEvidenceTitle => 'फोटो पुरावो';

  @override
  String citizenDetailImageCount(int count) {
    return '$count फोटो';
  }

  @override
  String get citizenDetailNoPhotos =>
      'ह्या तक्रारीक खंयचोच फोटो पुरावो जोडिल्लो ना.';

  @override
  String get citizenDetailMunicipalResponseTitle =>
      'नगरपालिका क्षेत्रीय प्रतिसाद';

  @override
  String get citizenDetailAssignedCrewLabel => 'नेमिल्लो प्रतिसाद पंगड:';

  @override
  String get citizenDetailAwaitingCrew => 'नगरपालिका पंगड नेमणूक बाक़ी आसा';

  @override
  String get citizenDetailDispatchNotesLabel => 'नगरपालिका पाठवण नोंदी:';

  @override
  String get citizenDetailNoNotes => 'अजून खंयचीच नगरपालिका नोंद ना.';

  @override
  String get municipalOperationsTitle => 'नगरपालिका कामकाज';

  @override
  String get municipalGisMapTooltip => 'GIS कामकाज नकासो';

  @override
  String get municipalDuplicateQueueTooltip => 'दुप्पट तक्रार तपास रांग';

  @override
  String get municipalManageAlertsTooltip => 'प्रणाली शिटकावण्यो व्यवस्थापन';

  @override
  String get municipalRefreshQueueTooltip => 'रांग ताजी करात';

  @override
  String get municipalPanajiBasinBadge => 'पणजी क्षेत्र';

  @override
  String get municipalKpiTotalTickets => 'एकूण तिकीटां';

  @override
  String get municipalKpiActiveOpen => 'सक्रिय उगतीं';

  @override
  String get municipalKpiCriticalHigh => 'गंभीर / उंच';

  @override
  String get municipalKpiCrewsDispatched => 'पंगड धाडले';

  @override
  String get municipalKpiResolved => 'सोडयल्लीं';

  @override
  String municipalGenuineCount(int count) {
    return 'खरीं: $count';
  }

  @override
  String municipalDemoSeedsCount(int count) {
    return 'डेमो नोंदी: $count';
  }

  @override
  String get municipalSearchHint => 'तिकीट ID, वर्णन वा पंगड सोदात...';

  @override
  String get municipalFilterAll => 'सगळें';

  @override
  String get municipalFilterAllSeverities => 'सगळ्यो गंभीरतायो';

  @override
  String get municipalFilterAllSources => 'सगळे स्रोत';

  @override
  String get municipalFilterDemoSeeds => 'डेमो नोंदी';

  @override
  String get municipalQueueHeader => 'क्षेत्रीय घटना रांग';

  @override
  String get municipalSessionExpiredTitle => 'सत्र सोंपलें (HTTP 401)';

  @override
  String get municipalSessionExpiredBody =>
      'तुमचें प्रमाणीकरण टोकन सोंपलां. उपकार करून परतून साइन इन करात.';

  @override
  String get municipalReturnToLogin => 'लॉगिनार परत वचात';

  @override
  String get municipalAccessRestrictedTitle =>
      'नगरपालिका प्रवेश मर्यादित (HTTP 403)';

  @override
  String get municipalAccessRestrictedBody =>
      'ह्या रांगे खातीर नगरपालिका अधिकारी वा प्रशासक अधिकार गरजेचो. नागरीक आनी कामगार भूमिका सर्व्हर तपासणेंत नकारल्यो जातात.';

  @override
  String get municipalNoMatchingTickets => 'जुळपी तिकीटां नात';

  @override
  String get municipalNoMatchingTicketsDesc =>
      'निवडिल्ल्या गाळण्यांक जुळपी नगरपालिका घटना मेळनात.';

  @override
  String get municipalAlertsTitle => 'नगरपालिका शिटकावण्यो व्यवस्थापन';

  @override
  String get municipalCreateAlert => 'शिटकावणी तयार करात';

  @override
  String get municipalAlertsDemoBanner =>
      'डेमो मोड फकत वाचपा खातीर आसा. शिटकावण्यो तयार वा सोडवपा खातीर प्रमाणित नगरपालिका खातें जाय.';

  @override
  String get municipalAlertsDemoSnack =>
      'थेट शिटकावणी तयार करपाक वा सोडवपाक प्रमाणित DRAIN-X नगरपालिका खातें गरजेचें.';

  @override
  String municipalAlertIssuedSnack(String type, String section) {
    return '$section खातीर $type शिटकावणी जारी जाली.';
  }

  @override
  String get municipalResolveAlertTitle => 'शिटकावणी सोडयात';

  @override
  String municipalResolveAlertConfirm(String type, String section) {
    return '$type ($section) सोडयल्ली म्हणून नोंद करची?';
  }

  @override
  String municipalAlertResolvedSnack(String type) {
    return '$type शिटकावणी सोडयली.';
  }

  @override
  String get municipalPermissionDenied =>
      'परवानगी नाकारली: नगरपालिका वा प्रशासक अधिकार गरजेचो.';

  @override
  String municipalResolveAlertFailed(String error) {
    return 'शिटकावणी सोडवपाक जमलें ना: $error';
  }

  @override
  String municipalAlertsSummary(int total, int active, int highCritical) {
    return 'दाखयल्ल्यो: $total • सक्रिय: $active • उंच/गंभीर: $highCritical';
  }

  @override
  String get municipalAlertsEmptyActiveDesc =>
      'सगळ्यो प्रणाली शिटकावण्यो सध्या सोडयल्ल्यो आसात.';

  @override
  String get municipalAlertsEmptyAllDesc =>
      'नवी प्रणाली सूचना जारी करपाक शिटकावणी तयार करात.';

  @override
  String get municipalIssueAlertTitle => 'प्रणाली शिटकावणी जारी करात';

  @override
  String get municipalSectionIdLabel => 'विभाग ID *';

  @override
  String get municipalSectionIdHint => 'देखीक SEC_INFLOW';

  @override
  String get municipalSectionIdRequired => 'विभाग ID गरजेचो आसा.';

  @override
  String get municipalAlertTypeLabel => 'शिटकावणी प्रकार *';

  @override
  String get municipalAlertTypeHint => 'देखीक HIGH_SURGE';

  @override
  String get municipalAlertTypeLength =>
      'शिटकावणी प्रकार 2 ते 64 अक्षरांचो आसचो.';

  @override
  String get municipalSeverityRequiredLabel => 'गंभीरताय *';

  @override
  String get municipalAlertMessageLabel => 'संदेश *';

  @override
  String get municipalAlertMessageHint => 'गटार परिस्थिती वा सूचना वर्णयात';

  @override
  String get municipalAlertMessageRequired => 'शिटकावणी संदेश गरजेचो आसा.';

  @override
  String get municipalContextDataLabel => 'संदर्भ डेटा JSON (पर्यायी)';

  @override
  String get municipalContextDataObjectError =>
      'संदर्भ डेटा JSON ऑब्जेक्ट आसचो.';

  @override
  String get municipalContextDataInvalidJson => 'वैध JSON ऑब्जेक्ट घालात.';

  @override
  String get municipalCreatingAlert => 'तयार जाता...';

  @override
  String get dupQueueTitle => 'दुप्पट तक्रार तपास रांग';

  @override
  String dupQueueCountsSummary(int suspected, int confirmed, int dismissed) {
    return 'संशयित: $suspected • खात्री जाल्ली: $confirmed • फेटाळिल्ली: $dismissed';
  }

  @override
  String get dupStatusSuspected => 'संशयित';

  @override
  String get dupStatusConfirmed => 'खात्री जाल्ली';

  @override
  String get dupStatusDismissed => 'फेटाळिल्ली';

  @override
  String get dupPrevious => 'फाटलें';

  @override
  String get dupNext => 'फुडलें';

  @override
  String dupPageRange(int start, int end, int total) {
    return '$total पैकी $start–$end';
  }

  @override
  String dupPageEmpty(int total) {
    return '$total पैकी 0';
  }

  @override
  String get dupLoadErrorTitle => 'दुप्पट रांग लोड करपाक जमलें ना';

  @override
  String get dupEmptyTitle => 'दुप्पट जोडयो नात';

  @override
  String get dupEmptySuspectedDesc =>
      'तपासणे खातीर खंयचीच संशयित दुप्पट जोडी बाक़ी ना.';

  @override
  String dupEmptyFilteredDesc(String status) {
    return '$status गाळण्याक जुळपी दुप्पट लिंक नात.';
  }

  @override
  String dupDistanceTimeApart(String meters, String time) {
    return '${meters}m • $time अंतराचेर';
  }

  @override
  String dupSummaryPhotos(String time, int count) {
    return '$time • $count फोटो';
  }

  @override
  String dupReviewTitle(String linkId) {
    return 'तपासणी $linkId';
  }

  @override
  String get dupPhotoRestricted => 'ह्या घटने खातीर फोटो पुरावो मर्यादित आसा.';

  @override
  String get dupPhotoLoadError => 'फोटो पुरावो लोड करपाक जमलें ना.';

  @override
  String get dupReviewDemoSnack =>
      'डेमो मोड फकत वाचपा खातीर आसा. दुप्पट तपासणे खातीर प्रमाणित नगरपालिका खातें जाय.';

  @override
  String get dupReviewDemoBanner =>
      'डेमो मोड फकत वाचपा खातीर आसा. दुप्पट खात्री वा फेटाळपा खातीर प्रमाणित नगरपालिका खातें जाय.';

  @override
  String get dupConfirmDialogTitle => 'दुप्पट लिंक खात्री करात';

  @override
  String get dupDismissDialogTitle => 'दुप्पट लिंक फेटाळात';

  @override
  String dupConfirmDialogBody(String lowId, String highId, String primaryId) {
    return '$lowId आनी $highId दुप्पट आसात आनी $primaryId मूळ घटना आसा हाची खात्री करची?';
  }

  @override
  String dupDismissDialogBody(String lowId, String highId) {
    return '$lowId आनी $highId वेगळ्यो घटना म्हणून नोंद करच्यो?';
  }

  @override
  String get dupConfirmAction => 'खात्री करात';

  @override
  String get dupDismissAction => 'फेटाळात';

  @override
  String get dupConflictReloaded =>
      'ही दुप्पट लिंक बदल्ल्या वा पयलींच तपासल्या. ताजी स्थिती लोड केली.';

  @override
  String get dupIncidentALabel => 'घटना A (लहान ID)';

  @override
  String get dupIncidentBLabel => 'घटना B (मोठो ID)';

  @override
  String dupHeaderStatus(String status) {
    return 'स्थिती: $status';
  }

  @override
  String dupHeaderConfidence(String band, int percent) {
    return 'विश्वासार्हता: $band ($percent%)';
  }

  @override
  String dupHeaderDistance(String meters) {
    return 'अंतर: ${meters}m';
  }

  @override
  String dupHeaderTimeDelta(int seconds) {
    return 'वेळ फरक: ${seconds}s';
  }

  @override
  String dupHeaderVersion(int version) {
    return 'आवृत्ती: v$version';
  }

  @override
  String dupHeaderReasons(String reasons) {
    return 'कारणां: $reasons';
  }

  @override
  String get dupSummaryUnavailable => 'घटनेचो सारांश उपलब्ध ना.';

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
    return 'तयार: $time';
  }

  @override
  String dupCardUpdated(String time) {
    return 'अद्यतन: $time';
  }

  @override
  String dupCardPhotos(int count) {
    return 'फोटो: $count';
  }

  @override
  String get dupDecisionHeading => 'दुप्पट तपासणी निर्णय';

  @override
  String get dupPrimaryPrompt => 'मूळ घटना (जर दुप्पट खात्री करतात जाल्यार):';

  @override
  String get dupReasonLabel => 'तपासणी कारण *';

  @override
  String get dupReasonHint => 'कारण घालात (3–500 अक्षरां)';

  @override
  String get dupReasonLengthError => 'कारण 3 ते 500 अक्षरां मदीं आसचें.';

  @override
  String get dupInternalNotesLabel => 'अंतर्गत नोंदी (पर्यायी)';

  @override
  String get dupSubmitting => 'सादर जाता...';

  @override
  String get dupConfirmButton => 'दुप्पट खात्री करात';

  @override
  String get dupDismissButton => 'फेटाळात (वेगळें)';

  @override
  String dupCompletedHeading(String status) {
    return 'तपासणी पुराय ($status)';
  }

  @override
  String dupOutcomePrimary(String id) {
    return 'मूळ घटना: $id';
  }

  @override
  String dupOutcomeDuplicate(String id) {
    return 'दुप्पट घटना: $id';
  }

  @override
  String dupOutcomeReviewedBy(String actor, String role) {
    return 'तपासपी: $actor ($role)';
  }

  @override
  String dupOutcomeReviewedAt(String time) {
    return 'तपासणी वेळ: $time';
  }

  @override
  String dupOutcomeReason(String reason) {
    return 'कारण: $reason';
  }

  @override
  String get gisMapTitle => 'नगरपालिका GIS कामकाज नकासो';

  @override
  String get gisRefreshMapTooltip => 'नकासो ताजो करात';

  @override
  String get gisDemoBanner =>
      'डेमो मोड: नकासो फकत पळोवपा खातीर. डेमो मोडांत ऐतिहासिक हॉटस्पॉट्स बंद आसात.';

  @override
  String get gisHotspotsUnavailable => 'ऐतिहासिक हॉटस्पॉट्स सध्या उपलब्ध नात.';

  @override
  String get gisAggregationDefaultNote =>
      'फकत तपासिल्ल्या/सोडयल्ल्या खऱ्या ऐतिहासिक घटनांचेर आदारित; हो हुंवार अंदाज न्हय.';

  @override
  String gisLoadMapError(String error) {
    return 'नकासो घटना लोड करपाक जमलें ना: $error';
  }

  @override
  String get gisInspectTriageButton => 'घटना तपासात आनी हाताळात';

  @override
  String gisHotspotTitle(String id) {
    return 'ऐतिहासिक घटना हॉटस्पॉट ($id)';
  }

  @override
  String gisHotspotStats(int count, int meters) {
    return 'तपासिल्ल्यो/सोडयल्ल्यो घटना: $count (जाळी: ${meters}m)';
  }

  @override
  String get gisHotspotCategories => 'प्रकार:';

  @override
  String get gisHotspotSeverities => 'गंभीरतायो:';

  @override
  String gisFilterStatus(String value) {
    return 'स्थिती: $value';
  }

  @override
  String gisFilterCategory(String value) {
    return 'प्रकार: $value';
  }

  @override
  String gisFilterSeverity(String value) {
    return 'गंभीर: $value';
  }

  @override
  String get gisFilterHotspots => 'हॉटस्पॉट्स';

  @override
  String gisFilterMinCount(int count) {
    return 'किमान: $count';
  }

  @override
  String get gisFilterReset => 'रीसेट';

  @override
  String get gisEmptyViewport =>
      'सध्याच्या नकासो क्षेत्रांत आनी गाळण्यांत खंयचीच घटना वा हॉटस्पॉट ना.';

  @override
  String gisLiveIncidentsCount(int count) {
    return 'थेट घटना: $count';
  }

  @override
  String gisHotspotCellsCount(int count) {
    return 'ऐतिहासिक हॉटस्पॉट कक्ष: $count';
  }

  @override
  String get munDetailTriageTitle => 'घटना तपासणी';

  @override
  String get munDetailVerifiedSuccess => 'घटना यशस्वी तपासली.';

  @override
  String get munDetailVerificationFailed => 'तपासणी अयशस्वी';

  @override
  String munDetailAssignedSuccess(String team) {
    return '$team कडेन यशस्वी नेमलें.';
  }

  @override
  String get munDetailAssignmentFailed => 'नेमणूक अयशस्वी';

  @override
  String get munDetailReassignTitle => 'क्षेत्रीय पंगड बदलात';

  @override
  String munDetailReassignTarget(String team) {
    return 'तिकीट नेमता: $team';
  }

  @override
  String get munDetailMandatoryReason => 'सक्तीचें कामकाज कारण:';

  @override
  String get munDetailReassignHint => 'देखीक: येरादारी उशीर, लागींचो पंगड...';

  @override
  String get munDetailReassignAction => 'पंगड बदलात';

  @override
  String munDetailReassignedSuccess(String team) {
    return '$team कडेन बदललें.';
  }

  @override
  String get munDetailReassignmentFailed => 'पंगड बदलप अयशस्वी';

  @override
  String get munDetailUnassignTitle => 'पंगड नेमणूक काडात';

  @override
  String get munDetailUnassignWarning =>
      'हाचे वरवीं सध्याचो पंगड काडटलो आनी स्थिती VERIFIED परत येतली.';

  @override
  String get munDetailUnassignHint =>
      'देखीक: पंगड परतून बोलावलो, हेर तात्काळ काम...';

  @override
  String get munDetailUnassignAction => 'काडात';

  @override
  String get munDetailUnassignedSuccess => 'पंगड नेमणूक काडली.';

  @override
  String get munDetailUnassignmentFailed => 'नेमणूक काडप अयशस्वी';

  @override
  String get munDetailRejectTitle => 'घटना तक्रार नकारात';

  @override
  String get munDetailRejectWarning =>
      'नकारल्यार हें तिकीट अवैध म्हणून अंतिम बंद जाता.';

  @override
  String get munDetailRejectReasonLabel => 'सक्तीचें नकार कारण:';

  @override
  String get munDetailRejectHint =>
      'देखीक: दुप्पट तक्रार, चुकीची माहिती, खाजगी गटार...';

  @override
  String get munDetailRejectConfirm => 'नकार खात्री करात';

  @override
  String get munDetailRejectedSuccess => 'घटना नकारली.';

  @override
  String get munDetailRejectionFailed => 'नकारप अयशस्वी';

  @override
  String get munDetailWorkflowSaved =>
      'तिकीट कार्यप्रवाह अद्यतनां यशस्वी जतन जालीं.';

  @override
  String get munDetailWorkflowFailed => 'कार्यप्रवाह अद्यतन अयशस्वी';

  @override
  String get munDetailNoPhotos => 'ह्या घटनेक खंयचोच फोटो पुरावो जोडिल्लो ना.';

  @override
  String munDetailTerminalBanner(String status) {
    return 'अंतिम स्थिती: $status';
  }

  @override
  String get munDetailTerminalResolvedDesc =>
      'ही घटना पूर्णपणान सोडयल्या आनी बंद केल्या. फुडल्यो स्थिती आनी पंगड नेमणुको बंद आसात.';

  @override
  String munDetailTerminalRejectedDesc(String reason) {
    return 'ही घटना नकारल्या. नकार कारण: $reason';
  }

  @override
  String get munDetailNoReasonRecorded => 'कारण नोंद ना.';

  @override
  String get munDetailActionsHeading => 'नगरपालिका तपासणी आनी कृती';

  @override
  String get munDetailVerificationHeading => 'घटना तपासणी';

  @override
  String get munDetailVerificationDesc =>
      'क्षेत्रीय पंगड नेमचे पयलीं ही नागरीक तक्रार वैध नगरपालिका धोको आसा हाची खात्री करात.';

  @override
  String get munDetailVerifyButton => 'घटना तिकीट तपासात';

  @override
  String munDetailVerifiedAt(String time) {
    return 'तपासलें: $time';
  }

  @override
  String get munDetailAssignmentHeading => 'क्षेत्रीय पंगड नेमणूक';

  @override
  String get munDetailCrewDemoNotice =>
      'सूचना: नोंदणीकृत क्षेत्रीय पंगड कामकाज मॉडेलिंगा खातीर डेमो घटक आसात.';

  @override
  String munDetailAssignedCrew(String team) {
    return 'नेमिल्लो पंगड: $team';
  }

  @override
  String get munDetailSelectTargetCrew => 'लक्ष्य पंगड निवडात';

  @override
  String get munDetailReassignCrewBtn => 'पंगड बदलात';

  @override
  String get munDetailUnassignCrewBtn => 'नेमणूक काडात';

  @override
  String get munDetailSelectCrewHint => 'अधिकृत क्षेत्रीय पंगड निवडात...';

  @override
  String get munDetailSelectCrewPlaceholder => '-- पंगड निवडात --';

  @override
  String get munDetailAssignCrewBtn => 'निवडिल्लो पंगड नेमात';

  @override
  String get munDetailLifecycleHeading => 'जीवनचक्र स्थिती बदल';

  @override
  String get munDetailStateMachineHelper =>
      'स्थिती क्रम: REPORTED ➔ VERIFIED ➔ ASSIGNED ➔ INVESTIGATING ➔ RESOLVED';

  @override
  String munDetailStatusCurrent(String status) {
    return '$status (सध्याची)';
  }

  @override
  String munDetailStatusTransition(String status) {
    return '→ $status त बदलात';
  }

  @override
  String get munDetailDispatchNotesHeading => 'नगरपालिका पाठवण आनी तपास नोंदी';

  @override
  String get munDetailDispatchNotesHint =>
      'धाडिल्लीं उपकरणां, पंप वापर, थळावयले निष्कर्ष वा समाधान सारांश नोंद करात...';

  @override
  String get munDetailSaving => 'जतन जाता...';

  @override
  String get munDetailSaveUpdates => 'अद्यतनां जतन करात';

  @override
  String get munDetailRejectBtn => 'नकारात';

  @override
  String get munDetailInternalNotesHeading => 'अंतर्गत कर्मचारी नोंदी';

  @override
  String get munDetailConfidentialBadge => 'फकत गोपनीय कर्मचारी';

  @override
  String get munDetailAuditHeading => 'कामकाज ऑडिट नोंद';

  @override
  String get munDetailRefreshAuditTooltip => 'ऑडिट नोंद ताजी करात';

  @override
  String get munDetailNoAudits => 'ह्या घटने खातीर खंयचीच ऑडिट नोंद मेळना.';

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
      'नक्कल डेमो घटना: आगाऊ साठयल्ली चाचणी नोंद. निर्देशांक आनी तक्रार खरी प्रत्यक्ष घटना न्हय.';

  @override
  String munDetailReportedByMeta(
      String reporter, String source, String timestamp) {
    return 'तक्रारदार: $reporter ($source) • $timestamp';
  }

  @override
  String get munDetailHazardDetailsHeading => 'धोको तक्रार तपशील';

  @override
  String munDetailLocationLabel(String location) {
    return 'ठिकाण: $location';
  }

  @override
  String munDetailPhotosAttachedCount(int count) {
    return '$count जोडले';
  }

  @override
  String get workerLogoutTitle => 'कर्मचारी लॉगआउटची पुष्टी करात';

  @override
  String get workerLogoutConfirm =>
      'तुमचें फिल्ड क्रू सत्र बंद करपाक तुमी खात्री आसा व्हय?';

  @override
  String get workerConsoleTitle => 'कर्मचारी फिल्ड कन्सोल';

  @override
  String get workerRefreshTasksTooltip => 'कामां ताजीं करात';

  @override
  String get workerNoCrewAssigned =>
      'कोणेंच क्रू नेमिल्लो ना (वैयक्तिक प्रवेश)';

  @override
  String get workerFieldCrewBadge => 'फिल्ड क्रू';

  @override
  String get workerCachedBadge => 'कॅश केल्लें';

  @override
  String get workerQueueButton => 'रांग';

  @override
  String workerSyncSummaryLine(String lastSync, int ops, int photos) {
    return 'निमणें सिंक: $lastSync • बाकी: $ops कामां, $photos फोटो';
  }

  @override
  String workerSyncConflictsSuffix(int count) {
    return ' • संघर्ष: $count';
  }

  @override
  String get workerKpiMyTasks => 'म्हजीं कामां';

  @override
  String get workerKpiInvestigating => 'तपासणी सुरू';

  @override
  String get workerKpiResolved => 'सोडयलें';

  @override
  String workerFilterMyCrew(int count) {
    return 'म्हजो क्रू ($count)';
  }

  @override
  String get workerFilterAllActive => 'सगळीं सक्रिय';

  @override
  String get workerEmptyMyCrewTitle => 'अजून कामां नेमिल्लीं नात';

  @override
  String get workerEmptyAllActiveTitle => 'सक्रिय निचरा घटना नात';

  @override
  String workerEmptyMyCrewWithTeamDesc(String team) {
    return 'सद्या तुमच्या क्रूकडेन ($team) प्रलंबित कामां नात.';
  }

  @override
  String get workerEmptyMyCrewNoTeamDesc =>
      'सद्या तुमच्या कर्मचारी खात्याक कोणतींच कामां नेमिल्लीं नात.';

  @override
  String get workerEmptyAllActiveDesc =>
      'सगळ्यो नोंद केल्ल्यो निचरा घटना सोडयल्यात.';

  @override
  String workerTaskTitle(String id) {
    return 'काम $id';
  }

  @override
  String get workerRefreshIncidentTooltip => 'घटना ताजी करात';

  @override
  String get workerNoIncidentData => 'घटनेची म्हायती उपलब्ध ना.';

  @override
  String get workerErrorSessionExpired =>
      'सत्र सोंपलें वा अनधिकृत आसा. उपकार करून परत साइन इन करात.';

  @override
  String get workerErrorAccessDenied =>
      'प्रवेश नाकारला: हे घटनेत प्रवेश करपाची वा बदल करपाची तुमकां परवानगी ना.';

  @override
  String get workerErrorStatusConflict =>
      'स्थिती संघर्ष: ही घटना हेर कडेन अद्ययावत केल्या. ताजी स्थिती लोड जाता.';

  @override
  String workerErrorNotFound(String id) {
    return 'घटना $id मेळूंक शकली ना.';
  }

  @override
  String get workerSavedLocallyPendingSync => 'थळावे साठयलें — सिंक बाकी';

  @override
  String workerUnableToSaveOffline(String error) {
    return 'ऑफलाइन अद्ययावत साठोवंक शकलो ना: $error';
  }

  @override
  String workerStatusUpdatedSnack(String status) {
    return 'घटनेची स्थिती $status कडेन अद्ययावत केली.';
  }

  @override
  String workerStatusUpdatedRefreshWarning(String status) {
    return 'स्थिती $status कडेन अद्ययावत केली, पूण ताजो तपशील ताजो करपाक शकलो ना.';
  }

  @override
  String workerCoordsCopiedSnack(String coords) {
    return 'निर्देशांक \"$coords\" क्लिपबोर्डाचेर कॉपी केले.';
  }

  @override
  String get workerNoMapAppSnack =>
      'दिशा दाखोवपा खातीर नकाशा वा ब्राउझर अॅप उपलब्ध ना.';

  @override
  String workerMaxPhotosReached(int max) {
    return 'प्रती घटना चडांत चड $max फोटोची मर्यादा पूर्ण जाली.';
  }

  @override
  String workerUnsupportedImageType(String mimeType) {
    return 'असमर्थित इमेज प्रकार \"$mimeType\". मान्य प्रकार: JPEG, PNG, WebP.';
  }

  @override
  String get workerEmptyImageError => 'निवडिल्लो फोटो रितो आसा.';

  @override
  String workerImageExceedsLimit(String filename) {
    return '\"$filename\" फोटो 5 MB मर्यादे परस व्हड आसा.';
  }

  @override
  String workerUnableToSelectImage(String error) {
    return 'फोटो निवडूंक शकलो ना: $error';
  }

  @override
  String get workerEvidenceSavedLocallySnack =>
      'पुरावो थळावो साठयला — सिंक बाकी (अजून अपलोड ना).';

  @override
  String workerUnableToSaveEvidence(String error) {
    return 'पुरावो थळावो साठोवंक शकलो ना: $error';
  }

  @override
  String get workerEvidenceUploadedSnack =>
      'पुराव्याचे फोटो यशस्वीपणान अपलोड केले.';

  @override
  String get workerUploadAccessDenied =>
      'प्रवेश नाकारला: फक्त तुमकां नेमिल्ल्या घटनां खातीरच पुरावो अपलोड करूं येता.';

  @override
  String workerUploadFailed(String error) {
    return 'अपलोड अयशस्वी: $error';
  }

  @override
  String get workerAssignmentRemovedTitle => 'नेमणूक काडून उडयली';

  @override
  String get workerAssignmentRemovedShort =>
      'ही घटना आतां तुमकां वा तुमच्या क्रूक नेमिल्ली ना.';

  @override
  String get workerAssignmentRemovedLong =>
      'ही घटना आतां तुमकां वा तुमच्या क्रूक नेमिल्ली ना. फिल्ड नियंत्रण बंद केल्लें आसा.';

  @override
  String get workerUploadEvidenceTitle => 'फिल्ड पुरावो अपलोड करात';

  @override
  String get workerUploadDemoReadOnly =>
      'डेमो मोड फक्त वाचपा पुरतो आसा. फिल्ड पुरावो अपलोड करपा खातीर प्रमाणित DRAIN-X कर्मचारी खातें जाय.';

  @override
  String workerUploadDisabledTerminal(String status) {
    return 'ही घटना $status आशिल्ल्यान पुरावो अपलोड बंद केल्लो आसा.';
  }

  @override
  String workerUploadEvidenceSlots(int slots) {
    return 'फिल्ड पुरावो अपलोड करात ($slots सुवात बाकी)';
  }

  @override
  String get workerCapturePhoto => 'फोटो काडात';

  @override
  String get workerChooseFromGallery => 'गॅलरींतल्यान निवडात';

  @override
  String workerUploadingPhotosProgress(int count) {
    return '$count पुरावो फोटो अपलोड जातात...';
  }

  @override
  String get workerRetryUpload => 'परत अपलोड करात';

  @override
  String get workerUploading => 'अपलोड जाता...';

  @override
  String workerUploadEvidenceCount(int count) {
    return 'पुरावो अपलोड करात ($count)';
  }

  @override
  String workerEvidencePhotoNumber(int index) {
    return 'पुरावो फोटो #$index';
  }

  @override
  String get workerDemoReadOnlyTitle => 'डेमो मोड — फक्त वाचपा खातीर';

  @override
  String get workerDemoReadOnlyMessage =>
      'थेट घटना अद्ययावता खातीर प्रमाणित DRAIN-X कर्मचारी खातें जाय. डेमो मोड फक्त वाचपा खातीर आसा.';

  @override
  String get workerFieldActionTitle => 'फिल्ड कृती';

  @override
  String get workerStartInvestigationDesc =>
      'थळाचेर तपासणी सुरू करात आनी स्थिती तपासणी सुरू कडेन बदलात.';

  @override
  String get workerUpdating => 'अद्ययावत जाता...';

  @override
  String get workerStartInvestigationBtn => 'तपासणी सुरू करात';

  @override
  String get workerReturnToAssignedDesc =>
      'तपासणी सुरू आसा. रांगेंत परत दिवपा खातीर नेमिल्लें कडेन परत धाडात.';

  @override
  String get workerReturnToAssignedBtn => 'नेमिल्लें कडेन परत करात';

  @override
  String workerReadOnlyIncidentTitle(String status) {
    return 'फक्त वाचपा खातीर घटना ($status)';
  }

  @override
  String workerReadOnlyIncidentDesc(String status) {
    return 'ही घटना $status आसा आनी बदल करूं नजो. मुखार स्थिती बदल करपाक परवानगी ना.';
  }

  @override
  String get workerVerifiedAwaitingTitle =>
      'पडताळणी जाली — नेमणूकेची वाट पळयता';

  @override
  String get workerVerifiedAwaitingDesc =>
      'पालिका तपासणेन ही घटना पडताळली आसा. नेमणूक जाले उपरांत फिल्ड कृती उपलब्ध जातल्यो.';

  @override
  String workerStatusTitle(String status) {
    return 'स्थिती: $status';
  }

  @override
  String get workerNoTransitionAvailable =>
      'हे स्थिती खातीर कोणतोच कर्मचारी स्थिती बदल उपलब्ध ना.';

  @override
  String get workerCachedSnapshotTitle => 'कॅश केल्लें — ऑफलाइन छायाचित्र';

  @override
  String workerCachedSnapshotWithTime(String time) {
    return '$time चे थळावे कॅश केल्ले डेटा दाखयता. बदल सिंक खातीर रांगेंत वतले.';
  }

  @override
  String get workerCachedSnapshotFallback =>
      'थळावे कॅश केल्ले घटनेचे डेटा दाखयता.';

  @override
  String get workerPendingSyncTapHint =>
      'रांगेंत आशिल्ले बदल, संघर्ष तपासपाक वा परत यत्न करपाक टॅप करात.';

  @override
  String get workerIncidentDescriptionTitle => 'घटनेचें वर्णन';

  @override
  String get workerLocationCoordsTitle => 'ठिकाण आनी निर्देशांक';

  @override
  String get workerCopyCoordsTooltip => 'निर्देशांक कॉपी करात';

  @override
  String get workerOpenDirections => 'दिशा उगडात';

  @override
  String get workerAssignmentTimelineTitle => 'नेमणूक आनी वेळापत्रक';

  @override
  String get workerAssignedCrewLabel => 'नेमिल्लो क्रू';

  @override
  String get workerUnassigned => 'नेमिल्लें ना';

  @override
  String get workerTeamIdLabel => 'पंगड ID';

  @override
  String get workerAssignmentTypeLabel => 'नेमणूक प्रकार';

  @override
  String get workerReportedLabel => 'नोंद केल्लें';

  @override
  String get workerLastUpdatedLabel => 'निमणें अद्ययावत';

  @override
  String workerIncidentPhotosTitle(int count) {
    return 'घटनेचे फोटो ($count)';
  }
}
