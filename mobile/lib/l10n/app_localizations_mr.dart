// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Marathi (`mr`).
class AppLocalizationsMr extends AppLocalizations {
  AppLocalizationsMr([String locale = 'mr']) : super(locale);

  @override
  String get appName => 'ड्रेन-एक्स';

  @override
  String get welcome => 'स्वागत आहे';

  @override
  String get cancel => 'रद्द करा';

  @override
  String get save => 'जतन करा';

  @override
  String get retry => 'पुन्हा प्रयत्न करा';

  @override
  String get loading => 'लोड होत आहे...';

  @override
  String get error => 'त्रुटी';

  @override
  String get success => 'यशस्वी';

  @override
  String get settings => 'सेटिंग्ज';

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
  String get statusReported => 'नोंदवलेली';

  @override
  String get statusVerified => 'पडताळलेली';

  @override
  String get statusAssigned => 'नेमलेली';

  @override
  String get statusInvestigating => 'तपास सुरू';

  @override
  String get statusResolved => 'सोडवलेली';

  @override
  String get statusRejected => 'नाकारलेली';

  @override
  String get severityCritical => 'अतिगंभीर';

  @override
  String get severityHigh => 'उच्च';

  @override
  String get severityMedium => 'मध्यम';

  @override
  String get severityLow => 'कमी';

  @override
  String get categoryDrainBlockage => 'गटार अडथळा';

  @override
  String get categoryFlooding => 'पाणी साचणे / पूर';

  @override
  String get categoryWaterContamination => 'पाणी प्रदूषण';

  @override
  String get categoryInfrastructureDamage => 'पायाभूत सुविधा नुकसान';

  @override
  String get categoryOther => 'इतर';

  @override
  String get syncStatusPending => 'सिंक प्रलंबित';

  @override
  String get syncStatusInProgress => 'सिंक सुरू आहे';

  @override
  String get syncStatusSynced => 'सिंक पूर्ण';

  @override
  String get syncStatusConflict => 'संघर्ष';

  @override
  String get syncStatusAuthRequired => 'साइन-इन आवश्यक';

  @override
  String get syncStatusFailed => 'अयशस्वी';

  @override
  String get alertSeverityCritical => 'अतिगंभीर';

  @override
  String get alertSeverityHigh => 'उच्च';

  @override
  String get alertSeverityWarning => 'इशारा';

  @override
  String get alertSeverityInfo => 'माहिती';

  @override
  String get alertStatusActive => 'सक्रिय';

  @override
  String get alertStatusResolved => 'सोडवलेले';

  @override
  String get alertUnknownSection => 'अज्ञात विभाग';

  @override
  String get alertSystemTitle => 'प्रणाली इशारा';

  @override
  String alertIssuedAt(String time) {
    return 'जारी: $time';
  }

  @override
  String alertIssuedAndResolvedAt(String issuedTime, String resolvedTime) {
    return 'जारी: $issuedTime • सोडवले: $resolvedTime';
  }

  @override
  String get alertResolving => 'सोडवत आहे...';

  @override
  String get alertResolve => 'सोडवा';

  @override
  String get sourceDemoSeed => 'डेमो';

  @override
  String get sourceSensor => 'सेन्सर';

  @override
  String get sourceCitizen => 'नागरिक';

  @override
  String get locationUnavailable => 'स्थान उपलब्ध नाही';

  @override
  String locationDemoSuffix(String coords) {
    return '$coords (नक्कल)';
  }

  @override
  String get syncQueueTitle => 'ऑफलाइन सिंक रांग';

  @override
  String syncQueueIncidentTitle(String incidentId) {
    return 'सिंक प्रलंबित ($incidentId)';
  }

  @override
  String get syncNow => 'आता सिंक करा';

  @override
  String get syncing => 'सिंक सुरू आहे';

  @override
  String get syncOnline => 'ऑनलाइन';

  @override
  String get syncOffline => 'ऑफलाइन';

  @override
  String get syncNever => 'कधीही नाही';

  @override
  String syncSummaryLine(String network, String lastSync, int ops, int photos) {
    return '$network • शेवटचे सिंक: $lastSync • प्रलंबित: $ops कामे, $photos फोटो';
  }

  @override
  String get syncQueueEmpty =>
      'सर्व प्रलंबित अद्यतने आणि पुराव्याचे फोटो सिंक झाले आहेत.';

  @override
  String get syncOpStatusUpdate => 'स्थिती अद्यतन';

  @override
  String get syncOpEvidenceUpload => 'पुरावा अपलोड';

  @override
  String syncFilesAwaiting(String files) {
    return 'अपलोडच्या प्रतीक्षेत फायली: $files';
  }

  @override
  String get syncRetryAfterSignIn => 'साइन-इन नंतर पुन्हा प्रयत्न करा';

  @override
  String get mapLoading => 'नकाशा लोड होत आहे…';

  @override
  String get mapTilesUnavailable => 'नकाशा टाइल्स उपलब्ध नाहीत';

  @override
  String get mapAttribution => '© OpenStreetMap';

  @override
  String get validatorDescriptionRequired => 'वर्णन आवश्यक आहे';

  @override
  String get validatorDescriptionMinLength => 'वर्णन किमान 3 अक्षरांचे असावे';

  @override
  String get validatorDescriptionMaxLength =>
      'वर्णन 1000 अक्षरांपेक्षा जास्त नसावे';

  @override
  String get validatorLatitudeRequired => 'अक्षांश आवश्यक आहे';

  @override
  String get validatorLongitudeRequired => 'रेखांश आवश्यक आहे';

  @override
  String get validatorInvalidNumber => 'वैध संख्या प्रविष्ट करा';

  @override
  String get validatorLatitudeRange => 'अक्षांश -90 ते 90 दरम्यान असावा';

  @override
  String get validatorLongitudeRange => 'रेखांश -180 ते 180 दरम्यान असावा';

  @override
  String get validatorFullNameRequired => 'तुमचे पूर्ण नाव प्रविष्ट करा';

  @override
  String get validatorFullNameMinLength => 'पूर्ण नाव किमान 2 अक्षरांचे असावे';

  @override
  String get validatorEmailRequired => 'तुमचा ईमेल पत्ता प्रविष्ट करा';

  @override
  String get validatorEmailInvalid => 'वैध ईमेल पत्ता प्रविष्ट करा';

  @override
  String get validatorPasswordRequired => 'तुमचा पासवर्ड प्रविष्ट करा';

  @override
  String get validatorPasswordMinLength => 'पासवर्ड किमान 8 अक्षरांचा असावा';

  @override
  String get validatorConfirmPasswordRequired => 'पासवर्डची खात्री करा';

  @override
  String get validatorPasswordsDoNotMatch => 'पासवर्ड जुळत नाहीत';

  @override
  String get locationGpsDisabled =>
      'डिव्हाइसची लोकेशन सेवा (GPS) बंद आहे. कृपया सेटिंग्जमध्ये लोकेशन सुरू करा.';

  @override
  String get locationPermissionDenied =>
      'लोकेशन परवानगी नाकारली गेली. तुम्ही निर्देशांक स्वतः प्रविष्ट करू शकता किंवा पुन्हा प्रयत्न करा.';

  @override
  String get locationPermissionDeniedForever =>
      'सिस्टम सेटिंग्जमध्ये लोकेशन परवानगी कायमची बंद आहे. अ‍ॅप सेटिंग्जमध्ये परवानगी द्या किंवा निर्देशांक स्वतः प्रविष्ट करा.';

  @override
  String get locationTimeout =>
      'GPS सिग्नल मिळण्यास वेळ संपला. कृपया पुन्हा प्रयत्न करा किंवा निर्देशांक स्वतः प्रविष्ट करा.';

  @override
  String locationFailed(String details) {
    return 'स्थान मिळवण्यात अयशस्वी: $details';
  }

  @override
  String get welcomeSubtitle => 'एकात्मिक शहरी पूर बुद्धिमत्ता';

  @override
  String get welcomeDescription =>
      'किनारपट्टीच्या शहरी निचरा व्यवस्थापनासाठी नागरिक पूर्व-सूचना आणि नगरपालिका क्षेत्रीय संचालन मंच.';

  @override
  String get welcomeSettingsTooltip => 'बॅकएंड API URL सेट करा';

  @override
  String get welcomeApiDialogTitle => 'DRAIN-X API कॉन्फिगरेशन';

  @override
  String get welcomeApiDialogHint =>
      'या डिव्हाइसवरून पोहोचता येणारा FastAPI बॅकएंड पत्ता सेट करा:';

