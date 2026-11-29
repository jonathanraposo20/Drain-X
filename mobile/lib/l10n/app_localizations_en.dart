// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'DRAIN-X';

  @override
  String get welcome => 'Welcome';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get retry => 'Retry';

  @override
  String get loading => 'Loading...';

  @override
  String get error => 'Error';

  @override
  String get success => 'Success';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageKonkani => 'कोंकणी';

  @override
  String get languageHindi => 'हिन्दी';

  @override
  String get languageMarathi => 'मराठी';

  @override
  String get statusReported => 'Reported';

  @override
  String get statusVerified => 'Verified';

  @override
  String get statusAssigned => 'Assigned';

  @override
  String get statusInvestigating => 'Investigating';

  @override
  String get statusResolved => 'Resolved';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get severityCritical => 'Critical';

  @override
  String get severityHigh => 'High';

  @override
  String get severityMedium => 'Medium';

  @override
  String get severityLow => 'Low';

  @override
  String get categoryDrainBlockage => 'Drain Blockage';

  @override
  String get categoryFlooding => 'Urban Flooding';

  @override
  String get categoryWaterContamination => 'Water Contamination';

  @override
  String get categoryInfrastructureDamage => 'Infrastructure Damage';

  @override
  String get categoryOther => 'Other';

  @override
  String get syncStatusPending => 'Pending Sync';

  @override
  String get syncStatusInProgress => 'Syncing';

  @override
  String get syncStatusSynced => 'Synced';

  @override
  String get syncStatusConflict => 'Conflict';

  @override
  String get syncStatusAuthRequired => 'Sign-in Required';

  @override
  String get syncStatusFailed => 'Failed';

  @override
  String get alertSeverityCritical => 'CRITICAL';

  @override
  String get alertSeverityHigh => 'HIGH';

  @override
  String get alertSeverityWarning => 'WARNING';

  @override
  String get alertSeverityInfo => 'INFO';

  @override
  String get alertStatusActive => 'ACTIVE';

  @override
  String get alertStatusResolved => 'RESOLVED';

  @override
  String get alertUnknownSection => 'UNKNOWN SECTION';

  @override
  String get alertSystemTitle => 'SYSTEM ALERT';

  @override
  String alertIssuedAt(String time) {
    return 'Issued $time';
  }

  @override
  String alertIssuedAndResolvedAt(String issuedTime, String resolvedTime) {
    return 'Issued $issuedTime • Resolved $resolvedTime';
  }

  @override
  String get alertResolving => 'Resolving...';

  @override
  String get alertResolve => 'Resolve';

  @override
  String get sourceDemoSeed => 'DEMO SEED';

  @override
  String get sourceSensor => 'SENSOR';

  @override
  String get sourceCitizen => 'CITIZEN';

  @override
  String get locationUnavailable => 'Location unavailable';

  @override
  String locationDemoSuffix(String coords) {
    return '$coords (Simulated)';
  }

  @override
  String get syncQueueTitle => 'Offline Sync Queue';

  @override
  String syncQueueIncidentTitle(String incidentId) {
    return 'Pending Sync ($incidentId)';
  }

  @override
  String get syncNow => 'Sync Now';

  @override
  String get syncing => 'Syncing';

  @override
  String get syncOnline => 'Online';

  @override
  String get syncOffline => 'Offline';

  @override
  String get syncNever => 'Never';

  @override
  String syncSummaryLine(String network, String lastSync, int ops, int photos) {
    return '$network • Last Synced: $lastSync • Pending: $ops ops, $photos photos';
  }

  @override
  String get syncQueueEmpty =>
      'All queued worker updates and evidence photos are synced.';

  @override
  String get syncOpStatusUpdate => 'Status Update';

  @override
  String get syncOpEvidenceUpload => 'Evidence Upload';

  @override
  String syncFilesAwaiting(String files) {
    return 'Files awaiting upload: $files';
  }

  @override
  String get syncRetryAfterSignIn => 'Retry After Sign In';

  @override
  String get mapLoading => 'Loading map…';

  @override
  String get mapTilesUnavailable => 'Map tiles unavailable';

  @override
  String get mapAttribution => '© OpenStreetMap';

  @override
  String get validatorDescriptionRequired => 'Description is required';

  @override
  String get validatorDescriptionMinLength =>
      'Description must be at least 3 characters long';

  @override
  String get validatorDescriptionMaxLength =>
      'Description cannot exceed 1000 characters';

  @override
  String get validatorLatitudeRequired => 'Latitude is required';

  @override
  String get validatorLongitudeRequired => 'Longitude is required';

  @override
  String get validatorInvalidNumber => 'Must be a valid number';

  @override
  String get validatorLatitudeRange => 'Latitude must be between -90 and 90';

  @override
  String get validatorLongitudeRange =>
      'Longitude must be between -180 and 180';

  @override
  String get validatorFullNameRequired => 'Enter your full name';

  @override
  String get validatorFullNameMinLength =>
      'Full name must be at least 2 characters';

  @override
  String get validatorEmailRequired => 'Enter your email address';

  @override
  String get validatorEmailInvalid => 'Enter a valid email address';

  @override
  String get validatorPasswordRequired => 'Enter your password';

  @override
  String get validatorPasswordMinLength =>
      'Password must be at least 8 characters';

  @override
  String get validatorConfirmPasswordRequired => 'Confirm your password';

  @override
  String get validatorPasswordsDoNotMatch => 'Passwords do not match';

  @override
  String get locationGpsDisabled =>
      'Device location services (GPS) are currently disabled. Please enable location services in device settings.';

  @override
  String get locationPermissionDenied =>
      'Location permission was denied. You may enter coordinates manually or retry.';

  @override
  String get locationPermissionDeniedForever =>
      'Location permission is permanently denied in system settings. Please enable permission in App Settings or enter coordinates manually.';

  @override
  String get locationTimeout =>
      'GPS acquisition timed out waiting for satellite fix. Please retry or enter coordinates manually.';

  @override
  String locationFailed(String details) {
    return 'Location acquisition failed: $details';
  }

  @override
  String get welcomeSubtitle => 'Integrated Urban Flood Intelligence';

  @override
  String get welcomeDescription =>
      'Citizen early-warning reporting & municipal field operations platform for coastal urban drainage management.';

  @override
  String get welcomeSettingsTooltip => 'Configure Backend API URL';

  @override
  String get welcomeApiDialogTitle => 'DRAIN-X API Configuration';

  @override
  String get welcomeApiDialogHint =>
      'Set FastAPI backend address reachable from this device:';

  @override
  String get welcomeApiBaseUrlLabel => 'Base URL';

  @override
  String get welcomeApiPresetsLabel => 'Presets:';

  @override
  String welcomeApiUrlSet(String url) {
    return 'API Base URL set to: $url';
  }

  @override
  String welcomeActiveSession(String name) {
    return 'Active: $name';
  }

  @override
  String get welcomeResume => 'RESUME';

  @override
  String get welcomeLogoutTooltip => 'Logout';

  @override
  String get welcomeSignInAccount => 'Sign in with DRAIN-X account';

  @override
  String welcomeApiTarget(String url) {
    return 'API Target: $url';
  }

  @override
  String get portalCitizenTitle => 'CITIZEN PORTAL';

  @override
  String get portalCitizenDesc =>
      'Report drainage blockage, waterlogging & track municipal resolution.';

  @override
  String get portalMunicipalTitle => 'MUNICIPAL OPERATIONS';

  @override
  String get portalMunicipalDesc =>
      'Field crew triage, work-order dispatch & incident lifecycle management.';

  @override
  String get portalWorkerTitle => 'FIELD WORKER PORTAL';

  @override
  String get portalWorkerDesc =>
      'Drainage maintenance crew, task triage, observation logs & site evidence.';

  @override
  String get roleCitizen => 'Citizen Reporter';

  @override
  String get roleMunicipality => 'Municipal Officer';

  @override
  String get roleFieldWorker => 'Field Worker';

  @override
  String get roleGuest => 'Unauthenticated / Guest';

  @override
  String get rolePrivileged => 'Privileged Role';

  @override
  String get signInAppBarTitle => 'DRAIN-X Account Sign In';

  @override
  String get signInHeading => 'Sign in to DRAIN-X';

  @override
  String get signInSubheading =>
      'Use your registered account. Your access level is assigned securely by the server.';

  @override
  String get emailLabel => 'Email address';

  @override
  String get passwordLabel => 'Password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get forgotPasswordLink => 'Forgot password?';

  @override
  String get signingIn => 'Signing in…';

  @override
  String get signInButton => 'Sign in';

  @override
  String get openingGoogle => 'Opening Google…';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get createCitizenAccount => 'Create Citizen Account';

  @override
  String get demoAccessNote =>
      'Demo access is still available from the Citizen, Municipality and Worker portals.';

  @override
  String get signInFailedGeneric => 'Unable to sign in. Please try again.';

  @override
  String get googleSignInBrowserPrompt =>
      'Complete Google sign-in in your browser to return to DRAIN-X.';

  @override
  String get googleSignInCancelled => 'Google sign-in was cancelled.';

  @override
  String get googleSignInFailedGeneric =>
      'Unable to start Google sign-in. Please try again.';

  @override
  String get registerAppBarTitle => 'Citizen Registration';

  @override
  String get registerHeading => 'Create Citizen Account';

  @override
  String get registerSubheading =>
      'Register to report drainage issues and track real-time flood alerts.';

  @override
  String get fullNameLabel => 'Full name';

  @override
  String get passwordHelperMin8 => 'Minimum 8 characters';

  @override
  String get confirmPasswordLabel => 'Confirm password';

  @override
  String get showConfirmPassword => 'Show confirm password';

  @override
  String get hideConfirmPassword => 'Hide confirm password';

  @override
  String get creatingAccount => 'Creating account…';

  @override
  String get alreadyHaveAccountSignIn => 'Already have an account? Sign in';

  @override
  String get registerFailedGeneric =>
      'Unable to create account. Please try again.';

  @override
  String get verifyEmailHeading => 'Verify your email address';

  @override
  String get verifyEmailSentTo => 'A verification link has been requested for:';

  @override
  String get verifyEmailInstructions =>
      'Open the verification link on this device to activate your citizen account, then sign in.';

  @override
  String get resendVerificationSuccess =>
      'Verification email resend request accepted. Please check your inbox and spam folder.';

  @override
  String get resendVerificationFailedGeneric =>
      'Unable to process resend request right now. Please try again.';

  @override
  String get requestingResend => 'Requesting resend…';

  @override
  String resendAvailableIn(int seconds) {
    return 'Resend available in ${seconds}s';
  }

  @override
  String get resendVerificationButton => 'Resend verification email';

  @override
  String get backToSignIn => 'Back to Sign In';

  @override
  String get resetPasswordAppBarTitle => 'Reset Password';

  @override
  String get resetPasswordHeading => 'Forgot your password?';

  @override
  String get resetPasswordSubheading =>
      'Enter your email address to request a password reset link.';

  @override
  String get resetPasswordSubmittedNotice =>
      'If an account exists for that email address, a password reset link has been requested. Please check your inbox.';

  @override
  String get sendingRequest => 'Sending request…';

  @override
  String get sendResetLink => 'Send Reset Link';

  @override
  String get resetPasswordFailedGeneric =>
      'Unable to process password reset right now. Please try again.';

  @override
  String get accessDeniedTitle => 'Access Denied';

  @override
  String get roleAuthRequiredHeading => 'Role-Based Authorization Required';

  @override
  String get yourActiveRoleLabel => 'Your Active Role:';

  @override
  String get requiredRoleLabel => 'Required Role:';

  @override
  String get antiPrivilegeEscalationNotice =>
      'Anti-Privilege Escalation Notice:\nClient-side role spoofing and unauthorized parameter manipulation are rejected by backend security policies.';

  @override
  String get returnToWelcomePortal => 'RETURN TO WELCOME PORTAL';

  @override
  String get citizenDemoAppBarTitle => 'Citizen Demo Login';

  @override
  String get citizenDemoHeading => 'Citizen Reporting Identity';

  @override
  String get citizenDemoSubheading =>
      'Select a demo persona for competition testing';

  @override
  String get citizenDemoNotice =>
      'COMPETITION MVP NOTICE: Real user registration is deferred to production rollout. In demo mode, reports submitted are stored in memory and broadcasted live to the GIS map and Municipal Operations.';

  @override
  String get predefinedDemoIdentities => 'PREDEFINED DEMONSTRATION IDENTITIES';

  @override
  String get customReporterName => 'Custom Reporter Name';

  @override
  String get yourNameOrHandleLabel => 'Your Name or Resident Handle';

  @override
  String get yourNameOrHandleHint => 'e.g. Maria Fernandes';

  @override
  String get enterCitizenPortal => 'ENTER CITIZEN PORTAL';

  @override
  String get citizenAnonymous => 'Citizen Anonymous';

  @override
  String get municipalDemoAppBarTitle => 'Municipal Demo Login';

  @override
  String get municipalDemoHeading => 'Municipal Field Console';

  @override
  String get municipalDemoSubheading =>
      'City Drainage Works & Dispatch Operations';

  @override
  String get municipalDemoNotice =>
      'DEMO MODE: Password authentication is disabled for evaluation. Selecting an officer role grants triage and ticket lifecycle transition authorization.';

  @override
  String get municipalIdentityHeading => 'FIELD OPERATOR / SUPERVISOR IDENTITY';

  @override
  String get enterMunicipalOperations => 'ENTER MUNICIPAL OPERATIONS';

  @override
  String get workerDemoAppBarTitle => 'Field Worker Demo Login';

  @override
  String get workerDemoHeading => 'Field Maintenance Crew Console';

  @override
  String get workerDemoSubheading =>
      'On-ground Drainage Triage & Evidence Dispatch';

  @override
  String get workerDemoNotice =>
      'DEMO MODE: Password authentication is disabled for evaluation. Selecting a field crew identity associates investigation logs, status transitions, and photo evidence with that unit.';

  @override
  String get workerIdentityHeading => 'FIELD CREW / TECHNICIAN IDENTITY';

  @override
  String get enterWorkerConsole => 'ENTER WORKER CONSOLE';

  @override
  String get categoryDrainOverflow => 'Drain Overflow';

  @override
  String get categoryWaterlogging => 'Street Waterlogging';

  @override
  String get categoryManholeDamage => 'Manhole Lid Damage';

  @override
  String get categoryOtherDrainage => 'Other Drainage Issue';

  @override
  String get categoryDescDrainBlockage =>
      'Culvert, grate, or pipe blocked with debris or silt';

  @override
  String get categoryDescFlooding =>
      'Severe standing water over roadways or properties';

  @override
  String get categoryDescWaterlogging =>
      'Localized ponding water with sluggish runoff';

  @override
  String get categoryDescDrainOverflow =>
      'Stormwater surcharging and overflowing ditch banks';

  @override
  String get categoryDescManholeDamage =>
      'Broken, displaced, or missing manhole cover hazard';

  @override
  String get categoryDescInfrastructureDamage =>
      'Collapsed channel wall, broken culvert, or eroded bank';

  @override
  String get categoryDescOther =>
      'Miscellaneous stormwater or urban drainage defect';

  @override
  String get severitySubtitleLow =>
      'Minor pooling, no immediate vehicle or pedestrian obstruction';

  @override
  String get severitySubtitleMedium =>
      'Sluggish drainage, curb-level water or visible grate block';

  @override
  String get severitySubtitleHigh =>
      'Significant water depth, traffic impediment or lane closure';

  @override
  String get severitySubtitleCritical =>
      'Submerged roadways, missing manhole or structural hazard';

  @override
  String get citizenPortalTitle => 'DRAIN-X Citizen Portal';

  @override
  String get citizenAlertsTooltip => 'Flood Alerts & Advisories';

  @override
  String get citizenRefreshReportsTooltip => 'Refresh Reports';

  @override
  String get citizenReportHazardFab => 'Report Hazard';

  @override
  String citizenWelcomeUser(String name) {
    return 'Welcome, $name';
  }

  @override
  String get citizenDefaultRoleLabel => 'Citizen';

  @override
  String get citizenBasinSubtitle =>
      'Panaji Municipal Basin • Citizen Flood Sentinel';

  @override
  String get citizenLiveSentinelBadge => 'LIVE SENTINEL';

  @override
  String get citizenKpiActiveHazards => 'ACTIVE HAZARDS';

  @override
  String get citizenKpiCrewAssigned => 'CREW ASSIGNED';

  @override
  String get citizenKpiResolved => 'RESOLVED';

  @override
  String citizenSyncWarningCached(String error) {
    return 'Sync warning: $error. Showing cached data.';
  }

  @override
  String get citizenSearchHint => 'Search by ID (INC-XXXX) or description...';

  @override
  String get citizenFilterAllReports => 'All Reports';

  @override
  String citizenFilterAllReportsCount(int count) {
    return 'All Reports ($count)';
  }

  @override
  String get citizenFilterActiveHazards => 'Active Hazards';

  @override
  String citizenFilterActiveHazardsCount(int count) {
    return 'Active Hazards ($count)';
  }

  @override
  String get citizenFilterResolved => 'Resolved';

  @override
  String citizenFilterResolvedCount(int count) {
    return 'Resolved ($count)';
  }

  @override
  String get citizenFilterMySubmissions => 'My Submissions';

  @override
  String get citizenFeedHeader => 'INCIDENT LOG & FEED';

  @override
  String citizenFeedShownCount(int count) {
    return '$count shown';
  }

  @override
  String get citizenRetryConnection => 'Retry Connection';

  @override
  String get citizenEmptySearchTitle => 'No Matching Reports';

  @override
  String citizenEmptySearchDesc(String query) {
    return 'No drainage hazard reports match \"$query\". Check your incident reference ID or search term.';
  }

  @override
  String get citizenEmptyAnonTitle => 'Anonymous Reports Are Unlinked';

  @override
  String get citizenEmptyAnonDesc =>
      'To protect civic privacy, anonymous incident reports are not attached to a personal account. If you submitted an anonymous report, please search for its tracking reference (e.g. INC-XXXXXXXX) in the search bar above.';

  @override
  String get citizenEmptyMineTitle => 'No Submissions Found';

  @override
  String citizenEmptyMineDesc(String name) {
    return 'You have not submitted any incidents under the name \"$name\". You can report a new drainage hazard using the button below.';
  }

  @override
  String get citizenEmptyActiveTitle => 'No Active Hazards';

  @override
  String get citizenEmptyActiveDesc =>
      'There are currently no active drainage blockage or flood hazard incidents reported in the basin.';

  @override
  String get citizenEmptyResolvedTitle => 'No Resolved Incidents';

  @override
  String get citizenEmptyResolvedDesc =>
      'No incidents have been marked as resolved yet in this reporting cycle.';

  @override
  String get citizenEmptyAllTitle => 'No Incidents in System';

  @override
  String get citizenEmptyAllDesc =>
      'All municipal drainage conduits and culverts are operating within normal capacity.';

  @override
  String get citizenLogoutTitle => 'Confirm Citizen Logout';

  @override
  String get citizenLogoutContent =>
      'Are you sure you want to end your active reporting session?';

  @override
  String get citizenLogoutButton => 'Logout';

  @override
  String get citizenAlertsTitle => 'Flood Alerts & Advisories';

  @override
  String get citizenAlertsRefreshTooltip => 'Refresh Alerts';

  @override
  String get citizenAlertsActiveChip => 'Active Alerts';

  @override
  String get citizenAlertsAllChip => 'All Alerts';

  @override
  String get citizenAlertsLoadErrorTitle => 'Unable to Load Alerts';

  @override
  String get citizenAlertsEmptyActiveTitle => 'No Active Alerts';

  @override
  String get citizenAlertsEmptyActiveDesc =>
      'There are currently no active drainage or flood advisories.';

  @override
  String get citizenAlertsEmptyAllTitle => 'No Alerts Recorded';

  @override
  String get citizenAlertsEmptyAllDesc =>
      'No system alerts have been issued yet.';

  @override
  String get citizenReportTitle => 'Report Drainage Hazard';

  @override
  String get citizenReportSectionCategory => '1. SELECT HAZARD CATEGORY *';

  @override
  String get citizenReportSectionSeverity => '2. PERCEIVED SEVERITY *';

  @override
  String get citizenReportSectionLocation => '3. INCIDENT LOCATION *';

  @override
  String get citizenReportSectionObservations => '4. HAZARD OBSERVATIONS *';

  @override
  String get citizenReportSectionPhotos => '5. PHOTO EVIDENCE';

  @override
  String get citizenReportLocationUnset =>
      'No location set (Tap map, acquire GPS, or choose a preset)';

  @override
  String citizenReportMapPinSelected(String lat, String lng) {
    return 'Map Pin Selected ($lat°, $lng°)';
  }

  @override
  String get citizenReportAcquiringGps =>
      'Acquiring GPS fix from device sensors...';

  @override
  String get citizenReportGpsFixed => 'Device GPS Fixed';

  @override
  String citizenReportGpsFixedAccuracy(String meters) {
    return 'Device GPS Fixed (Accuracy: ±${meters}m)';
  }

  @override
  String get citizenReportGpsFailed => 'GPS Acquisition Failed';

  @override
  String get citizenReportEnableAction => 'Enable';

  @override
  String get citizenReportAcquireGps => 'Acquire GPS';

  @override
  String get citizenReportMapTapHint =>
      'Tap anywhere on the map to pin the exact incident location.';

  @override
  String get citizenReportLatitudeLabel => 'Latitude (°N)';

  @override
  String get citizenReportLongitudeLabel => 'Longitude (°E)';

  @override
  String get citizenReportLandmarkLabel => 'Optional Landmark / Cross Street';

  @override
  String get citizenReportLandmarkHint =>
      'Landmark reference (e.g. Near St. Inez Bridge, opposite bank)';

  @override
  String get citizenReportPresetsTitle =>
      'Reference Location Presets (Panaji Basin Hotspots):';

  @override
  String get citizenReportPresetsDisclaimer =>
      'Selecting a preset enters reference hotspot coordinates (not a live GPS reading).';

  @override
  String citizenReportPresetSelected(String name) {
    return 'Reference Preset: $name (Manual Selection)';
  }

  @override
  String get citizenReportDescriptionHint =>
      'Describe the blockage, debris, estimated flood depth (e.g. 20cm), culvert status, or any imminent risk to homes or vehicles...';

  @override
  String citizenReportPhotoLimitBadge(int count) {
    return '$count/3 photos (Max 5MB ea)';
  }

  @override
  String get citizenReportMaxPhotosError =>
      'Maximum 3 photographic evidence files per incident permitted.';

  @override
  String citizenReportPhotoTooLarge(String mb) {
    return 'Selected image exceeds 5 MB limit ($mb MB). Please choose a smaller photo.';
  }

  @override
  String citizenReportPhotoAttached(String filename, String kb) {
    return 'Photo attached: $filename ($kb KB)';
  }

  @override
  String citizenReportMediaAccessFailed(String error) {
    return 'Failed to access device camera/gallery: $error';
  }

  @override
  String get citizenReportCaptureCamera => 'Capture Camera';

  @override
  String get citizenReportDeviceGallery => 'Device Gallery';

  @override
  String citizenReportPhotoKbMeta(String kb, String format) {
    return '$kb KB • $format';
  }

  @override
  String get citizenReportSubmitButton => 'SUBMIT DRAINAGE REPORT';

  @override
  String get citizenReportSubmitting => 'Submitting report...';

  @override
  String get citizenReportRegisteringStatus =>
      'Registering hazard report with DRAIN-X...';

  @override
  String citizenReportUploadingPhotosStatus(int count) {
    return 'Uploading $count photographic evidence file(s)...';
  }

  @override
  String citizenReportRetryingPhotosStatus(int count) {
    return 'Retrying upload of $count photo(s)...';
  }

  @override
  String get citizenReportSubmissionFailedTitle => 'Submission Failed';

  @override
  String get commonOk => 'OK';

  @override
  String get citizenReportPhotoWarningTitle =>
      'Report Registered with Photo Warning';

  @override
  String citizenReportPhotoWarningBody(String incidentId) {
    return 'Your incident was successfully recorded as tracking ID $incidentId, but uploading attached photos failed:';
  }

  @override
  String get citizenReportPhotoWarningReassurance =>
      'You do NOT need to submit the report again. The municipal triage team can already view your report.';

  @override
  String get citizenReportReturnDashboard => 'Return to Dashboard';

  @override
  String get citizenReportRetryPhotoUpload => 'Retry Photo Upload';

  @override
  String get citizenReportSuccessTitle => 'Incident Reported Successfully';

  @override
  String get citizenReportSuccessBody =>
      'Your drainage hazard report has been recorded and queued for municipal triage and field response crew dispatch.';

  @override
  String get citizenReportTrackingRefLabel => 'Tracking Reference:';

  @override
  String get citizenReportCopyTrackingTooltip => 'Copy Tracking ID';

  @override
  String citizenReportTrackingCopied(String incidentId) {
    return 'Tracking ID $incidentId copied to clipboard.';
  }

  @override
  String citizenReportSummaryCategory(String category) {
    return 'Category: $category';
  }

  @override
  String citizenReportSummarySeverity(String severity) {
    return 'Severity: $severity';
  }

  @override
  String citizenReportSummaryCoords(String lat, String lng) {
    return 'Coordinates: $lat° N, $lng° E';
  }

  @override
  String citizenReportSummaryEvidence(int count) {
    return 'Evidence: $count photo(s) attached';
  }

  @override
  String get citizenReportAnonNotice =>
      'Notice: Anonymous reports are not linked to a user account. Please retain your Tracking Reference to monitor resolution progress in the Citizen Portal. Unlinked reports will not automatically persist across device sessions.';

  @override
  String get citizenReportDashboardButton => 'Dashboard';

  @override
  String get citizenReportViewTicketButton => 'View Ticket';

  @override
  String get citizenReportDiscardTitle => 'Discard Unfinished Report?';

  @override
  String get citizenReportDiscardContent =>
      'You have unsaved report observations. Are you sure you want to abandon this report?';

  @override
  String get citizenReportContinueEditing => 'Continue Editing';

  @override
  String get citizenReportDiscardButton => 'Discard';

  @override
  String citizenDetailTicketTitle(String id) {
    return 'Ticket: $id';
  }

  @override
  String get citizenDetailFallbackTitle => 'Incident Details';

  @override
  String get citizenDetailRefreshTooltip => 'Refresh Status';

  @override
  String get citizenDetailNotFound => 'Incident not found';

  @override
  String citizenDetailCoordsCopied(String coords) {
    return 'Coordinates \"$coords\" copied to clipboard.';
  }

  @override
  String citizenDetailPhotoDialogTitle(int number) {
    return 'Evidence Photo #$number';
  }

  @override
  String citizenDetailPhotoSource(String path) {
    return 'Source: $path';
  }

  @override
  String get citizenDetailRejectedTitle => 'STATUS: REJECTED BY SUPERVISOR';

  @override
  String get citizenDetailRejectedDesc =>
      'This report was reviewed by municipal triage and determined to be out of scope or invalid.';

  @override
  String get citizenDetailLifecycleTitle => 'MUNICIPAL WORKFLOW LIFECYCLE';

  @override
  String citizenDetailStageLabel(String stage) {
    return 'Stage: $stage';
  }

  @override
  String citizenDetailReportedByAt(String reporter, String timestamp) {
    return 'Reported by $reporter • $timestamp';
  }

  @override
  String get citizenDetailObservationsTitle => 'CITIZEN OBSERVATIONS';

  @override
  String get citizenDetailCopyCoords => 'Copy Coords';

  @override
  String get citizenDetailEvidenceTitle => 'PHOTOGRAPHIC EVIDENCE';

  @override
  String citizenDetailImageCount(int count) {
    return '$count image(s)';
  }

  @override
  String get citizenDetailNoPhotos =>
      'No photographic evidence attached to this report.';

  @override
  String get citizenDetailMunicipalResponseTitle => 'MUNICIPAL FIELD RESPONSE';

  @override
  String get citizenDetailAssignedCrewLabel => 'Assigned Response Crew:';

  @override
  String get citizenDetailAwaitingCrew => 'Awaiting municipal crew assignment';

  @override
  String get citizenDetailDispatchNotesLabel => 'Municipal Dispatch Notes:';

  @override
  String get citizenDetailNoNotes => 'No municipal notes logged yet.';

  @override
  String get municipalOperationsTitle => 'Municipal Operations';

  @override
  String get municipalGisMapTooltip => 'GIS Operations Map';

  @override
  String get municipalDuplicateQueueTooltip => 'Duplicate Review Queue';

  @override
  String get municipalManageAlertsTooltip => 'Manage System Alerts';

  @override
  String get municipalRefreshQueueTooltip => 'Refresh Queue';

  @override
  String get municipalPanajiBasinBadge => 'PANAJI BASIN';

  @override
  String get municipalKpiTotalTickets => 'Total Tickets';

  @override
  String get municipalKpiActiveOpen => 'Active Open';

  @override
  String get municipalKpiCriticalHigh => 'Critical/High';

  @override
  String get municipalKpiCrewsDispatched => 'Crews Dispatched';

  @override
  String get municipalKpiResolved => 'Resolved';

  @override
  String municipalGenuineCount(int count) {
    return 'Genuine: $count';
  }

  @override
  String municipalDemoSeedsCount(int count) {
    return 'Demo Seeds: $count';
  }

  @override
  String get municipalSearchHint => 'Search ticket ID, description, crew...';

  @override
  String get municipalFilterAll => 'ALL';

  @override
  String get municipalFilterAllSeverities => 'ALL SEVERITIES';

  @override
  String get municipalFilterAllSources => 'ALL SOURCES';

  @override
  String get municipalFilterDemoSeeds => 'DEMO SEEDS';

  @override
  String get municipalQueueHeader => 'FIELD INCIDENT QUEUE';

  @override
  String get municipalSessionExpiredTitle => 'Session Expired (HTTP 401)';

  @override
  String get municipalSessionExpiredBody =>
      'Your authentication token has expired. Please re-authenticate.';

  @override
  String get municipalReturnToLogin => 'Return to Login';

  @override
  String get municipalAccessRestrictedTitle =>
      'Municipal Access Restricted (HTTP 403)';

  @override
  String get municipalAccessRestrictedBody =>
      'This operations queue requires municipal officer or administrator credentials. Citizen and field worker roles are denied through server-side validation.';

  @override
  String get municipalNoMatchingTickets => 'No Matching Tickets';

  @override
  String get municipalNoMatchingTicketsDesc =>
      'No municipal incidents found matching the specified filters.';

  @override
  String get municipalAlertsTitle => 'Municipal Alerts Management';

  @override
  String get municipalCreateAlert => 'Create Alert';

  @override
  String get municipalAlertsDemoBanner =>
      'Demo Mode is read-only. Creating or resolving alerts requires an authenticated municipal account.';

  @override
  String get municipalAlertsDemoSnack =>
      'Live alert creation and resolution require an authenticated DRAIN-X municipal account. Demo Mode is read-only.';

  @override
  String municipalAlertIssuedSnack(String type, String section) {
    return 'Alert $type issued for $section.';
  }

  @override
  String get municipalResolveAlertTitle => 'Resolve Alert';

  @override
  String municipalResolveAlertConfirm(String type, String section) {
    return 'Mark $type ($section) as resolved?';
  }

  @override
  String municipalAlertResolvedSnack(String type) {
    return 'Alert $type resolved.';
  }

  @override
  String get municipalPermissionDenied =>
      'Permission denied: municipal or admin authorization required.';

  @override
  String municipalResolveAlertFailed(String error) {
    return 'Failed to resolve alert: $error';
  }

  @override
  String municipalAlertsSummary(int total, int active, int highCritical) {
    return 'Shown: $total • Active: $active • High/Critical: $highCritical';
  }

  @override
  String get municipalAlertsEmptyActiveDesc =>
      'All system alerts are currently resolved.';

  @override
  String get municipalAlertsEmptyAllDesc =>
      'Use Create Alert to issue a new system advisory.';

  @override
  String get municipalIssueAlertTitle => 'Issue System Alert';

  @override
  String get municipalSectionIdLabel => 'Section ID *';

  @override
  String get municipalSectionIdHint => 'e.g. SEC_INFLOW';

  @override
  String get municipalSectionIdRequired => 'Section ID is required.';

  @override
  String get municipalAlertTypeLabel => 'Alert Type *';

  @override
  String get municipalAlertTypeHint => 'e.g. HIGH_SURGE';

  @override
  String get municipalAlertTypeLength =>
      'Alert type must be 2 to 64 characters.';

  @override
  String get municipalSeverityRequiredLabel => 'Severity *';

  @override
  String get municipalAlertMessageLabel => 'Message *';

  @override
  String get municipalAlertMessageHint =>
      'Describe the drainage condition or advisory';

  @override
  String get municipalAlertMessageRequired => 'Alert message is required.';

  @override
  String get municipalContextDataLabel => 'Context Data JSON (optional)';

  @override
  String get municipalContextDataObjectError =>
      'Context data must be a JSON object.';

  @override
  String get municipalContextDataInvalidJson => 'Enter a valid JSON object.';

  @override
  String get municipalCreatingAlert => 'Creating...';

  @override
  String get dupQueueTitle => 'Duplicate Review Queue';

  @override
  String dupQueueCountsSummary(int suspected, int confirmed, int dismissed) {
    return 'Suspected: $suspected • Confirmed: $confirmed • Dismissed: $dismissed';
  }

  @override
  String get dupStatusSuspected => 'SUSPECTED';

  @override
  String get dupStatusConfirmed => 'CONFIRMED';

  @override
  String get dupStatusDismissed => 'DISMISSED';

  @override
  String get dupPrevious => 'Previous';

  @override
  String get dupNext => 'Next';

  @override
  String dupPageRange(int start, int end, int total) {
    return '$start–$end of $total';
  }

  @override
  String dupPageEmpty(int total) {
    return '0 of $total';
  }

  @override
  String get dupLoadErrorTitle => 'Unable to Load Duplicate Queue';

  @override
  String get dupEmptyTitle => 'No Duplicate Candidates';

  @override
  String get dupEmptySuspectedDesc =>
      'There are no suspected duplicate pairs awaiting review.';

  @override
  String dupEmptyFilteredDesc(String status) {
    return 'No duplicate links match the $status filter.';
  }

  @override
  String dupDistanceTimeApart(String meters, String time) {
    return '${meters}m • $time apart';
  }

  @override
  String dupSummaryPhotos(String time, int count) {
    return '$time • $count photo(s)';
  }

  @override
  String dupReviewTitle(String linkId) {
    return 'Review $linkId';
  }

  @override
  String get dupPhotoRestricted =>
      'Photo evidence restricted for this incident.';

  @override
  String get dupPhotoLoadError => 'Unable to load photo evidence.';

  @override
  String get dupReviewDemoSnack =>
      'Demo Mode is read-only. Reviewing duplicates requires an authenticated municipal account.';

  @override
  String get dupReviewDemoBanner =>
      'Demo Mode is read-only. Confirming or dismissing duplicates requires an authenticated municipal account.';

  @override
  String get dupConfirmDialogTitle => 'Confirm Duplicate Link';

  @override
  String get dupDismissDialogTitle => 'Dismiss Duplicate Link';

  @override
  String dupConfirmDialogBody(String lowId, String highId, String primaryId) {
    return 'Confirm that $lowId and $highId are duplicates with $primaryId as primary?';
  }

  @override
  String dupDismissDialogBody(String lowId, String highId) {
    return 'Mark $lowId and $highId as separate incidents?';
  }

  @override
  String get dupConfirmAction => 'Confirm';

  @override
  String get dupDismissAction => 'Dismiss';

  @override
  String get dupConflictReloaded =>
      'This duplicate link changed or was already reviewed. Reloaded latest state.';

  @override
  String get dupIncidentALabel => 'Incident A (Low ID)';

  @override
  String get dupIncidentBLabel => 'Incident B (High ID)';

  @override
  String dupHeaderStatus(String status) {
    return 'Status: $status';
  }

  @override
  String dupHeaderConfidence(String band, int percent) {
    return 'Confidence: $band ($percent%)';
  }

  @override
  String dupHeaderDistance(String meters) {
    return 'Distance: ${meters}m';
  }

  @override
  String dupHeaderTimeDelta(int seconds) {
    return 'Time Delta: ${seconds}s';
  }

  @override
  String dupHeaderVersion(int version) {
    return 'Version: v$version';
  }

  @override
  String dupHeaderReasons(String reasons) {
    return 'Reasons: $reasons';
  }

  @override
  String get dupSummaryUnavailable => 'Incident summary unavailable.';

  @override
  String dupCardSource(String source) {
    return 'Source: $source';
  }

  @override
  String dupCardCoordinates(String lat, String lng) {
    return 'Coordinates: $lat, $lng';
  }

  @override
  String dupCardCreated(String time) {
    return 'Created: $time';
  }

  @override
  String dupCardUpdated(String time) {
    return 'Updated: $time';
  }

  @override
  String dupCardPhotos(int count) {
    return 'Photos: $count';
  }

  @override
  String get dupDecisionHeading => 'Duplicate Review Decision';

  @override
  String get dupPrimaryPrompt => 'Primary Incident (if confirming duplicate):';

  @override
  String get dupReasonLabel => 'Review Reason *';

  @override
  String get dupReasonHint => 'Enter justification (3–500 characters)';

  @override
  String get dupReasonLengthError =>
      'Reason must be between 3 and 500 characters.';

  @override
  String get dupInternalNotesLabel => 'Internal Notes (optional)';

  @override
  String get dupSubmitting => 'Submitting...';

  @override
  String get dupConfirmButton => 'Confirm Duplicate';

  @override
  String get dupDismissButton => 'Dismiss (Separate)';

  @override
  String dupCompletedHeading(String status) {
    return 'Review Completed ($status)';
  }

  @override
  String dupOutcomePrimary(String id) {
    return 'Primary Incident: $id';
  }

  @override
  String dupOutcomeDuplicate(String id) {
    return 'Duplicate Incident: $id';
  }

  @override
  String dupOutcomeReviewedBy(String actor, String role) {
    return 'Reviewed By: $actor ($role)';
  }

  @override
  String dupOutcomeReviewedAt(String time) {
    return 'Reviewed At: $time';
  }

  @override
  String dupOutcomeReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get gisMapTitle => 'Municipal GIS Operations Map';

  @override
  String get gisRefreshMapTooltip => 'Refresh Map';

  @override
  String get gisDemoBanner =>
      'DEMO MODE: Read-only map. Historical non-demo hotspots are disabled in Demo Mode.';

  @override
  String get gisHotspotsUnavailable =>
      'Historical hotspots unavailable right now.';

  @override
  String get gisAggregationDefaultNote =>
      'Aggregated from verified/resolved non-demo historical incidents only; does not represent a flood-risk prediction.';

  @override
  String gisLoadMapError(String error) {
    return 'Unable to load map incidents: $error';
  }

  @override
  String get gisInspectTriageButton => 'Inspect & Triage Incident';

  @override
  String gisHotspotTitle(String id) {
    return 'Historical Incident Hotspot ($id)';
  }

  @override
  String gisHotspotStats(int count, int meters) {
    return 'Verified/Resolved Incidents: $count (Grid: ${meters}m)';
  }

  @override
  String get gisHotspotCategories => 'Categories:';

  @override
  String get gisHotspotSeverities => 'Severities:';

  @override
  String gisFilterStatus(String value) {
    return 'Status: $value';
  }

  @override
  String gisFilterCategory(String value) {
    return 'Cat: $value';
  }

  @override
  String gisFilterSeverity(String value) {
    return 'Sev: $value';
  }

  @override
  String get gisFilterHotspots => 'Hotspots';

  @override
  String gisFilterMinCount(int count) {
    return 'Min: $count';
  }

  @override
  String get gisFilterReset => 'Reset';

  @override
  String get gisEmptyViewport =>
      'No incidents or hotspots match the current viewport and filters.';

  @override
  String gisLiveIncidentsCount(int count) {
    return 'Live Incidents: $count';
  }

  @override
  String gisHotspotCellsCount(int count) {
    return 'Historical Hotspot Cells: $count';
  }

  @override
  String get munDetailTriageTitle => 'Incident Triage';

  @override
  String get munDetailVerifiedSuccess => 'Incident verified successfully.';

  @override
  String get munDetailVerificationFailed => 'Verification Failed';

  @override
  String munDetailAssignedSuccess(String team) {
    return 'Assigned to $team successfully.';
  }

  @override
  String get munDetailAssignmentFailed => 'Assignment Failed';

  @override
  String get munDetailReassignTitle => 'Reassign Field Crew';

  @override
  String munDetailReassignTarget(String team) {
    return 'Reassigning ticket to: $team';
  }

  @override
  String get munDetailMandatoryReason => 'Mandatory Operational Reason:';

  @override
  String get munDetailReassignHint => 'e.g. Traffic delay, closer proximity...';

  @override
  String get munDetailReassignAction => 'Reassign';

  @override
  String munDetailReassignedSuccess(String team) {
    return 'Reassigned to $team.';
  }

  @override
  String get munDetailReassignmentFailed => 'Reassignment Failed';

  @override
  String get munDetailUnassignTitle => 'Remove Crew Assignment';

  @override
  String get munDetailUnassignWarning =>
      'This will remove the current crew and revert the status to VERIFIED.';

  @override
  String get munDetailUnassignHint =>
      'e.g. Crew called off, emergency elsewhere...';

  @override
  String get munDetailUnassignAction => 'Unassign';

  @override
  String get munDetailUnassignedSuccess => 'Crew assignment removed.';

  @override
  String get munDetailUnassignmentFailed => 'Unassignment Failed';

  @override
  String get munDetailRejectTitle => 'Reject Incident Report';

  @override
  String get munDetailRejectWarning =>
      'Rejection marks this ticket invalid or out-of-scope and is finalized.';

  @override
  String get munDetailRejectReasonLabel => 'Mandatory Rejection Reason:';

  @override
  String get munDetailRejectHint =>
      'e.g. Duplicate report, false alarm, private drain...';

  @override
  String get munDetailRejectConfirm => 'Confirm Rejection';

  @override
  String get munDetailRejectedSuccess => 'Incident rejected.';

  @override
  String get munDetailRejectionFailed => 'Rejection Failed';

  @override
  String get munDetailWorkflowSaved =>
      'Ticket workflow updates saved successfully.';

  @override
  String get munDetailWorkflowFailed => 'Workflow Update Failed';

  @override
  String get munDetailNoPhotos =>
      'No photographic evidence attached to this incident.';

  @override
  String munDetailTerminalBanner(String status) {
    return 'TERMINAL STATE: $status';
  }

  @override
  String get munDetailTerminalResolvedDesc =>
      'This incident has been fully resolved and closed. Further triage transitions and field assignments are locked.';

  @override
  String munDetailTerminalRejectedDesc(String reason) {
    return 'This incident was rejected. Rejection Reason: $reason';
  }

  @override
  String get munDetailNoReasonRecorded => 'No reason recorded.';

  @override
  String get munDetailActionsHeading => 'MUNICIPAL TRIAGE & ACTIONS';

  @override
  String get munDetailVerificationHeading => 'INCIDENT VERIFICATION';

  @override
  String get munDetailVerificationDesc =>
      'Confirm this citizen report represents a valid municipal drainage hazard before assigning field crews.';

  @override
  String get munDetailVerifyButton => 'VERIFY INCIDENT TICKET';

  @override
  String munDetailVerifiedAt(String time) {
    return 'Verified at $time';
  }

  @override
  String get munDetailAssignmentHeading => 'FIELD CREW ASSIGNMENT';

  @override
  String get munDetailCrewDemoNotice =>
      'Notice: Registered field response crews are demonstration units for operational modeling.';

  @override
  String munDetailAssignedCrew(String team) {
    return 'Assigned Crew: $team';
  }

  @override
  String get munDetailSelectTargetCrew => 'Select Target Crew';

  @override
  String get munDetailReassignCrewBtn => 'Reassign Crew';

  @override
  String get munDetailUnassignCrewBtn => 'Unassign Crew';

  @override
  String get munDetailSelectCrewHint => 'Select authoritative field crew...';

  @override
  String get munDetailSelectCrewPlaceholder => '-- Select Crew --';

  @override
  String get munDetailAssignCrewBtn => 'ASSIGN SELECTED CREW';

  @override
  String get munDetailLifecycleHeading => 'LIFECYCLE STATUS TRANSITION';

  @override
  String get munDetailStateMachineHelper =>
      'State machine: REPORTED ➔ VERIFIED ➔ ASSIGNED ➔ INVESTIGATING ➔ RESOLVED';

  @override
  String munDetailStatusCurrent(String status) {
    return '$status (Current)';
  }

  @override
  String munDetailStatusTransition(String status) {
    return '→ Transition to $status';
  }

  @override
  String get munDetailDispatchNotesHeading =>
      'MUNICIPAL DISPATCH & INVESTIGATION NOTES';

  @override
  String get munDetailDispatchNotesHint =>
      'Log equipment dispatched, suction pump deployment, on-site findings, or resolution summary...';

  @override
  String get munDetailSaving => 'SAVING...';

  @override
  String get munDetailSaveUpdates => 'SAVE UPDATES';

  @override
  String get munDetailRejectBtn => 'REJECT';

  @override
  String get munDetailInternalNotesHeading => 'INTERNAL STAFF NOTES';

  @override
  String get munDetailConfidentialBadge => 'CONFIDENTIAL STAFF ONLY';

  @override
  String get munDetailAuditHeading => 'OPERATIONAL AUDIT TRAIL';

  @override
  String get munDetailRefreshAuditTooltip => 'Refresh Audit Trail';

  @override
  String get munDetailNoAudits => 'No audit records found for this incident.';

  @override
  String munDetailAuditActor(String actor, String role) {
    return 'Actor: $actor ($role)';
  }

  @override
  String munDetailAuditReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get munDetailSimulatedBanner =>
      'SIMULATED DEMO INCIDENT: Pre-seeded demonstration record. Coordinates and reports do not represent a genuine physical event.';

  @override
  String munDetailReportedByMeta(
      String reporter, String source, String timestamp) {
    return 'Reported by $reporter ($source) • $timestamp';
  }

  @override
  String get munDetailHazardDetailsHeading => 'HAZARD REPORT DETAILS';

  @override
  String munDetailLocationLabel(String location) {
    return 'Location: $location';
  }

  @override
  String munDetailPhotosAttachedCount(int count) {
    return '$count attached';
  }

  @override
  String get workerLogoutTitle => 'Confirm Worker Logout';

  @override
  String get workerLogoutConfirm =>
      'Are you sure you want to end your field crew session?';

  @override
  String get workerConsoleTitle => 'Worker Field Console';

  @override
  String get workerRefreshTasksTooltip => 'Refresh tasks';

  @override
  String get workerNoCrewAssigned => 'No Crew Assigned (Individual Access)';

  @override
  String get workerFieldCrewBadge => 'FIELD CREW';

  @override
  String get workerCachedBadge => 'Cached';

  @override
  String get workerQueueButton => 'Queue';

  @override
  String workerSyncSummaryLine(String lastSync, int ops, int photos) {
    return 'Last sync: $lastSync • Pending: $ops ops, $photos photos';
  }

  @override
  String workerSyncConflictsSuffix(int count) {
    return ' • Conflicts: $count';
  }

  @override
  String get workerKpiMyTasks => 'My Tasks';

  @override
  String get workerKpiInvestigating => 'Investigating';

  @override
  String get workerKpiResolved => 'Resolved';

  @override
  String workerFilterMyCrew(int count) {
    return 'MY CREW ($count)';
  }

  @override
  String get workerFilterAllActive => 'ALL ACTIVE';

  @override
  String get workerEmptyMyCrewTitle => 'No Tasks Assigned Yet';

  @override
  String get workerEmptyAllActiveTitle => 'No Active Drainage Incidents';

  @override
  String workerEmptyMyCrewWithTeamDesc(String team) {
    return 'Your crew ($team) has no pending tasks assigned at this moment.';
  }

  @override
  String get workerEmptyMyCrewNoTeamDesc =>
      'No tasks are currently assigned to your worker account.';

  @override
  String get workerEmptyAllActiveDesc =>
      'All reported drainage incidents have been resolved.';

  @override
  String workerTaskTitle(String id) {
    return 'Task $id';
  }

  @override
  String get workerRefreshIncidentTooltip => 'Refresh incident';

  @override
  String get workerNoIncidentData => 'No incident data available.';

  @override
  String get workerErrorSessionExpired =>
      'Session expired or unauthorized. Please sign in again.';

  @override
  String get workerErrorAccessDenied =>
      'Access denied: you do not have permission to access or update this incident.';

  @override
  String get workerErrorStatusConflict =>
      'Status conflict: this incident was updated elsewhere. Refreshing latest state.';

  @override
  String workerErrorNotFound(String id) {
    return 'Incident $id could not be found.';
  }

  @override
  String get workerSavedLocallyPendingSync => 'Saved locally — Pending Sync';

  @override
  String workerUnableToSaveOffline(String error) {
    return 'Unable to save offline update: $error';
  }

  @override
  String workerStatusUpdatedSnack(String status) {
    return 'Incident status updated to $status.';
  }

  @override
  String workerStatusUpdatedRefreshWarning(String status) {
    return 'Status updated to $status, but latest incident details could not be refreshed.';
  }

  @override
  String workerCoordsCopiedSnack(String coords) {
    return 'Coordinates \"$coords\" copied to clipboard.';
  }

  @override
  String get workerNoMapAppSnack =>
      'No map or browser application available to open directions.';

  @override
  String workerMaxPhotosReached(int max) {
    return 'Maximum of $max photos per incident reached.';
  }

  @override
  String workerUnsupportedImageType(String mimeType) {
    return 'Unsupported image type \"$mimeType\". Allowed types: JPEG, PNG, WebP.';
  }

  @override
  String get workerEmptyImageError => 'Selected image is empty.';

  @override
  String workerImageExceedsLimit(String filename) {
    return 'Image \"$filename\" exceeds the 5 MB per-file limit.';
  }

  @override
  String workerUnableToSelectImage(String error) {
    return 'Unable to select image: $error';
  }

  @override
  String get workerEvidenceSavedLocallySnack =>
      'Evidence saved locally — Pending Sync (not yet uploaded).';

  @override
  String workerUnableToSaveEvidence(String error) {
    return 'Unable to save evidence locally: $error';
  }

  @override
  String get workerEvidenceUploadedSnack =>
      'Evidence photos uploaded successfully.';

  @override
  String get workerUploadAccessDenied =>
      'Access denied: you may only upload evidence for incidents assigned to you.';

  @override
  String workerUploadFailed(String error) {
    return 'Upload failed: $error';
  }

  @override
  String get workerAssignmentRemovedTitle => 'Assignment Removed';

  @override
  String get workerAssignmentRemovedShort =>
      'This incident is no longer assigned to you or your crew.';

  @override
  String get workerAssignmentRemovedLong =>
      'This incident is no longer assigned to you or your crew. Field controls are disabled.';

  @override
  String get workerUploadEvidenceTitle => 'Upload Field Evidence';

  @override
  String get workerUploadDemoReadOnly =>
      'Demo Mode is read-only. Uploading field evidence requires an authenticated DRAIN-X worker account.';

  @override
  String workerUploadDisabledTerminal(String status) {
    return 'Evidence uploads are disabled because this incident is $status.';
  }

  @override
  String workerUploadEvidenceSlots(int slots) {
    return 'Upload Field Evidence ($slots slot(s) remaining)';
  }

  @override
  String get workerCapturePhoto => 'Capture Photo';

  @override
  String get workerChooseFromGallery => 'Choose from Gallery';

  @override
  String workerUploadingPhotosProgress(int count) {
    return 'Uploading $count evidence photo(s)...';
  }

  @override
  String get workerRetryUpload => 'Retry Upload';

  @override
  String get workerUploading => 'Uploading...';

  @override
  String workerUploadEvidenceCount(int count) {
    return 'Upload Evidence ($count)';
  }

  @override
  String workerEvidencePhotoNumber(int index) {
    return 'Evidence Photo #$index';
  }

  @override
  String get workerDemoReadOnlyTitle => 'Demo Mode — Read-Only';

  @override
  String get workerDemoReadOnlyMessage =>
      'Live incident updates require an authenticated DRAIN-X worker account. Demo Mode is read-only.';

  @override
  String get workerFieldActionTitle => 'Field Action';

  @override
  String get workerStartInvestigationDesc =>
      'Begin on-site inspection and update status to INVESTIGATING.';

  @override
  String get workerUpdating => 'Updating...';

  @override
  String get workerStartInvestigationBtn => 'Start Investigation';

  @override
  String get workerReturnToAssignedDesc =>
      'Investigation is active. Return to ASSIGNED if handing back to queue.';

  @override
  String get workerReturnToAssignedBtn => 'Return to Assigned';

  @override
  String workerReadOnlyIncidentTitle(String status) {
    return 'Read-Only Incident ($status)';
  }

  @override
  String workerReadOnlyIncidentDesc(String status) {
    return 'This incident is $status and is immutable. No further field status changes are permitted.';
  }

  @override
  String get workerVerifiedAwaitingTitle => 'Verified — Awaiting Assignment';

  @override
  String get workerVerifiedAwaitingDesc =>
      'This incident is verified by municipal triage. Field status actions become available once assigned.';

  @override
  String workerStatusTitle(String status) {
    return 'Status: $status';
  }

  @override
  String get workerNoTransitionAvailable =>
      'No field worker status transition is available for this status.';

  @override
  String get workerCachedSnapshotTitle => 'Cached — Offline Snapshot';

  @override
  String workerCachedSnapshotWithTime(String time) {
    return 'Showing locally cached data from $time. Changes will queue for sync.';
  }

  @override
  String get workerCachedSnapshotFallback =>
      'Showing locally cached incident data.';

  @override
  String get workerPendingSyncTapHint =>
      'Tap to inspect queued updates, conflicts, or retry.';

  @override
  String get workerIncidentDescriptionTitle => 'Incident Description';

  @override
  String get workerLocationCoordsTitle => 'Location & Coordinates';

  @override
  String get workerCopyCoordsTooltip => 'Copy coordinates';

  @override
  String get workerOpenDirections => 'Open Directions';

  @override
  String get workerAssignmentTimelineTitle => 'Assignment & Timeline';

  @override
  String get workerAssignedCrewLabel => 'Assigned Crew';

  @override
  String get workerUnassigned => 'Unassigned';

  @override
  String get workerTeamIdLabel => 'Team ID';

  @override
  String get workerAssignmentTypeLabel => 'Assignment Type';

  @override
  String get workerReportedLabel => 'Reported';

  @override
  String get workerLastUpdatedLabel => 'Last Updated';

  @override
  String workerIncidentPhotosTitle(int count) {
    return 'Incident Photos ($count)';
  }
}
