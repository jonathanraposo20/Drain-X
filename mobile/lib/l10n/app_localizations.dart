import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_kok.dart';
import 'app_localizations_mr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
    Locale('kok'),
    Locale('mr')
  ];

  /// Application brand name
  ///
  /// In en, this message translates to:
  /// **'DRAIN-X'**
  String get appName;

  /// Generic welcome heading
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get welcome;

  /// Cancel action button label
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Save action button label
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// Retry action button label
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// Generic loading indicator message
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// Generic error title or label
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// Generic success title or label
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get success;

  /// Settings label
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// Language selection label
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// Display name for English
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Display name for Konkani in Devanagari script
  ///
  /// In en, this message translates to:
  /// **'कोंकणी'**
  String get languageKonkani;

  /// Display name for Hindi
  ///
  /// In en, this message translates to:
  /// **'हिन्दी'**
  String get languageHindi;

  /// Display name for Marathi
  ///
  /// In en, this message translates to:
  /// **'मराठी'**
  String get languageMarathi;

  /// No description provided for @statusReported.
  ///
  /// In en, this message translates to:
  /// **'Reported'**
  String get statusReported;

  /// No description provided for @statusVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get statusVerified;

  /// No description provided for @statusAssigned.
  ///
  /// In en, this message translates to:
  /// **'Assigned'**
  String get statusAssigned;

  /// No description provided for @statusInvestigating.
  ///
  /// In en, this message translates to:
  /// **'Investigating'**
  String get statusInvestigating;

  /// No description provided for @statusResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get statusResolved;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get statusRejected;

  /// No description provided for @severityCritical.
  ///
  /// In en, this message translates to:
  /// **'Critical'**
  String get severityCritical;

  /// No description provided for @severityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get severityHigh;

  /// No description provided for @severityMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get severityMedium;

  /// No description provided for @severityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get severityLow;

  /// No description provided for @categoryDrainBlockage.
  ///
  /// In en, this message translates to:
  /// **'Drain Blockage'**
  String get categoryDrainBlockage;

  /// No description provided for @categoryFlooding.
  ///
  /// In en, this message translates to:
  /// **'Urban Flooding'**
  String get categoryFlooding;

  /// No description provided for @categoryWaterContamination.
  ///
  /// In en, this message translates to:
  /// **'Water Contamination'**
  String get categoryWaterContamination;

  /// No description provided for @categoryInfrastructureDamage.
  ///
  /// In en, this message translates to:
  /// **'Infrastructure Damage'**
  String get categoryInfrastructureDamage;

  /// No description provided for @categoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get categoryOther;

  /// No description provided for @syncStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending Sync'**
  String get syncStatusPending;

  /// No description provided for @syncStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'Syncing'**
  String get syncStatusInProgress;

  /// No description provided for @syncStatusSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get syncStatusSynced;

  /// No description provided for @syncStatusConflict.
  ///
  /// In en, this message translates to:
  /// **'Conflict'**
  String get syncStatusConflict;

  /// No description provided for @syncStatusAuthRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign-in Required'**
  String get syncStatusAuthRequired;

  /// No description provided for @syncStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get syncStatusFailed;

  /// No description provided for @alertSeverityCritical.
  ///
  /// In en, this message translates to:
  /// **'CRITICAL'**
  String get alertSeverityCritical;

  /// No description provided for @alertSeverityHigh.
  ///
  /// In en, this message translates to:
  /// **'HIGH'**
  String get alertSeverityHigh;

  /// No description provided for @alertSeverityWarning.
  ///
  /// In en, this message translates to:
  /// **'WARNING'**
  String get alertSeverityWarning;

  /// No description provided for @alertSeverityInfo.
  ///
  /// In en, this message translates to:
  /// **'INFO'**
  String get alertSeverityInfo;

  /// No description provided for @alertStatusActive.
  ///
  /// In en, this message translates to:
  /// **'ACTIVE'**
  String get alertStatusActive;

  /// No description provided for @alertStatusResolved.
  ///
  /// In en, this message translates to:
  /// **'RESOLVED'**
  String get alertStatusResolved;

  /// No description provided for @alertUnknownSection.
  ///
  /// In en, this message translates to:
  /// **'UNKNOWN SECTION'**
  String get alertUnknownSection;

  /// No description provided for @alertSystemTitle.
  ///
  /// In en, this message translates to:
  /// **'SYSTEM ALERT'**
  String get alertSystemTitle;

  /// No description provided for @alertIssuedAt.
  ///
  /// In en, this message translates to:
  /// **'Issued {time}'**
  String alertIssuedAt(String time);

  /// No description provided for @alertIssuedAndResolvedAt.
  ///
  /// In en, this message translates to:
  /// **'Issued {issuedTime} • Resolved {resolvedTime}'**
  String alertIssuedAndResolvedAt(String issuedTime, String resolvedTime);

  /// No description provided for @alertResolving.
  ///
  /// In en, this message translates to:
  /// **'Resolving...'**
  String get alertResolving;

  /// No description provided for @alertResolve.
  ///
  /// In en, this message translates to:
  /// **'Resolve'**
  String get alertResolve;

  /// No description provided for @sourceDemoSeed.
  ///
  /// In en, this message translates to:
  /// **'DEMO SEED'**
  String get sourceDemoSeed;

  /// No description provided for @sourceSensor.
  ///
  /// In en, this message translates to:
  /// **'SENSOR'**
  String get sourceSensor;

  /// No description provided for @sourceCitizen.
  ///
  /// In en, this message translates to:
  /// **'CITIZEN'**
  String get sourceCitizen;

  /// No description provided for @locationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Location unavailable'**
  String get locationUnavailable;

  /// No description provided for @locationDemoSuffix.
  ///
  /// In en, this message translates to:
  /// **'{coords} (Simulated)'**
  String locationDemoSuffix(String coords);

  /// No description provided for @syncQueueTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline Sync Queue'**
  String get syncQueueTitle;

  /// No description provided for @syncQueueIncidentTitle.
  ///
  /// In en, this message translates to:
  /// **'Pending Sync ({incidentId})'**
  String syncQueueIncidentTitle(String incidentId);

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync Now'**
  String get syncNow;

  /// No description provided for @syncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing'**
  String get syncing;

  /// No description provided for @syncOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get syncOnline;

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get syncOffline;

  /// No description provided for @syncNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get syncNever;

  /// No description provided for @syncSummaryLine.
  ///
  /// In en, this message translates to:
  /// **'{network} • Last Synced: {lastSync} • Pending: {ops} ops, {photos} photos'**
  String syncSummaryLine(String network, String lastSync, int ops, int photos);

  /// No description provided for @syncQueueEmpty.
  ///
  /// In en, this message translates to:
  /// **'All queued worker updates and evidence photos are synced.'**
  String get syncQueueEmpty;

  /// No description provided for @syncOpStatusUpdate.
  ///
  /// In en, this message translates to:
  /// **'Status Update'**
  String get syncOpStatusUpdate;

  /// No description provided for @syncOpEvidenceUpload.
  ///
  /// In en, this message translates to:
  /// **'Evidence Upload'**
  String get syncOpEvidenceUpload;

  /// No description provided for @syncFilesAwaiting.
  ///
  /// In en, this message translates to:
  /// **'Files awaiting upload: {files}'**
  String syncFilesAwaiting(String files);

  /// No description provided for @syncRetryAfterSignIn.
  ///
  /// In en, this message translates to:
  /// **'Retry After Sign In'**
  String get syncRetryAfterSignIn;

  /// No description provided for @mapLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading map…'**
  String get mapLoading;

  /// No description provided for @mapTilesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Map tiles unavailable'**
  String get mapTilesUnavailable;

  /// No description provided for @mapAttribution.
  ///
  /// In en, this message translates to:
  /// **'© OpenStreetMap'**
  String get mapAttribution;

  /// No description provided for @validatorDescriptionRequired.
  ///
  /// In en, this message translates to:
  /// **'Description is required'**
  String get validatorDescriptionRequired;

  /// No description provided for @validatorDescriptionMinLength.
  ///
  /// In en, this message translates to:
  /// **'Description must be at least 3 characters long'**
  String get validatorDescriptionMinLength;

  /// No description provided for @validatorDescriptionMaxLength.
  ///
  /// In en, this message translates to:
  /// **'Description cannot exceed 1000 characters'**
  String get validatorDescriptionMaxLength;

  /// No description provided for @validatorLatitudeRequired.
  ///
  /// In en, this message translates to:
  /// **'Latitude is required'**
  String get validatorLatitudeRequired;

  /// No description provided for @validatorLongitudeRequired.
  ///
  /// In en, this message translates to:
  /// **'Longitude is required'**
  String get validatorLongitudeRequired;

  /// No description provided for @validatorInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Must be a valid number'**
  String get validatorInvalidNumber;

  /// No description provided for @validatorLatitudeRange.
  ///
  /// In en, this message translates to:
  /// **'Latitude must be between -90 and 90'**
  String get validatorLatitudeRange;

  /// No description provided for @validatorLongitudeRange.
  ///
  /// In en, this message translates to:
  /// **'Longitude must be between -180 and 180'**
  String get validatorLongitudeRange;

  /// No description provided for @validatorFullNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your full name'**
  String get validatorFullNameRequired;

  /// No description provided for @validatorFullNameMinLength.
  ///
  /// In en, this message translates to:
  /// **'Full name must be at least 2 characters'**
  String get validatorFullNameMinLength;

  /// No description provided for @validatorEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address'**
  String get validatorEmailRequired;

  /// No description provided for @validatorEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get validatorEmailInvalid;

  /// No description provided for @validatorPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get validatorPasswordRequired;

  /// No description provided for @validatorPasswordMinLength.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters'**
  String get validatorPasswordMinLength;

  /// No description provided for @validatorConfirmPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Confirm your password'**
  String get validatorConfirmPasswordRequired;

  /// No description provided for @validatorPasswordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get validatorPasswordsDoNotMatch;

  /// No description provided for @locationGpsDisabled.
  ///
  /// In en, this message translates to:
  /// **'Device location services (GPS) are currently disabled. Please enable location services in device settings.'**
  String get locationGpsDisabled;

  /// No description provided for @locationPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission was denied. You may enter coordinates manually or retry.'**
  String get locationPermissionDenied;

  /// No description provided for @locationPermissionDeniedForever.
  ///
  /// In en, this message translates to:
  /// **'Location permission is permanently denied in system settings. Please enable permission in App Settings or enter coordinates manually.'**
  String get locationPermissionDeniedForever;

  /// No description provided for @locationTimeout.
  ///
  /// In en, this message translates to:
  /// **'GPS acquisition timed out waiting for satellite fix. Please retry or enter coordinates manually.'**
  String get locationTimeout;

  /// No description provided for @locationFailed.
  ///
  /// In en, this message translates to:
  /// **'Location acquisition failed: {details}'**
  String locationFailed(String details);

  /// No description provided for @welcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Integrated Urban Flood Intelligence'**
  String get welcomeSubtitle;

  /// No description provided for @welcomeDescription.
  ///
  /// In en, this message translates to:
  /// **'Citizen early-warning reporting & municipal field operations platform for coastal urban drainage management.'**
  String get welcomeDescription;

  /// No description provided for @welcomeSettingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Configure Backend API URL'**
  String get welcomeSettingsTooltip;

  /// No description provided for @welcomeApiDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'DRAIN-X API Configuration'**
  String get welcomeApiDialogTitle;

  /// No description provided for @welcomeApiDialogHint.
  ///
  /// In en, this message translates to:
  /// **'Set FastAPI backend address reachable from this device:'**
  String get welcomeApiDialogHint;

  /// No description provided for @welcomeApiBaseUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'Base URL'**
  String get welcomeApiBaseUrlLabel;

  /// No description provided for @welcomeApiPresetsLabel.
  ///
  /// In en, this message translates to:
  /// **'Presets:'**
  String get welcomeApiPresetsLabel;

  /// No description provided for @welcomeApiUrlSet.
  ///
  /// In en, this message translates to:
  /// **'API Base URL set to: {url}'**
  String welcomeApiUrlSet(String url);

  /// No description provided for @welcomeActiveSession.
  ///
  /// In en, this message translates to:
  /// **'Active: {name}'**
  String welcomeActiveSession(String name);

  /// No description provided for @welcomeResume.
  ///
  /// In en, this message translates to:
  /// **'RESUME'**
  String get welcomeResume;

  /// No description provided for @welcomeLogoutTooltip.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get welcomeLogoutTooltip;

  /// No description provided for @welcomeSignInAccount.
  ///
  /// In en, this message translates to:
  /// **'Sign in with DRAIN-X account'**
  String get welcomeSignInAccount;

  /// No description provided for @welcomeApiTarget.
  ///
  /// In en, this message translates to:
  /// **'API Target: {url}'**
  String welcomeApiTarget(String url);

  /// No description provided for @portalCitizenTitle.
  ///
  /// In en, this message translates to:
  /// **'CITIZEN PORTAL'**
  String get portalCitizenTitle;

  /// No description provided for @portalCitizenDesc.
  ///
  /// In en, this message translates to:
  /// **'Report drainage blockage, waterlogging & track municipal resolution.'**
  String get portalCitizenDesc;

  /// No description provided for @portalMunicipalTitle.
  ///
  /// In en, this message translates to:
  /// **'MUNICIPAL OPERATIONS'**
  String get portalMunicipalTitle;

  /// No description provided for @portalMunicipalDesc.
  ///
  /// In en, this message translates to:
  /// **'Field crew triage, work-order dispatch & incident lifecycle management.'**
  String get portalMunicipalDesc;

  /// No description provided for @portalWorkerTitle.
  ///
  /// In en, this message translates to:
  /// **'FIELD WORKER PORTAL'**
  String get portalWorkerTitle;

  /// No description provided for @portalWorkerDesc.
  ///
  /// In en, this message translates to:
  /// **'Drainage maintenance crew, task triage, observation logs & site evidence.'**
  String get portalWorkerDesc;

  /// No description provided for @roleCitizen.
  ///
  /// In en, this message translates to:
  /// **'Citizen Reporter'**
  String get roleCitizen;

  /// No description provided for @roleMunicipality.
  ///
  /// In en, this message translates to:
  /// **'Municipal Officer'**
  String get roleMunicipality;

  /// No description provided for @roleFieldWorker.
  ///
  /// In en, this message translates to:
  /// **'Field Worker'**
  String get roleFieldWorker;

  /// No description provided for @roleGuest.
  ///
  /// In en, this message translates to:
  /// **'Unauthenticated / Guest'**
  String get roleGuest;

  /// No description provided for @rolePrivileged.
  ///
  /// In en, this message translates to:
  /// **'Privileged Role'**
  String get rolePrivileged;

  /// No description provided for @signInAppBarTitle.
  ///
  /// In en, this message translates to:
  /// **'DRAIN-X Account Sign In'**
  String get signInAppBarTitle;

  /// No description provided for @signInHeading.
  ///
  /// In en, this message translates to:
  /// **'Sign in to DRAIN-X'**
  String get signInHeading;

  /// No description provided for @signInSubheading.
  ///
  /// In en, this message translates to:
  /// **'Use your registered account. Your access level is assigned securely by the server.'**
  String get signInSubheading;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @forgotPasswordLink.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPasswordLink;

  /// No description provided for @signingIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get signingIn;

  /// No description provided for @signInButton.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInButton;

  /// No description provided for @openingGoogle.
  ///
  /// In en, this message translates to:
  /// **'Opening Google…'**
  String get openingGoogle;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @createCitizenAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Citizen Account'**
  String get createCitizenAccount;

  /// No description provided for @demoAccessNote.
  ///
  /// In en, this message translates to:
  /// **'Demo access is still available from the Citizen, Municipality and Worker portals.'**
  String get demoAccessNote;

  /// No description provided for @signInFailedGeneric.
  ///
  /// In en, this message translates to:
  /// **'Unable to sign in. Please try again.'**
  String get signInFailedGeneric;

  /// No description provided for @googleSignInBrowserPrompt.
  ///
  /// In en, this message translates to:
  /// **'Complete Google sign-in in your browser to return to DRAIN-X.'**
  String get googleSignInBrowserPrompt;

  /// No description provided for @googleSignInCancelled.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in was cancelled.'**
  String get googleSignInCancelled;

  /// No description provided for @googleSignInFailedGeneric.
  ///
  /// In en, this message translates to:
  /// **'Unable to start Google sign-in. Please try again.'**
  String get googleSignInFailedGeneric;

  /// No description provided for @registerAppBarTitle.
  ///
  /// In en, this message translates to:
  /// **'Citizen Registration'**
  String get registerAppBarTitle;

  /// No description provided for @registerHeading.
  ///
  /// In en, this message translates to:
  /// **'Create Citizen Account'**
  String get registerHeading;

  /// No description provided for @registerSubheading.
  ///
  /// In en, this message translates to:
  /// **'Register to report drainage issues and track real-time flood alerts.'**
  String get registerSubheading;

  /// No description provided for @fullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullNameLabel;

  /// No description provided for @passwordHelperMin8.
  ///
  /// In en, this message translates to:
  /// **'Minimum 8 characters'**
  String get passwordHelperMin8;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPasswordLabel;

  /// No description provided for @showConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Show confirm password'**
  String get showConfirmPassword;

  /// No description provided for @hideConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Hide confirm password'**
  String get hideConfirmPassword;

  /// No description provided for @creatingAccount.
  ///
  /// In en, this message translates to:
  /// **'Creating account…'**
  String get creatingAccount;

  /// No description provided for @alreadyHaveAccountSignIn.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get alreadyHaveAccountSignIn;

  /// No description provided for @registerFailedGeneric.
  ///
  /// In en, this message translates to:
  /// **'Unable to create account. Please try again.'**
  String get registerFailedGeneric;

  /// No description provided for @verifyEmailHeading.
  ///
  /// In en, this message translates to:
  /// **'Verify your email address'**
  String get verifyEmailHeading;

  /// No description provided for @verifyEmailSentTo.
  ///
  /// In en, this message translates to:
  /// **'A verification link has been requested for:'**
  String get verifyEmailSentTo;

  /// No description provided for @verifyEmailInstructions.
  ///
  /// In en, this message translates to:
  /// **'Open the verification link on this device to activate your citizen account, then sign in.'**
  String get verifyEmailInstructions;

  /// No description provided for @resendVerificationSuccess.
  ///
  /// In en, this message translates to:
  /// **'Verification email resend request accepted. Please check your inbox and spam folder.'**
  String get resendVerificationSuccess;

  /// No description provided for @resendVerificationFailedGeneric.
  ///
  /// In en, this message translates to:
  /// **'Unable to process resend request right now. Please try again.'**
  String get resendVerificationFailedGeneric;

  /// No description provided for @requestingResend.
  ///
  /// In en, this message translates to:
  /// **'Requesting resend…'**
  String get requestingResend;

  /// No description provided for @resendAvailableIn.
  ///
  /// In en, this message translates to:
  /// **'Resend available in {seconds}s'**
  String resendAvailableIn(int seconds);

  /// No description provided for @resendVerificationButton.
  ///
  /// In en, this message translates to:
  /// **'Resend verification email'**
  String get resendVerificationButton;

  /// No description provided for @backToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to Sign In'**
  String get backToSignIn;

  /// No description provided for @resetPasswordAppBarTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get resetPasswordAppBarTitle;

  /// No description provided for @resetPasswordHeading.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password?'**
  String get resetPasswordHeading;

  /// No description provided for @resetPasswordSubheading.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address to request a password reset link.'**
  String get resetPasswordSubheading;

  /// No description provided for @resetPasswordSubmittedNotice.
  ///
  /// In en, this message translates to:
  /// **'If an account exists for that email address, a password reset link has been requested. Please check your inbox.'**
  String get resetPasswordSubmittedNotice;

  /// No description provided for @sendingRequest.
  ///
  /// In en, this message translates to:
  /// **'Sending request…'**
  String get sendingRequest;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send Reset Link'**
  String get sendResetLink;

  /// No description provided for @resetPasswordFailedGeneric.
  ///
  /// In en, this message translates to:
  /// **'Unable to process password reset right now. Please try again.'**
  String get resetPasswordFailedGeneric;

  /// No description provided for @accessDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Access Denied'**
  String get accessDeniedTitle;

  /// No description provided for @roleAuthRequiredHeading.
  ///
  /// In en, this message translates to:
  /// **'Role-Based Authorization Required'**
  String get roleAuthRequiredHeading;

  /// No description provided for @yourActiveRoleLabel.
  ///
  /// In en, this message translates to:
  /// **'Your Active Role:'**
  String get yourActiveRoleLabel;

  /// No description provided for @requiredRoleLabel.
  ///
  /// In en, this message translates to:
  /// **'Required Role:'**
  String get requiredRoleLabel;

  /// No description provided for @antiPrivilegeEscalationNotice.
  ///
  /// In en, this message translates to:
  /// **'Anti-Privilege Escalation Notice:\nClient-side role spoofing and unauthorized parameter manipulation are rejected by backend security policies.'**
  String get antiPrivilegeEscalationNotice;

  /// No description provided for @returnToWelcomePortal.
  ///
  /// In en, this message translates to:
  /// **'RETURN TO WELCOME PORTAL'**
  String get returnToWelcomePortal;

  /// No description provided for @citizenDemoAppBarTitle.
  ///
  /// In en, this message translates to:
  /// **'Citizen Demo Login'**
  String get citizenDemoAppBarTitle;

  /// No description provided for @citizenDemoHeading.
  ///
  /// In en, this message translates to:
  /// **'Citizen Reporting Identity'**
  String get citizenDemoHeading;

  /// No description provided for @citizenDemoSubheading.
  ///
  /// In en, this message translates to:
  /// **'Select a demo persona for competition testing'**
  String get citizenDemoSubheading;

  /// No description provided for @citizenDemoNotice.
  ///
  /// In en, this message translates to:
  /// **'COMPETITION MVP NOTICE: Real user registration is deferred to production rollout. In demo mode, reports submitted are stored in memory and broadcasted live to the GIS map and Municipal Operations.'**
  String get citizenDemoNotice;

  /// No description provided for @predefinedDemoIdentities.
  ///
  /// In en, this message translates to:
  /// **'PREDEFINED DEMONSTRATION IDENTITIES'**
  String get predefinedDemoIdentities;

  /// No description provided for @customReporterName.
  ///
  /// In en, this message translates to:
  /// **'Custom Reporter Name'**
  String get customReporterName;

  /// No description provided for @yourNameOrHandleLabel.
  ///
  /// In en, this message translates to:
  /// **'Your Name or Resident Handle'**
  String get yourNameOrHandleLabel;

  /// No description provided for @yourNameOrHandleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Maria Fernandes'**
  String get yourNameOrHandleHint;

  /// No description provided for @enterCitizenPortal.
  ///
  /// In en, this message translates to:
  /// **'ENTER CITIZEN PORTAL'**
  String get enterCitizenPortal;

  /// No description provided for @citizenAnonymous.
  ///
  /// In en, this message translates to:
  /// **'Citizen Anonymous'**
  String get citizenAnonymous;

  /// No description provided for @municipalDemoAppBarTitle.
  ///
  /// In en, this message translates to:
  /// **'Municipal Demo Login'**
  String get municipalDemoAppBarTitle;

  /// No description provided for @municipalDemoHeading.
  ///
  /// In en, this message translates to:
  /// **'Municipal Field Console'**
  String get municipalDemoHeading;

  /// No description provided for @municipalDemoSubheading.
  ///
  /// In en, this message translates to:
  /// **'City Drainage Works & Dispatch Operations'**
  String get municipalDemoSubheading;

  /// No description provided for @municipalDemoNotice.
  ///
  /// In en, this message translates to:
  /// **'DEMO MODE: Password authentication is disabled for evaluation. Selecting an officer role grants triage and ticket lifecycle transition authorization.'**
  String get municipalDemoNotice;

  /// No description provided for @municipalIdentityHeading.
  ///
  /// In en, this message translates to:
  /// **'FIELD OPERATOR / SUPERVISOR IDENTITY'**
  String get municipalIdentityHeading;

  /// No description provided for @enterMunicipalOperations.
  ///
  /// In en, this message translates to:
  /// **'ENTER MUNICIPAL OPERATIONS'**
  String get enterMunicipalOperations;

  /// No description provided for @workerDemoAppBarTitle.
  ///
  /// In en, this message translates to:
  /// **'Field Worker Demo Login'**
  String get workerDemoAppBarTitle;

  /// No description provided for @workerDemoHeading.
  ///
  /// In en, this message translates to:
  /// **'Field Maintenance Crew Console'**
  String get workerDemoHeading;

  /// No description provided for @workerDemoSubheading.
  ///
  /// In en, this message translates to:
  /// **'On-ground Drainage Triage & Evidence Dispatch'**
  String get workerDemoSubheading;

  /// No description provided for @workerDemoNotice.
  ///
  /// In en, this message translates to:
  /// **'DEMO MODE: Password authentication is disabled for evaluation. Selecting a field crew identity associates investigation logs, status transitions, and photo evidence with that unit.'**
  String get workerDemoNotice;

  /// No description provided for @workerIdentityHeading.
  ///
  /// In en, this message translates to:
  /// **'FIELD CREW / TECHNICIAN IDENTITY'**
  String get workerIdentityHeading;

  /// No description provided for @enterWorkerConsole.
  ///
  /// In en, this message translates to:
  /// **'ENTER WORKER CONSOLE'**
  String get enterWorkerConsole;

  /// No description provided for @categoryDrainOverflow.
  ///
  /// In en, this message translates to:
  /// **'Drain Overflow'**
  String get categoryDrainOverflow;

  /// No description provided for @categoryWaterlogging.
  ///
  /// In en, this message translates to:
  /// **'Street Waterlogging'**
  String get categoryWaterlogging;

  /// No description provided for @categoryManholeDamage.
  ///
  /// In en, this message translates to:
  /// **'Manhole Lid Damage'**
  String get categoryManholeDamage;

  /// No description provided for @categoryOtherDrainage.
  ///
  /// In en, this message translates to:
  /// **'Other Drainage Issue'**
  String get categoryOtherDrainage;

  /// No description provided for @categoryDescDrainBlockage.
  ///
  /// In en, this message translates to:
  /// **'Culvert, grate, or pipe blocked with debris or silt'**
  String get categoryDescDrainBlockage;

  /// No description provided for @categoryDescFlooding.
  ///
  /// In en, this message translates to:
  /// **'Severe standing water over roadways or properties'**
  String get categoryDescFlooding;

  /// No description provided for @categoryDescWaterlogging.
  ///
  /// In en, this message translates to:
  /// **'Localized ponding water with sluggish runoff'**
  String get categoryDescWaterlogging;

  /// No description provided for @categoryDescDrainOverflow.
  ///
  /// In en, this message translates to:
  /// **'Stormwater surcharging and overflowing ditch banks'**
  String get categoryDescDrainOverflow;

  /// No description provided for @categoryDescManholeDamage.
  ///
  /// In en, this message translates to:
  /// **'Broken, displaced, or missing manhole cover hazard'**
  String get categoryDescManholeDamage;

  /// No description provided for @categoryDescInfrastructureDamage.
  ///
  /// In en, this message translates to:
  /// **'Collapsed channel wall, broken culvert, or eroded bank'**
  String get categoryDescInfrastructureDamage;

  /// No description provided for @categoryDescOther.
  ///
  /// In en, this message translates to:
  /// **'Miscellaneous stormwater or urban drainage defect'**
  String get categoryDescOther;

  /// No description provided for @severitySubtitleLow.
  ///
  /// In en, this message translates to:
  /// **'Minor pooling, no immediate vehicle or pedestrian obstruction'**
  String get severitySubtitleLow;

  /// No description provided for @severitySubtitleMedium.
  ///
  /// In en, this message translates to:
  /// **'Sluggish drainage, curb-level water or visible grate block'**
  String get severitySubtitleMedium;

  /// No description provided for @severitySubtitleHigh.
  ///
  /// In en, this message translates to:
  /// **'Significant water depth, traffic impediment or lane closure'**
  String get severitySubtitleHigh;

  /// No description provided for @severitySubtitleCritical.
  ///
  /// In en, this message translates to:
  /// **'Submerged roadways, missing manhole or structural hazard'**
  String get severitySubtitleCritical;

  /// No description provided for @citizenPortalTitle.
  ///
  /// In en, this message translates to:
  /// **'DRAIN-X Citizen Portal'**
  String get citizenPortalTitle;

  /// No description provided for @citizenAlertsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Flood Alerts & Advisories'**
  String get citizenAlertsTooltip;

  /// No description provided for @citizenRefreshReportsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh Reports'**
  String get citizenRefreshReportsTooltip;

  /// No description provided for @citizenReportHazardFab.
  ///
  /// In en, this message translates to:
  /// **'Report Hazard'**
  String get citizenReportHazardFab;

  /// No description provided for @citizenWelcomeUser.
  ///
  /// In en, this message translates to:
  /// **'Welcome, {name}'**
  String citizenWelcomeUser(String name);

  /// No description provided for @citizenDefaultRoleLabel.
  ///
  /// In en, this message translates to:
  /// **'Citizen'**
  String get citizenDefaultRoleLabel;

  /// No description provided for @citizenBasinSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Panaji Municipal Basin • Citizen Flood Sentinel'**
  String get citizenBasinSubtitle;

  /// No description provided for @citizenLiveSentinelBadge.
  ///
  /// In en, this message translates to:
  /// **'LIVE SENTINEL'**
  String get citizenLiveSentinelBadge;

  /// No description provided for @citizenKpiActiveHazards.
  ///
  /// In en, this message translates to:
  /// **'ACTIVE HAZARDS'**
  String get citizenKpiActiveHazards;

  /// No description provided for @citizenKpiCrewAssigned.
  ///
  /// In en, this message translates to:
  /// **'CREW ASSIGNED'**
  String get citizenKpiCrewAssigned;

  /// No description provided for @citizenKpiResolved.
  ///
  /// In en, this message translates to:
  /// **'RESOLVED'**
  String get citizenKpiResolved;

  /// No description provided for @citizenSyncWarningCached.
  ///
  /// In en, this message translates to:
  /// **'Sync warning: {error}. Showing cached data.'**
  String citizenSyncWarningCached(String error);

  /// No description provided for @citizenSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by ID (INC-XXXX) or description...'**
  String get citizenSearchHint;

  /// No description provided for @citizenFilterAllReports.
  ///
  /// In en, this message translates to:
  /// **'All Reports'**
  String get citizenFilterAllReports;

  /// No description provided for @citizenFilterAllReportsCount.
  ///
  /// In en, this message translates to:
  /// **'All Reports ({count})'**
  String citizenFilterAllReportsCount(int count);

  /// No description provided for @citizenFilterActiveHazards.
  ///
  /// In en, this message translates to:
  /// **'Active Hazards'**
  String get citizenFilterActiveHazards;

  /// No description provided for @citizenFilterActiveHazardsCount.
  ///
  /// In en, this message translates to:
  /// **'Active Hazards ({count})'**
  String citizenFilterActiveHazardsCount(int count);

  /// No description provided for @citizenFilterResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get citizenFilterResolved;

  /// No description provided for @citizenFilterResolvedCount.
  ///
  /// In en, this message translates to:
  /// **'Resolved ({count})'**
  String citizenFilterResolvedCount(int count);

  /// No description provided for @citizenFilterMySubmissions.
  ///
  /// In en, this message translates to:
  /// **'My Submissions'**
  String get citizenFilterMySubmissions;

  /// No description provided for @citizenFeedHeader.
  ///
  /// In en, this message translates to:
  /// **'INCIDENT LOG & FEED'**
  String get citizenFeedHeader;

  /// No description provided for @citizenFeedShownCount.
  ///
  /// In en, this message translates to:
  /// **'{count} shown'**
  String citizenFeedShownCount(int count);

  /// No description provided for @citizenRetryConnection.
  ///
  /// In en, this message translates to:
  /// **'Retry Connection'**
  String get citizenRetryConnection;

  /// No description provided for @citizenEmptySearchTitle.
  ///
  /// In en, this message translates to:
  /// **'No Matching Reports'**
  String get citizenEmptySearchTitle;

  /// No description provided for @citizenEmptySearchDesc.
  ///
  /// In en, this message translates to:
  /// **'No drainage hazard reports match \"{query}\". Check your incident reference ID or search term.'**
  String citizenEmptySearchDesc(String query);

  /// No description provided for @citizenEmptyAnonTitle.
  ///
  /// In en, this message translates to:
  /// **'Anonymous Reports Are Unlinked'**
  String get citizenEmptyAnonTitle;

  /// No description provided for @citizenEmptyAnonDesc.
  ///
  /// In en, this message translates to:
  /// **'To protect civic privacy, anonymous incident reports are not attached to a personal account. If you submitted an anonymous report, please search for its tracking reference (e.g. INC-XXXXXXXX) in the search bar above.'**
  String get citizenEmptyAnonDesc;

  /// No description provided for @citizenEmptyMineTitle.
  ///
  /// In en, this message translates to:
  /// **'No Submissions Found'**
  String get citizenEmptyMineTitle;

  /// No description provided for @citizenEmptyMineDesc.
  ///
  /// In en, this message translates to:
  /// **'You have not submitted any incidents under the name \"{name}\". You can report a new drainage hazard using the button below.'**
  String citizenEmptyMineDesc(String name);

  /// No description provided for @citizenEmptyActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'No Active Hazards'**
  String get citizenEmptyActiveTitle;

  /// No description provided for @citizenEmptyActiveDesc.
  ///
  /// In en, this message translates to:
  /// **'There are currently no active drainage blockage or flood hazard incidents reported in the basin.'**
  String get citizenEmptyActiveDesc;

  /// No description provided for @citizenEmptyResolvedTitle.
  ///
  /// In en, this message translates to:
  /// **'No Resolved Incidents'**
  String get citizenEmptyResolvedTitle;

  /// No description provided for @citizenEmptyResolvedDesc.
  ///
  /// In en, this message translates to:
  /// **'No incidents have been marked as resolved yet in this reporting cycle.'**
  String get citizenEmptyResolvedDesc;

  /// No description provided for @citizenEmptyAllTitle.
  ///
  /// In en, this message translates to:
  /// **'No Incidents in System'**
  String get citizenEmptyAllTitle;

  /// No description provided for @citizenEmptyAllDesc.
  ///
  /// In en, this message translates to:
  /// **'All municipal drainage conduits and culverts are operating within normal capacity.'**
  String get citizenEmptyAllDesc;

  /// No description provided for @citizenLogoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Citizen Logout'**
  String get citizenLogoutTitle;

  /// No description provided for @citizenLogoutContent.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to end your active reporting session?'**
  String get citizenLogoutContent;

  /// No description provided for @citizenLogoutButton.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get citizenLogoutButton;

  /// No description provided for @citizenAlertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Flood Alerts & Advisories'**
  String get citizenAlertsTitle;

  /// No description provided for @citizenAlertsRefreshTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh Alerts'**
  String get citizenAlertsRefreshTooltip;

  /// No description provided for @citizenAlertsActiveChip.
  ///
  /// In en, this message translates to:
  /// **'Active Alerts'**
  String get citizenAlertsActiveChip;

  /// No description provided for @citizenAlertsAllChip.
  ///
  /// In en, this message translates to:
  /// **'All Alerts'**
  String get citizenAlertsAllChip;

  /// No description provided for @citizenAlertsLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to Load Alerts'**
  String get citizenAlertsLoadErrorTitle;

  /// No description provided for @citizenAlertsEmptyActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'No Active Alerts'**
  String get citizenAlertsEmptyActiveTitle;

  /// No description provided for @citizenAlertsEmptyActiveDesc.
  ///
  /// In en, this message translates to:
  /// **'There are currently no active drainage or flood advisories.'**
  String get citizenAlertsEmptyActiveDesc;

  /// No description provided for @citizenAlertsEmptyAllTitle.
  ///
  /// In en, this message translates to:
  /// **'No Alerts Recorded'**
  String get citizenAlertsEmptyAllTitle;

  /// No description provided for @citizenAlertsEmptyAllDesc.
  ///
  /// In en, this message translates to:
  /// **'No system alerts have been issued yet.'**
  String get citizenAlertsEmptyAllDesc;

  /// No description provided for @citizenReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Report Drainage Hazard'**
  String get citizenReportTitle;

  /// No description provided for @citizenReportSectionCategory.
  ///
  /// In en, this message translates to:
  /// **'1. SELECT HAZARD CATEGORY *'**
  String get citizenReportSectionCategory;

  /// No description provided for @citizenReportSectionSeverity.
  ///
  /// In en, this message translates to:
  /// **'2. PERCEIVED SEVERITY *'**
  String get citizenReportSectionSeverity;

  /// No description provided for @citizenReportSectionLocation.
  ///
  /// In en, this message translates to:
  /// **'3. INCIDENT LOCATION *'**
  String get citizenReportSectionLocation;

  /// No description provided for @citizenReportSectionObservations.
  ///
  /// In en, this message translates to:
  /// **'4. HAZARD OBSERVATIONS *'**
  String get citizenReportSectionObservations;

  /// No description provided for @citizenReportSectionPhotos.
  ///
  /// In en, this message translates to:
  /// **'5. PHOTO EVIDENCE'**
  String get citizenReportSectionPhotos;

  /// No description provided for @citizenReportLocationUnset.
  ///
  /// In en, this message translates to:
  /// **'No location set (Tap map, acquire GPS, or choose a preset)'**
  String get citizenReportLocationUnset;

  /// No description provided for @citizenReportMapPinSelected.
  ///
  /// In en, this message translates to:
  /// **'Map Pin Selected ({lat}°, {lng}°)'**
  String citizenReportMapPinSelected(String lat, String lng);

  /// No description provided for @citizenReportAcquiringGps.
  ///
  /// In en, this message translates to:
  /// **'Acquiring GPS fix from device sensors...'**
  String get citizenReportAcquiringGps;

  /// No description provided for @citizenReportGpsFixed.
  ///
  /// In en, this message translates to:
  /// **'Device GPS Fixed'**
  String get citizenReportGpsFixed;

  /// No description provided for @citizenReportGpsFixedAccuracy.
  ///
  /// In en, this message translates to:
  /// **'Device GPS Fixed (Accuracy: ±{meters}m)'**
  String citizenReportGpsFixedAccuracy(String meters);

  /// No description provided for @citizenReportGpsFailed.
  ///
  /// In en, this message translates to:
  /// **'GPS Acquisition Failed'**
  String get citizenReportGpsFailed;

  /// No description provided for @citizenReportEnableAction.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get citizenReportEnableAction;

  /// No description provided for @citizenReportAcquireGps.
  ///
  /// In en, this message translates to:
  /// **'Acquire GPS'**
  String get citizenReportAcquireGps;

  /// No description provided for @citizenReportMapTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap anywhere on the map to pin the exact incident location.'**
  String get citizenReportMapTapHint;

  /// No description provided for @citizenReportLatitudeLabel.
  ///
  /// In en, this message translates to:
  /// **'Latitude (°N)'**
  String get citizenReportLatitudeLabel;

  /// No description provided for @citizenReportLongitudeLabel.
  ///
  /// In en, this message translates to:
  /// **'Longitude (°E)'**
  String get citizenReportLongitudeLabel;

  /// No description provided for @citizenReportLandmarkLabel.
  ///
  /// In en, this message translates to:
  /// **'Optional Landmark / Cross Street'**
  String get citizenReportLandmarkLabel;

  /// No description provided for @citizenReportLandmarkHint.
  ///
  /// In en, this message translates to:
  /// **'Landmark reference (e.g. Near St. Inez Bridge, opposite bank)'**
  String get citizenReportLandmarkHint;

  /// No description provided for @citizenReportPresetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reference Location Presets (Panaji Basin Hotspots):'**
  String get citizenReportPresetsTitle;

  /// No description provided for @citizenReportPresetsDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Selecting a preset enters reference hotspot coordinates (not a live GPS reading).'**
  String get citizenReportPresetsDisclaimer;

  /// No description provided for @citizenReportPresetSelected.
  ///
  /// In en, this message translates to:
  /// **'Reference Preset: {name} (Manual Selection)'**
  String citizenReportPresetSelected(String name);

  /// No description provided for @citizenReportDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Describe the blockage, debris, estimated flood depth (e.g. 20cm), culvert status, or any imminent risk to homes or vehicles...'**
  String get citizenReportDescriptionHint;

  /// No description provided for @citizenReportPhotoLimitBadge.
  ///
  /// In en, this message translates to:
  /// **'{count}/3 photos (Max 5MB ea)'**
  String citizenReportPhotoLimitBadge(int count);

  /// No description provided for @citizenReportMaxPhotosError.
  ///
  /// In en, this message translates to:
  /// **'Maximum 3 photographic evidence files per incident permitted.'**
  String get citizenReportMaxPhotosError;

  /// No description provided for @citizenReportPhotoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Selected image exceeds 5 MB limit ({mb} MB). Please choose a smaller photo.'**
  String citizenReportPhotoTooLarge(String mb);

  /// No description provided for @citizenReportPhotoAttached.
  ///
  /// In en, this message translates to:
  /// **'Photo attached: {filename} ({kb} KB)'**
  String citizenReportPhotoAttached(String filename, String kb);

  /// No description provided for @citizenReportMediaAccessFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to access device camera/gallery: {error}'**
  String citizenReportMediaAccessFailed(String error);

  /// No description provided for @citizenReportCaptureCamera.
  ///
  /// In en, this message translates to:
  /// **'Capture Camera'**
  String get citizenReportCaptureCamera;

  /// No description provided for @citizenReportDeviceGallery.
  ///
  /// In en, this message translates to:
  /// **'Device Gallery'**
  String get citizenReportDeviceGallery;

  /// No description provided for @citizenReportPhotoKbMeta.
  ///
  /// In en, this message translates to:
  /// **'{kb} KB • {format}'**
  String citizenReportPhotoKbMeta(String kb, String format);

  /// No description provided for @citizenReportSubmitButton.
  ///
  /// In en, this message translates to:
  /// **'SUBMIT DRAINAGE REPORT'**
  String get citizenReportSubmitButton;

  /// No description provided for @citizenReportSubmitting.
  ///
  /// In en, this message translates to:
  /// **'Submitting report...'**
  String get citizenReportSubmitting;

  /// No description provided for @citizenReportRegisteringStatus.
  ///
  /// In en, this message translates to:
  /// **'Registering hazard report with DRAIN-X...'**
  String get citizenReportRegisteringStatus;

  /// No description provided for @citizenReportUploadingPhotosStatus.
  ///
  /// In en, this message translates to:
  /// **'Uploading {count} photographic evidence file(s)...'**
  String citizenReportUploadingPhotosStatus(int count);

  /// No description provided for @citizenReportRetryingPhotosStatus.
  ///
  /// In en, this message translates to:
  /// **'Retrying upload of {count} photo(s)...'**
  String citizenReportRetryingPhotosStatus(int count);

  /// No description provided for @citizenReportSubmissionFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Submission Failed'**
  String get citizenReportSubmissionFailedTitle;

  /// No description provided for @commonOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @citizenReportPhotoWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Report Registered with Photo Warning'**
  String get citizenReportPhotoWarningTitle;

  /// No description provided for @citizenReportPhotoWarningBody.
  ///
  /// In en, this message translates to:
  /// **'Your incident was successfully recorded as tracking ID {incidentId}, but uploading attached photos failed:'**
  String citizenReportPhotoWarningBody(String incidentId);

  /// No description provided for @citizenReportPhotoWarningReassurance.
  ///
  /// In en, this message translates to:
  /// **'You do NOT need to submit the report again. The municipal triage team can already view your report.'**
  String get citizenReportPhotoWarningReassurance;

  /// No description provided for @citizenReportReturnDashboard.
  ///
  /// In en, this message translates to:
  /// **'Return to Dashboard'**
  String get citizenReportReturnDashboard;

  /// No description provided for @citizenReportRetryPhotoUpload.
  ///
  /// In en, this message translates to:
  /// **'Retry Photo Upload'**
  String get citizenReportRetryPhotoUpload;

  /// No description provided for @citizenReportSuccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Incident Reported Successfully'**
  String get citizenReportSuccessTitle;

  /// No description provided for @citizenReportSuccessBody.
  ///
  /// In en, this message translates to:
  /// **'Your drainage hazard report has been recorded and queued for municipal triage and field response crew dispatch.'**
  String get citizenReportSuccessBody;

  /// No description provided for @citizenReportTrackingRefLabel.
  ///
  /// In en, this message translates to:
  /// **'Tracking Reference:'**
  String get citizenReportTrackingRefLabel;

  /// No description provided for @citizenReportCopyTrackingTooltip.
  ///
  /// In en, this message translates to:
  /// **'Copy Tracking ID'**
  String get citizenReportCopyTrackingTooltip;

  /// No description provided for @citizenReportTrackingCopied.
  ///
  /// In en, this message translates to:
  /// **'Tracking ID {incidentId} copied to clipboard.'**
  String citizenReportTrackingCopied(String incidentId);

  /// No description provided for @citizenReportSummaryCategory.
  ///
  /// In en, this message translates to:
  /// **'Category: {category}'**
  String citizenReportSummaryCategory(String category);

  /// No description provided for @citizenReportSummarySeverity.
  ///
  /// In en, this message translates to:
  /// **'Severity: {severity}'**
  String citizenReportSummarySeverity(String severity);

  /// No description provided for @citizenReportSummaryCoords.
  ///
  /// In en, this message translates to:
  /// **'Coordinates: {lat}° N, {lng}° E'**
  String citizenReportSummaryCoords(String lat, String lng);

  /// No description provided for @citizenReportSummaryEvidence.
  ///
  /// In en, this message translates to:
  /// **'Evidence: {count} photo(s) attached'**
  String citizenReportSummaryEvidence(int count);

  /// No description provided for @citizenReportAnonNotice.
  ///
  /// In en, this message translates to:
  /// **'Notice: Anonymous reports are not linked to a user account. Please retain your Tracking Reference to monitor resolution progress in the Citizen Portal. Unlinked reports will not automatically persist across device sessions.'**
  String get citizenReportAnonNotice;

  /// No description provided for @citizenReportDashboardButton.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get citizenReportDashboardButton;

  /// No description provided for @citizenReportViewTicketButton.
  ///
  /// In en, this message translates to:
  /// **'View Ticket'**
  String get citizenReportViewTicketButton;

  /// No description provided for @citizenReportDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard Unfinished Report?'**
  String get citizenReportDiscardTitle;

  /// No description provided for @citizenReportDiscardContent.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved report observations. Are you sure you want to abandon this report?'**
  String get citizenReportDiscardContent;

  /// No description provided for @citizenReportContinueEditing.
  ///
  /// In en, this message translates to:
  /// **'Continue Editing'**
  String get citizenReportContinueEditing;

  /// No description provided for @citizenReportDiscardButton.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get citizenReportDiscardButton;

  /// No description provided for @citizenDetailTicketTitle.
  ///
  /// In en, this message translates to:
  /// **'Ticket: {id}'**
  String citizenDetailTicketTitle(String id);

  /// No description provided for @citizenDetailFallbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Incident Details'**
  String get citizenDetailFallbackTitle;

  /// No description provided for @citizenDetailRefreshTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh Status'**
  String get citizenDetailRefreshTooltip;

  /// No description provided for @citizenDetailNotFound.
  ///
  /// In en, this message translates to:
  /// **'Incident not found'**
  String get citizenDetailNotFound;

  /// No description provided for @citizenDetailCoordsCopied.
  ///
  /// In en, this message translates to:
  /// **'Coordinates \"{coords}\" copied to clipboard.'**
  String citizenDetailCoordsCopied(String coords);

  /// No description provided for @citizenDetailPhotoDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Evidence Photo #{number}'**
  String citizenDetailPhotoDialogTitle(int number);

  /// No description provided for @citizenDetailPhotoSource.
  ///
  /// In en, this message translates to:
  /// **'Source: {path}'**
  String citizenDetailPhotoSource(String path);

  /// No description provided for @citizenDetailRejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'STATUS: REJECTED BY SUPERVISOR'**
  String get citizenDetailRejectedTitle;

  /// No description provided for @citizenDetailRejectedDesc.
  ///
  /// In en, this message translates to:
  /// **'This report was reviewed by municipal triage and determined to be out of scope or invalid.'**
  String get citizenDetailRejectedDesc;

  /// No description provided for @citizenDetailLifecycleTitle.
  ///
  /// In en, this message translates to:
  /// **'MUNICIPAL WORKFLOW LIFECYCLE'**
  String get citizenDetailLifecycleTitle;

  /// No description provided for @citizenDetailStageLabel.
  ///
  /// In en, this message translates to:
  /// **'Stage: {stage}'**
  String citizenDetailStageLabel(String stage);

  /// No description provided for @citizenDetailReportedByAt.
  ///
  /// In en, this message translates to:
  /// **'Reported by {reporter} • {timestamp}'**
  String citizenDetailReportedByAt(String reporter, String timestamp);

  /// No description provided for @citizenDetailObservationsTitle.
  ///
  /// In en, this message translates to:
  /// **'CITIZEN OBSERVATIONS'**
  String get citizenDetailObservationsTitle;

  /// No description provided for @citizenDetailCopyCoords.
  ///
  /// In en, this message translates to:
  /// **'Copy Coords'**
  String get citizenDetailCopyCoords;

  /// No description provided for @citizenDetailEvidenceTitle.
  ///
  /// In en, this message translates to:
  /// **'PHOTOGRAPHIC EVIDENCE'**
  String get citizenDetailEvidenceTitle;

  /// No description provided for @citizenDetailImageCount.
  ///
  /// In en, this message translates to:
  /// **'{count} image(s)'**
  String citizenDetailImageCount(int count);

  /// No description provided for @citizenDetailNoPhotos.
  ///
  /// In en, this message translates to:
  /// **'No photographic evidence attached to this report.'**
  String get citizenDetailNoPhotos;

  /// No description provided for @citizenDetailMunicipalResponseTitle.
  ///
  /// In en, this message translates to:
  /// **'MUNICIPAL FIELD RESPONSE'**
  String get citizenDetailMunicipalResponseTitle;

  /// No description provided for @citizenDetailAssignedCrewLabel.
  ///
  /// In en, this message translates to:
  /// **'Assigned Response Crew:'**
  String get citizenDetailAssignedCrewLabel;

  /// No description provided for @citizenDetailAwaitingCrew.
  ///
  /// In en, this message translates to:
  /// **'Awaiting municipal crew assignment'**
  String get citizenDetailAwaitingCrew;

  /// No description provided for @citizenDetailDispatchNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Municipal Dispatch Notes:'**
  String get citizenDetailDispatchNotesLabel;

  /// No description provided for @citizenDetailNoNotes.
  ///
  /// In en, this message translates to:
  /// **'No municipal notes logged yet.'**
  String get citizenDetailNoNotes;

  /// No description provided for @municipalOperationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Municipal Operations'**
  String get municipalOperationsTitle;

  /// No description provided for @municipalGisMapTooltip.
  ///
  /// In en, this message translates to:
  /// **'GIS Operations Map'**
  String get municipalGisMapTooltip;

  /// No description provided for @municipalDuplicateQueueTooltip.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Review Queue'**
  String get municipalDuplicateQueueTooltip;

  /// No description provided for @municipalManageAlertsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Manage System Alerts'**
  String get municipalManageAlertsTooltip;

  /// No description provided for @municipalRefreshQueueTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh Queue'**
  String get municipalRefreshQueueTooltip;

  /// No description provided for @municipalPanajiBasinBadge.
  ///
  /// In en, this message translates to:
  /// **'PANAJI BASIN'**
  String get municipalPanajiBasinBadge;

  /// No description provided for @municipalKpiTotalTickets.
  ///
  /// In en, this message translates to:
  /// **'Total Tickets'**
  String get municipalKpiTotalTickets;

  /// No description provided for @municipalKpiActiveOpen.
  ///
  /// In en, this message translates to:
  /// **'Active Open'**
  String get municipalKpiActiveOpen;

  /// No description provided for @municipalKpiCriticalHigh.
  ///
  /// In en, this message translates to:
  /// **'Critical/High'**
  String get municipalKpiCriticalHigh;

  /// No description provided for @municipalKpiCrewsDispatched.
  ///
  /// In en, this message translates to:
  /// **'Crews Dispatched'**
  String get municipalKpiCrewsDispatched;

  /// No description provided for @municipalKpiResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get municipalKpiResolved;

  /// No description provided for @municipalGenuineCount.
  ///
  /// In en, this message translates to:
  /// **'Genuine: {count}'**
  String municipalGenuineCount(int count);

  /// No description provided for @municipalDemoSeedsCount.
  ///
  /// In en, this message translates to:
  /// **'Demo Seeds: {count}'**
  String municipalDemoSeedsCount(int count);

  /// No description provided for @municipalSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search ticket ID, description, crew...'**
  String get municipalSearchHint;

  /// No description provided for @municipalFilterAll.
  ///
  /// In en, this message translates to:
  /// **'ALL'**
  String get municipalFilterAll;

  /// No description provided for @municipalFilterAllSeverities.
  ///
  /// In en, this message translates to:
  /// **'ALL SEVERITIES'**
  String get municipalFilterAllSeverities;

  /// No description provided for @municipalFilterAllSources.
  ///
  /// In en, this message translates to:
  /// **'ALL SOURCES'**
  String get municipalFilterAllSources;

  /// No description provided for @municipalFilterDemoSeeds.
  ///
  /// In en, this message translates to:
  /// **'DEMO SEEDS'**
  String get municipalFilterDemoSeeds;

  /// No description provided for @municipalQueueHeader.
  ///
  /// In en, this message translates to:
  /// **'FIELD INCIDENT QUEUE'**
  String get municipalQueueHeader;

  /// No description provided for @municipalSessionExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Session Expired (HTTP 401)'**
  String get municipalSessionExpiredTitle;

  /// No description provided for @municipalSessionExpiredBody.
  ///
  /// In en, this message translates to:
  /// **'Your authentication token has expired. Please re-authenticate.'**
  String get municipalSessionExpiredBody;

  /// No description provided for @municipalReturnToLogin.
  ///
  /// In en, this message translates to:
  /// **'Return to Login'**
  String get municipalReturnToLogin;

  /// No description provided for @municipalAccessRestrictedTitle.
  ///
  /// In en, this message translates to:
  /// **'Municipal Access Restricted (HTTP 403)'**
  String get municipalAccessRestrictedTitle;

  /// No description provided for @municipalAccessRestrictedBody.
  ///
  /// In en, this message translates to:
  /// **'This operations queue requires municipal officer or administrator credentials. Citizen and field worker roles are denied through server-side validation.'**
  String get municipalAccessRestrictedBody;

  /// No description provided for @municipalNoMatchingTickets.
  ///
  /// In en, this message translates to:
  /// **'No Matching Tickets'**
  String get municipalNoMatchingTickets;

  /// No description provided for @municipalNoMatchingTicketsDesc.
  ///
  /// In en, this message translates to:
  /// **'No municipal incidents found matching the specified filters.'**
  String get municipalNoMatchingTicketsDesc;

  /// No description provided for @municipalAlertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Municipal Alerts Management'**
  String get municipalAlertsTitle;

  /// No description provided for @municipalCreateAlert.
  ///
  /// In en, this message translates to:
  /// **'Create Alert'**
  String get municipalCreateAlert;

  /// No description provided for @municipalAlertsDemoBanner.
  ///
  /// In en, this message translates to:
  /// **'Demo Mode is read-only. Creating or resolving alerts requires an authenticated municipal account.'**
  String get municipalAlertsDemoBanner;

  /// No description provided for @municipalAlertsDemoSnack.
  ///
  /// In en, this message translates to:
  /// **'Live alert creation and resolution require an authenticated DRAIN-X municipal account. Demo Mode is read-only.'**
  String get municipalAlertsDemoSnack;

  /// No description provided for @municipalAlertIssuedSnack.
  ///
  /// In en, this message translates to:
  /// **'Alert {type} issued for {section}.'**
  String municipalAlertIssuedSnack(String type, String section);

  /// No description provided for @municipalResolveAlertTitle.
  ///
  /// In en, this message translates to:
  /// **'Resolve Alert'**
  String get municipalResolveAlertTitle;

  /// No description provided for @municipalResolveAlertConfirm.
  ///
  /// In en, this message translates to:
  /// **'Mark {type} ({section}) as resolved?'**
  String municipalResolveAlertConfirm(String type, String section);

  /// No description provided for @municipalAlertResolvedSnack.
  ///
  /// In en, this message translates to:
  /// **'Alert {type} resolved.'**
  String municipalAlertResolvedSnack(String type);

  /// No description provided for @municipalPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Permission denied: municipal or admin authorization required.'**
  String get municipalPermissionDenied;

  /// No description provided for @municipalResolveAlertFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to resolve alert: {error}'**
  String municipalResolveAlertFailed(String error);

  /// No description provided for @municipalAlertsSummary.
  ///
  /// In en, this message translates to:
  /// **'Shown: {total} • Active: {active} • High/Critical: {highCritical}'**
  String municipalAlertsSummary(int total, int active, int highCritical);

  /// No description provided for @municipalAlertsEmptyActiveDesc.
  ///
  /// In en, this message translates to:
  /// **'All system alerts are currently resolved.'**
  String get municipalAlertsEmptyActiveDesc;

  /// No description provided for @municipalAlertsEmptyAllDesc.
  ///
  /// In en, this message translates to:
  /// **'Use Create Alert to issue a new system advisory.'**
  String get municipalAlertsEmptyAllDesc;

  /// No description provided for @municipalIssueAlertTitle.
  ///
  /// In en, this message translates to:
  /// **'Issue System Alert'**
  String get municipalIssueAlertTitle;

  /// No description provided for @municipalSectionIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Section ID *'**
  String get municipalSectionIdLabel;

  /// No description provided for @municipalSectionIdHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. SEC_INFLOW'**
  String get municipalSectionIdHint;

  /// No description provided for @municipalSectionIdRequired.
  ///
  /// In en, this message translates to:
  /// **'Section ID is required.'**
  String get municipalSectionIdRequired;

  /// No description provided for @municipalAlertTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Alert Type *'**
  String get municipalAlertTypeLabel;

  /// No description provided for @municipalAlertTypeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. HIGH_SURGE'**
  String get municipalAlertTypeHint;

  /// No description provided for @municipalAlertTypeLength.
  ///
  /// In en, this message translates to:
  /// **'Alert type must be 2 to 64 characters.'**
  String get municipalAlertTypeLength;

  /// No description provided for @municipalSeverityRequiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Severity *'**
  String get municipalSeverityRequiredLabel;

  /// No description provided for @municipalAlertMessageLabel.
  ///
  /// In en, this message translates to:
  /// **'Message *'**
  String get municipalAlertMessageLabel;

  /// No description provided for @municipalAlertMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Describe the drainage condition or advisory'**
  String get municipalAlertMessageHint;

  /// No description provided for @municipalAlertMessageRequired.
  ///
  /// In en, this message translates to:
  /// **'Alert message is required.'**
  String get municipalAlertMessageRequired;

  /// No description provided for @municipalContextDataLabel.
  ///
  /// In en, this message translates to:
  /// **'Context Data JSON (optional)'**
  String get municipalContextDataLabel;

  /// No description provided for @municipalContextDataObjectError.
  ///
  /// In en, this message translates to:
  /// **'Context data must be a JSON object.'**
  String get municipalContextDataObjectError;

  /// No description provided for @municipalContextDataInvalidJson.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid JSON object.'**
  String get municipalContextDataInvalidJson;

  /// No description provided for @municipalCreatingAlert.
  ///
  /// In en, this message translates to:
  /// **'Creating...'**
  String get municipalCreatingAlert;

  /// No description provided for @dupQueueTitle.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Review Queue'**
  String get dupQueueTitle;

  /// No description provided for @dupQueueCountsSummary.
  ///
  /// In en, this message translates to:
  /// **'Suspected: {suspected} • Confirmed: {confirmed} • Dismissed: {dismissed}'**
  String dupQueueCountsSummary(int suspected, int confirmed, int dismissed);

  /// No description provided for @dupStatusSuspected.
  ///
  /// In en, this message translates to:
  /// **'SUSPECTED'**
  String get dupStatusSuspected;

  /// No description provided for @dupStatusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'CONFIRMED'**
  String get dupStatusConfirmed;

  /// No description provided for @dupStatusDismissed.
  ///
  /// In en, this message translates to:
  /// **'DISMISSED'**
  String get dupStatusDismissed;

  /// No description provided for @dupPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get dupPrevious;

  /// No description provided for @dupNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get dupNext;

  /// No description provided for @dupPageRange.
  ///
  /// In en, this message translates to:
  /// **'{start}–{end} of {total}'**
  String dupPageRange(int start, int end, int total);

  /// No description provided for @dupPageEmpty.
  ///
  /// In en, this message translates to:
  /// **'0 of {total}'**
  String dupPageEmpty(int total);

  /// No description provided for @dupLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to Load Duplicate Queue'**
  String get dupLoadErrorTitle;

  /// No description provided for @dupEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Duplicate Candidates'**
  String get dupEmptyTitle;

  /// No description provided for @dupEmptySuspectedDesc.
  ///
  /// In en, this message translates to:
  /// **'There are no suspected duplicate pairs awaiting review.'**
  String get dupEmptySuspectedDesc;

  /// No description provided for @dupEmptyFilteredDesc.
  ///
  /// In en, this message translates to:
  /// **'No duplicate links match the {status} filter.'**
  String dupEmptyFilteredDesc(String status);

  /// No description provided for @dupDistanceTimeApart.
  ///
  /// In en, this message translates to:
  /// **'{meters}m • {time} apart'**
  String dupDistanceTimeApart(String meters, String time);

  /// No description provided for @dupSummaryPhotos.
  ///
  /// In en, this message translates to:
  /// **'{time} • {count} photo(s)'**
  String dupSummaryPhotos(String time, int count);

  /// No description provided for @dupReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review {linkId}'**
  String dupReviewTitle(String linkId);

  /// No description provided for @dupPhotoRestricted.
  ///
  /// In en, this message translates to:
  /// **'Photo evidence restricted for this incident.'**
  String get dupPhotoRestricted;

  /// No description provided for @dupPhotoLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load photo evidence.'**
  String get dupPhotoLoadError;

  /// No description provided for @dupReviewDemoSnack.
  ///
  /// In en, this message translates to:
  /// **'Demo Mode is read-only. Reviewing duplicates requires an authenticated municipal account.'**
  String get dupReviewDemoSnack;

  /// No description provided for @dupReviewDemoBanner.
  ///
  /// In en, this message translates to:
  /// **'Demo Mode is read-only. Confirming or dismissing duplicates requires an authenticated municipal account.'**
  String get dupReviewDemoBanner;

  /// No description provided for @dupConfirmDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Duplicate Link'**
  String get dupConfirmDialogTitle;

  /// No description provided for @dupDismissDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Dismiss Duplicate Link'**
  String get dupDismissDialogTitle;

  /// No description provided for @dupConfirmDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Confirm that {lowId} and {highId} are duplicates with {primaryId} as primary?'**
  String dupConfirmDialogBody(String lowId, String highId, String primaryId);

  /// No description provided for @dupDismissDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Mark {lowId} and {highId} as separate incidents?'**
  String dupDismissDialogBody(String lowId, String highId);

  /// No description provided for @dupConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get dupConfirmAction;

  /// No description provided for @dupDismissAction.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dupDismissAction;

  /// No description provided for @dupConflictReloaded.
  ///
  /// In en, this message translates to:
  /// **'This duplicate link changed or was already reviewed. Reloaded latest state.'**
  String get dupConflictReloaded;

  /// No description provided for @dupIncidentALabel.
  ///
  /// In en, this message translates to:
  /// **'Incident A (Low ID)'**
  String get dupIncidentALabel;

  /// No description provided for @dupIncidentBLabel.
  ///
  /// In en, this message translates to:
  /// **'Incident B (High ID)'**
  String get dupIncidentBLabel;

  /// No description provided for @dupHeaderStatus.
  ///
  /// In en, this message translates to:
  /// **'Status: {status}'**
  String dupHeaderStatus(String status);

  /// No description provided for @dupHeaderConfidence.
  ///
  /// In en, this message translates to:
  /// **'Confidence: {band} ({percent}%)'**
  String dupHeaderConfidence(String band, int percent);

  /// No description provided for @dupHeaderDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance: {meters}m'**
  String dupHeaderDistance(String meters);

  /// No description provided for @dupHeaderTimeDelta.
  ///
  /// In en, this message translates to:
  /// **'Time Delta: {seconds}s'**
  String dupHeaderTimeDelta(int seconds);

  /// No description provided for @dupHeaderVersion.
  ///
  /// In en, this message translates to:
  /// **'Version: v{version}'**
  String dupHeaderVersion(int version);

  /// No description provided for @dupHeaderReasons.
  ///
  /// In en, this message translates to:
  /// **'Reasons: {reasons}'**
  String dupHeaderReasons(String reasons);

  /// No description provided for @dupSummaryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Incident summary unavailable.'**
  String get dupSummaryUnavailable;

  /// No description provided for @dupCardSource.
  ///
  /// In en, this message translates to:
  /// **'Source: {source}'**
  String dupCardSource(String source);

  /// No description provided for @dupCardCoordinates.
  ///
  /// In en, this message translates to:
  /// **'Coordinates: {lat}, {lng}'**
  String dupCardCoordinates(String lat, String lng);

  /// No description provided for @dupCardCreated.
  ///
  /// In en, this message translates to:
  /// **'Created: {time}'**
  String dupCardCreated(String time);

  /// No description provided for @dupCardUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated: {time}'**
  String dupCardUpdated(String time);

  /// No description provided for @dupCardPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos: {count}'**
  String dupCardPhotos(int count);

  /// No description provided for @dupDecisionHeading.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Review Decision'**
  String get dupDecisionHeading;

  /// No description provided for @dupPrimaryPrompt.
  ///
  /// In en, this message translates to:
  /// **'Primary Incident (if confirming duplicate):'**
  String get dupPrimaryPrompt;

  /// No description provided for @dupReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Review Reason *'**
  String get dupReasonLabel;

  /// No description provided for @dupReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Enter justification (3–500 characters)'**
  String get dupReasonHint;

  /// No description provided for @dupReasonLengthError.
  ///
  /// In en, this message translates to:
  /// **'Reason must be between 3 and 500 characters.'**
  String get dupReasonLengthError;

  /// No description provided for @dupInternalNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Internal Notes (optional)'**
  String get dupInternalNotesLabel;

  /// No description provided for @dupSubmitting.
  ///
  /// In en, this message translates to:
  /// **'Submitting...'**
  String get dupSubmitting;

  /// No description provided for @dupConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Confirm Duplicate'**
  String get dupConfirmButton;

  /// No description provided for @dupDismissButton.
  ///
  /// In en, this message translates to:
  /// **'Dismiss (Separate)'**
  String get dupDismissButton;

  /// No description provided for @dupCompletedHeading.
  ///
  /// In en, this message translates to:
  /// **'Review Completed ({status})'**
  String dupCompletedHeading(String status);

  /// No description provided for @dupOutcomePrimary.
  ///
  /// In en, this message translates to:
  /// **'Primary Incident: {id}'**
  String dupOutcomePrimary(String id);

  /// No description provided for @dupOutcomeDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Incident: {id}'**
  String dupOutcomeDuplicate(String id);

  /// No description provided for @dupOutcomeReviewedBy.
  ///
  /// In en, this message translates to:
  /// **'Reviewed By: {actor} ({role})'**
  String dupOutcomeReviewedBy(String actor, String role);

  /// No description provided for @dupOutcomeReviewedAt.
  ///
  /// In en, this message translates to:
  /// **'Reviewed At: {time}'**
  String dupOutcomeReviewedAt(String time);

  /// No description provided for @dupOutcomeReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String dupOutcomeReason(String reason);

  /// No description provided for @gisMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Municipal GIS Operations Map'**
  String get gisMapTitle;

  /// No description provided for @gisRefreshMapTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh Map'**
  String get gisRefreshMapTooltip;

  /// No description provided for @gisDemoBanner.
  ///
  /// In en, this message translates to:
  /// **'DEMO MODE: Read-only map. Historical non-demo hotspots are disabled in Demo Mode.'**
  String get gisDemoBanner;

  /// No description provided for @gisHotspotsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Historical hotspots unavailable right now.'**
  String get gisHotspotsUnavailable;

  /// No description provided for @gisAggregationDefaultNote.
  ///
  /// In en, this message translates to:
  /// **'Aggregated from verified/resolved non-demo historical incidents only; does not represent a flood-risk prediction.'**
  String get gisAggregationDefaultNote;

  /// No description provided for @gisLoadMapError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load map incidents: {error}'**
  String gisLoadMapError(String error);

  /// No description provided for @gisInspectTriageButton.
  ///
  /// In en, this message translates to:
  /// **'Inspect & Triage Incident'**
  String get gisInspectTriageButton;

  /// No description provided for @gisHotspotTitle.
  ///
  /// In en, this message translates to:
  /// **'Historical Incident Hotspot ({id})'**
  String gisHotspotTitle(String id);

  /// No description provided for @gisHotspotStats.
  ///
  /// In en, this message translates to:
  /// **'Verified/Resolved Incidents: {count} (Grid: {meters}m)'**
  String gisHotspotStats(int count, int meters);

  /// No description provided for @gisHotspotCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories:'**
  String get gisHotspotCategories;

  /// No description provided for @gisHotspotSeverities.
  ///
  /// In en, this message translates to:
  /// **'Severities:'**
  String get gisHotspotSeverities;

  /// No description provided for @gisFilterStatus.
  ///
  /// In en, this message translates to:
  /// **'Status: {value}'**
  String gisFilterStatus(String value);

  /// No description provided for @gisFilterCategory.
  ///
  /// In en, this message translates to:
  /// **'Cat: {value}'**
  String gisFilterCategory(String value);

  /// No description provided for @gisFilterSeverity.
  ///
  /// In en, this message translates to:
  /// **'Sev: {value}'**
  String gisFilterSeverity(String value);

  /// No description provided for @gisFilterHotspots.
  ///
  /// In en, this message translates to:
  /// **'Hotspots'**
  String get gisFilterHotspots;

  /// No description provided for @gisFilterMinCount.
  ///
  /// In en, this message translates to:
  /// **'Min: {count}'**
  String gisFilterMinCount(int count);

  /// No description provided for @gisFilterReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get gisFilterReset;

  /// No description provided for @gisEmptyViewport.
  ///
  /// In en, this message translates to:
  /// **'No incidents or hotspots match the current viewport and filters.'**
  String get gisEmptyViewport;

  /// No description provided for @gisLiveIncidentsCount.
  ///
  /// In en, this message translates to:
  /// **'Live Incidents: {count}'**
  String gisLiveIncidentsCount(int count);

  /// No description provided for @gisHotspotCellsCount.
  ///
  /// In en, this message translates to:
  /// **'Historical Hotspot Cells: {count}'**
  String gisHotspotCellsCount(int count);

  /// No description provided for @munDetailTriageTitle.
  ///
  /// In en, this message translates to:
  /// **'Incident Triage'**
  String get munDetailTriageTitle;

  /// No description provided for @munDetailVerifiedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Incident verified successfully.'**
  String get munDetailVerifiedSuccess;

  /// No description provided for @munDetailVerificationFailed.
  ///
  /// In en, this message translates to:
  /// **'Verification Failed'**
  String get munDetailVerificationFailed;

  /// No description provided for @munDetailAssignedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Assigned to {team} successfully.'**
  String munDetailAssignedSuccess(String team);

  /// No description provided for @munDetailAssignmentFailed.
  ///
  /// In en, this message translates to:
  /// **'Assignment Failed'**
  String get munDetailAssignmentFailed;

  /// No description provided for @munDetailReassignTitle.
  ///
  /// In en, this message translates to:
  /// **'Reassign Field Crew'**
  String get munDetailReassignTitle;

  /// No description provided for @munDetailReassignTarget.
  ///
  /// In en, this message translates to:
  /// **'Reassigning ticket to: {team}'**
  String munDetailReassignTarget(String team);

  /// No description provided for @munDetailMandatoryReason.
  ///
  /// In en, this message translates to:
  /// **'Mandatory Operational Reason:'**
  String get munDetailMandatoryReason;

  /// No description provided for @munDetailReassignHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Traffic delay, closer proximity...'**
  String get munDetailReassignHint;

  /// No description provided for @munDetailReassignAction.
  ///
  /// In en, this message translates to:
  /// **'Reassign'**
  String get munDetailReassignAction;

  /// No description provided for @munDetailReassignedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Reassigned to {team}.'**
  String munDetailReassignedSuccess(String team);

  /// No description provided for @munDetailReassignmentFailed.
  ///
  /// In en, this message translates to:
  /// **'Reassignment Failed'**
  String get munDetailReassignmentFailed;

  /// No description provided for @munDetailUnassignTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove Crew Assignment'**
  String get munDetailUnassignTitle;

  /// No description provided for @munDetailUnassignWarning.
  ///
  /// In en, this message translates to:
  /// **'This will remove the current crew and revert the status to VERIFIED.'**
  String get munDetailUnassignWarning;

  /// No description provided for @munDetailUnassignHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Crew called off, emergency elsewhere...'**
  String get munDetailUnassignHint;

  /// No description provided for @munDetailUnassignAction.
  ///
  /// In en, this message translates to:
  /// **'Unassign'**
  String get munDetailUnassignAction;

  /// No description provided for @munDetailUnassignedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Crew assignment removed.'**
  String get munDetailUnassignedSuccess;

  /// No description provided for @munDetailUnassignmentFailed.
  ///
  /// In en, this message translates to:
  /// **'Unassignment Failed'**
  String get munDetailUnassignmentFailed;

  /// No description provided for @munDetailRejectTitle.
  ///
  /// In en, this message translates to:
  /// **'Reject Incident Report'**
  String get munDetailRejectTitle;

  /// No description provided for @munDetailRejectWarning.
  ///
  /// In en, this message translates to:
  /// **'Rejection marks this ticket invalid or out-of-scope and is finalized.'**
  String get munDetailRejectWarning;

  /// No description provided for @munDetailRejectReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Mandatory Rejection Reason:'**
  String get munDetailRejectReasonLabel;

  /// No description provided for @munDetailRejectHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Duplicate report, false alarm, private drain...'**
  String get munDetailRejectHint;

  /// No description provided for @munDetailRejectConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm Rejection'**
  String get munDetailRejectConfirm;

  /// No description provided for @munDetailRejectedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Incident rejected.'**
  String get munDetailRejectedSuccess;

  /// No description provided for @munDetailRejectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Rejection Failed'**
  String get munDetailRejectionFailed;

  /// No description provided for @munDetailWorkflowSaved.
  ///
  /// In en, this message translates to:
  /// **'Ticket workflow updates saved successfully.'**
  String get munDetailWorkflowSaved;

  /// No description provided for @munDetailWorkflowFailed.
  ///
  /// In en, this message translates to:
  /// **'Workflow Update Failed'**
  String get munDetailWorkflowFailed;

  /// No description provided for @munDetailNoPhotos.
  ///
  /// In en, this message translates to:
  /// **'No photographic evidence attached to this incident.'**
  String get munDetailNoPhotos;

  /// No description provided for @munDetailTerminalBanner.
  ///
  /// In en, this message translates to:
  /// **'TERMINAL STATE: {status}'**
  String munDetailTerminalBanner(String status);

  /// No description provided for @munDetailTerminalResolvedDesc.
  ///
  /// In en, this message translates to:
  /// **'This incident has been fully resolved and closed. Further triage transitions and field assignments are locked.'**
  String get munDetailTerminalResolvedDesc;

  /// No description provided for @munDetailTerminalRejectedDesc.
  ///
  /// In en, this message translates to:
  /// **'This incident was rejected. Rejection Reason: {reason}'**
  String munDetailTerminalRejectedDesc(String reason);

  /// No description provided for @munDetailNoReasonRecorded.
  ///
  /// In en, this message translates to:
  /// **'No reason recorded.'**
  String get munDetailNoReasonRecorded;

  /// No description provided for @munDetailActionsHeading.
  ///
  /// In en, this message translates to:
  /// **'MUNICIPAL TRIAGE & ACTIONS'**
  String get munDetailActionsHeading;

  /// No description provided for @munDetailVerificationHeading.
  ///
  /// In en, this message translates to:
  /// **'INCIDENT VERIFICATION'**
  String get munDetailVerificationHeading;

  /// No description provided for @munDetailVerificationDesc.
  ///
  /// In en, this message translates to:
  /// **'Confirm this citizen report represents a valid municipal drainage hazard before assigning field crews.'**
  String get munDetailVerificationDesc;

  /// No description provided for @munDetailVerifyButton.
  ///
  /// In en, this message translates to:
  /// **'VERIFY INCIDENT TICKET'**
  String get munDetailVerifyButton;

  /// No description provided for @munDetailVerifiedAt.
  ///
  /// In en, this message translates to:
  /// **'Verified at {time}'**
  String munDetailVerifiedAt(String time);

  /// No description provided for @munDetailAssignmentHeading.
  ///
  /// In en, this message translates to:
  /// **'FIELD CREW ASSIGNMENT'**
  String get munDetailAssignmentHeading;

  /// No description provided for @munDetailCrewDemoNotice.
  ///
  /// In en, this message translates to:
  /// **'Notice: Registered field response crews are demonstration units for operational modeling.'**
  String get munDetailCrewDemoNotice;

  /// No description provided for @munDetailAssignedCrew.
  ///
  /// In en, this message translates to:
  /// **'Assigned Crew: {team}'**
  String munDetailAssignedCrew(String team);

  /// No description provided for @munDetailSelectTargetCrew.
  ///
  /// In en, this message translates to:
  /// **'Select Target Crew'**
  String get munDetailSelectTargetCrew;

  /// No description provided for @munDetailReassignCrewBtn.
  ///
  /// In en, this message translates to:
  /// **'Reassign Crew'**
  String get munDetailReassignCrewBtn;

  /// No description provided for @munDetailUnassignCrewBtn.
  ///
  /// In en, this message translates to:
  /// **'Unassign Crew'**
  String get munDetailUnassignCrewBtn;

  /// No description provided for @munDetailSelectCrewHint.
  ///
  /// In en, this message translates to:
  /// **'Select authoritative field crew...'**
  String get munDetailSelectCrewHint;

  /// No description provided for @munDetailSelectCrewPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'-- Select Crew --'**
  String get munDetailSelectCrewPlaceholder;

  /// No description provided for @munDetailAssignCrewBtn.
  ///
  /// In en, this message translates to:
  /// **'ASSIGN SELECTED CREW'**
  String get munDetailAssignCrewBtn;

  /// No description provided for @munDetailLifecycleHeading.
  ///
  /// In en, this message translates to:
  /// **'LIFECYCLE STATUS TRANSITION'**
  String get munDetailLifecycleHeading;

  /// No description provided for @munDetailStateMachineHelper.
  ///
  /// In en, this message translates to:
  /// **'State machine: REPORTED ➔ VERIFIED ➔ ASSIGNED ➔ INVESTIGATING ➔ RESOLVED'**
  String get munDetailStateMachineHelper;

  /// No description provided for @munDetailStatusCurrent.
  ///
  /// In en, this message translates to:
  /// **'{status} (Current)'**
  String munDetailStatusCurrent(String status);

  /// No description provided for @munDetailStatusTransition.
  ///
  /// In en, this message translates to:
  /// **'→ Transition to {status}'**
  String munDetailStatusTransition(String status);

  /// No description provided for @munDetailDispatchNotesHeading.
  ///
  /// In en, this message translates to:
  /// **'MUNICIPAL DISPATCH & INVESTIGATION NOTES'**
  String get munDetailDispatchNotesHeading;

  /// No description provided for @munDetailDispatchNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Log equipment dispatched, suction pump deployment, on-site findings, or resolution summary...'**
  String get munDetailDispatchNotesHint;

  /// No description provided for @munDetailSaving.
  ///
  /// In en, this message translates to:
  /// **'SAVING...'**
  String get munDetailSaving;

  /// No description provided for @munDetailSaveUpdates.
  ///
  /// In en, this message translates to:
  /// **'SAVE UPDATES'**
  String get munDetailSaveUpdates;

  /// No description provided for @munDetailRejectBtn.
  ///
  /// In en, this message translates to:
  /// **'REJECT'**
  String get munDetailRejectBtn;

  /// No description provided for @munDetailInternalNotesHeading.
  ///
  /// In en, this message translates to:
  /// **'INTERNAL STAFF NOTES'**
  String get munDetailInternalNotesHeading;

  /// No description provided for @munDetailConfidentialBadge.
  ///
  /// In en, this message translates to:
  /// **'CONFIDENTIAL STAFF ONLY'**
  String get munDetailConfidentialBadge;

  /// No description provided for @munDetailAuditHeading.
  ///
  /// In en, this message translates to:
  /// **'OPERATIONAL AUDIT TRAIL'**
  String get munDetailAuditHeading;

  /// No description provided for @munDetailRefreshAuditTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh Audit Trail'**
  String get munDetailRefreshAuditTooltip;

  /// No description provided for @munDetailNoAudits.
  ///
  /// In en, this message translates to:
  /// **'No audit records found for this incident.'**
  String get munDetailNoAudits;

  /// No description provided for @munDetailAuditActor.
  ///
  /// In en, this message translates to:
  /// **'Actor: {actor} ({role})'**
  String munDetailAuditActor(String actor, String role);

  /// No description provided for @munDetailAuditReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String munDetailAuditReason(String reason);

  /// No description provided for @munDetailSimulatedBanner.
  ///
  /// In en, this message translates to:
  /// **'SIMULATED DEMO INCIDENT: Pre-seeded demonstration record. Coordinates and reports do not represent a genuine physical event.'**
  String get munDetailSimulatedBanner;

  /// No description provided for @munDetailReportedByMeta.
  ///
  /// In en, this message translates to:
  /// **'Reported by {reporter} ({source}) • {timestamp}'**
  String munDetailReportedByMeta(
      String reporter, String source, String timestamp);

  /// No description provided for @munDetailHazardDetailsHeading.
  ///
  /// In en, this message translates to:
  /// **'HAZARD REPORT DETAILS'**
  String get munDetailHazardDetailsHeading;

  /// No description provided for @munDetailLocationLabel.
  ///
  /// In en, this message translates to:
  /// **'Location: {location}'**
  String munDetailLocationLabel(String location);

  /// No description provided for @munDetailPhotosAttachedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} attached'**
  String munDetailPhotosAttachedCount(int count);

  /// No description provided for @workerLogoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Worker Logout'**
  String get workerLogoutTitle;

  /// No description provided for @workerLogoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to end your field crew session?'**
  String get workerLogoutConfirm;

  /// No description provided for @workerConsoleTitle.
  ///
  /// In en, this message translates to:
  /// **'Worker Field Console'**
  String get workerConsoleTitle;

  /// No description provided for @workerRefreshTasksTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh tasks'**
  String get workerRefreshTasksTooltip;

  /// No description provided for @workerNoCrewAssigned.
  ///
  /// In en, this message translates to:
  /// **'No Crew Assigned (Individual Access)'**
  String get workerNoCrewAssigned;

  /// No description provided for @workerFieldCrewBadge.
  ///
  /// In en, this message translates to:
  /// **'FIELD CREW'**
  String get workerFieldCrewBadge;

  /// No description provided for @workerCachedBadge.
  ///
  /// In en, this message translates to:
  /// **'Cached'**
  String get workerCachedBadge;

  /// No description provided for @workerQueueButton.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get workerQueueButton;

  /// No description provided for @workerSyncSummaryLine.
  ///
  /// In en, this message translates to:
  /// **'Last sync: {lastSync} • Pending: {ops} ops, {photos} photos'**
  String workerSyncSummaryLine(String lastSync, int ops, int photos);

  /// No description provided for @workerSyncConflictsSuffix.
  ///
  /// In en, this message translates to:
  /// **' • Conflicts: {count}'**
  String workerSyncConflictsSuffix(int count);

  /// No description provided for @workerKpiMyTasks.
  ///
  /// In en, this message translates to:
  /// **'My Tasks'**
  String get workerKpiMyTasks;

  /// No description provided for @workerKpiInvestigating.
  ///
  /// In en, this message translates to:
  /// **'Investigating'**
  String get workerKpiInvestigating;

  /// No description provided for @workerKpiResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get workerKpiResolved;

  /// No description provided for @workerFilterMyCrew.
  ///
  /// In en, this message translates to:
  /// **'MY CREW ({count})'**
  String workerFilterMyCrew(int count);

  /// No description provided for @workerFilterAllActive.
  ///
  /// In en, this message translates to:
  /// **'ALL ACTIVE'**
  String get workerFilterAllActive;

  /// No description provided for @workerEmptyMyCrewTitle.
  ///
  /// In en, this message translates to:
  /// **'No Tasks Assigned Yet'**
  String get workerEmptyMyCrewTitle;

  /// No description provided for @workerEmptyAllActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'No Active Drainage Incidents'**
  String get workerEmptyAllActiveTitle;

  /// No description provided for @workerEmptyMyCrewWithTeamDesc.
  ///
  /// In en, this message translates to:
  /// **'Your crew ({team}) has no pending tasks assigned at this moment.'**
  String workerEmptyMyCrewWithTeamDesc(String team);

  /// No description provided for @workerEmptyMyCrewNoTeamDesc.
  ///
  /// In en, this message translates to:
  /// **'No tasks are currently assigned to your worker account.'**
  String get workerEmptyMyCrewNoTeamDesc;

  /// No description provided for @workerEmptyAllActiveDesc.
  ///
  /// In en, this message translates to:
  /// **'All reported drainage incidents have been resolved.'**
  String get workerEmptyAllActiveDesc;

  /// No description provided for @workerTaskTitle.
  ///
  /// In en, this message translates to:
  /// **'Task {id}'**
  String workerTaskTitle(String id);

  /// No description provided for @workerRefreshIncidentTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh incident'**
  String get workerRefreshIncidentTooltip;

  /// No description provided for @workerNoIncidentData.
  ///
  /// In en, this message translates to:
  /// **'No incident data available.'**
  String get workerNoIncidentData;

  /// No description provided for @workerErrorSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Session expired or unauthorized. Please sign in again.'**
  String get workerErrorSessionExpired;

  /// No description provided for @workerErrorAccessDenied.
  ///
  /// In en, this message translates to:
  /// **'Access denied: you do not have permission to access or update this incident.'**
  String get workerErrorAccessDenied;

  /// No description provided for @workerErrorStatusConflict.
  ///
  /// In en, this message translates to:
  /// **'Status conflict: this incident was updated elsewhere. Refreshing latest state.'**
  String get workerErrorStatusConflict;

  /// No description provided for @workerErrorNotFound.
  ///
  /// In en, this message translates to:
  /// **'Incident {id} could not be found.'**
  String workerErrorNotFound(String id);

  /// No description provided for @workerSavedLocallyPendingSync.
  ///
  /// In en, this message translates to:
  /// **'Saved locally — Pending Sync'**
  String get workerSavedLocallyPendingSync;

  /// No description provided for @workerUnableToSaveOffline.
  ///
  /// In en, this message translates to:
  /// **'Unable to save offline update: {error}'**
  String workerUnableToSaveOffline(String error);

  /// No description provided for @workerStatusUpdatedSnack.
  ///
  /// In en, this message translates to:
  /// **'Incident status updated to {status}.'**
  String workerStatusUpdatedSnack(String status);

  /// No description provided for @workerStatusUpdatedRefreshWarning.
  ///
  /// In en, this message translates to:
  /// **'Status updated to {status}, but latest incident details could not be refreshed.'**
  String workerStatusUpdatedRefreshWarning(String status);

  /// No description provided for @workerCoordsCopiedSnack.
  ///
  /// In en, this message translates to:
  /// **'Coordinates \"{coords}\" copied to clipboard.'**
  String workerCoordsCopiedSnack(String coords);

  /// No description provided for @workerNoMapAppSnack.
  ///
  /// In en, this message translates to:
  /// **'No map or browser application available to open directions.'**
  String get workerNoMapAppSnack;

  /// No description provided for @workerMaxPhotosReached.
  ///
  /// In en, this message translates to:
  /// **'Maximum of {max} photos per incident reached.'**
  String workerMaxPhotosReached(int max);

  /// No description provided for @workerUnsupportedImageType.
  ///
  /// In en, this message translates to:
  /// **'Unsupported image type \"{mimeType}\". Allowed types: JPEG, PNG, WebP.'**
  String workerUnsupportedImageType(String mimeType);

  /// No description provided for @workerEmptyImageError.
  ///
  /// In en, this message translates to:
  /// **'Selected image is empty.'**
  String get workerEmptyImageError;

  /// No description provided for @workerImageExceedsLimit.
  ///
  /// In en, this message translates to:
  /// **'Image \"{filename}\" exceeds the 5 MB per-file limit.'**
  String workerImageExceedsLimit(String filename);

  /// No description provided for @workerUnableToSelectImage.
  ///
  /// In en, this message translates to:
  /// **'Unable to select image: {error}'**
  String workerUnableToSelectImage(String error);

  /// No description provided for @workerEvidenceSavedLocallySnack.
  ///
  /// In en, this message translates to:
  /// **'Evidence saved locally — Pending Sync (not yet uploaded).'**
  String get workerEvidenceSavedLocallySnack;

  /// No description provided for @workerUnableToSaveEvidence.
  ///
  /// In en, this message translates to:
  /// **'Unable to save evidence locally: {error}'**
  String workerUnableToSaveEvidence(String error);

  /// No description provided for @workerEvidenceUploadedSnack.
  ///
  /// In en, this message translates to:
  /// **'Evidence photos uploaded successfully.'**
  String get workerEvidenceUploadedSnack;

  /// No description provided for @workerUploadAccessDenied.
  ///
  /// In en, this message translates to:
  /// **'Access denied: you may only upload evidence for incidents assigned to you.'**
  String get workerUploadAccessDenied;

  /// No description provided for @workerUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Upload failed: {error}'**
  String workerUploadFailed(String error);

  /// No description provided for @workerAssignmentRemovedTitle.
  ///
  /// In en, this message translates to:
  /// **'Assignment Removed'**
  String get workerAssignmentRemovedTitle;

  /// No description provided for @workerAssignmentRemovedShort.
  ///
  /// In en, this message translates to:
  /// **'This incident is no longer assigned to you or your crew.'**
  String get workerAssignmentRemovedShort;

  /// No description provided for @workerAssignmentRemovedLong.
  ///
  /// In en, this message translates to:
  /// **'This incident is no longer assigned to you or your crew. Field controls are disabled.'**
  String get workerAssignmentRemovedLong;

  /// No description provided for @workerUploadEvidenceTitle.
  ///
  /// In en, this message translates to:
  /// **'Upload Field Evidence'**
  String get workerUploadEvidenceTitle;

  /// No description provided for @workerUploadDemoReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Demo Mode is read-only. Uploading field evidence requires an authenticated DRAIN-X worker account.'**
  String get workerUploadDemoReadOnly;

  /// No description provided for @workerUploadDisabledTerminal.
  ///
  /// In en, this message translates to:
  /// **'Evidence uploads are disabled because this incident is {status}.'**
  String workerUploadDisabledTerminal(String status);

  /// No description provided for @workerUploadEvidenceSlots.
  ///
  /// In en, this message translates to:
  /// **'Upload Field Evidence ({slots} slot(s) remaining)'**
  String workerUploadEvidenceSlots(int slots);

  /// No description provided for @workerCapturePhoto.
  ///
  /// In en, this message translates to:
  /// **'Capture Photo'**
  String get workerCapturePhoto;

  /// No description provided for @workerChooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from Gallery'**
  String get workerChooseFromGallery;

  /// No description provided for @workerUploadingPhotosProgress.
  ///
  /// In en, this message translates to:
  /// **'Uploading {count} evidence photo(s)...'**
  String workerUploadingPhotosProgress(int count);

  /// No description provided for @workerRetryUpload.
  ///
  /// In en, this message translates to:
  /// **'Retry Upload'**
  String get workerRetryUpload;

  /// No description provided for @workerUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading...'**
  String get workerUploading;

  /// No description provided for @workerUploadEvidenceCount.
  ///
  /// In en, this message translates to:
  /// **'Upload Evidence ({count})'**
  String workerUploadEvidenceCount(int count);

  /// No description provided for @workerEvidencePhotoNumber.
  ///
  /// In en, this message translates to:
  /// **'Evidence Photo #{index}'**
  String workerEvidencePhotoNumber(int index);

  /// No description provided for @workerDemoReadOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Demo Mode — Read-Only'**
  String get workerDemoReadOnlyTitle;

  /// No description provided for @workerDemoReadOnlyMessage.
  ///
  /// In en, this message translates to:
  /// **'Live incident updates require an authenticated DRAIN-X worker account. Demo Mode is read-only.'**
  String get workerDemoReadOnlyMessage;

  /// No description provided for @workerFieldActionTitle.
  ///
  /// In en, this message translates to:
  /// **'Field Action'**
  String get workerFieldActionTitle;

  /// No description provided for @workerStartInvestigationDesc.
  ///
  /// In en, this message translates to:
  /// **'Begin on-site inspection and update status to INVESTIGATING.'**
  String get workerStartInvestigationDesc;

  /// No description provided for @workerUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating...'**
  String get workerUpdating;

  /// No description provided for @workerStartInvestigationBtn.
  ///
  /// In en, this message translates to:
  /// **'Start Investigation'**
  String get workerStartInvestigationBtn;

  /// No description provided for @workerReturnToAssignedDesc.
  ///
  /// In en, this message translates to:
  /// **'Investigation is active. Return to ASSIGNED if handing back to queue.'**
  String get workerReturnToAssignedDesc;

  /// No description provided for @workerReturnToAssignedBtn.
  ///
  /// In en, this message translates to:
  /// **'Return to Assigned'**
  String get workerReturnToAssignedBtn;

  /// No description provided for @workerReadOnlyIncidentTitle.
  ///
  /// In en, this message translates to:
  /// **'Read-Only Incident ({status})'**
  String workerReadOnlyIncidentTitle(String status);

  /// No description provided for @workerReadOnlyIncidentDesc.
  ///
  /// In en, this message translates to:
  /// **'This incident is {status} and is immutable. No further field status changes are permitted.'**
  String workerReadOnlyIncidentDesc(String status);

  /// No description provided for @workerVerifiedAwaitingTitle.
  ///
  /// In en, this message translates to:
  /// **'Verified — Awaiting Assignment'**
  String get workerVerifiedAwaitingTitle;

  /// No description provided for @workerVerifiedAwaitingDesc.
  ///
  /// In en, this message translates to:
  /// **'This incident is verified by municipal triage. Field status actions become available once assigned.'**
  String get workerVerifiedAwaitingDesc;

  /// No description provided for @workerStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Status: {status}'**
  String workerStatusTitle(String status);

  /// No description provided for @workerNoTransitionAvailable.
  ///
  /// In en, this message translates to:
  /// **'No field worker status transition is available for this status.'**
  String get workerNoTransitionAvailable;

  /// No description provided for @workerCachedSnapshotTitle.
  ///
  /// In en, this message translates to:
  /// **'Cached — Offline Snapshot'**
  String get workerCachedSnapshotTitle;

  /// No description provided for @workerCachedSnapshotWithTime.
  ///
  /// In en, this message translates to:
  /// **'Showing locally cached data from {time}. Changes will queue for sync.'**
  String workerCachedSnapshotWithTime(String time);

  /// No description provided for @workerCachedSnapshotFallback.
  ///
  /// In en, this message translates to:
  /// **'Showing locally cached incident data.'**
  String get workerCachedSnapshotFallback;

  /// No description provided for @workerPendingSyncTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to inspect queued updates, conflicts, or retry.'**
  String get workerPendingSyncTapHint;

  /// No description provided for @workerIncidentDescriptionTitle.
  ///
  /// In en, this message translates to:
  /// **'Incident Description'**
  String get workerIncidentDescriptionTitle;

  /// No description provided for @workerLocationCoordsTitle.
  ///
  /// In en, this message translates to:
  /// **'Location & Coordinates'**
  String get workerLocationCoordsTitle;

  /// No description provided for @workerCopyCoordsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Copy coordinates'**
  String get workerCopyCoordsTooltip;

  /// No description provided for @workerOpenDirections.
  ///
  /// In en, this message translates to:
  /// **'Open Directions'**
  String get workerOpenDirections;

  /// No description provided for @workerAssignmentTimelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Assignment & Timeline'**
  String get workerAssignmentTimelineTitle;

  /// No description provided for @workerAssignedCrewLabel.
  ///
  /// In en, this message translates to:
  /// **'Assigned Crew'**
  String get workerAssignedCrewLabel;

  /// No description provided for @workerUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get workerUnassigned;

  /// No description provided for @workerTeamIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Team ID'**
  String get workerTeamIdLabel;

  /// No description provided for @workerAssignmentTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Assignment Type'**
  String get workerAssignmentTypeLabel;

  /// No description provided for @workerReportedLabel.
  ///
  /// In en, this message translates to:
  /// **'Reported'**
  String get workerReportedLabel;

  /// No description provided for @workerLastUpdatedLabel.
  ///
  /// In en, this message translates to:
  /// **'Last Updated'**
  String get workerLastUpdatedLabel;

  /// No description provided for @workerIncidentPhotosTitle.
  ///
  /// In en, this message translates to:
  /// **'Incident Photos ({count})'**
  String workerIncidentPhotosTitle(int count);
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
      <String>['en', 'hi', 'kok', 'mr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
    case 'kok':
      return AppLocalizationsKok();
    case 'mr':
      return AppLocalizationsMr();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