  @override
  String get welcomeApiBaseUrlLabel => 'मूळ URL';

  @override
  String get welcomeApiPresetsLabel => 'प्रीसेट:';

  @override
  String welcomeApiUrlSet(String url) {
    return 'API मूळ URL सेट केले: $url';
  }

  @override
  String welcomeActiveSession(String name) {
    return 'सक्रिय: $name';
  }

  @override
  String get welcomeResume => 'पुढे जा';

  @override
  String get welcomeLogoutTooltip => 'लॉगआउट';

  @override
  String get welcomeSignInAccount => 'DRAIN-X खात्याने साइन इन करा';

  @override
  String welcomeApiTarget(String url) {
    return 'API लक्ष्य: $url';
  }

  @override
  String get portalCitizenTitle => 'नागरिक पोर्टल';

  @override
  String get portalCitizenDesc =>
      'गटार अडथळा, पाणी साचणे नोंदवा आणि नगरपालिका निराकरण ट्रॅक करा.';

  @override
  String get portalMunicipalTitle => 'नगरपालिका संचालन';

  @override
  String get portalMunicipalDesc =>
      'क्षेत्रीय पथक तपासणी, कार्य आदेश आणि घटना व्यवस्थापन.';

  @override
  String get portalWorkerTitle => 'क्षेत्रीय कर्मचारी पोर्टल';

  @override
  String get portalWorkerDesc =>
      'निचरा देखभाल पथक, कार्य तपासणी, नोंदी आणि स्थळ पुरावा.';

  @override
  String get roleCitizen => 'नागरिक तक्रारदार';

  @override
  String get roleMunicipality => 'नगरपालिका अधिकारी';

  @override
  String get roleFieldWorker => 'क्षेत्रीय कर्मचारी';

  @override
  String get roleGuest => 'अप्रमाणीकृत / पाहुणे';

  @override
  String get rolePrivileged => 'विशेषाधिकार भूमिका';

  @override
  String get signInAppBarTitle => 'DRAIN-X खाते साइन इन';

  @override
  String get signInHeading => 'DRAIN-X मध्ये साइन इन करा';

  @override
  String get signInSubheading =>
      'तुमचे नोंदणीकृत खाते वापरा. तुमचा प्रवेश स्तर सर्व्हरद्वारे सुरक्षितपणे ठरवला जातो.';

  @override
  String get emailLabel => 'ईमेल पत्ता';

  @override
  String get passwordLabel => 'पासवर्ड';

  @override
  String get showPassword => 'पासवर्ड दाखवा';

  @override
  String get hidePassword => 'पासवर्ड लपवा';

  @override
  String get forgotPasswordLink => 'पासवर्ड विसरलात?';

  @override
  String get signingIn => 'साइन इन होत आहे…';

  @override
  String get signInButton => 'साइन इन';

  @override
  String get openingGoogle => 'Google उघडत आहे…';

  @override
  String get continueWithGoogle => 'Google सह सुरू ठेवा';

  @override
  String get createCitizenAccount => 'नागरिक खाते तयार करा';

  @override
  String get demoAccessNote =>
      'नागरिक, नगरपालिका आणि कर्मचारी पोर्टलवरून डेमो प्रवेश अजूनही उपलब्ध आहे.';

  @override
  String get signInFailedGeneric =>
      'साइन इन करता आले नाही. कृपया पुन्हा प्रयत्न करा.';

  @override
  String get googleSignInBrowserPrompt =>
      'DRAIN-X वर परत येण्यासाठी ब्राउझरमध्ये Google साइन-इन पूर्ण करा.';

  @override
  String get googleSignInCancelled => 'Google साइन-इन रद्द केले गेले.';

  @override
  String get googleSignInFailedGeneric =>
      'Google साइन-इन सुरू करता आले नाही. कृपया पुन्हा प्रयत्न करा.';

  @override
  String get registerAppBarTitle => 'नागरिक नोंदणी';

  @override
  String get registerHeading => 'नागरिक खाते तयार करा';

  @override
  String get registerSubheading =>
      'निचरा समस्या नोंदवण्यासाठी आणि थेट पूर इशारे पाहण्यासाठी नोंदणी करा.';

  @override
  String get fullNameLabel => 'पूर्ण नाव';

  @override
  String get passwordHelperMin8 => 'किमान 8 अक्षरे';

  @override
  String get confirmPasswordLabel => 'पासवर्डची खात्री करा';

  @override
  String get showConfirmPassword => 'खात्री पासवर्ड दाखवा';

  @override
  String get hideConfirmPassword => 'खात्री पासवर्ड लपवा';

  @override
  String get creatingAccount => 'खाते तयार होत आहे…';

  @override
  String get alreadyHaveAccountSignIn => 'आधीच खाते आहे? साइन इन करा';

  @override
  String get registerFailedGeneric =>
      'खाते तयार करता आले नाही. कृपया पुन्हा प्रयत्न करा.';

  @override
  String get verifyEmailHeading => 'तुमचा ईमेल पत्ता पडताळा';

  @override
  String get verifyEmailSentTo => 'पडताळणी लिंक पाठवली आहे:';

  @override
  String get verifyEmailInstructions =>
      'तुमचे नागरिक खाते सक्रिय करण्यासाठी या डिव्हाइसवर पडताळणी लिंक उघडा, नंतर साइन इन करा.';

  @override
  String get resendVerificationSuccess =>
      'पडताळणी ईमेल पुन्हा पाठवण्याची विनंती स्वीकारली. कृपया इनबॉक्स आणि स्पॅम फोल्डर तपासा.';

  @override
  String get resendVerificationFailedGeneric =>
      'सध्या पुन्हा पाठवण्याची विनंती पूर्ण करता येत नाही. कृपया पुन्हा प्रयत्न करा.';

  @override
  String get requestingResend => 'पुन्हा विनंती करत आहे…';

  @override
  String resendAvailableIn(int seconds) {
    return '$seconds से. मध्ये पुन्हा उपलब्ध';
  }

  @override
  String get resendVerificationButton => 'पडताळणी ईमेल पुन्हा पाठवा';

  @override
  String get backToSignIn => 'साइन इनकडे परत जा';

  @override
  String get resetPasswordAppBarTitle => 'पासवर्ड रीसेट करा';

  @override
  String get resetPasswordHeading => 'पासवर्ड विसरलात?';

  @override
  String get resetPasswordSubheading =>
      'पासवर्ड रीसेट लिंक मिळवण्यासाठी तुमचा ईमेल पत्ता प्रविष्ट करा.';

  @override
  String get resetPasswordSubmittedNotice =>
      'त्या ईमेल पत्त्याचे खाते असल्यास, पासवर्ड रीसेट लिंक पाठवली गेली आहे. कृपया तुमचा इनबॉक्स तपासा.';

  @override
  String get sendingRequest => 'विनंती पाठवत आहे…';

  @override
  String get sendResetLink => 'रीसेट लिंक पाठवा';

  @override
  String get resetPasswordFailedGeneric =>
      'सध्या पासवर्ड रीसेट करता येत नाही. कृपया पुन्हा प्रयत्न करा.';

  @override
  String get accessDeniedTitle => 'प्रवेश नाकारला';

  @override
  String get roleAuthRequiredHeading => 'भूमिका-आधारित अधिकार आवश्यक';

  @override
  String get yourActiveRoleLabel => 'तुमची सक्रिय भूमिका:';

  @override
  String get requiredRoleLabel => 'आवश्यक भूमिका:';

  @override
  String get antiPrivilegeEscalationNotice =>
      'अधिकार-वाढ प्रतिबंध सूचना:\nक्लायंट-बाजूची भूमिका फसवणूक आणि अनधिकृत बदल बॅकएंड सुरक्षा धोरणांद्वारे नाकारले जातात.';

  @override
  String get returnToWelcomePortal => 'स्वागत पोर्टलवर परत जा';

  @override
  String get citizenDemoAppBarTitle => 'नागरिक डेमो लॉगिन';

  @override
  String get citizenDemoHeading => 'नागरिक तक्रार ओळख';

  @override
  String get citizenDemoSubheading => 'चाचणीसाठी एक डेमो ओळख निवडा';

  @override
  String get citizenDemoNotice =>
      'चाचणी MVP सूचना: प्रत्यक्ष वापरकर्ता नोंदणी उत्पादन टप्प्यासाठी राखीव आहे. डेमो मोडमध्ये नोंदी मेमरीमध्ये साठवल्या जातात आणि GIS नकाशावर थेट दिसतात.';

  @override
  String get predefinedDemoIdentities => 'पूर्वनिर्धारित डेमो ओळखी';

  @override
  String get customReporterName => 'स्वतःचे तक्रारदार नाव';

  @override
  String get yourNameOrHandleLabel => 'तुमचे नाव किंवा रहिवासी ओळख';

  @override
  String get yourNameOrHandleHint => 'उदा. मारिया फर्नांडिस';

  @override
  String get enterCitizenPortal => 'नागरिक पोर्टलमध्ये प्रवेश करा';

  @override
  String get citizenAnonymous => 'अज्ञात नागरिक';

  @override
  String get municipalDemoAppBarTitle => 'नगरपालिका डेमो लॉगिन';

  @override
  String get municipalDemoHeading => 'नगरपालिका क्षेत्रीय कन्सोल';

  @override
  String get municipalDemoSubheading => 'शहर निचरा कामे आणि पाठवणी संचालन';

  @override
  String get municipalDemoNotice =>
      'डेमो मोड: मूल्यमापनासाठी पासवर्ड तपासणी बंद आहे. अधिकारी भूमिका निवडल्यास तपासणी आणि तिकीट स्थिती बदलण्याचा अधिकार मिळतो.';

  @override
  String get municipalIdentityHeading => 'क्षेत्रीय अधिकारी / पर्यवेक्षक ओळख';

  @override
  String get enterMunicipalOperations => 'नगरपालिका संचालनात प्रवेश करा';

  @override
  String get workerDemoAppBarTitle => 'क्षेत्रीय कर्मचारी डेमो लॉगिन';

  @override
  String get workerDemoHeading => 'क्षेत्रीय देखभाल पथक कन्सोल';

  @override
  String get workerDemoSubheading => 'स्थळावरील निचरा तपासणी आणि पुरावा पाठवणी';

  @override
  String get workerDemoNotice =>
      'डेमो मोड: मूल्यमापनासाठी पासवर्ड तपासणी बंद आहे. क्षेत्रीय पथक ओळख निवडल्यास तपास नोंदी, स्थिती अद्यतने आणि फोटो पुरावा त्या पथकाशी जोडला जातो.';

  @override
  String get workerIdentityHeading => 'क्षेत्रीय पथक / तंत्रज्ञ ओळख';

  @override
  String get enterWorkerConsole => 'कर्मचारी कन्सोल उघडा';

  @override
  String get categoryDrainOverflow => 'गटार ओसंडणे';

  @override
  String get categoryWaterlogging => 'रस्त्यावर पाणी साचणे';

  @override
  String get categoryManholeDamage => 'मॅनहोल झाकण नुकसान';

  @override
  String get categoryOtherDrainage => 'इतर निचरा समस्या';

  @override
  String get categoryDescDrainBlockage =>
      'कचरा किंवा गाळामुळे मोरी, जाळी किंवा पाइप अडकला आहे';

  @override
  String get categoryDescFlooding =>
      'रस्त्यांवर किंवा मालमत्तांवर गंभीर पाणी साचले आहे';

  @override
  String get categoryDescWaterlogging => 'स्थानिक पाणी साचणे आणि मंद निचरा';

  @override
  String get categoryDescDrainOverflow =>
      'पावसाचे पाणी वाढून गटाराबाहेर वाहत आहे';

  @override
  String get categoryDescManholeDamage =>
      'तुटलेले, सरकलेले किंवा नसलेले मॅनहोल झाकण धोका';

  @override
  String get categoryDescInfrastructureDamage =>
      'कोसळलेली गटार भिंत, तुटलेली मोरी किंवा कडा झीज';

  @override
  String get categoryDescOther => 'इतर पावसाळी पाणी किंवा शहरी निचरा दोष';

  @override
  String get severitySubtitleLow =>
      'कमी पाणी साचले आहे, वाहने किंवा पादचाऱ्यांना तात्काळ अडथळा नाही';

  @override
  String get severitySubtitleMedium =>
      'मंद निचरा, कडेपर्यंत पाणी किंवा जाळी अडकलेली दिसते';

  @override
  String get severitySubtitleHigh =>
      'जास्त पाणी पातळी, वाहतुकीस अडथळा किंवा लेन बंद';

  @override
  String get severitySubtitleCritical =>
      'पाण्याखाली गेलेले रस्ते, उघडे मॅनहोल किंवा संरचनात्मक धोका';

  @override
  String get citizenPortalTitle => 'DRAIN-X नागरिक पोर्टल';

  @override
  String get citizenAlertsTooltip => 'पूर इशारे आणि सूचना';

  @override
  String get citizenRefreshReportsTooltip => 'अहवाल ताजे करा';

  @override
  String get citizenReportHazardFab => 'धोका नोंदवा';

  @override
  String citizenWelcomeUser(String name) {
    return 'स्वागत आहे, $name';
  }

  @override
  String get citizenDefaultRoleLabel => 'नागरिक';

  @override
  String get citizenBasinSubtitle =>
      'पणजी नगरपालिका क्षेत्र • नागरिक पूर रक्षक';

  @override
  String get citizenLiveSentinelBadge => 'थेट रक्षक';

  @override
  String get citizenKpiActiveHazards => 'सक्रिय धोके';

  @override
  String get citizenKpiCrewAssigned => 'पथक नेमले';

  @override
  String get citizenKpiResolved => 'सोडवले';

  @override
  String citizenSyncWarningCached(String error) {
    return 'सिंक इशारा: $error. साठवलेली माहिती दाखवत आहे.';
  }

  @override
  String get citizenSearchHint => 'ID (INC-XXXX) किंवा वर्णनाने शोधा...';

  @override
  String get citizenFilterAllReports => 'सर्व अहवाल';

  @override
  String citizenFilterAllReportsCount(int count) {
    return 'सर्व अहवाल ($count)';
  }

  @override
  String get citizenFilterActiveHazards => 'सक्रिय धोके';

  @override
  String citizenFilterActiveHazardsCount(int count) {
    return 'सक्रिय धोके ($count)';
  }

  @override
  String get citizenFilterResolved => 'सोडवलेले';

  @override
  String citizenFilterResolvedCount(int count) {
    return 'सोडवलेले ($count)';
  }

  @override
  String get citizenFilterMySubmissions => 'माझे अहवाल';

  @override
  String get citizenFeedHeader => 'घटना नोंद आणि यादी';

  @override
  String citizenFeedShownCount(int count) {
    return '$count दाखवले';
  }

  @override
  String get citizenRetryConnection => 'कनेक्शन पुन्हा प्रयत्न करा';

  @override
  String get citizenEmptySearchTitle => 'जुळणारे अहवाल नाहीत';

  @override
  String citizenEmptySearchDesc(String query) {
    return '\"$query\" शी जुळणारा कोणताही निचरा धोका अहवाल नाही. तुमचा संदर्भ ID किंवा शोध शब्द तपासा.';
  }

  @override
  String get citizenEmptyAnonTitle => 'अज्ञात अहवाल जोडलेले नाहीत';

  @override
  String get citizenEmptyAnonDesc =>
      'नागरिक गोपनीयतेसाठी अज्ञात अहवाल वैयक्तिक खात्याशी जोडले जात नाहीत. तुम्ही अज्ञात अहवाल नोंदवला असल्यास वरील शोध पट्टीत ट्रॅकिंग ID (उदा. INC-XXXXXXXX) शोधा.';

  @override
  String get citizenEmptyMineTitle => 'अहवाल सापडले नाहीत';

  @override
  String citizenEmptyMineDesc(String name) {
    return 'तुम्ही \"$name\" नावाने कोणतीही घटना नोंदवलेली नाही. खालील बटणावरून तुम्ही नवीन निचरा धोका नोंदवू शकता.';
  }

  @override
  String get citizenEmptyActiveTitle => 'सक्रिय धोके नाहीत';

  @override
  String get citizenEmptyActiveDesc =>
      'सध्या क्षेत्रात कोणताही सक्रिय गटार अडथळा किंवा पूर धोका नोंदवलेला नाही.';

  @override
  String get citizenEmptyResolvedTitle => 'सोडवलेल्या घटना नाहीत';

  @override
  String get citizenEmptyResolvedDesc =>
      'या अहवाल टप्प्यात अद्याप कोणतीही घटना सोडवलेली म्हणून नोंदवलेली नाही.';

  @override
  String get citizenEmptyAllTitle => 'प्रणालीत घटना नाहीत';

  @override
  String get citizenEmptyAllDesc =>
      'सर्व नगरपालिका गटारे आणि मोऱ्या सामान्य क्षमतेनुसार कार्यरत आहेत.';

  @override
  String get citizenLogoutTitle => 'नागरिक लॉगआउटची खात्री करा';

  @override
  String get citizenLogoutContent =>
      'तुम्हाला तुमचे सक्रिय अहवाल सत्र खरोखर बंद करायचे आहे का?';

  @override
  String get citizenLogoutButton => 'लॉगआउट';

  @override
  String get citizenAlertsTitle => 'पूर इशारे आणि सूचना';

  @override
  String get citizenAlertsRefreshTooltip => 'इशारे ताजे करा';

  @override
  String get citizenAlertsActiveChip => 'सक्रिय इशारे';

  @override
  String get citizenAlertsAllChip => 'सर्व इशारे';

  @override
  String get citizenAlertsLoadErrorTitle => 'इशारे लोड करता आले नाहीत';

  @override
  String get citizenAlertsEmptyActiveTitle => 'सक्रिय इशारे नाहीत';

  @override
  String get citizenAlertsEmptyActiveDesc =>
      'सध्या कोणताही सक्रिय निचरा किंवा पूर इशारा नाही.';

  @override
  String get citizenAlertsEmptyAllTitle => 'इशारे नोंदवलेले नाहीत';

  @override
  String get citizenAlertsEmptyAllDesc =>
      'अद्याप कोणताही प्रणाली इशारा जारी केलेला नाही.';

  @override
  String get citizenReportTitle => 'निचरा धोका नोंदवा';

  @override
  String get citizenReportSectionCategory => '1. धोक्याची श्रेणी निवडा *';

  @override
  String get citizenReportSectionSeverity => '2. जाणवणारी गंभीरता *';

  @override
  String get citizenReportSectionLocation => '3. घटनेचे ठिकाण *';

  @override
  String get citizenReportSectionObservations => '4. धोक्याचे निरीक्षण *';

  @override
  String get citizenReportSectionPhotos => '5. फोटो पुरावा';

  @override
  String get citizenReportLocationUnset =>
      'ठिकाण सेट नाही (नकाशावर टॅप करा, GPS घ्या किंवा प्रीसेट निवडा)';

  @override
  String citizenReportMapPinSelected(String lat, String lng) {
    return 'नकाशा पिन निवडली ($lat°, $lng°)';
  }

  @override
  String get citizenReportAcquiringGps =>
      'डिव्हाइस सेन्सरवरून GPS ठिकाण मिळवत आहे...';

  @override
  String get citizenReportGpsFixed => 'डिव्हाइस GPS निश्चित झाले';

  @override
  String citizenReportGpsFixedAccuracy(String meters) {
    return 'डिव्हाइस GPS निश्चित (अचूकता: ±${meters}m)';
  }

  @override
  String get citizenReportGpsFailed => 'GPS मिळवण्यात अयशस्वी';

  @override
  String get citizenReportEnableAction => 'सुरू करा';

  @override
  String get citizenReportAcquireGps => 'GPS मिळवा';

  @override
  String get citizenReportMapTapHint =>
      'घटनेचे अचूक ठिकाण पिन करण्यासाठी नकाशावर कोठेही टॅप करा.';

  @override
  String get citizenReportLatitudeLabel => 'अक्षांश (°N)';

  @override
  String get citizenReportLongitudeLabel => 'रेखांश (°E)';

  @override
  String get citizenReportLandmarkLabel => 'पर्यायी खूण / क्रॉस रस्ता';

  @override
  String get citizenReportLandmarkHint => 'खूण संदर्भ (उदा. सां. इनेज पुलाजवळ)';

  @override
  String get citizenReportPresetsTitle =>
      'संदर्भ ठिकाण प्रीसेट (पणजी बेसिन हॉटस्पॉट):';

  @override
  String get citizenReportPresetsDisclaimer =>
      'प्रीसेट निवडल्यास संदर्भ हॉटस्पॉट निर्देशांक भरले जातात (थेट GPS वाचन नाही).';

  @override
  String citizenReportPresetSelected(String name) {
    return 'संदर्भ प्रीसेट: $name (स्वतःची निवड)';
  }

  @override
  String get citizenReportDescriptionHint =>
      'अडथळा, कचरा, अंदाजे पाण्याची खोली (उदा. 20cm), मोरी स्थिती किंवा घरे/वाहनांना असलेला तात्काळ धोका वर्णन करा...';

  @override
  String citizenReportPhotoLimitBadge(int count) {
    return '$count/3 फोटो (कमाल 5MB प्रत्येकी)';
  }

  @override
  String get citizenReportMaxPhotosError =>
      'प्रति घटना कमाल 3 फोटो पुरावा फायलींना परवानगी आहे.';

  @override
  String citizenReportPhotoTooLarge(String mb) {
    return 'निवडलेला फोटो 5 MB मर्यादेपेक्षा मोठा आहे ($mb MB). कृपया लहान फोटो निवडा.';
  }

  @override
  String citizenReportPhotoAttached(String filename, String kb) {
    return 'फोटो जोडला: $filename ($kb KB)';
  }

  @override
  String citizenReportMediaAccessFailed(String error) {
    return 'डिव्हाइस कॅमेरा/गॅलरी उघडता आली नाही: $error';
  }

  @override
  String get citizenReportCaptureCamera => 'कॅमेरा फोटो घ्या';

  @override
  String get citizenReportDeviceGallery => 'डिव्हाइस गॅलरी';

  @override
  String citizenReportPhotoKbMeta(String kb, String format) {
    return '$kb KB • $format';
  }

  @override
  String get citizenReportSubmitButton => 'निचरा अहवाल सादर करा';

  @override
  String get citizenReportSubmitting => 'अहवाल सादर होत आहे...';

  @override
  String get citizenReportRegisteringStatus =>
      'DRAIN-X मध्ये धोका अहवाल नोंदवत आहे...';

  @override
  String citizenReportUploadingPhotosStatus(int count) {
    return '$count फोटो पुरावा फायली अपलोड होत आहेत...';
  }

  @override
  String citizenReportRetryingPhotosStatus(int count) {
    return '$count फोटो पुन्हा अपलोड होत आहेत...';
  }

  @override
  String get citizenReportSubmissionFailedTitle => 'सादर करणे अयशस्वी';

  @override
  String get commonOk => 'ठीक आहे';

  @override
  String get citizenReportPhotoWarningTitle => 'फोटो इशाऱ्यासह अहवाल नोंदवला';

  @override
  String citizenReportPhotoWarningBody(String incidentId) {
    return 'तुमची घटना ट्रॅकिंग ID $incidentId म्हणून यशस्वीरित्या नोंदवली गेली, परंतु जोडलेले फोटो अपलोड होऊ शकले नाहीत:';
  }

  @override
  String get citizenReportPhotoWarningReassurance =>
      'तुम्हाला अहवाल पुन्हा सादर करण्याची गरज नाही. नगरपालिका पथक तुमचा अहवाल पाहू शकते.';

  @override
  String get citizenReportReturnDashboard => 'डॅशबोर्डवर परत जा';

  @override
  String get citizenReportRetryPhotoUpload => 'फोटो अपलोड पुन्हा प्रयत्न करा';

  @override
  String get citizenReportSuccessTitle => 'घटना यशस्वीरित्या नोंदवली';

  @override
  String get citizenReportSuccessBody =>
      'तुमचा निचरा धोका अहवाल नोंदवला गेला आहे आणि नगरपालिका तपासणी व पथक पाठवणीसाठी रांगेत ठेवला आहे.';

  @override
  String get citizenReportTrackingRefLabel => 'ट्रॅकिंग संदर्भ:';

  @override
  String get citizenReportCopyTrackingTooltip => 'ट्रॅकिंग ID कॉपी करा';

  @override
  String citizenReportTrackingCopied(String incidentId) {
    return 'ट्रॅकिंग ID $incidentId क्लिपबोर्डवर कॉपी झाला.';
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
    return 'पुरावा: $count फोटो जोडले';
  }

  @override
  String get citizenReportAnonNotice =>
      'सूचना: अज्ञात अहवाल वापरकर्ता खात्याशी जोडलेले नसतात. नागरिक पोर्टलमध्ये प्रगती पाहण्यासाठी तुमचा ट्रॅकिंग संदर्भ जतन ठेवा.';

  @override
  String get citizenReportDashboardButton => 'डॅशबोर्ड';

  @override
  String get citizenReportViewTicketButton => 'तिकीट पहा';

  @override
  String get citizenReportDiscardTitle => 'अपूर्ण अहवाल रद्द करायचा?';

  @override
  String get citizenReportDiscardContent =>
      'तुमच्याकडे जतन न केलेली निरीक्षणे आहेत. तुम्हाला हा अहवाल खरोखर सोडायचा आहे का?';

  @override
  String get citizenReportContinueEditing => 'संपादन सुरू ठेवा';

  @override
  String get citizenReportDiscardButton => 'रद्द करा';

  @override
  String citizenDetailTicketTitle(String id) {
    return 'तिकीट: $id';
  }

  @override
  String get citizenDetailFallbackTitle => 'घटनेचा तपशील';

  @override
  String get citizenDetailRefreshTooltip => 'स्थिती ताजी करा';

  @override
  String get citizenDetailNotFound => 'घटना सापडली नाही';

  @override
  String citizenDetailCoordsCopied(String coords) {
    return 'निर्देशांक \"$coords\" क्लिपबोर्डवर कॉपी केले.';
  }

  @override
  String citizenDetailPhotoDialogTitle(int number) {
    return 'पुरावा फोटो #$number';
  }

  @override
  String citizenDetailPhotoSource(String path) {
    return 'स्रोत: $path';
  }

  @override
  String get citizenDetailRejectedTitle => 'स्थिती: पर्यवेक्षकांनी नाकारलेले';

  @override
  String get citizenDetailRejectedDesc =>
      'नगरपालिका तपासणीत हा अहवाल कार्यक्षेत्राबाहेर किंवा अवैध ठरवला गेला.';

  @override
  String get citizenDetailLifecycleTitle => 'नगरपालिका कार्यप्रवाह टप्पे';

  @override
  String citizenDetailStageLabel(String stage) {
    return 'टप्पा: $stage';
  }

  @override
  String citizenDetailReportedByAt(String reporter, String timestamp) {
    return 'तक्रारदार: $reporter • $timestamp';
  }

  @override
  String get citizenDetailObservationsTitle => 'नागरिक निरीक्षणे';

  @override
  String get citizenDetailCopyCoords => 'निर्देशांक कॉपी';

  @override
  String get citizenDetailEvidenceTitle => 'फोटो पुरावा';

  @override
  String citizenDetailImageCount(int count) {
    return '$count फोटो';
  }

  @override
  String get citizenDetailNoPhotos =>
      'या अहवालात कोणताही फोटो पुरावा जोडलेला नाही.';

  @override
  String get citizenDetailMunicipalResponseTitle =>
      'नगरपालिका क्षेत्रीय प्रतिसाद';

  @override
  String get citizenDetailAssignedCrewLabel => 'नेमलेले प्रतिसाद पथक:';

  @override
  String get citizenDetailAwaitingCrew => 'नगरपालिका पथक नेमणूक प्रलंबित आहे';

  @override
  String get citizenDetailDispatchNotesLabel => 'नगरपालिका पाठवणी नोंदी:';

  @override
  String get citizenDetailNoNotes => 'अद्याप कोणतीही नगरपालिका नोंद नाही.';

  @override
  String get municipalOperationsTitle => 'नगरपालिका संचालन';

  @override
  String get municipalGisMapTooltip => 'GIS संचालन नकाशा';

  @override
  String get municipalDuplicateQueueTooltip => 'दुप्पट तपासणी रांग';

  @override
  String get municipalManageAlertsTooltip => 'प्रणाली इशारे व्यवस्थापन';

  @override
  String get municipalRefreshQueueTooltip => 'रांग ताजी करा';

  @override
  String get municipalPanajiBasinBadge => 'पणजी क्षेत्र';

  @override
  String get municipalKpiTotalTickets => 'एकूण तिकिटे';

  @override
  String get municipalKpiActiveOpen => 'सक्रिय उघडी';

  @override
  String get municipalKpiCriticalHigh => 'अतिगंभीर / उच्च';

  @override
  String get municipalKpiCrewsDispatched => 'पथके पाठवली';

  @override
  String get municipalKpiResolved => 'सोडवलेली';

  @override
  String municipalGenuineCount(int count) {
    return 'खरी: $count';
  }

  @override
  String municipalDemoSeedsCount(int count) {
    return 'डेमो नोंदी: $count';
  }

  @override
  String get municipalSearchHint => 'तिकीट ID, वर्णन, पथक शोधा...';

  @override
  String get municipalFilterAll => 'सर्व';

  @override
  String get municipalFilterAllSeverities => 'सर्व गंभीरता';

  @override
  String get municipalFilterAllSources => 'सर्व स्रोत';

  @override
  String get municipalFilterDemoSeeds => 'डेमो नोंदी';

  @override
  String get municipalQueueHeader => 'क्षेत्रीय घटना रांग';

  @override
  String get municipalSessionExpiredTitle => 'सत्र कालबाह्य (HTTP 401)';

  @override
  String get municipalSessionExpiredBody =>
      'तुमचे प्रमाणीकरण टोकन कालबाह्य झाले आहे. कृपया पुन्हा साइन इन करा.';

  @override
  String get municipalReturnToLogin => 'लॉगिनवर परत जा';

  @override
  String get municipalAccessRestrictedTitle =>
      'नगरपालिका प्रवेश मर्यादित (HTTP 403)';

  @override
  String get municipalAccessRestrictedBody =>
      'या संचालन रांगेसाठी नगरपालिका अधिकारी किंवा प्रशासक अधिकार आवश्यक आहेत. नागरिक आणि कर्मचारी भूमिका सर्व्हर तपासणीत नाकारल्या जातात.';

  @override
  String get municipalNoMatchingTickets => 'जुळणारी तिकिटे नाहीत';

  @override
  String get municipalNoMatchingTicketsDesc =>
      'निवडलेल्या फिल्टरशी जुळणारी कोणतीही नगरपालिका घटना सापडली नाही.';

  @override
  String get municipalAlertsTitle => 'नगरपालिका इशारे व्यवस्थापन';

  @override
  String get municipalCreateAlert => 'इशारा तयार करा';

  @override
  String get municipalAlertsDemoBanner =>
      'डेमो मोड फक्त वाचण्यासाठी आहे. इशारे तयार करण्यासाठी किंवा सोडवण्यासाठी प्रमाणित नगरपालिका खाते आवश्यक आहे.';

  @override
  String get municipalAlertsDemoSnack =>
      'थेट इशारा तयार करण्यासाठी आणि सोडवण्यासाठी प्रमाणित DRAIN-X नगरपालिका खाते आवश्यक आहे.';

  @override
  String municipalAlertIssuedSnack(String type, String section) {
    return '$section साठी $type इशारा जारी केला.';
  }

  @override
  String get municipalResolveAlertTitle => 'इशारा सोडवा';

  @override
  String municipalResolveAlertConfirm(String type, String section) {
    return '$type ($section) सोडवलेला म्हणून नोंदवायचा का?';
  }

  @override
  String municipalAlertResolvedSnack(String type) {
    return '$type इशारा सोडवला.';
  }

  @override
  String get municipalPermissionDenied =>
      'परवानगी नाकारली: नगरपालिका किंवा प्रशासक अधिकार आवश्यक.';

  @override
  String municipalResolveAlertFailed(String error) {
    return 'इशारा सोडवण्यात अयशस्वी: $error';
  }

  @override
  String municipalAlertsSummary(int total, int active, int highCritical) {
    return 'दाखवलेले: $total • सक्रिय: $active • उच्च/गंभीर: $highCritical';
  }

  @override
  String get municipalAlertsEmptyActiveDesc =>
      'सर्व प्रणाली इशारे सध्या सोडवलेले आहेत.';

  @override
  String get municipalAlertsEmptyAllDesc =>
      'नवीन प्रणाली सूचना जारी करण्यासाठी इशारा तयार करा वापरा.';

  @override
  String get municipalIssueAlertTitle => 'प्रणाली इशारा जारी करा';

  @override
  String get municipalSectionIdLabel => 'विभाग ID *';

  @override
  String get municipalSectionIdHint => 'उदा. SEC_INFLOW';

  @override
  String get municipalSectionIdRequired => 'विभाग ID आवश्यक आहे.';

  @override
  String get municipalAlertTypeLabel => 'इशारा प्रकार *';

  @override
  String get municipalAlertTypeHint => 'उदा. HIGH_SURGE';

  @override
  String get municipalAlertTypeLength =>
      'इशारा प्रकार 2 ते 64 अक्षरांचा असावा.';

  @override
  String get municipalSeverityRequiredLabel => 'गंभीरता *';

  @override
  String get municipalAlertMessageLabel => 'संदेश *';

  @override
  String get municipalAlertMessageHint => 'निचरा स्थिती किंवा सूचना वर्णन करा';

  @override
  String get municipalAlertMessageRequired => 'इशारा संदेश आवश्यक आहे.';

  @override
  String get municipalContextDataLabel => 'संदर्भ डेटा JSON (पर्यायी)';

  @override
  String get municipalContextDataObjectError =>
      'संदर्भ डेटा JSON ऑब्जेक्ट असावा.';

  @override
  String get municipalContextDataInvalidJson =>
      'वैध JSON ऑब्जेक्ट प्रविष्ट करा.';

  @override
  String get municipalCreatingAlert => 'तयार होत आहे...';

  @override
  String get dupQueueTitle => 'दुप्पट तपासणी रांग';

  @override
  String dupQueueCountsSummary(int suspected, int confirmed, int dismissed) {
    return 'संशयित: $suspected • पुष्ट: $confirmed • फेटाळलेले: $dismissed';
  }

  @override
  String get dupStatusSuspected => 'संशयित';

  @override
  String get dupStatusConfirmed => 'पुष्ट';

  @override
  String get dupStatusDismissed => 'फेटाळलेले';

  @override
  String get dupPrevious => 'मागील';

  @override
  String get dupNext => 'पुढील';

  @override
  String dupPageRange(int start, int end, int total) {
    return '$total पैकी $start–$end';
  }

  @override
  String dupPageEmpty(int total) {
    return '$total पैकी 0';
  }

  @override
  String get dupLoadErrorTitle => 'दुप्पट रांग लोड करता आली नाही';

  @override
  String get dupEmptyTitle => 'दुप्पट उमेदवार नाहीत';

  @override
  String get dupEmptySuspectedDesc =>
      'तपासणीसाठी कोणतीही संशयित दुप्पट जोडी प्रलंबित नाही.';

  @override
  String dupEmptyFilteredDesc(String status) {
    return '$status फिल्टरशी जुळणारी कोणतीही दुप्पट लिंक नाही.';
  }

  @override
  String dupDistanceTimeApart(String meters, String time) {
    return '${meters}m • $time अंतरावर';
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
  String get dupPhotoRestricted => 'या घटनेसाठी फोटो पुरावा प्रतिबंधित आहे.';

  @override
  String get dupPhotoLoadError => 'फोटो पुरावा लोड करता आला नाही.';

  @override
  String get dupReviewDemoSnack =>
      'डेमो मोड फक्त वाचण्यासाठी आहे. दुप्पट तपासणीसाठी प्रमाणित नगरपालिका खाते आवश्यक आहे.';

  @override
  String get dupReviewDemoBanner =>
      'डेमो मोड फक्त वाचण्यासाठी आहे. दुप्पट पुष्टी किंवा फेटाळण्यासाठी प्रमाणित नगरपालिका खाते आवश्यक आहे.';

  @override
  String get dupConfirmDialogTitle => 'दुप्पट लिंकची खात्री करा';

  @override
  String get dupDismissDialogTitle => 'दुप्पट लिंक फेटाळा';

  @override
  String dupConfirmDialogBody(String lowId, String highId, String primaryId) {
    return '$lowId आणि $highId दुप्पट आहेत आणि $primaryId मूळ घटना आहे याची खात्री करायची का?';
  }

  @override
  String dupDismissDialogBody(String lowId, String highId) {
    return '$lowId आणि $highId वेगळ्या घटना म्हणून नोंदवायच्या का?';
  }

  @override
  String get dupConfirmAction => 'खात्री करा';

  @override
  String get dupDismissAction => 'फेटाळा';

  @override
  String get dupConflictReloaded =>
      'ही दुप्पट लिंक बदलली किंवा आधीच तपासली गेली आहे. नवीनतम स्थिती पुन्हा लोड केली.';

  @override
  String get dupIncidentALabel => 'घटना A (लहान ID)';

  @override
  String get dupIncidentBLabel => 'घटना B (मोठा ID)';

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
    return 'कारणे: $reasons';
  }

  @override
  String get dupSummaryUnavailable => 'घटनेचा सारांश उपलब्ध नाही.';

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
  String get dupPrimaryPrompt => 'मूळ घटना (दुप्पट पुष्टी करत असल्यास):';

  @override
  String get dupReasonLabel => 'तपासणी कारण *';

  @override
  String get dupReasonHint => 'कारण प्रविष्ट करा (3–500 अक्षरे)';

  @override
  String get dupReasonLengthError => 'कारण 3 ते 500 अक्षरांदरम्यान असावे.';

  @override
  String get dupInternalNotesLabel => 'अंतर्गत नोंदी (पर्यायी)';

  @override
  String get dupSubmitting => 'सादर होत आहे...';

  @override
  String get dupConfirmButton => 'दुप्पट पुष्टी करा';

  @override
  String get dupDismissButton => 'फेटाळा (वेगळे)';

  @override
  String dupCompletedHeading(String status) {
    return 'तपासणी पूर्ण ($status)';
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
    return 'तपासनीस: $actor ($role)';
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
  String get gisMapTitle => 'नगरपालिका GIS संचालन नकाशा';

  @override
  String get gisRefreshMapTooltip => 'नकाशा ताजा करा';

  @override
  String get gisDemoBanner =>
      'डेमो मोड: फक्त वाचण्यायोग्य नकाशा. डेमो मोडमध्ये ऐतिहासिक हॉटस्पॉट्स बंद आहेत.';

  @override
  String get gisHotspotsUnavailable =>
      'ऐतिहासिक हॉटस्पॉट्स सध्या उपलब्ध नाहीत.';

  @override
  String get gisAggregationDefaultNote =>
      'केवळ पडताळलेल्या/सोडवलेल्या खऱ्या ऐतिहासिक घटनांवर आधारित; हे पूर भाकीत नाही.';

  @override
  String gisLoadMapError(String error) {
    return 'नकाशा घटना लोड करता आल्या नाहीत: $error';
  }

  @override
  String get gisInspectTriageButton => 'घटना तपासा आणि हाताळा';

  @override
  String gisHotspotTitle(String id) {
    return 'ऐतिहासिक घटना हॉटस्पॉट ($id)';
  }

  @override
  String gisHotspotStats(int count, int meters) {
    return 'पडताळलेल्या/सोडवलेल्या घटना: $count (ग्रिड: ${meters}m)';
  }

  @override
  String get gisHotspotCategories => 'श्रेण्या:';

  @override
  String get gisHotspotSeverities => 'गंभीरता:';

  @override
  String gisFilterStatus(String value) {
    return 'स्थिती: $value';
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
  String get gisFilterHotspots => 'हॉटस्पॉट्स';

  @override
  String gisFilterMinCount(int count) {
    return 'किमान: $count';
  }

  @override
  String get gisFilterReset => 'रीसेट';

  @override
  String get gisEmptyViewport =>
      'सध्याच्या दृश्य क्षेत्रात आणि फिल्टरमध्ये कोणतीही घटना किंवा हॉटस्पॉट नाही.';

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
  String get munDetailVerifiedSuccess => 'घटना यशस्वीरित्या पडताळली.';

  @override
  String get munDetailVerificationFailed => 'पडताळणी अयशस्वी';

  @override
  String munDetailAssignedSuccess(String team) {
    return '$team कडे यशस्वीरित्या नेमले.';
  }

  @override
  String get munDetailAssignmentFailed => 'नेमणूक अयशस्वी';

  @override
  String get munDetailReassignTitle => 'क्षेत्रीय पथक बदला';

  @override
  String munDetailReassignTarget(String team) {
    return 'तिकीट नेमत आहे: $team';
  }

  @override
  String get munDetailMandatoryReason => 'अनिवार्य संचालन कारण:';

  @override
  String get munDetailReassignHint => 'उदा. वाहतूक विलंब, जवळचे अंतर...';

  @override
  String get munDetailReassignAction => 'बदला';

  @override
  String munDetailReassignedSuccess(String team) {
    return '$team कडे बदलले.';
  }

  @override
  String get munDetailReassignmentFailed => 'पथक बदलणे अयशस्वी';

  @override
  String get munDetailUnassignTitle => 'पथक नेमणूक काढा';

  @override
  String get munDetailUnassignWarning =>
      'यामुळे सध्याचे पथक काढले जाईल आणि स्थिती VERIFIED वर परत येईल.';

  @override
  String get munDetailUnassignHint =>
      'उदा. पथक परत बोलावले, इतर तात्काळ काम...';

  @override
  String get munDetailUnassignAction => 'काढा';

  @override
  String get munDetailUnassignedSuccess => 'पथक नेमणूक काढली.';

  @override
  String get munDetailUnassignmentFailed => 'नेमणूक काढणे अयशस्वी';

  @override
  String get munDetailRejectTitle => 'घटना अहवाल नाकारा';

  @override
  String get munDetailRejectWarning =>
      'नाकारल्यास हे तिकीट अवैध किंवा कार्यक्षेत्राबाहेर म्हणून अंतिम बंद केले जाते.';

  @override
  String get munDetailRejectReasonLabel => 'अनिवार्य नाकारण्याचे कारण:';

  @override
  String get munDetailRejectHint =>
      'उदा. दुप्पट अहवाल, खोटी सूचना, खाजगी गटार...';

  @override
  String get munDetailRejectConfirm => 'नाकारण्याची खात्री करा';

  @override
  String get munDetailRejectedSuccess => 'घटना नाकारली.';

  @override
  String get munDetailRejectionFailed => 'नाकारणे अयशस्वी';

  @override
  String get munDetailWorkflowSaved =>
      'तिकीट कार्यप्रवाह अद्यतने यशस्वीरित्या जतन केली.';

  @override
  String get munDetailWorkflowFailed => 'कार्यप्रवाह अद्यतन अयशस्वी';

  @override
  String get munDetailNoPhotos => 'या घटनेशी कोणताही फोटो पुरावा जोडलेला नाही.';

  @override
  String munDetailTerminalBanner(String status) {
    return 'अंतिम स्थिती: $status';
  }

  @override
  String get munDetailTerminalResolvedDesc =>
      'ही घटना पूर्णपणे सोडवली आणि बंद केली आहे. पुढील स्थिती बदल आणि पथक नेमणुका बंद आहेत.';

  @override
  String munDetailTerminalRejectedDesc(String reason) {
    return 'ही घटना नाकारली होती. नाकारण्याचे कारण: $reason';
  }

  @override
  String get munDetailNoReasonRecorded => 'कोणतेही कारण नोंदवलेले नाही.';

  @override
  String get munDetailActionsHeading => 'नगरपालिका तपासणी आणि कृती';

  @override
  String get munDetailVerificationHeading => 'घटना पडताळणी';

  @override
  String get munDetailVerificationDesc =>
      'क्षेत्रीय पथक नेमण्यापूर्वी हा नागरिक अहवाल वैध नगरपालिका निचरा धोका असल्याची खात्री करा.';

  @override
  String get munDetailVerifyButton => 'घटना तिकीट पडताळा';

  @override
  String munDetailVerifiedAt(String time) {
    return 'पडताळलेले: $time';
  }

  @override
  String get munDetailAssignmentHeading => 'क्षेत्रीय पथक नेमणूक';

  @override
  String get munDetailCrewDemoNotice =>
      'सूचना: नोंदणीकृत क्षेत्रीय प्रतिसाद पथके संचालन मॉडेलिंगसाठी डेमो घटक आहेत.';

  @override
  String munDetailAssignedCrew(String team) {
    return 'नेमलेले पथक: $team';
  }

  @override
  String get munDetailSelectTargetCrew => 'लक्ष्य पथक निवडा';

  @override
  String get munDetailReassignCrewBtn => 'पथक बदला';

  @override
  String get munDetailUnassignCrewBtn => 'नेमणूक काढा';

  @override
  String get munDetailSelectCrewHint => 'अधिकृत क्षेत्रीय पथक निवडा...';

  @override
  String get munDetailSelectCrewPlaceholder => '-- पथक निवडा --';

  @override
  String get munDetailAssignCrewBtn => 'निवडलेले पथक नेमा';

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
    return '→ $status वर बदला';
  }

  @override
  String get munDetailDispatchNotesHeading => 'नगरपालिका पाठवणी आणि तपास नोंदी';

  @override
  String get munDetailDispatchNotesHint =>
      'पाठवलेली उपकरणे, सक्शन पंप वापर, स्थळ निष्कर्ष किंवा निराकरण सारांश नोंदवा...';

  @override
  String get munDetailSaving => 'जतन होत आहे...';

  @override
  String get munDetailSaveUpdates => 'अद्यतने जतन करा';

  @override
  String get munDetailRejectBtn => 'नाकारा';

  @override
  String get munDetailInternalNotesHeading => 'अंतर्गत कर्मचारी नोंदी';

  @override
  String get munDetailConfidentialBadge => 'केवल गोपनीय कर्मचारी';

  @override
  String get munDetailAuditHeading => 'संचालन ऑडिट ट्रेल';

  @override
  String get munDetailRefreshAuditTooltip => 'ऑडिट ट्रेल ताजा करा';

  @override
  String get munDetailNoAudits => 'या घटनेसाठी कोणतीही ऑडिट नोंद सापडली नाही.';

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
      'नक्कल डेमो घटना: पूर्व-साठवलेली चाचणी नोंद. निर्देशांक आणि अहवाल प्रत्यक्ष घटना नाहीत.';

  @override
  String munDetailReportedByMeta(
      String reporter, String source, String timestamp) {
    return 'तक्रारदार: $reporter ($source) • $timestamp';
  }

  @override
  String get munDetailHazardDetailsHeading => 'धोका अहवाल तपशील';

  @override
  String munDetailLocationLabel(String location) {
    return 'ठिकाण: $location';
  }

  @override
  String munDetailPhotosAttachedCount(int count) {
    return '$count जोडले';
  }

  @override
  String get workerLogoutTitle => 'कर्मचारी लॉगआउटची पुष्टी करा';

  @override
  String get workerLogoutConfirm =>
      'तुम्हाला तुमचे फील्ड क्रू सत्र बंद करायचे आहे याची खात्री आहे का?';

  @override
  String get workerConsoleTitle => 'कर्मचारी फील्ड कन्सोल';

  @override
  String get workerRefreshTasksTooltip => 'कामे रीफ्रेश करा';

  @override
  String get workerNoCrewAssigned =>
      'कोणताही क्रू नेमलेला नाही (वैयक्तिक प्रवेश)';

  @override
  String get workerFieldCrewBadge => 'फील्ड क्रू';

  @override
  String get workerCachedBadge => 'कॅश केलेले';

  @override
  String get workerQueueButton => 'रांग';

  @override
  String workerSyncSummaryLine(String lastSync, int ops, int photos) {
    return 'शेवटचे सिंक: $lastSync • प्रलंबित: $ops कामे, $photos फोटो';
  }

  @override
  String workerSyncConflictsSuffix(int count) {
    return ' • संघर्ष: $count';
  }

  @override
  String get workerKpiMyTasks => 'माझी कामे';

  @override
  String get workerKpiInvestigating => 'तपासणी सुरू';

  @override
  String get workerKpiResolved => 'सोडवले';

  @override
  String workerFilterMyCrew(int count) {
    return 'माझा क्रू ($count)';
  }

  @override
  String get workerFilterAllActive => 'सर्व सक्रिय';

  @override
  String get workerEmptyMyCrewTitle => 'अजून कामे नेमलेली नाहीत';

  @override
  String get workerEmptyAllActiveTitle => 'कोणतीही सक्रिय निचरा घटना नाही';

  @override
  String workerEmptyMyCrewWithTeamDesc(String team) {
    return 'तुमच्या क्रूकडे ($team) सध्या कोणतीही प्रलंबित कामे नेमलेली नाहीत.';
  }

  @override
  String get workerEmptyMyCrewNoTeamDesc =>
      'सध्या तुमच्या कर्मचारी खात्यावर कोणतीही कामे नेमलेली नाहीत.';

  @override
  String get workerEmptyAllActiveDesc =>
      'सर्व नोंदवलेल्या निचरा घटना सोडवल्या गेल्या आहेत.';

  @override
  String workerTaskTitle(String id) {
    return 'काम $id';
  }

  @override
  String get workerRefreshIncidentTooltip => 'घटना रीफ्रेश करा';

  @override
  String get workerNoIncidentData => 'घटनेचा डेटा उपलब्ध नाही.';

  @override
  String get workerErrorSessionExpired =>
      'सत्र संपले किंवा अनधिकृत आहे. कृपया पुन्हा साइन इन करा.';

  @override
  String get workerErrorAccessDenied =>
      'प्रवेश नाकारला: तुम्हाला या घटनेत प्रवेश करण्याची किंवा अद्यतनित करण्याची परवानगी नाही.';

  @override
  String get workerErrorStatusConflict =>
      'स्थिती संघर्ष: ही घटना इतरत्र अद्यतनित केली गेली आहे. ताजी स्थिती लोड करत आहे.';

  @override
  String workerErrorNotFound(String id) {
    return 'घटना $id सापडू शकली नाही.';
  }

  @override
  String get workerSavedLocallyPendingSync =>
      'स्थानिक पातळीवर जतन केले — सिंक प्रलंबित';

  @override
  String workerUnableToSaveOffline(String error) {
    return 'ऑफलाइन अद्यतन जतन करण्यात अक्षम: $error';
  }

  @override
  String workerStatusUpdatedSnack(String status) {
    return 'घटनेची स्थिती $status वर अद्यतनित केली.';
  }

  @override
  String workerStatusUpdatedRefreshWarning(String status) {
    return 'स्थिती $status वर अद्यतनित झाली, परंतु ताजे तपशील रीफ्रेश करता आले नाहीत.';
  }

  @override
  String workerCoordsCopiedSnack(String coords) {
    return 'निर्देशांक \"$coords\" क्लिपबोर्डवर कॉपी केले.';
  }

  @override
  String get workerNoMapAppSnack =>
      'दिशा उघडण्यासाठी कोणतेही नकाशा किंवा ब्राउझर अॅप उपलब्ध नाही.';

  @override
  String workerMaxPhotosReached(int max) {
    return 'प्रति घटना कमाल $max फोटोची मर्यादा पूर्ण झाली.';
  }

  @override
  String workerUnsupportedImageType(String mimeType) {
    return 'असमर्थित इमेज प्रकार \"$mimeType\". अनुमत प्रकार: JPEG, PNG, WebP.';
  }

  @override
  String get workerEmptyImageError => 'निवडलेला फोटो रिकामा आहे.';

  @override
  String workerImageExceedsLimit(String filename) {
    return '\"$filename\" फोटो 5 MB प्रति-फाइल मर्यादेपेक्षा मोठा आहे.';
  }

  @override
  String workerUnableToSelectImage(String error) {
    return 'फोटो निवडण्यात अक्षम: $error';
  }

  @override
  String get workerEvidenceSavedLocallySnack =>
      'पुरावा स्थानिक पातळीवर जतन केला — सिंक प्रलंबित (अद्याप अपलोड नाही).';

  @override
  String workerUnableToSaveEvidence(String error) {
    return 'पुरावा स्थानिक पातळीवर जतन करण्यात अक्षम: $error';
  }

  @override
  String get workerEvidenceUploadedSnack =>
      'पुराव्याचे फोटो यशस्वीरित्या अपलोड झाले.';

  @override
  String get workerUploadAccessDenied =>
      'प्रवेश नाकारला: तुम्ही फक्त तुम्हाला नेमलेल्या घटनांसाठीच पुरावा अपलोड करू शकता.';

  @override
  String workerUploadFailed(String error) {
    return 'अपलोड अयशस्वी: $error';
  }

  @override
  String get workerAssignmentRemovedTitle => 'नेमणूक काढली';

  @override
  String get workerAssignmentRemovedShort =>
      'ही घटना आता तुम्हाला किंवा तुमच्या क्रूला नेमलेली नाही.';

  @override
  String get workerAssignmentRemovedLong =>
      'ही घटना आता तुम्हाला किंवा तुमच्या क्रूला नेमलेली नाही. फील्ड नियंत्रणे अक्षम आहेत.';

  @override
  String get workerUploadEvidenceTitle => 'फील्ड पुरावा अपलोड करा';

  @override
  String get workerUploadDemoReadOnly =>
      'डेमो मोड फक्त वाचण्यासाठी आहे. फील्ड पुरावा अपलोड करण्यासाठी प्रमाणित DRAIN-X कर्मचारी खाते आवश्यक आहे.';

  @override
  String workerUploadDisabledTerminal(String status) {
    return 'ही घटना $status असल्यामुळे पुरावा अपलोड अक्षम केले आहेत.';
  }

  @override
  String workerUploadEvidenceSlots(int slots) {
    return 'फील्ड पुरावा अपलोड करा ($slots जागा शिल्लक)';
  }

  @override
  String get workerCapturePhoto => 'फोटो काढा';

  @override
  String get workerChooseFromGallery => 'गॅलरीमधून निवडा';

  @override
  String workerUploadingPhotosProgress(int count) {
    return '$count पुरावा फोटो अपलोड होत आहेत...';
  }

  @override
  String get workerRetryUpload => 'पुन्हा अपलोड करा';

  @override
  String get workerUploading => 'अपलोड होत आहे...';

  @override
  String workerUploadEvidenceCount(int count) {
    return 'पुरावा अपलोड करा ($count)';
  }

  @override
  String workerEvidencePhotoNumber(int index) {
    return 'पुरावा फोटो #$index';
  }

  @override
  String get workerDemoReadOnlyTitle => 'डेमो मोड — फक्त वाचण्यासाठी';

  @override
  String get workerDemoReadOnlyMessage =>
      'थेट घटना अद्यतनांसाठी प्रमाणित DRAIN-X कर्मचारी खाते आवश्यक आहे. डेमो मोड फक्त वाचण्यासाठी आहे.';

  @override
  String get workerFieldActionTitle => 'फील्ड कृती';

  @override
  String get workerStartInvestigationDesc =>
      'साइटवर तपासणी सुरू करा आणि स्थिती तपासणी सुरू वर अद्यतनित करा.';

  @override
  String get workerUpdating => 'अद्यतनित होत आहे...';

  @override
  String get workerStartInvestigationBtn => 'तपासणी सुरू करा';

  @override
  String get workerReturnToAssignedDesc =>
      'तपासणी सक्रिय आहे. रांगेत परत देण्यासाठी नेमलेले वर परत जा.';

  @override
  String get workerReturnToAssignedBtn => 'नेमलेले वर परत करा';

  @override
  String workerReadOnlyIncidentTitle(String status) {
    return 'फक्त वाचण्यासाठी घटना ($status)';
  }

  @override
  String workerReadOnlyIncidentDesc(String status) {
    return 'ही घटना $status आहे आणि अपरिवर्तनीय आहे. पुढे कोणतेही फील्ड स्थिती बदल अनुमत नाहीत.';
  }

  @override
  String get workerVerifiedAwaitingTitle =>
      'पडताळणी झाली — नेमणुकीच्या प्रतीक्षेत';

  @override
  String get workerVerifiedAwaitingDesc =>
      'महापालिका ट्रायजद्वारे ही घटना पडताळली गेली आहे. नेमणूक झाल्यावर फील्ड स्थिती कृती उपलब्ध होतील.';

  @override
  String workerStatusTitle(String status) {
    return 'स्थिती: $status';
  }

  @override
  String get workerNoTransitionAvailable =>
      'या स्थितीसाठी कोणताही फील्ड कर्मचारी स्थिती बदल उपलब्ध नाही.';

  @override
  String get workerCachedSnapshotTitle => 'कॅश केलेले — ऑफलाइन स्नॅपशॉट';

  @override
  String workerCachedSnapshotWithTime(String time) {
    return '$time चा स्थानिक कॅश केलेला डेटा दाखवत आहे. बदल सिंकसाठी रांगेत जातील.';
  }

  @override
  String get workerCachedSnapshotFallback =>
      'स्थानिक पातळीवर कॅश केलेला घटनेचा डेटा दाखवत आहे.';

  @override
  String get workerPendingSyncTapHint =>
      'रांगेतील अद्यतने, संघर्ष तपासण्यासाठी किंवा पुन्हा प्रयत्न करण्यासाठी टॅप करा.';

  @override
  String get workerIncidentDescriptionTitle => 'घटनेचे वर्णन';

  @override
  String get workerLocationCoordsTitle => 'ठिकाण आणि निर्देशांक';

  @override
  String get workerCopyCoordsTooltip => 'निर्देशांक कॉपी करा';

  @override
  String get workerOpenDirections => 'दिशा उघडा';

  @override
  String get workerAssignmentTimelineTitle => 'नेमणूक आणि वेळापत्रक';

  @override
  String get workerAssignedCrewLabel => 'नेमलेला क्रू';

  @override
  String get workerUnassigned => 'नेमलेले नाही';

  @override
  String get workerTeamIdLabel => 'टीम ID';

  @override
  String get workerAssignmentTypeLabel => 'नेमणूक प्रकार';

  @override
  String get workerReportedLabel => 'नोंदवलेले';

  @override
  String get workerLastUpdatedLabel => 'शेवटचे अद्यतनित';

  @override
  String workerIncidentPhotosTitle(int count) {
    return 'घटनेचे फोटो ($count)';
  }
}
