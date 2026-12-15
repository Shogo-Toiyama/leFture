import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';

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
    Locale('ja'),
  ];

  /// Large headline on the sign-in screen, greeting a returning user. Warm and casual, not formal.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get signInWelcomeTitle;

  /// Subtitle under the sign-in headline. 'learning journey' refers to the user's ongoing lecture study progress in the app, keep the encouraging tone.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue your learning journey'**
  String get signInSubtitle;

  /// Floating label text inside the email text field. Short label, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// Floating label text inside the password text field. Short label, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// Inline validation error shown when the user taps Sign In with an empty email field. Polite request, not scolding.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email address.'**
  String get signInErrorEmailEmpty;

  /// Inline validation error shown when the user taps Sign In with an empty password field. Polite request, not scolding.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password.'**
  String get signInErrorPasswordEmpty;

  /// Small tappable link above the Sign In button that leads to password reset. Standard app UI phrase, keep it short.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPasswordLink;

  /// Primary call-to-action button label that submits the sign-in form. Keep as a short imperative/label, not a full sentence.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signInButton;

  /// Single word shown between two horizontal lines, separating email/password sign-in from social sign-in buttons below. Must stay very short (1 word) to fit the divider.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get authDividerOr;

  /// Button label to sign in via Google OAuth. 'Google' is the brand name and must NOT be translated or transliterated.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// Button label to sign in via Apple OAuth. 'Apple' is the brand name and must NOT be translated or transliterated.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get continueWithApple;

  /// Button label on the sign-up screen that expands an accordion with email/password fields, shown alongside 'Continue with Google'/'Continue with Apple' as an equal third option.
  ///
  /// In en, this message translates to:
  /// **'Continue with email'**
  String get continueWithEmail;

  /// Leading half of a sentence immediately followed by the 'Create Account' link button on the same line, e.g. "Don't have an account? [Create Account]". Keep it able to flow into a following link naturally; trailing space in English is intentional for layout, translations don't need to preserve the trailing space.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? '**
  String get signInNoAccountPrompt;

  /// Tappable link, continues the sentence started by signInNoAccountPrompt, navigates to the sign-up screen. Short label, matches tone of a button/link rather than a full sentence.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccountLink;

  /// Snackbar toast shown right after successful sign-up, telling the user to check their inbox for a verification email. Celebratory but brief.
  ///
  /// In en, this message translates to:
  /// **'Account created! Please check your email to verify.'**
  String get signUpSuccessSnackbar;

  /// Inline error shown when the user taps Create Account without checking the terms-agreement checkbox.
  ///
  /// In en, this message translates to:
  /// **'Please agree to the Terms and Conditions'**
  String get signUpErrorAgreeTerms;

  /// Large headline on the sign-up screen. 'leFture' is the app's brand name (stylized, lowercase 'le' + capital 'F') and must NOT be translated or transliterated — keep it verbatim in every language.
  ///
  /// In en, this message translates to:
  /// **'Join leFture'**
  String get signUpTitle;

  /// Subtitle under the sign-up headline. Encouraging, casual tone, same 'learning journey' concept as the sign-in screen.
  ///
  /// In en, this message translates to:
  /// **'Start your learning journey today'**
  String get signUpSubtitle;

  /// Floating label text inside the username text field on sign-up. Short label, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get usernameLabel;

  /// Inline validation error when the username field is left empty on sign-up.
  ///
  /// In en, this message translates to:
  /// **'Please enter a username'**
  String get signUpErrorUsernameEmpty;

  /// Inline validation error when the username does not contain at least one letter or number.
  ///
  /// In en, this message translates to:
  /// **'Username must contain at least 1 letter or number'**
  String get signUpErrorUsernameTooShort;

  /// Shared inline validation error for an empty email field, used across sign-up and forgot-password forms (not the sign-in form, which has its own slightly different wording).
  ///
  /// In en, this message translates to:
  /// **'Please enter your email'**
  String get authErrorEmailRequired;

  /// Shared inline validation error when the email field fails format validation, used across sign-up and forgot-password forms.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email'**
  String get authErrorEmailInvalid;

  /// Floating label text inside the 'confirm password' field on sign-up. Short label, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPasswordLabel;

  /// Inline validation error when the password field is left empty on sign-up.
  ///
  /// In en, this message translates to:
  /// **'Please enter a password'**
  String get signUpErrorPasswordEmpty;

  /// Shared inline validation error when a password is shorter than the 8-character minimum, used on both sign-up and reset-password forms.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters'**
  String get passwordErrorTooShort;

  /// Inline validation error when the 'confirm password' field is left empty on sign-up.
  ///
  /// In en, this message translates to:
  /// **'Please confirm your password'**
  String get confirmPasswordErrorEmpty;

  /// Shared inline validation error when password and confirm-password fields differ, used on both sign-up and reset-password forms.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsMismatchError;

  /// First fragment of a sentence rendered as: [signUpAgreementPrefix][termsAndConditionsLink (tappable)][signUpAgreementMiddle][privacyPolicyLink (tappable)][signUpAgreementSuffix]. The two link fragments are always rendered in this fixed order (Terms then Privacy) and are individually tappable, so they cannot be merged into the surrounding text. If your language's grammar needs the verb/particle at the end instead of the start, move that wording into signUpAgreementSuffix and leave this prefix empty or minimal — do not try to reorder the two links themselves.
  ///
  /// In en, this message translates to:
  /// **'I agree to the '**
  String get signUpAgreementPrefix;

  /// Tappable link text (first of two) inside the sign-up agreement sentence; opens the Terms and Conditions document. See signUpAgreementPrefix for how the surrounding sentence is assembled.
  ///
  /// In en, this message translates to:
  /// **'Terms and Conditions'**
  String get termsAndConditionsLink;

  /// Fragment between the two tappable links in the sign-up agreement sentence (see signUpAgreementPrefix). Just the conjunction/connector, e.g. ' and ' or the equivalent particle.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get signUpAgreementMiddle;

  /// Tappable link text (second of two) inside the sign-up agreement sentence; opens the Privacy Policy document. See signUpAgreementPrefix for how the surrounding sentence is assembled.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicyLink;

  /// Final fragment of the sign-up agreement sentence, after both links (see signUpAgreementPrefix). Empty in English because the sentence already ends after the two links; languages that put the verb ('...に同意します' etc.) at the end should put it here instead of in the prefix.
  ///
  /// In en, this message translates to:
  /// **''**
  String get signUpAgreementSuffix;

  /// Primary call-to-action button that submits the sign-up form and creates the account. Note this is a different UI element from createAccountLink (which is a small nav link elsewhere) even though the English text happens to match — translate based on this being a prominent submit button.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get signUpSubmitButton;

  /// Leading half of a sentence immediately followed by the 'Sign In' link on the sign-up screen, e.g. "Already have an account? [Sign In]". Same pattern as signInNoAccountPrompt but inverted direction.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? '**
  String get signUpHasAccountPrompt;

  /// Small tappable link (not a form-submit button) that navigates back to the sign-in screen, used from sign-up and forgot-password screens. Short label.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signInLink;

  /// Transient status line shown under a loading spinner while the backend cold-starts before sending a password reset email. Informal, reassuring tone.
  ///
  /// In en, this message translates to:
  /// **'Waking up email service...'**
  String get forgotPasswordStatusWaking;

  /// Transient status line shown under a loading spinner while the password reset email is being sent.
  ///
  /// In en, this message translates to:
  /// **'Sending reset link...'**
  String get forgotPasswordStatusSending;

  /// Error message shown if the backend fails to warm up in time before sending the password reset email.
  ///
  /// In en, this message translates to:
  /// **'The email service is taking longer than usual to start.'**
  String get forgotPasswordErrorSlowServer;

  /// Headline shown after a password reset email was successfully sent.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get forgotPasswordSuccessTitle;

  /// Headline on the forgot-password screen before the user submits their email. Casual, matches the tone of a question.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPasswordTitle;

  /// Confirmation message shown after sending the reset email, with the user's own email address interpolated at the end.
  ///
  /// In en, this message translates to:
  /// **'We\'ve sent a password reset link to {email}'**
  String forgotPasswordSuccessMessage(String email);

  /// Subtitle on the forgot-password screen before submission, reassuring and casual tone ('No worries').
  ///
  /// In en, this message translates to:
  /// **'No worries, enter your email and we\'ll send you a reset link'**
  String get forgotPasswordSubtitle;

  /// Outlined button shown after the reset email is sent, lets the user go back and resend to a different email. Casual, conversational phrasing.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t get it? Try again'**
  String get forgotPasswordRetryButton;

  /// Button shown after the reset email is sent, for users who already clicked the emailed link elsewhere and want to jump to the reset-password form directly.
  ///
  /// In en, this message translates to:
  /// **'I have a reset link'**
  String get forgotPasswordHaveLinkButton;

  /// Primary call-to-action button that submits the forgot-password form and triggers the reset email.
  ///
  /// In en, this message translates to:
  /// **'Send Reset Link'**
  String get sendResetLinkButton;

  /// Leading half of a sentence immediately followed by the 'Sign In' link on the forgot-password screen, e.g. "Remembered your password? [Sign In]".
  ///
  /// In en, this message translates to:
  /// **'Remembered your password? '**
  String get rememberedPasswordPrompt;

  /// Error-state headline shown when the user opens a password-reset email link that is no longer valid.
  ///
  /// In en, this message translates to:
  /// **'Link invalid or expired'**
  String get resetPasswordLinkInvalidTitle;

  /// Button on the invalid/expired reset-link error screen that sends the user back to request a fresh reset email.
  ///
  /// In en, this message translates to:
  /// **'Request a New Link'**
  String get requestNewLinkButton;

  /// Success-state headline shown after the user successfully sets a new password.
  ///
  /// In en, this message translates to:
  /// **'Password updated'**
  String get resetPasswordSuccessTitle;

  /// Success-state body message shown after the user successfully sets a new password. Warm, celebratory closing tone ('You're all set!').
  ///
  /// In en, this message translates to:
  /// **'Your password has been updated successfully. You\'re all set!'**
  String get resetPasswordSuccessMessage;

  /// Button on the password-reset success screen that takes the user into the app's main/home screen.
  ///
  /// In en, this message translates to:
  /// **'Go to Dashboard'**
  String get goToDashboardButton;

  /// Headline on the reset-password form (reached via emailed link).
  ///
  /// In en, this message translates to:
  /// **'Set a new password'**
  String get resetPasswordTitle;

  /// Subtitle/instruction on the reset-password form.
  ///
  /// In en, this message translates to:
  /// **'Your new password must be different from previously used passwords'**
  String get resetPasswordSubtitle;

  /// Floating label text inside the new-password field on the reset-password form. Short label, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get newPasswordLabel;

  /// Inline validation error when the new-password field is left empty on the reset-password form.
  ///
  /// In en, this message translates to:
  /// **'Please enter a new password'**
  String get resetPasswordErrorEmpty;

  /// Floating label text inside the 'confirm new password' field on the reset-password form. Short label, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'Confirm New Password'**
  String get confirmNewPasswordLabel;

  /// Inline validation error when the 'confirm new password' field is left empty on the reset-password form.
  ///
  /// In en, this message translates to:
  /// **'Please confirm your new password'**
  String get confirmNewPasswordErrorEmpty;

  /// Primary call-to-action button that submits the reset-password form.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get resetPasswordButton;

  /// Short checklist-item / helper-text label describing a password requirement (minimum length). Used both as a field helper text and as a live checklist item next to a checkmark icon — keep it short enough to fit inline next to an icon.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get passwordReqMinLength;

  /// Short checklist-item label describing a password requirement (needs both uppercase and lowercase letters). Displayed next to a checkmark icon in a live password-strength checklist.
  ///
  /// In en, this message translates to:
  /// **'Upper & lowercase letters'**
  String get passwordReqUpperLower;

  /// Short checklist-item label describing a password requirement (needs at least one digit). Displayed next to a checkmark icon in a live password-strength checklist.
  ///
  /// In en, this message translates to:
  /// **'At least one number'**
  String get passwordReqDigit;

  /// Short checklist-item label describing a password requirement (needs at least one symbol/special character). Displayed next to a checkmark icon in a live password-strength checklist.
  ///
  /// In en, this message translates to:
  /// **'At least one symbol'**
  String get passwordReqSymbol;

  /// Single-word password strength rating, shown next to a segmented strength bar as the user types a password. Keep to 1 short word.
  ///
  /// In en, this message translates to:
  /// **'Weak'**
  String get passwordStrengthWeak;

  /// Single-word password strength rating (better than Weak, worse than Good), shown next to a segmented strength bar. Keep to 1 short word.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get passwordStrengthFair;

  /// Single-word password strength rating (better than Fair, worse than Strong), shown next to a segmented strength bar. Keep to 1 short word.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get passwordStrengthGood;

  /// Single-word password strength rating, the highest tier, shown next to a segmented strength bar. Keep to 1 short word.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get passwordStrengthStrong;

  /// Small label above the selected course name on the Recording page's course-selector tile. Short label, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'Course'**
  String get recordingCourseLabel;

  /// Placeholder text shown on the Recording page's course-selector tile when the user hasn't picked a course yet.
  ///
  /// In en, this message translates to:
  /// **'No course selected'**
  String get recordingNoCourseSelected;

  /// Short badge text inside a pill on the Recording page indicating the Realtime Transcribe toggle is currently on. Must stay short to fit inline in the pill.
  ///
  /// In en, this message translates to:
  /// **'Realtime ON'**
  String get recordingRealtimeOnBadge;

  /// Companion badge to recordingRealtimeOnBadge, shown when Realtime Transcribe is off. Must stay short to fit inline in the pill.
  ///
  /// In en, this message translates to:
  /// **'Realtime OFF'**
  String get recordingRealtimeOffBadge;

  /// Warning banner shown while actively recording/paused with no course assigned, explaining AI analysis needs a course to run. Informative, mildly cautionary tone, not alarming.
  ///
  /// In en, this message translates to:
  /// **'No course selected. Automated AI analysis will not start unless a course is assigned. Please select a course before or after uploading to start analysis.'**
  String get recordingNoCourseWarning;

  /// Persistent warning banner (not a SnackBar) shown while recording/paused once elapsed time passes 3 hours, since users often aren't looking at the screen during a lecture and a transient toast would be missed.
  ///
  /// In en, this message translates to:
  /// **'You\'ve been recording for 3 hours. Recording will automatically pause at 3.5 hours.'**
  String get recordingDurationWarningBanner;

  /// Persistent warning banner shown once the recording has been auto-paused after hitting the 3.5-hour maximum length.
  ///
  /// In en, this message translates to:
  /// **'This recording reached the maximum length (3.5 hours) and has been paused. You can review and upload what you have so far.'**
  String get recordingDurationLimitBanner;

  /// Short divider word between two horizontal lines on the Recording page, separating the record button area from the 'select an existing audio file' option below it. Must stay very short (1 word) to fit the divider. English uses uppercase for visual style; other languages should just use their natural word for 'or'.
  ///
  /// In en, this message translates to:
  /// **'OR'**
  String get recordingOrDivider;

  /// Snackbar error shown when the file picker returns a file with no usable local path.
  ///
  /// In en, this message translates to:
  /// **'Unable to access the selected file. Please try another file.'**
  String get recordingFileAccessError;

  /// Snackbar error shown when the native file picker throws an exception while picking an audio file. {error} is the raw exception's toString() (technical, not pre-localized), appended plainly after the colon.
  ///
  /// In en, this message translates to:
  /// **'Failed to select file: {error}'**
  String recordingFileSelectError(String error);

  /// Shown next to a spinner while a picked local audio file is being validated, before the 'file selected' state appears.
  ///
  /// In en, this message translates to:
  /// **'Processing audio file...'**
  String get recordingProcessingAudioFile;

  /// Label shown once the user has successfully picked a local audio file, replacing the 'Select audio file' prompt.
  ///
  /// In en, this message translates to:
  /// **'File selected'**
  String get recordingFileSelected;

  /// Tappable prompt inviting the user to pick an existing audio file from their device instead of recording live audio.
  ///
  /// In en, this message translates to:
  /// **'Select audio file'**
  String get recordingSelectAudioFile;

  /// Title of the confirmation dialog shown when the user taps the Discard button while a recording is active, paused, or errored.
  ///
  /// In en, this message translates to:
  /// **'Discard Recording?'**
  String get recordingDiscardDialogTitle;

  /// Body text of the discard-recording confirmation dialog, warning the action is permanent and irreversible.
  ///
  /// In en, this message translates to:
  /// **'This will delete the current recording. This action cannot be undone.'**
  String get recordingDiscardDialogMessage;

  /// Generic Cancel button label, reused across the Recording page's confirmation dialogs (the discard-recording dialog and the speech-model-download-required dialog).
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get recordingCancelButton;

  /// Destructive confirm button label inside the discard-recording dialog, permanently deletes the in-progress recording.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get recordingDiscardConfirmButton;

  /// Title of the dialog shown when the user enters the Recording page, reminding them to get consent from people around them before recording.
  ///
  /// In en, this message translates to:
  /// **'Get Consent Before Recording'**
  String get recordingConsentDialogTitle;

  /// Body text of the recording-consent reminder dialog shown when the user enters the Recording page.
  ///
  /// In en, this message translates to:
  /// **'Please make sure to get consent from the people around you before you start recording.'**
  String get recordingConsentDialogMessage;

  /// Checkbox label in the recording-consent reminder dialog. When checked and the user confirms, the dialog won't be shown on future visits to the Recording page.
  ///
  /// In en, this message translates to:
  /// **'Don\'t show this again'**
  String get recordingConsentDialogCheckboxLabel;

  /// Confirm button label on the recording-consent reminder dialog, the only way to dismiss it.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get recordingConsentDialogConfirmButton;

  /// Tooltip/accessibility label for the info icon button next to the recording-consent reminder message, which opens more detail about consent laws.
  ///
  /// In en, this message translates to:
  /// **'About recording consent laws'**
  String get recordingConsentInfoTooltip;

  /// Title of the secondary dialog shown when the user taps the info icon in the recording-consent reminder dialog.
  ///
  /// In en, this message translates to:
  /// **'About Recording Consent Laws'**
  String get recordingConsentInfoDialogTitle;

  /// Body text of the secondary informational dialog about recording consent laws, listing all-party consent US states and noting similar rules in other countries. General educational information, not legal advice.
  ///
  /// In en, this message translates to:
  /// **'Rules about recording consent vary by country and region. The following is general information, not legal advice. Please check the law that applies where you are recording.\n\nUnited States\nThese 12 states require consent from everyone present (\"all-party consent\"): California, Connecticut, Delaware, Florida, Illinois, Maryland, Massachusetts, Montana, New Hampshire, Oregon, Pennsylvania, and Washington.\nOther states and DC use \"one-party consent\", meaning it\'s legal if one participant in the conversation consents.\n\nOutside the United States\nMany countries, including Germany, France, Canada, the Netherlands, and Italy, also require consent from everyone present, or require that the person recording be a participant in the conversation.\n\nEven for lectures, recording without the consent of the instructor or other students may violate laws like these. Always get consent from the people around you before recording.'**
  String get recordingConsentInfoDialogBody;

  /// Close button label on the recording-consent-laws informational dialog.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get recordingConsentInfoDialogCloseButton;

  /// Title of the dialog shown once, right before the user's first upload, disclosing that their recording and profile data are sent to third-party AI services (Apple Guideline 5.1.1(i)/5.1.2(i) compliance).
  ///
  /// In en, this message translates to:
  /// **'About AI Data Processing'**
  String get aiSharingConsentDialogTitle;

  /// Short body text of the AI-sharing consent dialog, summarizing what is shared before the user expands the details section.
  ///
  /// In en, this message translates to:
  /// **'Your recorded audio and some of your profile are sent to outside AI services (Cloudflare, Google, OpenAI) to make transcripts, notes, and summaries. Your name and email address are not sent.'**
  String get aiSharingConsentDialogMessage;

  /// Tappable link text inside the AI-sharing consent dialog that navigates to the in-app Privacy Policy page (AppRoutes.privacyPolicy).
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get aiSharingConsentDialogPrivacyPolicyLink;

  /// Tappable link text inside the AI-sharing consent dialog that navigates to the in-app Contact page (AppRoutes.contact), for users with questions about AI data sharing.
  ///
  /// In en, this message translates to:
  /// **'Contact Us'**
  String get aiSharingConsentDialogContactLink;

  /// Cancel button on the AI-sharing consent dialog. Dismisses the dialog without recording consent and without proceeding with the upload.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get aiSharingConsentDialogCancelButton;

  /// Primary confirm button on the AI-sharing consent dialog. Records the user's consent and proceeds with the upload that triggered the dialog.
  ///
  /// In en, this message translates to:
  /// **'Agree & Continue'**
  String get aiSharingConsentDialogAgreeButton;

  /// Shown at the top of the recording AI-sharing consent dialog to users who agreed to an earlier version, explaining why they are asked again.
  ///
  /// In en, this message translates to:
  /// **'We\'ve updated which AI services your recordings are sent to (OpenAI added). Please review the details and agree again.'**
  String get aiSharingConsentDialogUpdatedNotice;

  /// Title of the consent dialog shown once before the AI chat is first opened.
  ///
  /// In en, this message translates to:
  /// **'About AI Chat Data Processing'**
  String get aiChatConsentDialogTitle;

  /// Short body of the AI chat consent dialog.
  ///
  /// In en, this message translates to:
  /// **'What you type in the chat, files you attach, the parts of your lecture notes that relate to your question, and some of your profile (such as your username) are sent to outside AI services (Anthropic, Google, OpenAI) and search services (Brave, Tavily) to write the answer. Your full name and email address are not sent (unless they are in what you type or attach).'**
  String get aiChatConsentDialogMessage;

  /// Text button (with a trash icon) below the recording controls that opens the discard-recording confirmation dialog. Different from recordingDiscardConfirmButton, which is the dialog's own confirm action.
  ///
  /// In en, this message translates to:
  /// **'Discard Recording'**
  String get recordingDiscardButtonLabel;

  /// Header label for the collapsible 'More Settings' accordion section on the Recording page, which reveals the title field, auto-start toggle, realtime-transcribe toggle, and language row.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get recordingSettingsSectionTitle;

  /// Floating label for the optional lecture-title text field inside the Recording page's More Settings section.
  ///
  /// In en, this message translates to:
  /// **'Lecture title (Optional)'**
  String get recordingTitleFieldLabel;

  /// Hint text shown inside the empty lecture-title field, explaining that the AI will auto-generate a title if the field is left blank. Keep the ✨ emoji.
  ///
  /// In en, this message translates to:
  /// **'✨ Auto (AI will generate title)'**
  String get recordingTitleFieldHint;

  /// Title of a toggle row in the Recording page's More Settings section, controlling whether AI analysis starts automatically after upload.
  ///
  /// In en, this message translates to:
  /// **'Auto-start analysis'**
  String get recordingAutoStartAnalysisTitle;

  /// Subtitle/description text under the 'Auto-start analysis' toggle row, explaining what the toggle does.
  ///
  /// In en, this message translates to:
  /// **'Automatically start processing tasks after upload completes.'**
  String get recordingAutoStartAnalysisSubtitle;

  /// Title of a toggle row in the Recording page's More Settings section, enabling on-device live captions while recording.
  ///
  /// In en, this message translates to:
  /// **'Realtime transcribe'**
  String get recordingRealtimeTranscribeTitle;

  /// Subtitle/description text under the 'Realtime transcribe' toggle row, explaining what the toggle does.
  ///
  /// In en, this message translates to:
  /// **'Transcribe audio stream in realtime as you record.'**
  String get recordingRealtimeTranscribeSubtitle;

  /// Title of the dialog shown when the user taps Upload without having picked a course. A course is required before the recording can be uploaded.
  ///
  /// In en, this message translates to:
  /// **'Select a course first'**
  String get recordingCourseRequiredDialogTitle;

  /// Body text explaining that a course must be selected before uploading, because automatic analysis will not run without it.
  ///
  /// In en, this message translates to:
  /// **'Please choose a course for this lecture. Without one, analysis can\'t start and your notes won\'t be generated.'**
  String get recordingCourseRequiredDialogMessage;

  /// Confirm button on the 'select a course first' dialog. Tapping it opens the course picker.
  ///
  /// In en, this message translates to:
  /// **'Select course'**
  String get recordingCourseRequiredSelectButton;

  /// Title of a dialog shown when the user taps the Realtime Transcribe toggle while a recording is already in progress, explaining the setting is locked.
  ///
  /// In en, this message translates to:
  /// **'Can\'t change while recording'**
  String get recordingRealtimeLockedDialogTitle;

  /// Body text of the dialog explaining why the Realtime Transcribe toggle can't be changed mid-recording, and what to do instead.
  ///
  /// In en, this message translates to:
  /// **'Realtime transcribe can only be turned on or off before you start recording. Stop and start a new recording to change this setting.'**
  String get recordingRealtimeLockedDialogMessage;

  /// Title of the dialog shown when the user tries to turn on Realtime transcribe but their credit balance is below the minimum required.
  ///
  /// In en, this message translates to:
  /// **'Not enough credits'**
  String get recordingRealtimeCreditsDialogTitle;

  /// Body text of the not-enough-credits dialog informing the user of the minimum credit balance required for Realtime transcription.
  ///
  /// In en, this message translates to:
  /// **'Realtime transcription requires at least 30 remaining credits.'**
  String get recordingRealtimeCreditsDialogMessage;

  /// Button label to navigate to the credits page.
  ///
  /// In en, this message translates to:
  /// **'View Credits'**
  String get recordingRealtimeCreditsDialogConfirm;

  /// Title of the dialog shown when the user tries to turn on Realtime transcribe but their current plan doesn't include it (Max plan only).
  ///
  /// In en, this message translates to:
  /// **'Max plan required'**
  String get recordingRealtimeUpgradeDialogTitle;

  /// Body text explaining that Realtime transcribe is a Max-plan-only feature.
  ///
  /// In en, this message translates to:
  /// **'Realtime transcription during recording is available on the Max plan.'**
  String get recordingRealtimeUpgradeDialogMessage;

  /// Title of the dialog shown when the user tries to turn on Realtime transcribe but the app couldn't confirm their subscription status (offline, server error, etc.).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t verify your plan'**
  String get recordingRealtimeUnresolvedDialogTitle;

  /// Body text of the plan-unresolved dialog, asking the user to check their connection and retry turning on Realtime transcribe.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t confirm your subscription status. Check your connection and try again.'**
  String get recordingRealtimeUnresolvedDialogMessage;

  /// Persistent banner shown during recording when Realtime transcribe was turned off right before this recording started because the current plan doesn't include it.
  ///
  /// In en, this message translates to:
  /// **'Realtime transcription is off for this recording — it requires the Max plan. We\'ll transcribe it after you finish recording instead.'**
  String get recordingRealtimeDowngradedBannerRequiresUpgrade;

  /// Persistent banner shown during recording when Realtime transcribe was turned off right before this recording started because the credit balance was too low.
  ///
  /// In en, this message translates to:
  /// **'Realtime transcription is off for this recording — not enough credits. We\'ll transcribe it after you finish recording instead.'**
  String get recordingRealtimeDowngradedBannerInsufficientCredits;

  /// Persistent banner shown during recording when Realtime transcribe was turned off right before this recording started because the app couldn't confirm the subscription status.
  ///
  /// In en, this message translates to:
  /// **'Realtime transcription is off for this recording — we couldn\'t confirm your plan. We\'ll transcribe it after you finish recording instead.'**
  String get recordingRealtimeDowngradedBannerUnresolved;

  /// Generic button label used across upgrade-required dialogs to navigate to the Plans page.
  ///
  /// In en, this message translates to:
  /// **'View Plans'**
  String get upgradeRequiredViewPlansButton;

  /// Title of the dialog shown when the user turns on Realtime transcribe but the on-device speech model for the current recording language hasn't been downloaded yet.
  ///
  /// In en, this message translates to:
  /// **'Speech model required'**
  String get recordingSpeechModelDialogTitle;

  /// Body text of the speech-model-required dialog, asking the user to confirm downloading the on-device model for their selected recording language.
  ///
  /// In en, this message translates to:
  /// **'Realtime transcription needs this language\'s on-device speech model. Download it now?'**
  String get recordingSpeechModelDialogMessage;

  /// Confirm button label on the speech-model-required dialog; starts downloading the on-device speech model.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get recordingSpeechModelDownloadConfirm;

  /// Tooltip for the download button shown on the Realtime transcribe tile while the on-device speech model hasn't been downloaded yet.
  ///
  /// In en, this message translates to:
  /// **'Download speech model'**
  String get recordingSpeechModelDownloadTooltip;

  /// Tooltip for the button that pauses an in-progress speech model download on the Realtime transcribe tile.
  ///
  /// In en, this message translates to:
  /// **'Pause download'**
  String get recordingSpeechModelPauseTooltip;

  /// Tooltip for the button that resumes a paused speech model download on the Realtime transcribe tile.
  ///
  /// In en, this message translates to:
  /// **'Resume download'**
  String get recordingSpeechModelResumeTooltip;

  /// Tooltip for the button that retries a failed speech model download on the Realtime transcribe tile.
  ///
  /// In en, this message translates to:
  /// **'Retry download'**
  String get recordingSpeechModelRetryTooltip;

  /// Snackbar shown when the user tries to upload a picked local audio file without first selecting a course.
  ///
  /// In en, this message translates to:
  /// **'Please select a course before uploading'**
  String get recordingSelectCourseBeforeUploadSnackbar;

  /// Shared status text meaning an upload is currently in progress. Shown both inside the disabled Upload button and in the status area above the record button during the 'uploading' phase.
  ///
  /// In en, this message translates to:
  /// **'Uploading...'**
  String get recordingUploadingStatus;

  /// Primary call-to-action button label that submits/uploads the finished recording (or a selected local audio file).
  ///
  /// In en, this message translates to:
  /// **'Upload Recording'**
  String get recordingUploadButtonLabel;

  /// Status text shown while the app is waiting on the OS's microphone-permission prompt, before recording can start.
  ///
  /// In en, this message translates to:
  /// **'Requesting microphone permission...'**
  String get recordingRequestingPermissionStatus;

  /// Fallback single-word status text used only if a recording error occurred but no specific error message was available to show instead.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get recordingGenericErrorFallback;

  /// Button shown in the recording error state that deep-links out to the OS app-settings screen (e.g. so the user can grant microphone permission).
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get recordingOpenSettingsButton;

  /// Button shown in the recording error state that resets the recording flow so the user can retry from scratch.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get recordingTryAgainButton;

  /// Short status pill/badge label shown while a recording is paused. Reused in two places on the Recording page (a larger status pill and a small inline badge).
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get recordingStatusPaused;

  /// Short status pill/badge label shown while actively recording audio. Reused in two places on the Recording page (a larger status pill and a small inline badge).
  ///
  /// In en, this message translates to:
  /// **'Recording...'**
  String get recordingStatusRecording;

  /// Status text shown before the user has started recording (idle phase).
  ///
  /// In en, this message translates to:
  /// **'Ready to record'**
  String get recordingStatusReady;

  /// Title of the settings row that lets the user pick which language is used for on-device live transcription while recording.
  ///
  /// In en, this message translates to:
  /// **'Recording language'**
  String get recordingLanguageRowTitle;

  /// Subtitle of the 'Recording language' settings row. Kept generic and unrelated to speech-model download status, since model status is now shown on the Realtime Transcribe toggle instead.
  ///
  /// In en, this message translates to:
  /// **'Language used for transcription and analysis.'**
  String get recordingLanguageRowSubtitle;

  /// Subtitle of the 'Recording language' settings row when the on-device speech model failed to prepare. {message} is an already-localized, human-readable error string produced elsewhere in the app; this key only supplies the warning-emoji prefix and placement. Keep the ⚠️ emoji.
  ///
  /// In en, this message translates to:
  /// **'⚠️ {message}'**
  String recordingAsrModelErrorPrefix(String message);

  /// Subtitle of the 'Recording language' settings row in the normal (non-error) case, explaining what the on-device model is used for.
  ///
  /// In en, this message translates to:
  /// **'On-device speech model used for live captions.'**
  String get recordingOnDeviceModelSubtitle;

  /// Short label for a 'fun / interesting moment' reaction on the Live tab.
  ///
  /// In en, this message translates to:
  /// **'Interesting moment'**
  String get recordingMomentFunLabel;

  /// Short label for a 'difficult moment' reaction on the Live tab.
  ///
  /// In en, this message translates to:
  /// **'Difficult moment'**
  String get recordingMomentDifficultLabel;

  /// Short label for a 'revisit later' reaction on the Live tab.
  ///
  /// In en, this message translates to:
  /// **'Revisit later'**
  String get recordingMomentRevisitLabel;

  /// Short label for a user text note on the Live tab.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get recordingMomentNoteLabel;

  /// Header title of the live transcript card on the Recording page's Live tab.
  ///
  /// In en, this message translates to:
  /// **'LIVE TRANSCRIPTION'**
  String get recordingLiveTranscriptHeader;

  /// Status shown next to the mic level meter on the Live tab while the voice detector hears someone speaking.
  ///
  /// In en, this message translates to:
  /// **'Listening'**
  String get recordingLiveListeningLabel;

  /// Status shown next to the mic level meter on the Live tab while recording is running but nobody is speaking yet.
  ///
  /// In en, this message translates to:
  /// **'Waiting for speech'**
  String get recordingLiveWaitingForSpeechLabel;

  /// Status shown next to the mic level meter on the Live tab while the recording is paused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get recordingLivePausedLabel;

  /// Status shown next to the mic level meter on the Live tab before the on-device speech engine has finished starting up.
  ///
  /// In en, this message translates to:
  /// **'Getting ready...'**
  String get recordingLivePreparingLabel;

  /// Label shown beside a small spinner on the Live tab while the on-device engine is decoding audio into text.
  ///
  /// In en, this message translates to:
  /// **'Transcribing'**
  String get recordingLiveTranscribingLabel;

  /// Warning on the Live tab shown when the on-device engine had to discard audio it could not transcribe in time, reassuring the user that the server-side transcript is unaffected.
  ///
  /// In en, this message translates to:
  /// **'This device couldn\'t keep up, so part of the live text is missing. The full transcript will still arrive after the recording.'**
  String get recordingLiveDroppedNotice;

  /// Placeholder shown inline in the Live tab transcript for a time range where on-device transcription was intentionally paused (Live tab not visible or app backgrounded). Reassures the user that recording never stopped and the server-side transcript will fill the gap in.
  ///
  /// In en, this message translates to:
  /// **'Live text was paused here to save battery. The full transcript arrives in about a minute.'**
  String get recordingLiveSkippedGapNotice;

  /// Placeholder text inside the live transcript panel when recording has started but no speech has been transcribed yet.
  ///
  /// In en, this message translates to:
  /// **'Waiting for audio...'**
  String get recordingWaitingForAudio;

  /// Hint box shown on the Live tab when Realtime Transcribe is off, telling the user where to go to enable it (references the 'More Settings' section and 'Voice' tab by name — keep those consistent with how they're labeled elsewhere in the app).
  ///
  /// In en, this message translates to:
  /// **'Turn on Realtime Transcribe (Settings, Voice tab) to see live captions here.'**
  String get recordingRealtimeOffHint;

  /// Short caption under an icon on one of three reaction buttons (Interesting / Difficult / Revisit) on the Recording page's Live tab. Must stay very short to fit under the icon.
  ///
  /// In en, this message translates to:
  /// **'Interesting'**
  String get recordingReactionFunLabel;

  /// Short caption under the icon on the 'Difficult' reaction button on the Live tab. Must stay very short to fit under the icon.
  ///
  /// In en, this message translates to:
  /// **'Difficult'**
  String get recordingReactionDifficultLabel;

  /// Short caption under the icon on the 'Revisit' reaction button on the Live tab. Must stay very short to fit under the icon (shorter than the timeline's fuller 'Revisit later' wording).
  ///
  /// In en, this message translates to:
  /// **'Revisit'**
  String get recordingReactionRevisitLabel;

  /// Hint text inside the free-text note input field on the Live tab, inviting the student to type a quick note during the lecture. Casual tone.
  ///
  /// In en, this message translates to:
  /// **'Jot a quick note...'**
  String get recordingNoteInputHint;

  /// Empty-state hint shown in the moments timeline before the user has added any reactions or notes yet. Casual, instructive tone.
  ///
  /// In en, this message translates to:
  /// **'Tap a reaction or add a note below — it\'ll show up here.'**
  String get recordingMomentsEmptyHint;

  /// Header title of the bottom sheet used to pick a course to assign to the current recording.
  ///
  /// In en, this message translates to:
  /// **'Select Course'**
  String get coursePickerTitle;

  /// Cancel link in the course-picker bottom sheet's header; dismisses the sheet without changing the recording's selected course.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get coursePickerCancelButton;

  /// Hint text inside the search field at the top of the course-picker bottom sheet.
  ///
  /// In en, this message translates to:
  /// **'Search courses...'**
  String get coursePickerSearchHint;

  /// Error text shown in the course-picker sheet if the course list fails to load. {error} is the raw exception's toString() (technical, not pre-localized).
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String coursePickerErrorLoading(String error);

  /// Empty-state text in the course-picker sheet shown when the user hasn't created any courses at all.
  ///
  /// In en, this message translates to:
  /// **'No courses yet'**
  String get coursePickerEmptyNoCourses;

  /// Empty-state text in the course-picker sheet shown when the search query matches no courses (but the user does have courses).
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get coursePickerEmptySearchResults;

  /// Primary bottom button label in the course-picker sheet when a course is currently selected; confirms that selection and closes the sheet.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get coursePickerConfirmButton;

  /// Primary bottom button label in the course-picker sheet when no course is selected; lets the user proceed/close the sheet without assigning one.
  ///
  /// In en, this message translates to:
  /// **'Continue without Course'**
  String get coursePickerContinueWithoutCourseButton;

  /// Generic inline error fallback shown when an async provider (the lecture itself, or the course's lecture list) fails to load on the Lecture Viewer page. {error} is the raw exception's toString(), not pre-localized. Reused across a few async-loading fallbacks on this page.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String lectureViewerErrorPrefix(String error);

  /// Fallback body text shown if a lecture ID resolves to no record (e.g. a deleted lecture) on the Lecture Viewer page.
  ///
  /// In en, this message translates to:
  /// **'Lecture not found'**
  String get lectureViewerLectureNotFound;

  /// Fallback lecture title used when neither the user-set title nor the AI-generated title is available yet.
  ///
  /// In en, this message translates to:
  /// **'Untitled Lecture'**
  String get lectureViewerUntitledLecture;

  /// Fallback shown next to the lecture date when the lecture has no assigned course (so there's no course code to show). Very short; use your language's common 'not applicable' abbreviation if one exists, otherwise a short dash is fine.
  ///
  /// In en, this message translates to:
  /// **'N/A'**
  String get lectureViewerCourseCodeFallback;

  /// Placeholder body text shown instead of an AI-generated summary while analysis hasn't produced one yet.
  ///
  /// In en, this message translates to:
  /// **'This lecture is still being analyzed. The summary will appear here once it\'s ready.'**
  String get lectureViewerSummaryPlaceholder;

  /// Label inside a small tappable pill/chip near the top of the Lecture Viewer page, showing how many announcements exist for this lecture. Tapping it opens a bottom sheet listing them.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} announcement} other{{count} announcements}}'**
  String lectureViewerAnnouncementsChip(int count);

  /// Label inside a small tappable pill/chip near the top of the Lecture Viewer page, showing how many keywords exist for this lecture. Tapping it opens a bottom sheet listing them.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} keyword} other{{count} keywords}}'**
  String lectureViewerKeywordsChip(int count);

  /// Label inside a small pill/chip near the top of the Lecture Viewer page, showing how many topics were extracted from this lecture. Currently not tappable (informational only).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} topic} other{{count} topics}}'**
  String lectureViewerTopicsChip(int count);

  /// Title text inside one of two large square navigation cards on the Lecture Viewer page; taps into the Review Cards study mode for this lecture. Short label.
  ///
  /// In en, this message translates to:
  /// **'Review Cards'**
  String get lectureViewerReviewCardsTitle;

  /// Title text inside the second large square navigation card on the Lecture Viewer page; taps into the Deep Notes reading view for this lecture. Short label.
  ///
  /// In en, this message translates to:
  /// **'Deep Notes'**
  String get lectureViewerDeepNotesTitle;

  /// Small all-caps section header above a single featured fun-fact card on the Lecture Viewer page. Shown uppercase in English for visual style with letter-spacing; languages without case distinction can just use the natural phrase.
  ///
  /// In en, this message translates to:
  /// **'FUN FACT'**
  String get lectureViewerFunFactHeader;

  /// Button label to toggle expanding the sources accordion under a Fun Fact card.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get lectureViewerFunFactSourcesButton;

  /// Label on a full-width button/row at the bottom of the Lecture Viewer page that navigates to the full lecture transcript. Short label.
  ///
  /// In en, this message translates to:
  /// **'Transcript & Audio'**
  String get lectureViewerTranscriptButtonLabel;

  /// Snackbar shown when tapping a source-URL chip on a fun-fact card fails to open the link in the browser.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the link.'**
  String get lectureViewerFunFactLinkOpenFailedSnackbar;

  /// Snackbar shown if saving a like/dislike reaction on a fun-fact card fails. {error} is the raw exception's toString().
  ///
  /// In en, this message translates to:
  /// **'Failed to update reaction: {error}'**
  String lectureViewerReactionUpdateFailedSnackbar(String error);

  /// Fallback title shown for a keyword/term card when the keyword text itself is empty.
  ///
  /// In en, this message translates to:
  /// **'Untitled term'**
  String get lectureViewerUntitledTerm;

  /// Header title of the bottom sheet opened by tapping the announcements chip, listing all announcements for this lecture.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get lectureViewerAnnouncementsSheetTitle;

  /// Header title of the bottom sheet opened by tapping the keywords chip, listing all keyword/term cards for this lecture.
  ///
  /// In en, this message translates to:
  /// **'Keywords'**
  String get lectureViewerKeywordsSheetTitle;

  /// Header title of the bottom sheet opened by tapping the hero image collage or topics chip, listing all topics for this lecture.
  ///
  /// In en, this message translates to:
  /// **'Topics'**
  String get lectureViewerTopicsSheetTitle;

  /// Button label on a topic card inside the topics bottom sheet to jump to the review cards for that topic.
  ///
  /// In en, this message translates to:
  /// **'Review Cards'**
  String get lectureViewerTopicCardReviewCards;

  /// Button label on a topic card inside the topics bottom sheet to jump to the deep notes for that topic.
  ///
  /// In en, this message translates to:
  /// **'Deep Notes'**
  String get lectureViewerTopicCardDeepNotes;

  /// Empty-state text shown inside the topics bottom sheet when no topics are available.
  ///
  /// In en, this message translates to:
  /// **'No topics available yet'**
  String get lectureViewerTopicEmptyState;

  /// Empty-state text shown inside the announcements/keywords bottom sheet when that list has no items.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get lectureViewerInfoSheetEmptyState;

  /// Slim banner shown at the top of the Lecture Viewer once at least one piece of content has already been generated, but the processing job itself has terminally failed (some other piece never made it). Paired with a 'Start Over' button and tapping the banner opens the step-by-step details sheet.
  ///
  /// In en, this message translates to:
  /// **'Some content couldn\'t be generated'**
  String get lectureViewerPartialFailureBanner;

  /// Header title of the bottom sheet (opened from PipelineProgressBanner) that lists every pipeline step and its status via PipelineStepsList.
  ///
  /// In en, this message translates to:
  /// **'Analysis progress'**
  String get lectureViewerPipelineDetailsSheetTitle;

  /// Subtitle shown under a pipeline step's name on the lecture processing screen when that step (task) was cancelled and will not run. Short status word.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get pipelineStepsCancelledLabel;

  /// Subtitle shown under a pipeline step that failed but the backend is expected to auto-retry it soon (the job as a whole isn't marked failed yet). Keep the ellipsis, conveys an ongoing background process.
  ///
  /// In en, this message translates to:
  /// **'Retrying automatically…'**
  String get pipelineStepsRetryingAutomaticallyLabel;

  /// Subtitle shown under the pipeline step that is currently running, next to a small spinner icon.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get pipelineStepsInProgressLabel;

  /// Confirmation dialog body when the user retries a single completed pipeline step that nothing else depends on. {step} is the human-readable step name (already localized elsewhere, e.g. "Transcription"), shown inside quotes.
  ///
  /// In en, this message translates to:
  /// **'This will redo \"{step}\".'**
  String pipelineStepsRetryConfirmMessageSimple(String step);

  /// Confirmation dialog body when retrying a completed pipeline step that later steps depend on; warns those downstream steps will also be redone. {step} is the step being retried; {downstreamSteps} is a comma-separated list of already human-readable downstream step names. Keep the line break before the list.
  ///
  /// In en, this message translates to:
  /// **'This will redo \"{step}\" and re-run everything that depends on it:\n{downstreamSteps}.'**
  String pipelineStepsRetryConfirmMessageWithDownstream(
    String step,
    String downstreamSteps,
  );

  /// Title of the confirmation dialog shown before retrying a completed pipeline step.
  ///
  /// In en, this message translates to:
  /// **'Retry from here?'**
  String get pipelineStepsRetryDialogTitle;

  /// Confirm button label on the 'Retry from here?' dialog. Short label/verb, not a full sentence.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get pipelineStepsRetryConfirmButton;

  /// Snackbar shown if requesting a pipeline step retry throws an error. {error} is the raw exception's toString().
  ///
  /// In en, this message translates to:
  /// **'Retry failed: {error}'**
  String pipelineStepsRetryFailedSnackbar(String error);

  /// Tooltip on the small retry icon button next to a completed pipeline step, shown on long-press/hover.
  ///
  /// In en, this message translates to:
  /// **'Retry from here'**
  String get pipelineStepsRetryTooltip;

  /// Label on the 'Retry this step' button while a stuck/failed step's retry request is in flight.
  ///
  /// In en, this message translates to:
  /// **'Retrying...'**
  String get pipelineStepsRetryingLabel;

  /// Button label on a failed/stuck pipeline step card that lets the user manually retry just that step.
  ///
  /// In en, this message translates to:
  /// **'Retry this step'**
  String get pipelineStepsRetryThisStepButton;

  /// Dialog title shown when the user tries to start lecture analysis but has no active subscription/credit plan selected at all.
  ///
  /// In en, this message translates to:
  /// **'No Active Plan'**
  String get notStartedNoActivePlanTitle;

  /// Dialog title shown when the user tries to start lecture analysis but has used up all their available credits for the current period.
  ///
  /// In en, this message translates to:
  /// **'Out of Credits'**
  String get notStartedOutOfCreditsTitle;

  /// Body text of the dialog shown for the 'no active plan' case, explaining the user must pick a plan before analysis will run.
  ///
  /// In en, this message translates to:
  /// **'You need to select a plan before you can analyze lectures.'**
  String get notStartedNoAllocationMessage;

  /// Body text of the dialog shown for the 'out of credits' case, explaining the user's options (check balance or wait for renewal).
  ///
  /// In en, this message translates to:
  /// **'You\'ve used up your credits for this period. Check your balance or wait for your next renewal.'**
  String get notStartedOutOfCreditsMessage;

  /// Cancel button on the insufficient-credits dialog shown from the 'Ready to Analyze' screen; dismisses without navigating anywhere.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get notStartedCancelButton;

  /// Confirm button on the insufficient-credits dialog; navigates the user to the credit/plan detail screen.
  ///
  /// In en, this message translates to:
  /// **'View Credits'**
  String get notStartedViewCreditsButton;

  /// Headline shown on the Lecture Viewer's 'not started' state, once audio has finished uploading but AI analysis hasn't been triggered yet.
  ///
  /// In en, this message translates to:
  /// **'Ready to Analyze'**
  String get notStartedReadyTitle;

  /// Subtitle under the 'Ready to Analyze' headline, briefly explaining what starting analysis will produce.
  ///
  /// In en, this message translates to:
  /// **'The audio is ready. Generate transcript, summary, and notes with AI.'**
  String get notStartedReadySubtitle;

  /// Small inline label shown on the 'Ready to Analyze' screen while the uploaded audio is being fetched for playback preview.
  ///
  /// In en, this message translates to:
  /// **'Loading audio preview...'**
  String get notStartedAudioPreviewLoading;

  /// Small inline label shown on the 'Ready to Analyze' screen when fetching the uploaded audio for playback preview fails (e.g. offline). Does not block starting analysis.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load audio preview.'**
  String get notStartedAudioPreviewFailed;

  /// Warning banner shown on the 'Ready to Analyze' screen when the lecture has no course assigned yet, explaining analysis is blocked until one is chosen.
  ///
  /// In en, this message translates to:
  /// **'This lecture isn\'t assigned to a course yet. Analysis can\'t start until it is.'**
  String get notStartedNoCourseWarning;

  /// Button inside the no-course warning banner that opens the lecture-edit sheet so the user can assign a course.
  ///
  /// In en, this message translates to:
  /// **'Choose Course'**
  String get notStartedChooseCourseButton;

  /// Tooltip/label on the edit (pencil) icon button on the 'Ready to Analyze' screen, opening LectureEditSheet so the user can rename the lecture or change its course even when a course is already assigned (the no-course warning banner only appears when there is none).
  ///
  /// In en, this message translates to:
  /// **'Edit title & course'**
  String get notStartedEditTooltip;

  /// Banner shown on the 'Ready to Analyze' screen while chunk/master audio uploads are still queued or retrying. The Start Analysis button is disabled in this state because the backend would fail with a missing-audio error.
  ///
  /// In en, this message translates to:
  /// **'Still uploading the audio. Analysis will start automatically once the upload finishes.'**
  String get notStartedUploadingWarning;

  /// Variant of notStartedUploadingWarning shown when an audio upload job has already failed at least once and is waiting to retry. {error} is the last recorded error message.
  ///
  /// In en, this message translates to:
  /// **'Still uploading the audio — the connection seems unstable, so we\'re retrying in the background: {error}\nAnalysis will start automatically once the upload finishes.'**
  String notStartedUploadRetryingWarning(String error);

  /// Label on the disabled 'Start Analysis' button while the lecture's audio is still being uploaded.
  ///
  /// In en, this message translates to:
  /// **'Uploading audio...'**
  String get notStartedUploadingLabel;

  /// Small text button inside the 'still uploading' banner that stops the background upload retry loop. Does not delete the local audio file or asset — the upload can be resumed later. Short label.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get notStartedCancelUploadButton;

  /// Banner shown on the 'Ready to Analyze' screen after the user taps Cancel on an in-progress/retrying audio upload. Reassures them the local file is safe and paired with a Resume button.
  ///
  /// In en, this message translates to:
  /// **'Upload stopped. The recording is still on this device — resume anytime.'**
  String get notStartedUploadStoppedWarning;

  /// Button inside the 'upload stopped' banner that re-queues the cancelled upload job so it starts retrying again. Short label.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get notStartedResumeUploadButton;

  /// Label on the disabled 'Start Analysis' button while the lecture's audio upload has been manually stopped by the user (via notStartedCancelUploadButton) and not yet resumed.
  ///
  /// In en, this message translates to:
  /// **'Upload stopped'**
  String get notStartedUploadStoppedLabel;

  /// Label on the 'Start Analysis' button while the start-analysis request is in flight (shown with a spinner).
  ///
  /// In en, this message translates to:
  /// **'Starting...'**
  String get notStartedStartingLabel;

  /// Primary call-to-action button that kicks off AI analysis of the lecture's audio (transcript, summary, notes, etc).
  ///
  /// In en, this message translates to:
  /// **'Start Analysis'**
  String get notStartedStartAnalysisButton;

  /// Inline error text shown below the Start Analysis button if starting analysis fails for a reason other than insufficient credits (that case gets its own dialog instead). {error} is the raw error object's toString().
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String notStartedErrorPrefix(String error);

  /// Warning banner shown on the 'Ready to Analyze' screen when the background job that auto-triggers analysis after upload has failed at least once and is retrying. {error} is the last recorded error message.
  ///
  /// In en, this message translates to:
  /// **'We tried to start analysis automatically after upload, but it failed and will keep retrying in the background: {error}\nYou can also start it manually below.'**
  String notStartedAutoStartFailedWarning(String error);

  /// Headline shown in place of the Start Analysis button for a brief window after the analysis request has been sent locally but the server hasn't confirmed the job yet (closes a few-second gap that used to flash the Start Analysis button again right after upload finished).
  ///
  /// In en, this message translates to:
  /// **'Starting analysis...'**
  String get notStartedAnalysisStartingTitle;

  /// Subtitle under notStartedAnalysisStartingTitle.
  ///
  /// In en, this message translates to:
  /// **'This should only take a moment.'**
  String get notStartedAnalysisStartingSubtitle;

  /// Home screen banner title telling the user that one or more recordings were left on the device because the app was closed or crashed before they were saved. Tapping it opens the affected lecture. {count} is the number of such recordings.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 recording wasn\'t saved} other{{count} recordings weren\'t saved}}'**
  String recoveryBannerTitle(num count);

  /// Subtitle under recoveryBannerTitle on the Home screen recovery banner.
  ///
  /// In en, this message translates to:
  /// **'The audio is still on your device. Tap to review it.'**
  String get recoveryBannerSubtitle;

  /// Title of the bottom sheet listing every unsaved recording, shown when the Home recovery banner is tapped and there is more than one. {count} is the number of recordings.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 unsaved recording} other{{count} unsaved recordings}}'**
  String recoveryListSheetTitle(num count);

  /// Reassuring headline at the top of the recovery card, shown for a recording that was left on the device after the app was closed or crashed before it could be saved normally. Meant to immediately dispel the worry that the data is corrupted.
  ///
  /// In en, this message translates to:
  /// **'Your recording is safe'**
  String get recoverySafeTitle;

  /// Body text under recoverySafeTitle, explaining what happened in plain terms and that the audio itself is intact.
  ///
  /// In en, this message translates to:
  /// **'leFture didn\'t finish saving this recording last time — probably the app was closed or crashed. Nothing is lost: listen to it below, then choose what to do.'**
  String get recoverySafeSubtitle;

  /// Label showing when the recovered recording started, using the device's local date/time/weekday. {datetime} is a pre-formatted localized string (e.g. 'Thu, Aug 20, 2026 14:30').
  ///
  /// In en, this message translates to:
  /// **'Started {datetime}'**
  String recoveryStartedAtLabel(String datetime);

  /// Label showing the recovered recording's duration (mm:ss or h:mm:ss). {duration} is a pre-formatted string.
  ///
  /// In en, this message translates to:
  /// **'Length: {duration}'**
  String recoveryDurationLabel(String duration);

  /// Metadata chip on the recovery card indicating Realtime Transcribe was enabled during this recording.
  ///
  /// In en, this message translates to:
  /// **'Realtime transcription was on'**
  String get recoveryRealtimeOnLabel;

  /// Metadata chip on the recovery card indicating Realtime Transcribe was disabled during this recording.
  ///
  /// In en, this message translates to:
  /// **'Realtime transcription was off'**
  String get recoveryRealtimeOffLabel;

  /// Button to expand the metadata accordion on the recovery card.
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get recoveryViewDetails;

  /// Button to collapse the metadata accordion on the recovery card.
  ///
  /// In en, this message translates to:
  /// **'Hide details'**
  String get recoveryHideDetails;

  /// Label for the recording start date/time row in the recovery details accordion (first row, above Duration). The value is a pre-formatted localized datetime string.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get recoveryDetailStartedAt;

  /// Label for the duration row in the recovery details accordion.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get recoveryDetailDuration;

  /// Label for the language row in the recovery details accordion.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get recoveryDetailLanguage;

  /// Label for the realtime transcription row in the recovery details accordion.
  ///
  /// In en, this message translates to:
  /// **'Realtime transcription'**
  String get recoveryDetailRealtime;

  /// Status text indicating a feature is enabled.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get recoveryStatusOn;

  /// Status text indicating a feature is disabled.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get recoveryStatusOff;

  /// Progress label shown while the recovered recording is being converted from raw audio to a playable file. {percent} is 0-100, updated continuously so the user can see it isn't stuck.
  ///
  /// In en, this message translates to:
  /// **'Preparing playback... {percent}%'**
  String recoveryEncodingLabel(int percent);

  /// Headline shown when converting the recovered raw audio to a playable file failed (e.g. the file is genuinely corrupted or too short). Distinct from a merely-slow encode — this means it did not succeed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t prepare this recording'**
  String get recoveryEncodingFailedTitle;

  /// Button to retry preparing (encoding) a recovered recording after a failure.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get recoveryEncodingFailedRetryButton;

  /// Section header above the transcript shown on the recovery card.
  ///
  /// In en, this message translates to:
  /// **'Transcript'**
  String get recoveryTranscriptSectionTitle;

  /// Section header above the reactions shown on the recovery card when there are only moments/reactions recorded.
  ///
  /// In en, this message translates to:
  /// **'Reactions'**
  String get recoveryMomentsSectionTitle;

  /// Primary button on the recovery card that uploads the recovered recording and starts AI analysis, same outcome as the normal Start Analysis button elsewhere.
  ///
  /// In en, this message translates to:
  /// **'Start Analysis'**
  String get recoveryStartAnalysisButton;

  /// Button on the recovery card that permanently discards the recovered recording (audio file and local records).
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get recoveryDeleteButton;

  /// Secondary button on the recovery card that uploads the recovered recording to the server without starting AI analysis. Sets autoStartAnalysis to false so the lecture lands on the normal 'Ready to Analyze' screen with a manual Start Analysis button, instead of firing analysis automatically.
  ///
  /// In en, this message translates to:
  /// **'Upload Only'**
  String get recoveryUploadOnlyButton;

  /// Tooltip/label on the edit (pencil) icon button on the recovery card, opening the same LectureEditSheet used elsewhere in the app to set the lecture's title and course before deciding what to do with the recording.
  ///
  /// In en, this message translates to:
  /// **'Edit title & course'**
  String get recoveryEditTooltip;

  /// Confirmation dialog title before permanently discarding a recovered recording.
  ///
  /// In en, this message translates to:
  /// **'Delete this recording?'**
  String get recoveryDeleteConfirmTitle;

  /// Confirmation dialog body warning that deleting a recovered recording is permanent (it was never uploaded, so there's no server copy to fall back on).
  ///
  /// In en, this message translates to:
  /// **'This can\'t be undone. The audio was never uploaded, so deleting it here removes it for good.'**
  String get recoveryDeleteConfirmMessage;

  /// Destructive confirm button on the recovery delete confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get recoveryDeleteConfirmButton;

  /// Cancel button on the recovery delete confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get recoveryCancelButton;

  /// Tooltip on a bookmark icon button in the footer of a topic preview card (currently a placeholder/no-op action). Short label.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get topicPreviewSaveTooltip;

  /// Tooltip on a heart/favorite icon button in the footer of a topic preview card (currently a placeholder/no-op action). Short label.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get topicPreviewLikeTooltip;

  /// Button label in the footer of a topic preview card that opens the full deep-note content for this topic segment.
  ///
  /// In en, this message translates to:
  /// **'Read Note'**
  String get topicPreviewReadNoteButton;

  /// Title of the confirmation dialog shown when the user long-presses the progress icon to restart the whole analysis pipeline from scratch.
  ///
  /// In en, this message translates to:
  /// **'Start Over?'**
  String get processingViewStartOverDialogTitle;

  /// Body text of the start-over confirmation dialog, warning that all completed progress will be lost.
  ///
  /// In en, this message translates to:
  /// **'This restarts the whole analysis from scratch. Progress that\'s already completed will be discarded.'**
  String get processingViewStartOverDialogMessage;

  /// Destructive confirm button label on the start-over confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Start Over'**
  String get processingViewStartOverConfirmButton;

  /// Headline shown on the processing screen when the lecture's analysis job has failed.
  ///
  /// In en, this message translates to:
  /// **'Analysis Failed'**
  String get processingViewFailedTitle;

  /// Headline on the processing screen when analysis stopped because the recording contains no speech.
  ///
  /// In en, this message translates to:
  /// **'No speech detected'**
  String get taskFailureNoSpeechTitle;

  /// Explanation shown when analysis stopped because transcription found no speech. Retrying would give the same result, so no retry button is shown.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t hear anyone speaking in this recording, so there\'s nothing to analyze. Check that the microphone picked up the lecture.'**
  String get taskFailureNoSpeechMessage;

  /// Headline on the processing screen when analysis stopped because the lecture's audio file never reached the server.
  ///
  /// In en, this message translates to:
  /// **'Audio not uploaded'**
  String get taskFailureAudioNotUploadedTitle;

  /// Shown when analysis cannot start or stopped because the lecture's audio file has not been uploaded to the server.
  ///
  /// In en, this message translates to:
  /// **'This lecture\'s audio hasn\'t reached the server yet. Keep the app open until the upload finishes, then try again.'**
  String get taskFailureAudioNotUploadedMessage;

  /// Headline shown on the processing screen while the lecture's analysis job is actively running.
  ///
  /// In en, this message translates to:
  /// **'Analyzing Lecture...'**
  String get processingViewAnalyzingTitle;

  /// Progress readout under the headline on the processing screen, showing how many of the pipeline's steps have finished. {completed} and {total} are plain integers.
  ///
  /// In en, this message translates to:
  /// **'{completed} / {total} steps completed'**
  String processingViewStepsCompletedLabel(int completed, int total);

  /// Small hint text shown only while analysis is actively running (not failed), telling the user how to trigger a full restart via long-press.
  ///
  /// In en, this message translates to:
  /// **'Hold the icon above to start over from scratch.'**
  String get processingViewHoldToRestartHint;

  /// Button shown only while analysis is actively running (not failed), letting the user cancel the in-progress job without starting a new one (unlike Start Over, which cancels and immediately restarts). The job can be resumed manually later via Start Analysis.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get processingViewStopButton;

  /// Label on the Stop button while the cancel request is in flight.
  ///
  /// In en, this message translates to:
  /// **'Stopping...'**
  String get processingViewStoppingLabel;

  /// Confirmation dialog title shown when the user taps the Stop button in ProcessingView.
  ///
  /// In en, this message translates to:
  /// **'Stop analysis?'**
  String get processingViewStopDialogTitle;

  /// Confirmation dialog message explaining that Stop (unlike Start Over) is non-destructive and resumable — completed work isn't discarded, it just isn't picked back up until the user restarts manually.
  ///
  /// In en, this message translates to:
  /// **'This stops the current analysis. Any steps already completed are kept, and you can start it again manually at any time.'**
  String get processingViewStopDialogMessage;

  /// Confirm button label on the stop-analysis confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get processingViewStopConfirmButton;

  /// Snackbar shown when the Stop action's network call fails. {error} is the raw error object's toString().
  ///
  /// In en, this message translates to:
  /// **'Failed to stop: {error}'**
  String processingViewStopFailedSnackbar(String error);

  /// Label on the 'Start over from scratch' button while the restart request is in flight (shown with a spinner), only in the failed-job state.
  ///
  /// In en, this message translates to:
  /// **'Starting over...'**
  String get processingViewStartingOverLabel;

  /// Button shown only when the analysis job has failed; lets the user manually trigger a full restart (a text alternative to the long-press gesture used in the non-failed state).
  ///
  /// In en, this message translates to:
  /// **'Start over from scratch'**
  String get processingViewStartOverFromScratchButton;

  /// Label shown on the shared StatusView widget's action button while its isLoading flag is true, replacing whatever specific buttonLabel the caller passed in (e.g. 'Retry', 'Continue'). Must stay generic enough to fit any caller's button.
  ///
  /// In en, this message translates to:
  /// **'Processing...'**
  String get statusViewProcessingLabel;

  /// Short status label shown next to a failed lecture.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get statusViewFailedLabel;

  /// Headline shown while the recorded lecture audio is still uploading/syncing to the server, before any processing can begin.
  ///
  /// In en, this message translates to:
  /// **'Syncing Audio...'**
  String get statusScaffoldSyncingTitle;

  /// Subtitle under the syncing headline, asking the user to wait for the upload to finish.
  ///
  /// In en, this message translates to:
  /// **'Please wait for the upload to complete.'**
  String get statusScaffoldSyncingMessage;

  /// Headline shown when the app fails to fetch the lecture's analysis job status and cannot determine whether analysis has started yet.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t Load Status'**
  String get statusScaffoldErrorTitle;

  /// Subtitle explaining that the true analysis status is unknown due to a data fetch failure, so the Start Analysis button is intentionally withheld.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t confirm whether analysis has started. Please check your connection and try again.'**
  String get statusScaffoldErrorMessage;

  /// Button label to re-attempt fetching the lecture's analysis job status after a failure.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get statusScaffoldErrorRetryButton;

  /// AppBar title on the Credit Detail page, reached by tapping the credit card on My Account. Also reused as the 'Credits' label inside that credit card widget itself. Short label.
  ///
  /// In en, this message translates to:
  /// **'Credits'**
  String get creditDetailTitle;

  /// Tooltip on the AppBar refresh icon button of the Credit Detail page; manually re-fetches credit summary and usage history.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get creditDetailRefreshTooltip;

  /// Body text shown under a wifi-off icon when the credit summary fails to load on the Credit Detail page.
  ///
  /// In en, this message translates to:
  /// **'Could not load credit info. Check your connection and try again.'**
  String get creditDetailLoadErrorMessage;

  /// Short retry button/label, reused in two places on the Credit Detail page: below the credit-summary load error, and next to the usage-history load error.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get creditDetailRetryButton;

  /// Section header on the card showing the user's currently active subscription plan, on the Credit Detail page.
  ///
  /// In en, this message translates to:
  /// **'Current Plan'**
  String get creditDetailCurrentPlanTitle;

  /// Small all-caps pill badge next to the Current Plan header, indicating the plan is active. Keep it very short.
  ///
  /// In en, this message translates to:
  /// **'ACTIVE'**
  String get creditDetailActiveBadge;

  /// Fallback plan name shown on the Current Plan card if the specific plan's display name isn't available yet.
  ///
  /// In en, this message translates to:
  /// **'Active Plan'**
  String get creditDetailActivePlanFallback;

  /// Subtitle on the Current Plan card showing the plan's monthly credit allowance, e.g. '1200 credits / month'.
  ///
  /// In en, this message translates to:
  /// **'{credits} credits / month'**
  String creditDetailCreditsPerMonth(int credits);

  /// Fallback subtitle on the Current Plan card shown when no specific credit count is available for the active plan.
  ///
  /// In en, this message translates to:
  /// **'Enjoy full access to your lecture companion features.'**
  String get creditDetailFullAccessSubtitle;

  /// Section header on the card showing the user's current credit balance vs monthly allocation, on the Credit Detail page.
  ///
  /// In en, this message translates to:
  /// **'Monthly Credits'**
  String get creditDetailMonthlyCreditsTitle;

  /// Small caption under the credit balance bar showing when the monthly allowance next resets. {date} is a locale-formatted date string (e.g. 'Jan 5, 2026') produced by intl's DateFormat.yMMMd, already localized.
  ///
  /// In en, this message translates to:
  /// **'Resets on {date}'**
  String creditDetailResetsOn(String date);

  /// Small note shown on the current plan card when a downgrade/crossgrade is pending (scheduled but not yet effective). {date} is a locale-formatted date string produced by intl's DateFormat.yMMMd, already localized.
  ///
  /// In en, this message translates to:
  /// **'Switching to {planName} on {date}'**
  String creditDetailPendingPlanNote(String planName, String date);

  /// Headline on the plan-picker card shown to users who haven't claimed any plan yet, on the Credit Detail page.
  ///
  /// In en, this message translates to:
  /// **'No active plan'**
  String get creditDetailNoActivePlanTitle;

  /// Subtitle under the 'No active plan' headline, prompting the user to pick a plan.
  ///
  /// In en, this message translates to:
  /// **'Choose a plan to start generating lecture materials.'**
  String get creditDetailNoActivePlanSubtitle;

  /// Button on the No Active Plan card that navigates to the full Plans page.
  ///
  /// In en, this message translates to:
  /// **'View Plans'**
  String get creditDetailViewPlansUnsubscribedButton;

  /// Button on the Current Plan card (shown to users who already have an active plan) that navigates to the full Plans page, where paid App Store subscription tiers can be purchased.
  ///
  /// In en, this message translates to:
  /// **'View & Change Plans'**
  String get creditDetailViewPlansButton;

  /// Android-only replacement for creditDetailViewPlansButton. Avoids 'Change' wording since paid plan tiers cannot be purchased or changed in-app on Android (Google Play Consumption-only positioning).
  ///
  /// In en, this message translates to:
  /// **'View Plans'**
  String get creditDetailViewPlansButtonAndroid;

  /// Link/button shown below the free self-serve plan tile (for users with no active plan yet) that navigates to the full Plans page to see the paid App Store subscription tiers.
  ///
  /// In en, this message translates to:
  /// **'View Paid Plans'**
  String get creditDetailViewPaidPlansButton;

  /// Small text link/button next to the reset date caption on the monthly credit card, navigating to the credit purchase page.
  ///
  /// In en, this message translates to:
  /// **'Buy Credits ＞'**
  String get creditDetailBuyCreditsLink;

  /// Android-only replacement for creditDetailBuyCreditsLink. Avoids any 'buy/purchase' wording since the destination page has no in-app purchase capability on Android (Google Play Consumption-only positioning).
  ///
  /// In en, this message translates to:
  /// **'Additional Credits ＞'**
  String get creditDetailBuyCreditsLinkAndroid;

  /// AppBar title on the Credit Purchase page.
  ///
  /// In en, this message translates to:
  /// **'Buy Credits'**
  String get purchaseCreditsTitle;

  /// Android-only replacement for purchaseCreditsTitle. Avoids any 'buy/purchase' wording.
  ///
  /// In en, this message translates to:
  /// **'Additional Credits'**
  String get purchaseCreditsTitleAndroid;

  /// Header subtitle on the Credit Purchase page.
  ///
  /// In en, this message translates to:
  /// **'Add credits anytime. Never expire.'**
  String get purchaseCreditsTagline;

  /// Label above current credit balance display on Credit Purchase page.
  ///
  /// In en, this message translates to:
  /// **'Current Balance'**
  String get purchaseCreditsCurrentBalance;

  /// App Store disclosure text on the credit purchase page explaining charge to Apple ID account, no expiration, and automatic deduction.
  ///
  /// In en, this message translates to:
  /// **'Payment will be charged to your Apple ID account at confirmation of purchase. Purchased additional credits never expire and are automatically used when monthly credits run out.'**
  String get purchaseCreditsDisclosure;

  /// Android-only replacement for purchaseCreditsDisclosure, shown in a highlighted notice card instead of the plain Apple ID disclosure text. Intentionally plain text with no tappable link to the website, per Google Play Consumption-only positioning.
  ///
  /// In en, this message translates to:
  /// **'Additional credits can only be purchased on our website at <gold>lefture.tech</gold>. <b>In-app purchases are not available on Android</b> — please visit <gold>lefture.tech</gold> in a browser to buy credits.'**
  String get purchaseCreditsDisclosureAndroid;

  /// Badge indicating that purchased credit packs have no expiration date.
  ///
  /// In en, this message translates to:
  /// **'Never Expires'**
  String get purchaseCreditsNoExpiration;

  /// Subtitle on a credit pack card indicating the approximate number of lectures it covers.
  ///
  /// In en, this message translates to:
  /// **'Approx. {count} lectures'**
  String purchaseCreditsPackLectures(int count);

  /// Pill badge on the largest credit pack card.
  ///
  /// In en, this message translates to:
  /// **'BEST VALUE'**
  String get purchaseCreditsPackBestValue;

  /// Pill badge on the mid-tier credit pack card.
  ///
  /// In en, this message translates to:
  /// **'MOST POPULAR'**
  String get purchaseCreditsPackPopular;

  /// Pill badge on the starter credit pack card.
  ///
  /// In en, this message translates to:
  /// **'STARTER'**
  String get purchaseCreditsPackStarter;

  /// Title of the card on the Credit Detail page that shows the user's purchased (non-subscription, never-expiring) credit balance and lets them buy more.
  ///
  /// In en, this message translates to:
  /// **'Additional Credits'**
  String get creditDetailExtraCreditsTitle;

  /// Balance line on the Additional Credits card, showing how many purchased credits the user currently has.
  ///
  /// In en, this message translates to:
  /// **'{credits} credits available'**
  String creditDetailExtraCreditsBalance(int credits);

  /// Label on a button for purchasing one specific additional credit pack, e.g. '500 Credits — $4.99'.
  ///
  /// In en, this message translates to:
  /// **'{credits} Credits — {price}'**
  String creditDetailBuyCreditsPackButton(int credits, String price);

  /// Error text shown in the Additional Credits card if the list of purchasable credit packs fails to load.
  ///
  /// In en, this message translates to:
  /// **'Could not load credit packs. Pull to refresh and try again.'**
  String get creditDetailBuyCreditsLoadError;

  /// Error text shown in the plan-picker section if the list of claimable plans fails to load.
  ///
  /// In en, this message translates to:
  /// **'Could not load plans. Pull to refresh and try again.'**
  String get creditDetailPlansLoadError;

  /// Snackbar shown right after the user successfully claims/activates a plan from the plan-picker. Celebratory, brief.
  ///
  /// In en, this message translates to:
  /// **'{planName} activated!'**
  String creditDetailPlanActivatedSnackbar(String planName);

  /// Title of the error dialog shown if claiming/activating a plan fails.
  ///
  /// In en, this message translates to:
  /// **'Could not activate plan'**
  String get creditDetailActivateErrorTitle;

  /// Dismiss button on the 'Could not activate plan' error dialog.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get creditDetailOkButton;

  /// Subtitle on a claimable-plan tile in the plan-picker, combining the credit amount with its billing interval, e.g. '100 credits / month' or '300 credits / 3 months'.
  ///
  /// In en, this message translates to:
  /// **'{credits} credits {months, plural, one{/ month} other{/ {months} months}}'**
  String creditDetailPlanSubtitle(int credits, int months);

  /// Price label on a claimable-plan tile when the plan has no cost (price is null or zero).
  ///
  /// In en, this message translates to:
  /// **'\$0'**
  String get creditDetailPriceFree;

  /// Section header for the credit usage history list on the Credit Detail page.
  ///
  /// In en, this message translates to:
  /// **'Usage History'**
  String get creditDetailUsageHistoryTitle;

  /// Small caption next to the Usage History header, clarifying that entries are grouped hourly.
  ///
  /// In en, this message translates to:
  /// **'Hourly summary'**
  String get creditDetailHourlySummaryLabel;

  /// Inline error text shown if the credit usage history fails to load, next to a Retry button.
  ///
  /// In en, this message translates to:
  /// **'Could not load usage history.'**
  String get creditDetailUsageHistoryLoadError;

  /// Empty-state text shown in the Usage History section when there are no usage entries yet.
  ///
  /// In en, this message translates to:
  /// **'No recent usage activity recorded.'**
  String get creditDetailNoUsageActivity;

  /// Button below the first 10 usage history entries that expands the list to show the rest. {count} is how many additional entries remain hidden.
  ///
  /// In en, this message translates to:
  /// **'View More ({count} more)'**
  String creditDetailViewMoreButton(int count);

  /// Trailing amount on a usage-history row, showing the signed credit delta for that entry (e.g. '+50 credits' or '-3 credits'). {delta} is already formatted with its sign.
  ///
  /// In en, this message translates to:
  /// **'{delta} credits'**
  String creditDetailCreditsSuffix(String delta);

  /// Divider-style row in the usage history list marking the moment a subscription renewed into a new billing period (same plan). Shown as a plain label with no credit amount, since showing a negative number for the expired leftover would misleadingly read as a loss.
  ///
  /// In en, this message translates to:
  /// **'Renewed'**
  String get creditDetailHistoryRenewed;

  /// Divider-style row in the usage history list marking the moment the active plan changed (upgrade, downgrade, or falling back to the Free plan after a paid subscription ended). Shown as a plain label with no credit amount, for the same reason as creditDetailHistoryRenewed.
  ///
  /// In en, this message translates to:
  /// **'Plan Changed'**
  String get creditDetailHistoryPlanChanged;

  /// AppBar title of the Activity Records page when showing saved items (review cards, deep notes, keywords). Also reused as the 'Saved' tile title on the My Account page's Activity section, which links here.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get activityRecordsTitleSaved;

  /// AppBar title of the Activity Records page when showing liked items. Also reused as the 'Likes' tile title on the My Account page's Activity section.
  ///
  /// In en, this message translates to:
  /// **'Likes'**
  String get activityRecordsTitleLikes;

  /// AppBar title of the Activity Records page when showing disliked items. Also reused as the 'Dislikes' tile title on the My Account page's Activity section.
  ///
  /// In en, this message translates to:
  /// **'Dislikes'**
  String get activityRecordsTitleDislikes;

  /// AppBar title of the Activity Records page when showing announcements. Also reused as the 'Announcements' tile title on the My Account page's Activity section, and as the 'Announcements' filter chip label on the Trash view of this same page.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get activityRecordsTitleAnnouncements;

  /// AppBar title of the Activity Records page when showing soft-deleted items. Also reused as the 'Trash' tile title on the My Account page's Activity section.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get activityRecordsTitleTrash;

  /// Reused in two places on the Trash view of the Activity Records page: as the tooltip on the AppBar's delete-sweep icon, and as the destructive confirm button label inside the resulting 'Empty Trash?' confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Empty Trash'**
  String get activityRecordsEmptyTrashLabel;

  /// Informational banner at the top of the Trash view, explaining the auto-purge retention policy.
  ///
  /// In en, this message translates to:
  /// **'Items in Trash will be permanently deleted after 30 days.'**
  String get activityRecordsTrashRetentionBanner;

  /// Filter chip label meaning no sub-filter is applied; used across all variants (Saved/Likes/Dislikes/Announcements/Trash) of the Activity Records page's filter row. Must stay short.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get activityRecordsFilterAll;

  /// Filter chip label restricting the list to review-card items, shown on the Saved/Likes/Dislikes variants of the Activity Records page.
  ///
  /// In en, this message translates to:
  /// **'Review Cards'**
  String get activityRecordsFilterReviewCards;

  /// Filter chip label restricting the list to deep-note items, shown on the Saved/Likes/Dislikes variants of the Activity Records page.
  ///
  /// In en, this message translates to:
  /// **'Deep Notes'**
  String get activityRecordsFilterDeepNotes;

  /// Filter chip label restricting the list to keyword/term items, shown only on the Saved variant of the Activity Records page (keywords can be saved but not liked/disliked).
  ///
  /// In en, this message translates to:
  /// **'Keywords'**
  String get activityRecordsFilterKeywords;

  /// Filter chip label restricting the list to fun-fact items, shown on the Likes/Dislikes variants of the Activity Records page.
  ///
  /// In en, this message translates to:
  /// **'Fun Facts'**
  String get activityRecordsFilterFunFacts;

  /// Filter chip label restricting the announcements list to not-yet-completed announcements, on the Announcements variant of the Activity Records page.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get activityRecordsFilterActive;

  /// Filter chip label restricting the announcements list to completed announcements, on the Announcements variant of the Activity Records page.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get activityRecordsFilterCompleted;

  /// Filter chip label restricting the list to deleted courses, on the Trash variant of the Activity Records page.
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get activityRecordsFilterCourses;

  /// Filter chip label restricting the list to deleted lectures, on the Trash variant of the Activity Records page.
  ///
  /// In en, this message translates to:
  /// **'Lectures'**
  String get activityRecordsFilterLectures;

  /// Small counter text above the filter chips on the Activity Records page, showing how many items match the current filter.
  ///
  /// In en, this message translates to:
  /// **'{count} items found'**
  String activityRecordsItemsFoundCount(int count);

  /// Empty-state text shown when the current filter selection matches zero records on the Activity Records page.
  ///
  /// In en, this message translates to:
  /// **'No items match this filter.'**
  String get activityRecordsNoFilterMatch;

  /// Error text shown if the activity records list fails to load. {error} is the raw exception's toString(), not pre-localized.
  ///
  /// In en, this message translates to:
  /// **'Failed to load records: {error}'**
  String activityRecordsLoadFailed(String error);

  /// Caption on a trash-list row showing when the item was deleted and what kind of item it is. {date} is already formatted (e.g. 'Jan 5, 2026'); {type} is one of the already-localized type labels (Course/Lecture/Announcement/Item).
  ///
  /// In en, this message translates to:
  /// **'Deleted on {date} · {type}'**
  String activityRecordsDeletedOnLabel(String date, String type);

  /// Snackbar shown after successfully restoring a single item out of the Trash.
  ///
  /// In en, this message translates to:
  /// **'Item restored successfully.'**
  String get activityRecordsRestoredSnackbar;

  /// Title of the confirmation dialog shown when permanently deleting a single trashed item. {title} is that item's own title/name (user content, not pre-localized).
  ///
  /// In en, this message translates to:
  /// **'Delete {title}?'**
  String activityRecordsDeleteItemDialogTitle(String title);

  /// Body text of the permanent-delete confirmation dialog for a single trashed item, warning it's irreversible.
  ///
  /// In en, this message translates to:
  /// **'This item will be permanently deleted from both the local database and the cloud. This action cannot be undone.'**
  String get activityRecordsDeleteItemDialogMessage;

  /// Cancel button label, reused across the Activity Records page's two Trash confirmation dialogs (single-item delete and empty-trash).
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get activityRecordsCancelButton;

  /// Destructive confirm button label inside the single-item permanent-delete dialog on the Trash view.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get activityRecordsDeleteButton;

  /// Snackbar shown after successfully permanently deleting a single trashed item.
  ///
  /// In en, this message translates to:
  /// **'Item permanently deleted.'**
  String get activityRecordsItemDeletedSnackbar;

  /// Title of the confirmation dialog shown when the user taps the AppBar's empty-trash icon.
  ///
  /// In en, this message translates to:
  /// **'Empty Trash?'**
  String get activityRecordsEmptyTrashDialogTitle;

  /// Body text of the empty-trash confirmation dialog, warning that clearing the whole trash is irreversible.
  ///
  /// In en, this message translates to:
  /// **'All soft-deleted lectures, courses, announcements, and AI chats will be permanently deleted from both the local database and the cloud. This action cannot be undone.'**
  String get activityRecordsEmptyTrashDialogMessage;

  /// Snackbar shown after successfully emptying the entire trash with no failures.
  ///
  /// In en, this message translates to:
  /// **'Trash emptied successfully.'**
  String get activityRecordsEmptyTrashSuccessSnackbar;

  /// Snackbar shown after emptying the trash when some items failed to delete (e.g. network issue) and remain for a later retry.
  ///
  /// In en, this message translates to:
  /// **'{deletedCount} item(s) deleted, {failedCount} failed and remain in trash for retry.'**
  String activityRecordsEmptyTrashPartialFailureSnackbar(
    int deletedCount,
    int failedCount,
  );

  /// Short type label shown next to a deleted-course row's date on the Trash view, and used as the Trash filter chip label restricting to courses.
  ///
  /// In en, this message translates to:
  /// **'Course'**
  String get activityRecordsTypeLabelCourse;

  /// Short type label shown next to a deleted-lecture row's date on the Trash view, and used as the Trash filter chip label restricting to lectures.
  ///
  /// In en, this message translates to:
  /// **'Lecture'**
  String get activityRecordsTypeLabelLecture;

  /// Short type label shown next to a deleted-announcement row's date on the Trash view, and used as the Trash filter chip label restricting to announcements (singular, distinct from the plural activityRecordsTitleAnnouncements used elsewhere).
  ///
  /// In en, this message translates to:
  /// **'Announcement'**
  String get activityRecordsTypeLabelAnnouncement;

  /// Short type label shown next to a deleted AI chat conversation's date on the Trash view, and used as the Trash filter chip label restricting to AI chats.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get activityRecordsTypeLabelChat;

  /// Generic fallback type label shown next to a trashed row's date when the item's specific type isn't one of Course/Lecture/Announcement.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get activityRecordsTypeLabelItem;

  /// Small italic caption shown on a content card in the Saved list right after the user unsaves it, before the list refreshes; tapping the card's action icon again undoes the unsave. Keep the bullet separator.
  ///
  /// In en, this message translates to:
  /// **'Unsaved • Tap to undo'**
  String get activityRecordsUndoUnsaved;

  /// Small italic caption shown on a content card in the Likes/Dislikes list right after the user removes their reaction, before the list refreshes; tapping again undoes it. Keep the bullet separator.
  ///
  /// In en, this message translates to:
  /// **'Unreacted • Tap to undo'**
  String get activityRecordsUndoUnreacted;

  /// All-caps badge label on a content card in the Saved/Likes/Dislikes lists identifying it as a review card.
  ///
  /// In en, this message translates to:
  /// **'Review Card'**
  String get activityRecordsContentTypeReviewCard;

  /// All-caps badge label on a content card in the Saved/Likes/Dislikes lists identifying it as a deep note.
  ///
  /// In en, this message translates to:
  /// **'Deep Note'**
  String get activityRecordsContentTypeDeepNote;

  /// All-caps badge label on a content card in the Saved list identifying it as a saved keyword/term.
  ///
  /// In en, this message translates to:
  /// **'Keyword'**
  String get activityRecordsContentTypeKeyword;

  /// All-caps badge label on a content card in the Likes/Dislikes lists identifying it as a fun fact.
  ///
  /// In en, this message translates to:
  /// **'Fun Fact'**
  String get activityRecordsContentTypeFunFact;

  /// Generic fallback all-caps badge label on a content card when its specific type doesn't match a known category.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get activityRecordsContentTypeDefault;

  /// AppBar title of the My Account page (the main profile/settings hub).
  ///
  /// In en, this message translates to:
  /// **'My Account'**
  String get myAccountTitle;

  /// All-caps section header on the My Account page, above the About You/Interests/Future Dreams preview tiles.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get myAccountSectionProfile;

  /// All-caps section header on the My Account page, above the Saved/Likes/Dislikes/Announcements/Trash tiles.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get myAccountSectionActivity;

  /// All-caps section header on the My Account page, above the Transmissions tile.
  ///
  /// In en, this message translates to:
  /// **'Application'**
  String get myAccountSectionApplication;

  /// All-caps section header on the My Account page, above the language, legal, account, and sign-out settings groups.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get myAccountSectionSettings;

  /// Playful fallback display name shown in the My Account header when the user hasn't set a username yet.
  ///
  /// In en, this message translates to:
  /// **'Explorer'**
  String get myAccountDefaultDisplayName;

  /// Tooltip on the checkmark icon button that confirms an in-progress display-name edit on the My Account page header.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get myAccountSaveNameTooltip;

  /// Tooltip on the close/X icon button that discards an in-progress display-name edit on the My Account page header.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get myAccountCancelEditTooltip;

  /// Tooltip on the pencil icon button next to the display name on the My Account page header, which starts inline editing.
  ///
  /// In en, this message translates to:
  /// **'Edit Name'**
  String get myAccountEditNameTooltip;

  /// All-caps small label above the user's bio text, reused on both the My Account page's profile preview tile and the full Profile detail page.
  ///
  /// In en, this message translates to:
  /// **'ABOUT YOU'**
  String get myAccountAboutYouLabel;

  /// Placeholder text shown in place of the bio when the user hasn't written one yet, reused on both the My Account preview tile and the full Profile detail page.
  ///
  /// In en, this message translates to:
  /// **'No description set yet.'**
  String get myAccountAboutYouPlaceholder;

  /// All-caps small label above the user's interests text, reused on both the My Account page's profile preview tile and the full Profile detail page.
  ///
  /// In en, this message translates to:
  /// **'INTERESTS'**
  String get myAccountInterestsLabel;

  /// Placeholder text shown in place of the interests field when unset, reused on both the My Account preview tile and the full Profile detail page.
  ///
  /// In en, this message translates to:
  /// **'No interests set yet.'**
  String get myAccountInterestsPlaceholder;

  /// All-caps small label above the user's future-goals text, reused on both the My Account page's profile preview tile and the full Profile detail page.
  ///
  /// In en, this message translates to:
  /// **'FUTURE DREAMS'**
  String get myAccountFutureDreamsLabel;

  /// Placeholder text shown in place of the future-goals field when unset, reused on both the My Account preview tile and the full Profile detail page.
  ///
  /// In en, this message translates to:
  /// **'No future dream set yet.'**
  String get myAccountFutureDreamsPlaceholder;

  /// Text shown in place of the credit balance on the My Account page's credit card if fetching the summary fails.
  ///
  /// In en, this message translates to:
  /// **'Credits unavailable'**
  String get myAccountCreditsUnavailable;

  /// Text shown in place of the credit balance on the My Account page's credit card while the summary is still loading. Keep the ellipsis.
  ///
  /// In en, this message translates to:
  /// **'Loading credits…'**
  String get myAccountLoadingCredits;

  /// Tile title in the Application section of the My Account page; opens the app announcements/what's-new modal.
  ///
  /// In en, this message translates to:
  /// **'Transmissions'**
  String get myAccountTransmissionsTitle;

  /// Subtitle under the Transmissions tile on the My Account page, briefly describing what it contains.
  ///
  /// In en, this message translates to:
  /// **'What\'s new & updates'**
  String get myAccountTransmissionsSubtitle;

  /// Tile title on the My Account page to replay the intro slides.
  ///
  /// In en, this message translates to:
  /// **'App Introduction'**
  String get myAccountIntroductionTitle;

  /// Subtitle under the App Introduction tile on the My Account page.
  ///
  /// In en, this message translates to:
  /// **'Replay introduction slides'**
  String get myAccountIntroductionSubtitle;

  /// Tile title on the My Account page to revisit onboarding flow.
  ///
  /// In en, this message translates to:
  /// **'Onboarding'**
  String get myAccountOnboardingTitle;

  /// Subtitle under the Onboarding tile on the My Account page.
  ///
  /// In en, this message translates to:
  /// **'Revisit initial setup'**
  String get myAccountOnboardingSubtitle;

  /// Tile title on the My Account page for interactive app tutorial.
  ///
  /// In en, this message translates to:
  /// **'Tutorial'**
  String get myAccountTutorialTitle;

  /// Subtitle under the Tutorial tile on the My Account page.
  ///
  /// In en, this message translates to:
  /// **'Interactive guide'**
  String get myAccountTutorialSubtitle;

  /// Snackbar shown when tapping the Tutorial tile before it is implemented.
  ///
  /// In en, this message translates to:
  /// **'Tutorial will be available in a future update.'**
  String get myAccountTutorialComingSoonSnackbar;

  /// Tiny all-caps badge on the Transmissions tile shown when there are unread announcements. Must stay very short (fits a small pill).
  ///
  /// In en, this message translates to:
  /// **'NEW'**
  String get myAccountNewBadge;

  /// Snackbar shown if the user taps the Transmissions tile but there are currently no announcements to show.
  ///
  /// In en, this message translates to:
  /// **'No transmissions available at this time.'**
  String get myAccountNoTransmissionsSnackbar;

  /// Subtitle under the 'Saved' tile in the Activity section of the My Account page, listing which content types can be saved. Keep the middle-dot separators.
  ///
  /// In en, this message translates to:
  /// **'Review Cards · Deep Notes · Keywords'**
  String get myAccountSavedSubtitle;

  /// Subtitle under both the 'Likes' and 'Dislikes' tiles in the Activity section of the My Account page, listing which content types can be reacted to. Keep the middle-dot separators.
  ///
  /// In en, this message translates to:
  /// **'Review Cards · Deep Notes · Fun Facts'**
  String get myAccountLikesDislikesSubtitle;

  /// Subtitle under the 'Announcements' tile in the Activity section of the My Account page, clarifying the list includes already-completed announcements too.
  ///
  /// In en, this message translates to:
  /// **'Including completed ones'**
  String get myAccountAnnouncementsSubtitle;

  /// Subtitle under the 'Trash' tile in the Activity section of the My Account page.
  ///
  /// In en, this message translates to:
  /// **'Deleted courses, lectures & AI chats'**
  String get myAccountTrashSubtitle;

  /// Settings tile title on the My Account page that opens the language-selection sheet for the on-device recording/transcription language.
  ///
  /// In en, this message translates to:
  /// **'Recording Language'**
  String get myAccountRecordingLanguageTitle;

  /// Settings tile title on the My Account page that opens the language-selection sheet for the app's UI display language.
  ///
  /// In en, this message translates to:
  /// **'Display Language'**
  String get myAccountDisplayLanguageTitle;

  /// Settings tile title on the My Account page that navigates to the standalone permissions page.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get myAccountPermissionsTitle;

  /// Settings tile subtitle on the My Account page, under the Permissions title.
  ///
  /// In en, this message translates to:
  /// **'Microphone, notifications, background'**
  String get myAccountPermissionsSubtitle;

  /// AppBar title of the standalone permissions page reachable from Account settings.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get permissionsSettingsPageTitle;

  /// Settings tile title on the My Account page that navigates to the Privacy Policy document.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get myAccountPrivacyPolicyTitle;

  /// Settings tile title on the My Account page that navigates to the Terms of Service document.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get myAccountTermsOfServiceTitle;

  /// Settings tile title on the My Account page that navigates to the contact/support screen.
  ///
  /// In en, this message translates to:
  /// **'Contact Us'**
  String get myAccountContactUsTitle;

  /// Settings tile title on the My Account page (shown only for email/password accounts) that opens the Change Email bottom sheet.
  ///
  /// In en, this message translates to:
  /// **'Change Email'**
  String get myAccountChangeEmailTitle;

  /// Settings tile title on the My Account page (shown only for email/password accounts) that opens the Change Password bottom sheet.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get myAccountChangePasswordTitle;

  /// Settings tile title on the My Account page that opens the sheet for switching to a different OAuth login provider. Also reused as that sheet's own header title.
  ///
  /// In en, this message translates to:
  /// **'Change Login Method'**
  String get myAccountChangeLoginMethodTitle;

  /// Settings tile title on the My Account page (shown only for OAuth-only accounts) that opens the Change Account bottom sheet. Also reused as that sheet's own header title.
  ///
  /// In en, this message translates to:
  /// **'Change Account'**
  String get myAccountChangeAccountTitle;

  /// Destructive-styled settings tile title on the My Account page that signs the user out.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get myAccountSignOutTitle;

  /// Destructive-styled settings tile title on the My Account page that opens the account-deletion confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get myAccountDeleteAccountTitle;

  /// Title of the account-deletion confirmation dialog, next to a warning icon.
  ///
  /// In en, this message translates to:
  /// **'Delete Account?'**
  String get deleteAccountDialogTitle;

  /// Body warning text at the top of the account-deletion confirmation dialog, before the password/email confirmation field.
  ///
  /// In en, this message translates to:
  /// **'Are you absolutely sure you want to delete your account? All your recorded lectures, transcripts, and personal profile data will be permanently deleted. This action cannot be undone.'**
  String get deleteAccountDialogWarningMessage;

  /// Transient status line shown while the backend cold-starts before the delete-account request is sent.
  ///
  /// In en, this message translates to:
  /// **'Waking up backend service...'**
  String get deleteAccountDialogWakingBackendStatus;

  /// Transient status line shown while the delete-account request is in flight.
  ///
  /// In en, this message translates to:
  /// **'Deleting account...'**
  String get deleteAccountDialogDeletingStatus;

  /// Error message shown if the backend fails to warm up in time before the delete-account request can be sent.
  ///
  /// In en, this message translates to:
  /// **'The backend service is taking longer than usual to start. Please try again in a moment.'**
  String get deleteAccountDialogSlowBackendError;

  /// Instruction label above the password field in the delete-account dialog, shown only for email/password accounts.
  ///
  /// In en, this message translates to:
  /// **'Enter your password to confirm:'**
  String get deleteAccountDialogPasswordPrompt;

  /// Floating label text inside the password confirmation field of the delete-account dialog.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get deleteAccountDialogPasswordLabel;

  /// Instruction label above the email field in the delete-account dialog, shown only for OAuth-only accounts (no password to verify). {email} is the user's own current email address.
  ///
  /// In en, this message translates to:
  /// **'Type your email to confirm ({email}):'**
  String deleteAccountDialogEmailPrompt(String email);

  /// Floating label text inside the email confirmation field of the delete-account dialog.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get deleteAccountDialogEmailLabel;

  /// Instruction label above the username field in the delete-account dialog, shown for OAuth accounts without password.
  ///
  /// In en, this message translates to:
  /// **'Type your username to confirm ({username}):'**
  String deleteAccountDialogUsernamePrompt(String username);

  /// Floating label text inside the username confirmation field of the delete-account dialog.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get deleteAccountDialogUsernameLabel;

  /// Cancel button on the delete-account confirmation dialog; dismisses without deleting anything.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get deleteAccountDialogCancelButton;

  /// Destructive confirm button inside the delete-account dialog that actually submits the deletion request.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccountDialogConfirmButton;

  /// AppBar title of the Plans page, a pricing/upgrade screen reached from the account area.
  ///
  /// In en, this message translates to:
  /// **'Plans & Pricing'**
  String get plansTitle;

  /// Single-line marketing tagline under the Plans page title, above the plan tab bar. Should feel special/premium, short enough to fit on one line.
  ///
  /// In en, this message translates to:
  /// **'Get premium access on leFture'**
  String get plansTagline;

  /// All-caps badge shown on the pricing card that matches the user's currently active plan (matched by comparing the plan's monthly credit amount against the account's current allocation).
  ///
  /// In en, this message translates to:
  /// **'CURRENT PLAN'**
  String get plansCurrentPlanBadge;

  /// All-caps badge shown on the pricing card that the user's active plan is scheduled to switch to at the next renewal (a pending downgrade/crossgrade). Mutually exclusive with plansCurrentPlanBadge, since the pending target is by definition a different plan than the currently active one.
  ///
  /// In en, this message translates to:
  /// **'NEXT PLAN'**
  String get plansNextPlanBadge;

  /// Badge shown on the Standard tier card highlighting it as the most popular / recommended plan.
  ///
  /// In en, this message translates to:
  /// **'★ MOST POPULAR'**
  String get plansMostPopularBadge;

  /// Badge shown on the Max tier card highlighting it as the recommended plan.
  ///
  /// In en, this message translates to:
  /// **'★ RECOMMENDED'**
  String get plansRecommendedBadge;

  /// Badge shown on the Premium tier card highlighting it as the top-tier flagship plan.
  ///
  /// In en, this message translates to:
  /// **'✦ ULTIMATE'**
  String get plansUltimateBadge;

  /// Free trial length expressed in days, interpolated into trial labels. Kept in the store's own unit rather than converted, so the stated length always matches the real one.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String trialDurationDays(int count);

  /// Free trial length expressed in weeks, interpolated into trial labels.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 week} other{{count} weeks}}'**
  String trialDurationWeeks(int count);

  /// Free trial length expressed in calendar months, interpolated into trial labels. This is the unit the App Store and our Stripe trial are both configured in.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 month} other{{count} months}}'**
  String trialDurationMonths(int count);

  /// Free trial length expressed in years, interpolated into trial labels.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 year} other{{count} years}}'**
  String trialDurationYears(int count);

  /// Badge shown on a pricing card when the App Store says this Apple ID is still eligible for the product's free introductory offer. Replaces the RECOMMENDED badge while it applies. {duration} comes from trialDuration* (e.g. "1 month").
  ///
  /// In en, this message translates to:
  /// **'FREE TRIAL · {duration}'**
  String plansFreeTrialBadge(String duration);

  /// Disclosure line shown directly under the price on a pricing card with an available free trial, so the price is not read as being charged today.
  ///
  /// In en, this message translates to:
  /// **'Free for {duration}, then billed automatically. Cancel anytime.'**
  String plansFreeTrialPriceNote(String duration);

  /// Floating call-to-action button label shown instead of Continue/Upgrade when the selected plan starts with a free trial for this Apple ID.
  ///
  /// In en, this message translates to:
  /// **'Try Free for {duration}'**
  String plansStartFreeTrialButton(String duration);

  /// Disabled button label on a pricing card when it is the user's current plan, replacing the normal call-to-action.
  ///
  /// In en, this message translates to:
  /// **'Current Plan'**
  String get plansCurrentPlanButton;

  /// Button label on the onboarding plans step when the user already has this plan active (e.g. Free plan), allowing them to proceed through onboarding without making a purchase.
  ///
  /// In en, this message translates to:
  /// **'Continue with Current Plan'**
  String get plansContinueWithCurrentPlanButton;

  /// Button label on the Android onboarding plans step when the user already has an active subscription of any kind (claimed on web or another platform). Lets them proceed through onboarding without re-claiming or being offered the Free plan, since Android cannot change plans in-app.
  ///
  /// In en, this message translates to:
  /// **'Continue with {planName} Plan'**
  String plansContinueWithPlanButton(String planName);

  /// Disabled button label shown on the pricing card that matches the plan the user's subscription is already scheduled to switch to at the next renewal (see plansNextPlanBadge).
  ///
  /// In en, this message translates to:
  /// **'Already Scheduled'**
  String get plansScheduledButton;

  /// Button label shown on the current plan's card instead of the disabled plansCurrentPlanButton, only when a downgrade/crossgrade is pending. Tapping it re-purchases the currently active product, which cancels the pending scheduled change per Apple/RevenueCat's subscription-group behavior.
  ///
  /// In en, this message translates to:
  /// **'Keep Current Plan'**
  String get plansRevertButton;

  /// Disabled button label shown on a paid plan's card when its App Store product/price couldn't be loaded from RevenueCat yet.
  ///
  /// In en, this message translates to:
  /// **'Not Available'**
  String get plansUnavailableButton;

  /// Label of the floating action button pinned to the bottom of the Plans page, shown when the centered plan is actionable (claims the Free plan or starts an App Store purchase, depending on the plan). When the centered plan is already the user's current plan or has no available store price yet, the button instead shows plansCurrentPlanButton/plansUnavailableButton and is disabled.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get plansContinueButton;

  /// Button label to upgrade to a higher tier plan.
  ///
  /// In en, this message translates to:
  /// **'Upgrade'**
  String get plansUpgradeButton;

  /// Button label to downgrade to a lower tier plan.
  ///
  /// In en, this message translates to:
  /// **'Downgrade'**
  String get plansDowngradeButton;

  /// Continue-bar button label shown when the Free plan is selected while the user currently has an active paid store subscription. Tapping it does not switch the plan in-app (that must go through Apple's subscription management, per App Store policy) — it opens an informational dialog instead.
  ///
  /// In en, this message translates to:
  /// **'Manage Subscription'**
  String get plansManageSubscriptionButton;

  /// Title of the dialog shown when a user with an active paid plan taps the Free plan's continue button.
  ///
  /// In en, this message translates to:
  /// **'Manage Your Subscription'**
  String get plansManageSubscriptionTitle;

  /// Body text of the dialog explaining how to cancel a subscription via Apple's system, since the app cannot cancel it directly. Intentionally does not include a direct link/deep-link to App Store settings — the user must navigate there themselves.
  ///
  /// In en, this message translates to:
  /// **'Switching to the Free plan means canceling your current subscription, which Apple requires you to do from your device: open Settings, tap your name, then Subscriptions (or open the App Store app and tap your profile, then Subscriptions). Your current plan stays active — and your credits stay available — until the end of the current billing period.'**
  String get plansManageSubscriptionMessage;

  /// Title of the confirmation dialog shown before an Apple in-app purchase when the user is detected to already have an active Stripe (web) subscription.
  ///
  /// In en, this message translates to:
  /// **'You have an active web subscription'**
  String get plansWebSubscriptionActiveTitle;

  /// Body text explaining that continuing with the Apple purchase will trigger an automatic cancellation and prorated refund of the user's existing web (Stripe) subscription.
  ///
  /// In en, this message translates to:
  /// **'You\'re currently subscribed through the website. If you continue with this Apple purchase, your web subscription will be canceled automatically and you\'ll be refunded for the unused time on it.'**
  String get plansWebSubscriptionActiveMessage;

  /// Confirm button label for the dialog warning that continuing will cancel+refund the user's web subscription.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get plansWebSubscriptionActiveConfirmButton;

  /// Cancel button label for the dialog warning about the active web subscription; dismissing it aborts the Apple purchase.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get plansWebSubscriptionActiveCancelButton;

  /// Title of the informational (OK-only) dialog shown after a successful Apple purchase when the app failed to automatically cancel the user's existing web subscription.
  ///
  /// In en, this message translates to:
  /// **'Your web subscription is still active'**
  String get plansWebSubscriptionCancelFailedTitle;

  /// Body text reassuring the user that the backend retries the cancellation automatically (via a periodic patrol job) after a failed immediate attempt.
  ///
  /// In en, this message translates to:
  /// **'Your new plan is active, but we couldn\'t automatically cancel your web subscription just now. We\'ll keep retrying automatically — no action is needed from you.'**
  String get plansWebSubscriptionCancelFailedMessage;

  /// Required App Store subscription disclosure paragraph shown in the scrollable area below the plan cards, per Apple App Review Guideline 3.1.2 (must disclose subscription length, auto-renewal, and that payment is charged to the Apple ID account). Also clarifies that downgrades are deferred to the next renewal, matching Apple's own StoreKit subscription-group behavior.
  ///
  /// In en, this message translates to:
  /// **'leFture subscriptions renew automatically each month unless canceled at least 24 hours before the end of the current period. Payment will be charged to your Apple ID account at confirmation of purchase. You can manage or cancel your subscription anytime in your device\'s account settings. Plan downgrades take effect at the start of your next billing period, not immediately — your current plan and credits stay active until then.'**
  String get plansDisclosure;

  /// Android-only replacement for plansDisclosure, shown in a highlighted notice card instead of the plain Apple ID disclosure text. Google Play Consumption-only positioning: intentionally plain text with no tappable link to the website.
  ///
  /// In en, this message translates to:
  /// **'Paid plans can only be purchased on our website at <gold>lefture.tech</gold>. <b>In-app purchases are not available on Android</b> — please visit <gold>lefture.tech</gold> in a browser to subscribe.'**
  String get plansDisclosureAndroid;

  /// Android-only onboarding button shown below the plan disclosure notice, in the normal scroll flow (not floating). Unlike the shared Continue button, this is always fixed to activating the Free plan regardless of which plan card is currently selected in the carousel — it lets the user proceed through onboarding without any purchase capability.
  ///
  /// In en, this message translates to:
  /// **'Start with the Free plan'**
  String get plansStartFreeButton;

  /// Title of the dialog shown after a user successfully schedules a downgrade to a lower-tier paid plan (or to Free) from a paid plan. Replaces the old generic snackbar.
  ///
  /// In en, this message translates to:
  /// **'Plan Change Scheduled'**
  String get plansDowngradeDialogTitle;

  /// Body text of the downgrade-scheduled dialog. Explains the non-obvious deferred-downgrade behavior (matches Apple's StoreKit subscription-group semantics) so the user doesn't think nothing happened or that they lost their current plan immediately.
  ///
  /// In en, this message translates to:
  /// **'Your plan will switch at the start of your next billing period — not right now. Until then, you\'ll keep your current plan and credits, and you can change your mind anytime.'**
  String get plansDowngradeDialogMessage;

  /// Title of the dialog shown when a user with a pending downgrade/crossgrade taps plansRevertButton (Keep Current Plan). Guides them to Apple's own subscription management screen, since the app cannot cancel a scheduled plan change on its own — an earlier attempt to do this by re-purchasing the current plan via the app was found not to reliably work.
  ///
  /// In en, this message translates to:
  /// **'Cancel the Scheduled Change'**
  String get plansRevertGuideDialogTitle;

  /// Body text explaining how to cancel a scheduled downgrade via Apple's subscription management screen.
  ///
  /// In en, this message translates to:
  /// **'To cancel this scheduled change and stay on your current plan, open your subscription settings in the App Store and select your current plan again.'**
  String get plansRevertGuideDialogMessage;

  /// Dismiss button on the revert-guide dialog that closes it without opening the App Store.
  ///
  /// In en, this message translates to:
  /// **'Not Now'**
  String get plansRevertGuideDialogDismissButton;

  /// Primary button on the revert-guide dialog that opens Apple's subscription management screen (apps.apple.com/account/subscriptions).
  ///
  /// In en, this message translates to:
  /// **'Open App Store'**
  String get plansRevertGuideDialogOpenButton;

  /// Title of the celebratory dialog shown immediately after a successful upgrade purchase (or first-time paid plan purchase), with the newly purchased plan's name interpolated.
  ///
  /// In en, this message translates to:
  /// **'Welcome to {planName}!'**
  String plansUpgradeDialogTitle(String planName);

  /// Body text of the celebratory upgrade dialog. 'On their way' reflects that credit granting happens asynchronously via the RevenueCat webhook, not instantly.
  ///
  /// In en, this message translates to:
  /// **'Your new plan is active now, and your credits are on their way.'**
  String get plansUpgradeDialogMessage;

  /// Dismiss button of the celebratory upgrade dialog. Deliberately more enthusiastic than the plain 'OK' used elsewhere, to match the celebratory tone.
  ///
  /// In en, this message translates to:
  /// **'Let\'s go!'**
  String get plansUpgradeDialogButton;

  /// First row of the feature checklist shown on plan cards. Generating review cards and fun facts (available on all plans).
  ///
  /// In en, this message translates to:
  /// **'Review Cards & Fun Facts generation'**
  String get plansFeatureReviewCardsFunFacts;

  /// Second row of the feature checklist shown on plan cards. Full DeepNotes generation (available from Lite tier and up).
  ///
  /// In en, this message translates to:
  /// **'DeepNotes (detailed notes) generation'**
  String get plansFeatureDeepNotes;

  /// Third row of the feature checklist shown on plan cards. Viewing transcripts and source citation search (available from Core tier and up).
  ///
  /// In en, this message translates to:
  /// **'Transcript, audio playback & source search'**
  String get plansFeatureTranscriptSourceSearch;

  /// Fourth row of the feature checklist shown on plan cards. Generating keywords and announcements (available from Core tier and up).
  ///
  /// In en, this message translates to:
  /// **'Keyword & announcement generation'**
  String get plansFeatureKeywordsAnnouncements;

  /// Fifth row of the feature checklist shown on plan cards. Real-time audio transcription (available on Max tier only).
  ///
  /// In en, this message translates to:
  /// **'Real-time transcription'**
  String get plansFeatureRealtimeTranscription;

  /// Highlight banner on plan card showing monthly credit allowance, e.g. 2,000 credits / month.
  ///
  /// In en, this message translates to:
  /// **'{credits} credits / month'**
  String plansCreditsPerMonth(String credits);

  /// Subtitle in the credit highlight banner showing approximate weekly lecture recording capability based on monthly credits.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Approx. {count} lecture / week} other{Approx. {count} lectures / week}}'**
  String plansWeeklyLecturesEstimate(int count);

  /// Text button on the Plans page (near the legal disclosure links) that lets a user restore a previous App Store purchase, e.g. after reinstalling the app or switching devices. Required by Apple App Review guidelines for subscription apps.
  ///
  /// In en, this message translates to:
  /// **'Restore Purchases'**
  String get plansRestorePurchasesButton;

  /// Title of dialog shown after restoring purchases.
  ///
  /// In en, this message translates to:
  /// **'Restore Purchases'**
  String get plansRestorePurchasesTitle;

  /// Dialog message shown after successfully restoring an active subscription.
  ///
  /// In en, this message translates to:
  /// **'Purchases restored'**
  String get plansRestorePurchasesSuccessMessage;

  /// Dialog message shown when no active subscription is found during restore.
  ///
  /// In en, this message translates to:
  /// **'No active subscriptions found.'**
  String get plansRestorePurchasesNotFound;

  /// Dialog message shown when the store receipt is already linked to another user account.
  ///
  /// In en, this message translates to:
  /// **'This purchase is already linked to another account.'**
  String get plansRestorePurchasesAlreadyInUse;

  /// Dialog message shown if restoring purchases fails with an unexpected error.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t restore purchases. Please try again.'**
  String get plansRestorePurchasesErrorMessage;

  /// iOS-only text link on the Plans page footer (next to Restore Purchases) that opens Apple's offer code redemption sheet, so a user can enter a promotional subscription code.
  ///
  /// In en, this message translates to:
  /// **'Redeem Code'**
  String get plansRedeemCodeButton;

  /// Title of dialogs shown after the user closes Apple's offer code redemption sheet.
  ///
  /// In en, this message translates to:
  /// **'Redeem Code'**
  String get plansRedeemCodeTitle;

  /// Dialog message shown when the App Store accepted the offer code but the new plan is not reflected on the account yet.
  ///
  /// In en, this message translates to:
  /// **'Your code was redeemed. It may take a few minutes for your plan to update.'**
  String get plansRedeemCodePendingMessage;

  /// Progress dialog message shown after the user closes Apple's offer code sheet, while the app waits to see whether a code was redeemed.
  ///
  /// In en, this message translates to:
  /// **'Checking your code…'**
  String get plansRedeemCodeCheckingMessage;

  /// Progress dialog message shown once the redeemed code is detected, while the new plan is being applied to the account.
  ///
  /// In en, this message translates to:
  /// **'Code accepted. Updating your plan…'**
  String get plansRedeemCodeApplyingMessage;

  /// Dialog message shown when the code redemption progress dialog finishes without detecting a new subscription (the user may have cancelled, or the purchase may need to be restored).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t confirm a redeemed code. If you closed the code screen without redeeming, there\'s nothing to do. If you did redeem a code, tap Restore Purchases.'**
  String get plansRedeemCodeNotDetectedMessage;

  /// Button in the code redemption progress dialog that dismisses it and stops waiting.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get plansRedeemCodeCloseButton;

  /// Dialog message shown if opening Apple's offer code redemption sheet or checking its result fails with an unexpected error.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open code redemption. Please try again.'**
  String get plansRedeemCodeErrorMessage;

  /// Error message shown on the Plans page when the plan list or store pricing fails to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load plans. Please try again.'**
  String get plansLoadError;

  /// Title of the dialog shown when a purchase or free-plan claim fails on the Plans page.
  ///
  /// In en, this message translates to:
  /// **'Something Went Wrong'**
  String get plansPurchaseErrorTitle;

  /// Body text of the dialog shown when a purchase or free-plan claim fails on the Plans page.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t complete that. Please try again.'**
  String get plansPurchaseErrorMessage;

  /// Title of the dialog shown when a user tries to claim the Free plan on a device that already claimed it on another account.
  ///
  /// In en, this message translates to:
  /// **'Free Trial Already Used'**
  String get plansDeviceAlreadyClaimedTitle;

  /// Message of the dialog shown when a user tries to claim the Free plan on a device that already claimed it on another account.
  ///
  /// In en, this message translates to:
  /// **'The free trial has already been used on this device. To record lectures, please subscribe to a plan or sign in with your original account.\n\nIf you need help, please contact support.'**
  String get plansDeviceAlreadyClaimedMessage;

  /// Button in the device already claimed dialog that opens the contact/support page.
  ///
  /// In en, this message translates to:
  /// **'Contact Support'**
  String get plansContactSupportButton;

  /// Success-state headline in the Change Password bottom sheet, shown after the reset email was sent.
  ///
  /// In en, this message translates to:
  /// **'Reset Link Sent'**
  String get changePasswordResetSentTitle;

  /// Success-state body message in the Change Password bottom sheet. {email} is the user's own account email address.
  ///
  /// In en, this message translates to:
  /// **'We have sent a password reset link to your email address ({email}). Please check your inbox and click the link to set your new password.'**
  String changePasswordResetSentMessage(String email);

  /// Button that dismisses the bottom sheet after a successful action; reused in both the Change Password sheet's success state and the Change Email sheet's success state.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get changePasswordCloseButton;

  /// Headline at the top of the Change Password bottom sheet, before submission. Also matches the settings tile label that opens this sheet (myAccountChangePasswordTitle).
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get changePasswordTitle;

  /// Instruction text under the Change Password sheet's headline, explaining the current-password-verification flow.
  ///
  /// In en, this message translates to:
  /// **'Enter your current password to verify your identity and send a reset link to your email.'**
  String get changePasswordSubtitle;

  /// Error message shown in the Change Password sheet if the backend email service fails to warm up in time. Also reused verbatim in the Change Email sheet for the same cold-start scenario.
  ///
  /// In en, this message translates to:
  /// **'The email service is taking longer than usual to start. Please try again in a moment.'**
  String get changePasswordSlowServerError;

  /// Floating label text inside the current-password field on the Change Password sheet.
  ///
  /// In en, this message translates to:
  /// **'Current Password'**
  String get changePasswordCurrentPasswordLabel;

  /// Form validation error shown if the user submits the Change Password sheet with an empty current-password field.
  ///
  /// In en, this message translates to:
  /// **'Please enter your current password'**
  String get changePasswordCurrentPasswordRequiredError;

  /// Validation error shown in the Change Email sheet if the entered new email is identical to the account's current email.
  ///
  /// In en, this message translates to:
  /// **'New email must be different from current email'**
  String get changeEmailDifferentRequiredError;

  /// Transient status line shown under a loading spinner while the Change Email sheet's verification email is being sent.
  ///
  /// In en, this message translates to:
  /// **'Sending verification email...'**
  String get changeEmailSendingVerificationStatus;

  /// Success-state headline in the Change Email bottom sheet, shown after the verification email was sent.
  ///
  /// In en, this message translates to:
  /// **'Verification Email Sent'**
  String get changeEmailVerificationSentTitle;

  /// Success-state body message in the Change Email bottom sheet, explaining both inboxes need to confirm the change.
  ///
  /// In en, this message translates to:
  /// **'A verification link has been sent to both your current email and new email. Please verify the change from both boxes to complete the update.'**
  String get changeEmailVerificationSentMessage;

  /// Headline at the top of the Change Email bottom sheet, before submission. Also matches the settings tile label that opens this sheet (myAccountChangeEmailTitle).
  ///
  /// In en, this message translates to:
  /// **'Change Email'**
  String get changeEmailTitle;

  /// Instruction text under the Change Email sheet's headline, showing the account's current email for reference. {email} is the user's own current email address.
  ///
  /// In en, this message translates to:
  /// **'Your current email address is {email}'**
  String changeEmailCurrentEmailLabel(String email);

  /// Floating label text inside the new-email field on the Change Email sheet.
  ///
  /// In en, this message translates to:
  /// **'New Email Address'**
  String get changeEmailNewLabel;

  /// Form validation error shown if the user submits the Change Email sheet with an empty new-email field.
  ///
  /// In en, this message translates to:
  /// **'Please enter a new email'**
  String get changeEmailRequiredError;

  /// Form validation error shown if the new-email field fails basic format validation on the Change Email sheet.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address'**
  String get changeEmailInvalidError;

  /// Primary submit button label on the Change Email sheet's form.
  ///
  /// In en, this message translates to:
  /// **'Confirm Change'**
  String get changeEmailConfirmButton;

  /// AppBar title of the full Profile detail page (About You/Interests/Future Dreams), reached by tapping a preview tile on My Account.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get userProfileDetailTitle;

  /// Tooltip on the AppBar edit-pencil icon of the Profile detail page; opens the profile-editing bottom sheet.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get userProfileDetailEditTooltip;

  /// Small caption under the Change Login Method sheet's title, showing which OAuth provider is currently linked. {provider} is already upper-cased (e.g. 'GOOGLE') or the changeAuthProviderUnknownProvider fallback text; not further translated.
  ///
  /// In en, this message translates to:
  /// **'Current: {provider}'**
  String changeAuthProviderCurrentLabel(String provider);

  /// Fallback value shown in changeAuthProviderCurrentLabel if the current auth provider can't be determined. Short word.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get changeAuthProviderUnknownProvider;

  /// Small reassurance note at the bottom of the Change Login Method sheet. Keep the ※ reference-mark symbol as a visual note-marker.
  ///
  /// In en, this message translates to:
  /// **'※ Changing your login method will update your authentication settings. You can switch back anytime.'**
  String get changeAuthProviderFooterNote;

  /// Small caption under the Change Account sheet's title, showing the currently linked account's email (or the provider name if the email isn't available). {value} is either an email address or an already-resolved provider display name (e.g. 'Google'), neither of which is further translated.
  ///
  /// In en, this message translates to:
  /// **'Current: {value}'**
  String changeAccountCurrentLabel(String value);

  /// Primary button label on the Change Account sheet, prompting the user to pick another account with the same OAuth provider. {provider} is the provider's display name ('Google' or 'Apple'), a brand name kept untranslated.
  ///
  /// In en, this message translates to:
  /// **'Choose a different {provider} account'**
  String changeAccountButtonLabel(String provider);

  /// Save button in the top-right of a bottom sheet header, shared verbatim across the Course/Lecture/Announcement edit-or-create sheets (course_create_sheet.dart, lecture_edit_sheet.dart, announcement_edit_sheet.dart). Shows a small spinner in its place while the submit request is in flight. Short label, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get courseSheetSaveButton;

  /// Shared fallback/empty-state text meaning a course has no announcements. Used both as the placeholder text inside the Course page's announcement-preview card (when the course has none) and as the empty-state message in the Course Announcements bottom sheet (when the active-announcements list for that course is empty).
  ///
  /// In en, this message translates to:
  /// **'No announcements yet'**
  String get courseNoAnnouncementsLabel;

  /// AppBar title on the top-level Course list page (shown when no specific course is selected, displaying all courses grouped by year/term).
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get coursePageTitle;

  /// Label of the link shown above the course metadata on a single course's page, followed by a right chevron. It names where this course lives rather than acting as a back button, and tapping it opens the top-level Course list page. Keep it a short place name (the destination page's own title), not a sentence like 'Back to Courses'.
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get coursePageBackToCoursesLabel;

  /// Label reused on two buttons that both open the course-creation sheet on the Course list page: the floating action button, and the call-to-action button shown in the empty-courses state. Short label, fits next to a '+' icon.
  ///
  /// In en, this message translates to:
  /// **'New Course'**
  String get coursePageNewCourseButton;

  /// Inline error text shown on the Course list page if the course list fails to load. {error} is the raw exception's toString(), not pre-localized.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String coursePageLoadError(String error);

  /// Headline shown on the Course list page's empty state when the user has no courses at all yet.
  ///
  /// In en, this message translates to:
  /// **'No courses yet'**
  String get coursePageEmptyTitle;

  /// Subtitle under the empty-state headline on the Course list page, encouraging the user to tap the New Course button below it.
  ///
  /// In en, this message translates to:
  /// **'Create your first course to get started'**
  String get coursePageEmptySubtitle;

  /// Section heading shown on the Course list page grouping courses that have no Year attribute set, sorted to the bottom of the year list. Short label, matches the style of an actual year value like '2026' since it's displayed in the same heading slot.
  ///
  /// In en, this message translates to:
  /// **'No Year'**
  String get coursePageNoYearLabel;

  /// Sub-heading shown on the Course list page (nested under a year section) grouping courses that have no Term attribute set. Short label, matches the style of an actual term value like 'Fall' since it's displayed in the same heading slot.
  ///
  /// In en, this message translates to:
  /// **'No Term'**
  String get coursePageNoTermLabel;

  /// Section header above the Topic Map preview card on the Course detail page (the per-course lecture list view).
  ///
  /// In en, this message translates to:
  /// **'Topic Map'**
  String get coursePageTopicMapTitle;

  /// Label shown over the Topic Map preview card while a stale topic map is being recreated in the background (with a small spinner above it). Keep the ellipsis.
  ///
  /// In en, this message translates to:
  /// **'Recreating…'**
  String get coursePageTopicMapRecreatingLabel;

  /// Call-to-action label overlaid on the Topic Map preview card when the map is stale (out of date due to recent lecture changes) and needs the user to tap it to regenerate.
  ///
  /// In en, this message translates to:
  /// **'Recreate Topic Map'**
  String get coursePageTopicMapRecreateLabel;

  /// Small hint label in the bottom-left corner of the Topic Map preview card when a valid, up-to-date map exists and can be opened by tapping the card.
  ///
  /// In en, this message translates to:
  /// **'Open Topic Map'**
  String get coursePageTopicMapOpenLabel;

  /// Small hint label in the bottom-left corner of the Topic Map preview card when no topic map has been generated for this course yet (e.g. zero lectures analyzed so far).
  ///
  /// In en, this message translates to:
  /// **'Not generated yet'**
  String get coursePageTopicMapNotGeneratedLabel;

  /// Small hint label in the bottom-left corner of the Topic Map preview card when the reason no map exists is that this course's lectures were processed on a plan below Lite (as opposed to genuinely not generated yet). Distinct from coursePageTopicMapNotGeneratedLabel so the two causes aren't conflated.
  ///
  /// In en, this message translates to:
  /// **'Requires Lite plan'**
  String get coursePageTopicMapLockedLabel;

  /// Section header above the lecture list on the Course detail page.
  ///
  /// In en, this message translates to:
  /// **'Lectures'**
  String get coursePageLecturesTitle;

  /// Empty-state text shown in the Lectures section of the Course detail page when this course has no recorded lectures yet.
  ///
  /// In en, this message translates to:
  /// **'No lectures recorded yet'**
  String get coursePageNoLecturesYet;

  /// Floating action button label on the Course detail page that starts a new recording pre-assigned to this course. Short label, fits next to a '+' icon.
  ///
  /// In en, this message translates to:
  /// **'New Lecture'**
  String get coursePageNewLectureButton;

  /// Title of the confirmation dialog shown when the user taps a stale Topic Map preview card, before regenerating it.
  ///
  /// In en, this message translates to:
  /// **'Recreate Topic Map?'**
  String get coursePageRecreateTopicMapDialogTitle;

  /// Body text of the recreate-topic-map confirmation dialog, explaining why it's needed (recent lecture changes) and setting time expectations.
  ///
  /// In en, this message translates to:
  /// **'Do you want to recreate the topic map? This repairs it after recent lecture changes and may take a few minutes.'**
  String get coursePageRecreateTopicMapDialogMessage;

  /// Confirm button label on the recreate-topic-map confirmation dialog. Short verb, not a full sentence.
  ///
  /// In en, this message translates to:
  /// **'Recreate'**
  String get coursePageRecreateConfirmButton;

  /// Title of the error dialog shown if recreating the topic map fails. The dialog's body shows the raw error message underneath (already stripped of a leading 'Exception: ' prefix elsewhere in code, not pre-localized).
  ///
  /// In en, this message translates to:
  /// **'Could not recreate topic map'**
  String get coursePageRecreateErrorTitle;

  /// Dismiss button on the 'Could not recreate topic map' error dialog.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get coursePageOkButton;

  /// Snackbar shown on the Course list/detail pages when the user pulls to refresh while offline; the page still shows whatever was last cached locally.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Showing cached data.'**
  String get coursePageOfflineSnackbar;

  /// Header title of the Course Create/Edit bottom sheet when editing an existing course (an existingCourse was passed in).
  ///
  /// In en, this message translates to:
  /// **'Edit Course'**
  String get courseCreateSheetEditTitle;

  /// Header title of the Course Create/Edit bottom sheet when creating a brand-new course (no existingCourse passed in). Distinct from coursePageNewCourseButton, which is a button label elsewhere, even though the English text happens to match.
  ///
  /// In en, this message translates to:
  /// **'Create Course'**
  String get courseCreateSheetNewTitle;

  /// Small all-caps-style section label above the live preview card showing the course's chosen icon/color combination on the Course Create/Edit sheet.
  ///
  /// In en, this message translates to:
  /// **'Design Preview'**
  String get courseCreateSheetDesignPreviewLabel;

  /// Placeholder title text shown inside the live design-preview card when the user hasn't typed a course title yet.
  ///
  /// In en, this message translates to:
  /// **'New Course Title'**
  String get courseCreateSheetPreviewTitlePlaceholder;

  /// Fixed caption under the title inside the live design-preview card on the Course Create/Edit sheet, describing that this card previews the course's icon/color styling.
  ///
  /// In en, this message translates to:
  /// **'Visual Representation'**
  String get courseCreateSheetPreviewSubtitle;

  /// Small section label above the horizontal row of selectable color swatches on the Course Create/Edit sheet.
  ///
  /// In en, this message translates to:
  /// **'Course Color'**
  String get courseCreateSheetColorLabel;

  /// Small section label above the icon-category chips and icon grid on the Course Create/Edit sheet.
  ///
  /// In en, this message translates to:
  /// **'Course Icon'**
  String get courseCreateSheetIconLabel;

  /// Floating label text inside the Year autocomplete text field on the Course Create/Edit sheet. Short label, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get courseCreateSheetYearLabel;

  /// Hint/example text inside the empty Year field on the Course Create/Edit sheet. Keep the 'e.g.' example format; adapt the sample year value if useful, otherwise keep as-is.
  ///
  /// In en, this message translates to:
  /// **'e.g. 2026'**
  String get courseCreateSheetYearHint;

  /// Floating label text inside the Term autocomplete text field on the Course Create/Edit sheet. Also reused as the row label for the combined Term/Year row on the Course Details bottom sheet (course_details_sheet.dart), since both refer to the same course attribute. Short label, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'Term'**
  String get courseCreateSheetTermLabel;

  /// Hint/example text inside the empty Term field on the Course Create/Edit sheet. Keep the 'e.g.' example format; adapt the sample term value if useful (e.g. a season name common in your locale's academic calendar), otherwise keep as-is.
  ///
  /// In en, this message translates to:
  /// **'e.g. Fall'**
  String get courseCreateSheetTermHint;

  /// Floating label text inside the required Course Title field on the Course Create/Edit sheet. Keep the trailing ' *' asterisk marker indicating the field is required.
  ///
  /// In en, this message translates to:
  /// **'Course Title *'**
  String get courseCreateSheetTitleLabel;

  /// Hint/example text inside the empty Course Title field. Keep the 'e.g.' example format; the sample course name can be adapted to something natural in your locale.
  ///
  /// In en, this message translates to:
  /// **'e.g. Introduction to Computer Science'**
  String get courseCreateSheetTitleHint;

  /// Tappable label next to an expand/collapse chevron on the Course Create/Edit sheet, revealing optional fields (course code, professor, school, subject, summary) when tapped.
  ///
  /// In en, this message translates to:
  /// **'More Info'**
  String get courseCreateSheetMoreInfoLabel;

  /// Floating label text inside the optional Course Code field on the Course Create/Edit sheet (e.g. 'CS101'). Also reused as the row label for the course code on the Course Details bottom sheet (course_details_sheet.dart). Short label, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'Course Code'**
  String get courseCreateSheetCodeLabel;

  /// Hint/example text inside the empty Course Code field. Keep the 'e.g.' example format; the sample code (letters+digits) can stay as a generic example or use a locally natural equivalent.
  ///
  /// In en, this message translates to:
  /// **'e.g. CS101'**
  String get courseCreateSheetCodeHint;

  /// Floating label text inside the optional Professor autocomplete field on the Course Create/Edit sheet. Also reused as the row label for the professor's name on the Course Details bottom sheet (course_details_sheet.dart). Short label, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'Professor'**
  String get courseCreateSheetProfessorLabel;

  /// Hint/example text inside the empty Professor field. Keep the 'e.g.' example format; the sample name/title can be adapted to a natural example for your locale.
  ///
  /// In en, this message translates to:
  /// **'e.g. Dr. Smith'**
  String get courseCreateSheetProfessorHint;

  /// Floating label text inside the optional School autocomplete field on the Course Create/Edit sheet. Also reused as the row label for the school name on the Course Details bottom sheet (course_details_sheet.dart). Short label, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get courseCreateSheetSchoolLabel;

  /// Hint/example text inside the empty School field. Keep the 'e.g.' example format; the sample school name can be adapted to something recognizable in your locale.
  ///
  /// In en, this message translates to:
  /// **'e.g. UCLA'**
  String get courseCreateSheetSchoolHint;

  /// Floating label text inside the optional Subject autocomplete field on the Course Create/Edit sheet. Also reused as the row label for the subject on the Course Details bottom sheet (course_details_sheet.dart). Short label, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get courseCreateSheetSubjectLabel;

  /// Hint/example text inside the empty Subject field. Keep the 'e.g.' example format.
  ///
  /// In en, this message translates to:
  /// **'e.g. Computer Science'**
  String get courseCreateSheetSubjectHint;

  /// Floating label text inside the optional multi-line Summary field on the Course Create/Edit sheet. Also reused as the section header above the summary paragraph on the Course Details bottom sheet (course_details_sheet.dart), when a summary is set. Short label, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get courseCreateSheetSummaryLabel;

  /// Hint text inside the empty multi-line Summary field, phrased as a friendly question inviting a short description.
  ///
  /// In en, this message translates to:
  /// **'What is this course about?'**
  String get courseCreateSheetSummaryHint;

  /// Inline form-validation error shown below the form if the user taps Save with an empty Course Title field. Should read as a plain, direct validation message rather than a full apologetic sentence.
  ///
  /// In en, this message translates to:
  /// **'Course title is required'**
  String get courseCreateSheetTitleRequiredError;

  /// Title of the dialog that opens when the user taps the rainbow-gradient swatch at the end of the color row, letting them pick a fully custom course color via hue/lightness sliders or a hex code.
  ///
  /// In en, this message translates to:
  /// **'Custom Color'**
  String get courseCreateSheetCustomColorDialogTitle;

  /// Small label above the horizontal rainbow-gradient slider in the Custom Color dialog, letting the user pick the color's hue. Color-theory term; keep the conventional translation used in design/photo-editing tools in your language.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get courseCreateSheetHueLabel;

  /// Small label above the dark-to-light gradient slider in the Custom Color dialog, letting the user pick the color's lightness. Color-theory term; keep the conventional translation used in design/photo-editing tools in your language.
  ///
  /// In en, this message translates to:
  /// **'Lightness'**
  String get courseCreateSheetLightnessLabel;

  /// Floating label text inside the hex-code text field in the Custom Color dialog, where the user can type a color as text (e.g. '#FFB300') instead of using the sliders.
  ///
  /// In en, this message translates to:
  /// **'Hex Color Code'**
  String get courseCreateSheetHexLabel;

  /// Cancel button in the Custom Color dialog's action row; closes the dialog without changing the course's selected color.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get courseCreateSheetCancelButton;

  /// Confirm button in the Custom Color dialog's action row; applies the currently previewed custom color as the course's color and closes the dialog.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get courseCreateSheetOkButton;

  /// Title of the confirmation dialog shown when the user changes a lecture's assigned course on the Lecture Edit sheet, before saving.
  ///
  /// In en, this message translates to:
  /// **'Change Course?'**
  String get lectureEditSheetChangeCourseDialogTitle;

  /// Body text of the change-course confirmation dialog, warning about downstream effects on Topic Map structures and sync before the user confirms reassigning a lecture to a different course.
  ///
  /// In en, this message translates to:
  /// **'Changing the course of this lecture will modify Topic Map structures and might affect synchronization. Are you sure you want to proceed?'**
  String get lectureEditSheetChangeCourseDialogMessage;

  /// Confirm button label on the change-course confirmation dialog. Short verb, not a full sentence.
  ///
  /// In en, this message translates to:
  /// **'Proceed'**
  String get lectureEditSheetProceedButton;

  /// Header title of the Lecture Edit bottom sheet, used to change a lecture's assigned course, date/time, and title.
  ///
  /// In en, this message translates to:
  /// **'Edit Lecture'**
  String get lectureEditSheetTitle;

  /// Small section label above the tappable course-selector row on the Lecture Edit sheet.
  ///
  /// In en, this message translates to:
  /// **'Course'**
  String get lectureEditSheetCourseLabel;

  /// Placeholder text shown inside the course-selector row on the Lecture Edit sheet when the lecture currently has no course assigned.
  ///
  /// In en, this message translates to:
  /// **'No Course (Unassigned)'**
  String get lectureEditSheetNoCourseLabel;

  /// Label displayed on a lecture tile when the lecture has no course assigned.
  ///
  /// In en, this message translates to:
  /// **'Course unassigned'**
  String get lectureTileUnassignedCourse;

  /// Fallback course title used in the rare case where the lecture's assigned course ID doesn't match any course currently loaded in memory (e.g. a sync race). Should practically never be visible to users.
  ///
  /// In en, this message translates to:
  /// **'Unknown Course'**
  String get lectureEditSheetUnknownCourseFallback;

  /// Small section label above the tappable date/time row on the Lecture Edit sheet, which opens the native date then time pickers.
  ///
  /// In en, this message translates to:
  /// **'Lecture Date & Time'**
  String get lectureEditSheetDateTimeLabel;

  /// Floating label text inside the optional lecture-title field on the Lecture Edit sheet. Short label, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get lectureEditSheetTitleFieldLabel;

  /// Hint text inside the empty lecture-title field when the lecture already has an AI-generated title, showing that title as the default that will be used if the user leaves the field blank. {title} is the AI-generated title (user/AI content, not pre-localized); keep the '(Default)' qualifier after it, translated naturally.
  ///
  /// In en, this message translates to:
  /// **'{title} (Default)'**
  String lectureEditSheetTitleFieldDefaultSuffix(String title);

  /// Inline form-validation error shown if the user taps Save on the Announcement Edit sheet with an empty title field.
  ///
  /// In en, this message translates to:
  /// **'Title cannot be empty.'**
  String get announcementEditSheetTitleRequiredError;

  /// Header title of the Announcement Edit bottom sheet, used to change an announcement's type, title, and description.
  ///
  /// In en, this message translates to:
  /// **'Edit Announcement'**
  String get announcementEditSheetTitle;

  /// Small section label above the row of type-selector chips (Todo/Event/Hint/Info) on the Announcement Edit sheet.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get announcementEditSheetTypeLabel;

  /// Floating label text inside the announcement title field on the Announcement Edit sheet. Short label, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get announcementEditSheetTitleFieldLabel;

  /// Hint text inside the empty announcement title field on the Announcement Edit sheet.
  ///
  /// In en, this message translates to:
  /// **'Announcement title'**
  String get announcementEditSheetTitleFieldHint;

  /// Floating label text inside the optional multi-line announcement description field on the Announcement Edit sheet. Short label, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get announcementEditSheetDescriptionFieldLabel;

  /// Hint text inside the empty announcement description field, clarifying the field is optional.
  ///
  /// In en, this message translates to:
  /// **'Additional details (optional)'**
  String get announcementEditSheetDescriptionFieldHint;

  /// Label on the 'Todo' type-selector chip on the Announcement Edit sheet, one of four announcement categories the user picks from (Todo/Event/Hint/Info). Must stay short to fit inline in a chip next to an icon.
  ///
  /// In en, this message translates to:
  /// **'Todo'**
  String get announcementEditSheetTypeTodo;

  /// Label on the 'Event' type-selector chip on the Announcement Edit sheet, one of four announcement categories (Todo/Event/Hint/Info). Must stay short to fit inline in a chip next to an icon.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get announcementEditSheetTypeEvent;

  /// Label on the 'Hint' type-selector chip on the Announcement Edit sheet, one of four announcement categories (Todo/Event/Hint/Info) — this 'Hint' refers to a study/exam tip announcement type, unrelated to text-field hint text. Must stay short to fit inline in a chip next to an icon.
  ///
  /// In en, this message translates to:
  /// **'Hint'**
  String get announcementEditSheetTypeHint;

  /// Label on the 'Info' type-selector chip on the Announcement Edit sheet, one of four announcement categories (Todo/Event/Hint/Info). Must stay short to fit inline in a chip next to an icon.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get announcementEditSheetTypeInfo;

  /// Row label on the Course Details bottom sheet, next to the course's creation date. Short label, not a sentence.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get courseDetailsSheetCreatedLabel;

  /// Header title inside the slide-up topic index menu of the shared AudioPlayerBar (used from the Transcript page and the Announcement Transcript modal). Sits next to a list icon and a close button. Must stay short.
  ///
  /// In en, this message translates to:
  /// **'Topic Index'**
  String get audioPlayerBarTopicIndexTitle;

  /// Small pill/badge label identifying a topic by its 1-based index number, shown both in the AudioPlayerBar's topic index list rows and in its embedded current-topic header bar above the playback controls. Must stay very short — it's rendered inline next to a color swatch and the topic's title.
  ///
  /// In en, this message translates to:
  /// **'Topic {index}'**
  String audioPlayerBarTopicLabel(int index);

  /// Status text shown next to a small spinner inside the AudioPlayerBar while the lecture's audio file is still being downloaded from remote storage, before playback controls become available.
  ///
  /// In en, this message translates to:
  /// **'Downloading audio from storage…'**
  String get audioPlayerBarDownloadingMessage;

  /// Error text shown inside the AudioPlayerBar in place of playback controls when the audio file failed to download/load. {error} may be a raw exception string or a short pre-localized phrase (e.g. an offline message) passed in by the caller.
  ///
  /// In en, this message translates to:
  /// **'Failed to load audio: {error}'**
  String audioPlayerBarLoadErrorMessage(String error);

  /// Status text shown inside the AudioPlayerBar after the audio file has downloaded but before the underlying audio player has finished initializing playback.
  ///
  /// In en, this message translates to:
  /// **'Preparing audio player…'**
  String get audioPlayerBarPreparingMessage;

  /// Tooltip on the 'skip previous' icon button in the AudioPlayerBar's control row. Pressing it either restarts the current topic (if recently started) or jumps to the previous topic. Describes both behaviors briefly.
  ///
  /// In en, this message translates to:
  /// **'Previous Topic / Restart Topic'**
  String get audioPlayerBarPreviousTopicTooltip;

  /// Tooltip on the 'rewind 10 seconds' icon button in the AudioPlayerBar's control row. Must stay short.
  ///
  /// In en, this message translates to:
  /// **'Rewind 10s'**
  String get audioPlayerBarRewindTooltip;

  /// Tooltip on the 'forward 10 seconds' icon button in the AudioPlayerBar's control row. Must stay short.
  ///
  /// In en, this message translates to:
  /// **'Forward 10s'**
  String get audioPlayerBarForwardTooltip;

  /// Tooltip on the 'skip next' icon button in the AudioPlayerBar's control row, which jumps playback to the start of the next topic. Must stay short.
  ///
  /// In en, this message translates to:
  /// **'Next Topic'**
  String get audioPlayerBarNextTopicTooltip;

  /// Tooltip on the list/menu icon button at the right end of the AudioPlayerBar's control row, which opens the slide-up topic index menu. Must stay short.
  ///
  /// In en, this message translates to:
  /// **'Topic Index Menu'**
  String get audioPlayerBarTopicIndexMenuTooltip;

  /// Fallback error text shown filling the whole Announcement Transcript modal sheet if the underlying lecture fails to load. {error} is the raw exception's toString(), not pre-localized.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String announcementTranscriptModalErrorPrefix(String error);

  /// Fallback message filling the whole Announcement Transcript modal sheet when the lecture referenced by the announcement can no longer be found.
  ///
  /// In en, this message translates to:
  /// **'Lecture not found'**
  String get announcementTranscriptModalLectureNotFound;

  /// Tooltip on the sync/auto-scroll toggle icon button in the Announcement Transcript modal's header, shown while auto-scroll is currently ON. Explains that manual scrolling pauses it and it auto-resumes after 5 seconds of inactivity. Must stay short.
  ///
  /// In en, this message translates to:
  /// **'Auto-scroll Mode (5s Resume)'**
  String get announcementTranscriptModalAutoScrollOnTooltip;

  /// Tooltip on the sync/auto-scroll toggle icon button in the Announcement Transcript modal's header, shown while auto-scroll is currently OFF. Must stay short.
  ///
  /// In en, this message translates to:
  /// **'Auto-scroll Disabled (OFF)'**
  String get announcementTranscriptModalAutoScrollOffTooltip;

  /// Message shown in place of the transcript list in the Announcement Transcript modal when the transcript failed to load specifically because the device has no network connection (ArtifactOfflineException).
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Transcript will load once you\'re back online.'**
  String get announcementTranscriptModalOfflineMessage;

  /// Message shown in place of the transcript list in the Announcement Transcript modal when the transcript failed to load for a reason other than being offline. {error} is the raw exception's toString(), not pre-localized.
  ///
  /// In en, this message translates to:
  /// **'Transcript unavailable: {error}'**
  String announcementTranscriptModalUnavailableError(String error);

  /// Message shown in place of the transcript list in the Announcement Transcript modal when the transcript request succeeded but returned no sentences yet, meaning generation is still in progress.
  ///
  /// In en, this message translates to:
  /// **'Transcript is being generated…'**
  String get announcementTranscriptModalGeneratingMessage;

  /// Small badge label identifying a topic by its 1-based index number, shown on the standalone topic-header tile inside the Announcement Transcript modal's scrolling transcript list. Must stay very short — rendered inline next to a color bar and the topic's title.
  ///
  /// In en, this message translates to:
  /// **'Topic {index}'**
  String announcementTranscriptModalTopicLabel(int index);

  /// Fallback title shown at the top of the Announcement Transcript modal when the lecture has neither a user-given title nor an AI-generated title.
  ///
  /// In en, this message translates to:
  /// **'Lecture'**
  String get announcementTranscriptModalLectureFallbackTitle;

  /// Short offline-error phrase passed as the {error} value into the AudioPlayerBar's own 'Failed to load audio: {error}' message, shown when the audio file couldn't download because the device has no network connection. Must stay short since it's embedded inside another sentence.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get announcementTranscriptModalOfflineErrorShort;

  /// Fallback error text shown filling the whole Transcript page when the lecture itself fails to load. {error} is the raw exception's toString(), not pre-localized.
  ///
  /// In en, this message translates to:
  /// **'Error loading lecture: {error}'**
  String transcriptPageLectureLoadError(String error);

  /// Fallback message filling the whole Transcript page when the lecture referenced by the route can no longer be found.
  ///
  /// In en, this message translates to:
  /// **'Lecture not found'**
  String get transcriptPageLectureNotFound;

  /// AppBar title of the full-screen Transcript page (the standalone page reached from the lecture viewer, distinct from the Announcement Transcript modal bottom sheet).
  ///
  /// In en, this message translates to:
  /// **'Transcript & Audio'**
  String get transcriptPageTitle;

  /// Tooltip on the sync/auto-scroll toggle icon button in the Transcript page's AppBar, shown while auto-scroll is currently ON. Explains that manual scrolling pauses it and it auto-resumes after 5 seconds of inactivity. Must stay short.
  ///
  /// In en, this message translates to:
  /// **'Auto-scroll Mode (5s Resume)'**
  String get transcriptPageAutoScrollOnTooltip;

  /// Tooltip on the sync/auto-scroll toggle icon button in the Transcript page's AppBar, shown while auto-scroll is currently OFF. Must stay short.
  ///
  /// In en, this message translates to:
  /// **'Auto-scroll Disabled (OFF)'**
  String get transcriptPageAutoScrollOffTooltip;

  /// Message shown in place of the transcript list on the Transcript page when the transcript failed to load specifically because the device has no network connection (ArtifactOfflineException).
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Transcript will load once you\'re back online.'**
  String get transcriptPageOfflineMessage;

  /// Message shown in place of the transcript list on the Transcript page when the transcript failed to load for a reason other than being offline. {error} is the raw exception's toString(), not pre-localized.
  ///
  /// In en, this message translates to:
  /// **'Transcript unavailable: {error}'**
  String transcriptPageUnavailableError(String error);

  /// Message shown in place of the transcript list on the Transcript page when no transcript sentences are available.
  ///
  /// In en, this message translates to:
  /// **'No transcript available.'**
  String get transcriptPageGeneratingMessage;

  /// Small badge label identifying a topic by its 1-based index number, shown on the standalone topic-header tile inside the Transcript page's scrolling transcript list. Must stay very short — rendered inline next to a color bar and the topic's title.
  ///
  /// In en, this message translates to:
  /// **'Topic {index}'**
  String transcriptPageTopicLabel(int index);

  /// Short offline-error phrase passed as the {error} value into the AudioPlayerBar's own 'Failed to load audio: {error}' message, shown when the audio file couldn't download because the device has no network connection. Must stay short since it's embedded inside another sentence.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get transcriptPageOfflineErrorShort;

  /// Icon+label button in the text-selection state of the CardSelectionToolbar (shown above Review Cards / Deep Notes content once the user selects text). Opens the highlight color/mode sub-toolbar. Must stay short — a single word under a small icon in a horizontally scrolling toolbar.
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get cardSelectionToolbarHighlightLabel;

  /// Icon+label button in the text-selection state of the CardSelectionToolbar (shown above Review Cards / Deep Notes content once the user selects text). Opens the note-taking sub-toolbar to attach a note to the selection. Must stay short.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get cardSelectionToolbarNoteLabel;

  /// Icon+label button in the text-selection state of the CardSelectionToolbar, currently a UI-only placeholder action for copying the selected text. Must stay short.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get cardSelectionToolbarCopyLabel;

  /// Icon+label button in the text-selection state of the CardSelectionToolbar, currently a UI-only placeholder action for viewing the transcript source of the selected text. Must stay short.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get cardSelectionToolbarSourceLabel;

  /// Icon+label button in the text-selection state of the CardSelectionToolbar. Opens the AI chat with the selected text attached so the user can ask about it. Must stay short.
  ///
  /// In en, this message translates to:
  /// **'Ask AI'**
  String get cardSelectionToolbarAskLabel;

  /// Icon+label button in the default (no selection) state of the CardSelectionToolbar shown above Review Cards / Deep Notes content, used to mark the card as liked. Must stay short.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get cardSelectionToolbarLikeLabel;

  /// Icon+label button in the default (no selection) state of the CardSelectionToolbar shown above Review Cards / Deep Notes content, used to mark the card as disliked. Must stay short.
  ///
  /// In en, this message translates to:
  /// **'Dislike'**
  String get cardSelectionToolbarDislikeLabel;

  /// Icon+label button in the default (no selection) state of the CardSelectionToolbar shown above Review Cards / Deep Notes content, used to bookmark/save the card. Must stay short.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get cardSelectionToolbarSaveLabel;

  /// Placeholder hint text inside the empty text field of the NoteSubToolbar (the small draggable card used to attach a note to a highlighted text selection), shown only while the field is in editable mode.
  ///
  /// In en, this message translates to:
  /// **'Add a note...'**
  String get noteToolbarHintText;

  /// SnackBar message shown on the Review Cards viewer and Deep Notes detail pages when the user taps the CardSelectionToolbar's 'Source' button but no matching transcript citation could be located for the currently selected text. Shared verbatim between both pages since the Source lookup logic and message are identical.
  ///
  /// In en, this message translates to:
  /// **'No source found for the selection.'**
  String get cardSelectionToolbarSourceNotFoundMessage;

  /// Brief SnackBar confirmation (shown for ~2 seconds) on the Review Cards viewer and Deep Notes detail pages after the user taps the CardSelectionToolbar's 'Copy' button and the selected text is copied. Shared verbatim between both pages since the Copy logic and message are identical.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get cardSelectionToolbarCopiedToClipboardMessage;

  /// Body text shown on the Review Cards viewer (full-screen flashcard page) when a lecture has no topics/groups to build cards from at all (distinct from an individual card still being generated).
  ///
  /// In en, this message translates to:
  /// **'No review cards yet'**
  String get reviewCardsViewerNoCardsYet;

  /// No description provided for @reviewCardsViewerRetryImageTooltip.
  ///
  /// In en, this message translates to:
  /// **'Retry image download'**
  String get reviewCardsViewerRetryImageTooltip;

  /// Tooltip for the grid-view icon button in the Review Cards viewer's header row, which opens a bottom sheet listing all cards grouped by topic so the user can jump directly to one.
  ///
  /// In en, this message translates to:
  /// **'View List'**
  String get reviewCardsViewerViewListTooltip;

  /// Compact 'current position / total count' counter shown in the Review Cards viewer header, e.g. '3 / 12'. Purely numeric with a slash separator, no words to localize, but placeholders let the number formatting/direction adapt per locale.
  ///
  /// In en, this message translates to:
  /// **'{current} / {total}'**
  String reviewCardsViewerPageCounter(int current, int total);

  /// Title at the top of the bottom sheet opened from the Review Cards viewer's grid-view button, listing every topic's cover and content cards for quick navigation.
  ///
  /// In en, this message translates to:
  /// **'Review Cards List'**
  String get reviewCardsViewerListSheetTitle;

  /// Small hint text below the flashcard area on the Review Cards viewer, explaining the two navigation gestures: tapping the left/right edge of a card moves one card at a time, and swiping drags the card to flip to the previous/next one. Keep concise; the '•' separates the two clauses and can be kept or replaced with a locale-appropriate separator.
  ///
  /// In en, this message translates to:
  /// **'Tap left / right  •  Swipe to flip'**
  String get reviewCardsViewerNavigationHint;

  /// Label for Review Card 'Hook' type. Do not translate literally; choose a short word with good nuance depending on the language (e.g., ja: つかみ).
  ///
  /// In en, this message translates to:
  /// **'Hook'**
  String get reviewCardTypeHook;

  /// Label for Review Card 'Core Why' type. Do not translate literally; choose a short word with good nuance depending on the language (e.g., ja: 重要ポイント).
  ///
  /// In en, this message translates to:
  /// **'Core Why'**
  String get reviewCardTypeCoreWhy;

  /// Label for Review Card 'Gotcha' type. Do not translate literally; choose a short word with good nuance depending on the language (e.g., ja: ひらめき).
  ///
  /// In en, this message translates to:
  /// **'Gotcha'**
  String get reviewCardTypeGotcha;

  /// Label for Review Card 'Next Action' type. Do not translate literally; choose a short word with good nuance depending on the language (e.g., ja: 次のアクション).
  ///
  /// In en, this message translates to:
  /// **'Next Action'**
  String get reviewCardTypeNextAction;

  /// Disclaimer text displayed at the bottom of AI-generated content (transcript, review cards, deep notes) noting that AI-generated content may contain inaccuracies.
  ///
  /// In en, this message translates to:
  /// **'* AI-generated content may contain inaccuracies'**
  String get aiDisclaimerText;

  /// Title of the bottom sheet where users change their avatar icon and background.
  ///
  /// In en, this message translates to:
  /// **'Change Avatar'**
  String get changeAvatarSheetTitle;

  /// Full-width button label to open device photo library.
  ///
  /// In en, this message translates to:
  /// **'Select from Library'**
  String get changeAvatarSelectFromLibrary;

  /// Tab title for selecting preset avatars / icons.
  ///
  /// In en, this message translates to:
  /// **'Icons'**
  String get changeAvatarTabIcons;

  /// Tab title for selecting background gradient colors.
  ///
  /// In en, this message translates to:
  /// **'Backgrounds'**
  String get changeAvatarTabBackgrounds;

  /// Label for the initials avatar option.
  ///
  /// In en, this message translates to:
  /// **'Initials'**
  String get changeAvatarInitialsLabel;

  /// Filter button for vivid bright background gradients.
  ///
  /// In en, this message translates to:
  /// **'Vivid'**
  String get changeAvatarBgStyleVivid;

  /// Filter button for soft pastel background gradients.
  ///
  /// In en, this message translates to:
  /// **'Pastel'**
  String get changeAvatarBgStylePastel;

  /// Filter button for deep dark background gradients.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get changeAvatarBgStyleDark;

  /// Save button label in change avatar sheet.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get changeAvatarSave;

  /// Button to restore the original avatar picture from Google/Apple social login.
  ///
  /// In en, this message translates to:
  /// **'Restore Social Account Photo'**
  String get changeAvatarRestoreSocialAccount;

  /// Snackbar message shown when avatar is saved.
  ///
  /// In en, this message translates to:
  /// **'Avatar updated successfully'**
  String get changeAvatarSavedSuccess;

  /// Snackbar or indicator message while uploading custom avatar image.
  ///
  /// In en, this message translates to:
  /// **'Uploading image...'**
  String get changeAvatarUploading;

  /// Empty-state message on the Review Cards dashboard (topic overview grid for a lecture) shown while no review card topics/groups exist yet because generation hasn't produced any. Ellipsis conveys an in-progress background process.
  ///
  /// In en, this message translates to:
  /// **'Review cards are being generated…'**
  String get reviewCardsDashboardGeneratingMessage;

  /// Header title on the Review Cards dashboard page.
  ///
  /// In en, this message translates to:
  /// **'Review Cards'**
  String get reviewCardsDashboardTitle;

  /// Header title on the Deep Notes list and detail pages.
  ///
  /// In en, this message translates to:
  /// **'Deep Notes'**
  String get deepNotesListTitle;

  /// Fallback body text on the Deep Notes detail page (single-note reader/editor) shown when the topic list has finished resolving but is still empty, i.e. genuinely no notes exist (as opposed to the 'still being generated' placeholder shown per-note while content streams in).
  ///
  /// In en, this message translates to:
  /// **'No notes available'**
  String get deepNotesDetailNoNotesAvailable;

  /// Tooltip for the grid-view icon button in the Deep Notes detail page's header row, which opens a bottom sheet listing all topics/notes for the lecture so the user can jump directly to one.
  ///
  /// In en, this message translates to:
  /// **'View List'**
  String get deepNotesDetailViewListTooltip;

  /// Compact 'current position / total count' counter shown in the Deep Notes detail page header, e.g. '2 / 6'. Purely numeric with a slash separator, no words to localize, but placeholders let the number formatting/direction adapt per locale.
  ///
  /// In en, this message translates to:
  /// **'{current} / {total}'**
  String deepNotesDetailPageCounter(int current, int total);

  /// Title at the top of the bottom sheet opened from the Deep Notes detail page's grid-view button, listing every topic's note for quick navigation, each with its index badge, title and summary.
  ///
  /// In en, this message translates to:
  /// **'Deep Notes List'**
  String get deepNotesDetailListSheetTitle;

  /// Tiny hint label above the up-arrow at the very top of a Deep Note's scrollable content, shown only when there is a previous topic. Explains that overscrolling upward (or tapping the arrow) navigates to the previous note. Keep short — sits directly above/below a small icon.
  ///
  /// In en, this message translates to:
  /// **'Pull or tap to previous note'**
  String get deepNotesDetailPullPrevHint;

  /// Tiny hint label below the down-arrow at the very bottom of a Deep Note's scrollable content, shown only when there is a next topic. Explains that overscrolling downward (or tapping the arrow) navigates to the next note. Keep short — sits directly above/below a small icon. Should read as a natural counterpart to deepNotesDetailPullPrevHint.
  ///
  /// In en, this message translates to:
  /// **'Pull or tap to next note'**
  String get deepNotesDetailPullNextHint;

  /// Placeholder markdown body shown in place of a Deep Note's main content while that specific topic's note hasn't finished generating yet (the topic/summary already exist, but the detailed note body is still empty). Ellipsis conveys an in-progress background process.
  ///
  /// In en, this message translates to:
  /// **'Deep notes for this topic are still being generated…'**
  String get deepNotesDetailContentGeneratingPlaceholder;

  /// Empty-state message on the Deep Notes list page (topic overview list for a lecture) shown while no topics exist yet because generation hasn't produced any. Ellipsis conveys an in-progress background process.
  ///
  /// In en, this message translates to:
  /// **'Deep notes are being generated…'**
  String get deepNotesListGeneratingMessage;

  /// Title of the dialog shown when tapping a Deep Notes topic that was never generated because the account was on the Free plan when this lecture was processed. Deliberately states non-existence rather than implying hidden/locked content, to avoid a misleading 'pay to reveal' impression.
  ///
  /// In en, this message translates to:
  /// **'Deep Notes not generated'**
  String get deepNotesLockedDialogTitle;

  /// Body text explicitly stating that content wasn't generated (not just hidden) and that upgrading is not retroactive for the current lecture, only for future recordings. Important for trust — must not imply the content already exists and just needs unlocking.
  ///
  /// In en, this message translates to:
  /// **'Deep Notes were not generated for this lecture. Upgrade to Lite or above to automatically generate notes for all topics in future lectures.'**
  String get deepNotesLockedDialogMessage;

  /// Very short caption shown directly on a locked Deep Notes card/tile (not inside the dialog) so the 'not generated, not hidden' fact is visible at a glance without tapping.
  ///
  /// In en, this message translates to:
  /// **'Not generated · Free plan'**
  String get deepNotesLockedCaption;

  /// Notice text shown in blue above the note title indicating full deep notes normally requires the Lite plan, but is previewed for tutorial.
  ///
  /// In en, this message translates to:
  /// **'※ Full Deep Notes requires Lite plan or above (unlocked for tutorial)'**
  String get deepNotesTutorialNotice;

  /// Title of the panel in Deep Notes detail view explaining that full notes were skipped because the lecture was processed under the Free plan.
  ///
  /// In en, this message translates to:
  /// **'Analyzed under Free Plan'**
  String get deepNotesSkippedPlanLimitTitle;

  /// Description explaining why this topic's deep note does not exist.
  ///
  /// In en, this message translates to:
  /// **'Analyzed on the Free plan, so Deep Notes were only generated for the first topic.'**
  String get deepNotesSkippedPlanLimitDescription;

  /// Caption on deep notes list item for skipped topics.
  ///
  /// In en, this message translates to:
  /// **'Analyzed on Free plan (No Deep Notes)'**
  String get deepNotesSkippedPlanLimitCaption;

  /// Dialog message shown when tapping a skipped deep note in topics sheet.
  ///
  /// In en, this message translates to:
  /// **'Deep Notes for this topic were not generated because this lecture was analyzed under the Free plan.'**
  String get deepNotesSkippedTopicNotice;

  /// Small label above a lecture keyword in the sheet shown when a highlighted term in Deep Notes or Review Cards is tapped
  ///
  /// In en, this message translates to:
  /// **'Lecture keyword'**
  String get termSheetLabel;

  /// Title of the dialog shown when tapping the Keywords chip on a lecture that was processed on a plan below Core, so no keyword/definition rows exist for it. States non-existence, not a hidden/locked state.
  ///
  /// In en, this message translates to:
  /// **'Keywords not generated'**
  String get keywordsLockedDialogTitle;

  /// Body text explaining keywords were never generated for this lecture (not just hidden) and that upgrading is not retroactive for it, only for future recordings.
  ///
  /// In en, this message translates to:
  /// **'Keywords were not extracted for this lecture. Upgrade to Core or above to automatically extract keywords in future lectures.'**
  String get keywordsLockedDialogMessage;

  /// Title of the dialog shown when tapping the Announcements chip on a lecture that was processed on a plan below Core, so no announcements were extracted for it.
  ///
  /// In en, this message translates to:
  /// **'Announcements not generated'**
  String get announcementsLockedDialogTitle;

  /// Body text explaining announcements were never generated for this lecture (not just hidden) and that upgrading is not retroactive for it, only for future recordings.
  ///
  /// In en, this message translates to:
  /// **'Announcements were not extracted for this lecture. Upgrade to Core or above to automatically extract announcements in future lectures.'**
  String get announcementsLockedDialogMessage;

  /// Title of the dialog shown when tapping a Topic Map card whose course has no map because its lectures were processed on a plan below Lite.
  ///
  /// In en, this message translates to:
  /// **'Topic Map not generated'**
  String get topicMapLockedDialogTitle;

  /// Body text explaining the Topic Map was never generated for this course's existing lectures (not just hidden) and that upgrading only affects future lectures, not past ones.
  ///
  /// In en, this message translates to:
  /// **'A Topic Map has not been built for this course. Upgrade to Lite or above to automatically build Topic Maps in future lectures.'**
  String get topicMapLockedDialogMessage;

  /// Title of the dialog shown when tapping the Transcript button/entry on a plan below Core. Unlike Deep Notes/Keywords/Announcements, the transcript itself is always generated for every plan — only viewing it is gated — so this copy must not claim the content doesn't exist.
  ///
  /// In en, this message translates to:
  /// **'Transcript & Audio requires Core'**
  String get transcriptLockedDialogTitle;

  /// Body text clarifying that (unlike the other locked features) the transcript data already exists and upgrading unlocks it immediately for this lecture too, not just future ones — an accurate, non-retroactive-sounding message is wrong here because it IS retroactive for this one.
  ///
  /// In en, this message translates to:
  /// **'Viewing transcripts and listening to audio is exclusive to the Core plan. Upgrade to access them immediately, including for this lecture.'**
  String get transcriptLockedDialogMessage;

  /// Short banner shown above the announcement list in the cross-course/cross-lecture announcements sheets (home bar's 'all announcements' sheet, and a course's announcements sheet) when the account's plan doesn't include announcement generation. The sheet itself always stays open (not blocked), since tutorial lectures always get announcements regardless of plan — this just explains why real lectures may show none.
  ///
  /// In en, this message translates to:
  /// **'Announcement extraction is exclusive to the Core plan. Upgrade to automatically extract them in future lectures.'**
  String get announcementsSheetLockedBanner;

  /// SnackBar message shown when pulling to refresh on the home page while offline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Showing cached data.'**
  String get homeOfflineSnackBarMessage;

  /// Headline on the full-screen error state shown on first Home visit when the mandatory initial lecture sync has never succeeded (e.g. offline right after onboarding).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t finish setting up your account'**
  String get initialSyncErrorTitle;

  /// Body text explaining why the initial sync error screen is shown.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t reach the server to load your data. Please check your internet connection and try again.'**
  String get initialSyncErrorMessage;

  /// Button label to retry the initial mandatory sync.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get initialSyncErrorRetryButton;

  /// Button label shown while the retry attempt from the initial sync error screen is in progress.
  ///
  /// In en, this message translates to:
  /// **'Retrying…'**
  String get initialSyncErrorRetrying;

  /// Floating call-to-action button at the bottom of the home screen to start recording a lecture.
  ///
  /// In en, this message translates to:
  /// **'Record Lecture'**
  String get homeRecordLectureButton;

  /// Title at the top of the All Announcements bottom sheet on the home page.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get homeAnnouncementsSheetTitle;

  /// Empty state message shown in the All Announcements sheet when there are no active announcements.
  ///
  /// In en, this message translates to:
  /// **'No announcements — you\'re all caught up!'**
  String get homeAnnouncementsEmptyMessage;

  /// Error state shown in the All Announcements sheet when the announcements list fails to load. Same 'Error: {error}' pattern used elsewhere in the app (e.g. coursePickerErrorLoading).
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String homeAnnouncementsSheetLoadError(String error);

  /// Random empty state message for the home announcement bar.
  ///
  /// In en, this message translates to:
  /// **'Keep exploring the universe!'**
  String get homeEmptyAnnouncementMessage1;

  /// Random empty state message for the home announcement bar.
  ///
  /// In en, this message translates to:
  /// **'Every star started as stardust. Keep going.'**
  String get homeEmptyAnnouncementMessage2;

  /// Random empty state message for the home announcement bar.
  ///
  /// In en, this message translates to:
  /// **'Your galaxy is quiet for now — the next lecture will light it up.'**
  String get homeEmptyAnnouncementMessage3;

  /// Random empty state message for the home announcement bar.
  ///
  /// In en, this message translates to:
  /// **'No news is good news. Time to learn something new?'**
  String get homeEmptyAnnouncementMessage4;

  /// Random empty state message for the home announcement bar.
  ///
  /// In en, this message translates to:
  /// **'The universe is patient. So can you be.'**
  String get homeEmptyAnnouncementMessage5;

  /// Section header title for Courses on the home page.
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get homeCoursesSectionTitle;

  /// Section header subtitle for Recent Lectures on the home page.
  ///
  /// In en, this message translates to:
  /// **'RECENT LECTURES'**
  String get homeRecentLecturesSectionTitle;

  /// Fallback title for a lecture in Fun Facts card when title is empty.
  ///
  /// In en, this message translates to:
  /// **'Untitled Lecture'**
  String get funFactsUntitledLecture;

  /// Fallback title for a lecture in Fun Facts card when lecture object is not found.
  ///
  /// In en, this message translates to:
  /// **'Unknown Lecture'**
  String get funFactsUnknownLecture;

  /// SnackBar error message when updating a Fun Fact reaction fails.
  ///
  /// In en, this message translates to:
  /// **'Failed to update reaction: {error}'**
  String funFactsUpdateReactionFailed(String error);

  /// Title for default Carl Sagan fun fact card shown when no fun facts exist yet.
  ///
  /// In en, this message translates to:
  /// **'We are made of star-stuff'**
  String get funFactsDefaultCardTitle;

  /// Body for default Carl Sagan fun fact card shown when no fun facts exist yet.
  ///
  /// In en, this message translates to:
  /// **'You are made of star-stuff ✨ The carbon, oxygen, and iron in your body were forged in exploding stars billions of years ago. The history of the cosmos lives inside you.'**
  String get funFactsDefaultCardBody;

  /// Footer metadata for default Carl Sagan fun fact card.
  ///
  /// In en, this message translates to:
  /// **'Cosmic Origin · Carl Sagan'**
  String get funFactsDefaultCardFooter;

  /// Validation error when user tries to submit profile with empty bio.
  ///
  /// In en, this message translates to:
  /// **'Tell us a little about yourself first'**
  String get makeProfileBioEmptyError;

  /// Title at top of Make Profile bottom sheet.
  ///
  /// In en, this message translates to:
  /// **'Make Your Profile'**
  String get makeProfileSheetTitle;

  /// Subtitle text at top of Make Profile bottom sheet.
  ///
  /// In en, this message translates to:
  /// **'This helps leFture personalize your fun facts and study material.'**
  String get makeProfileSheetSubtitle;

  /// Disabled label below avatar preview in Make Profile sheet.
  ///
  /// In en, this message translates to:
  /// **'Change Avatar (Coming Soon)'**
  String get makeProfileChangeAvatarComingSoon;

  /// Hint text for username field in Make Profile sheet.
  ///
  /// In en, this message translates to:
  /// **'e.g. Shogo'**
  String get makeProfileUsernameHint;

  /// Field label for Bio in Make Profile sheet.
  ///
  /// In en, this message translates to:
  /// **'About You *'**
  String get makeProfileAboutYouLabel;

  /// Hint text for Bio field in Make Profile sheet.
  ///
  /// In en, this message translates to:
  /// **'Who are you, what do you study, how do you like to learn?'**
  String get makeProfileAboutYouHint;

  /// Field label for Interests in Make Profile sheet.
  ///
  /// In en, this message translates to:
  /// **'Interests'**
  String get makeProfileInterestsLabel;

  /// Hint text for Interests field in Make Profile sheet.
  ///
  /// In en, this message translates to:
  /// **'e.g. astronomy, guitar, history'**
  String get makeProfileInterestsHint;

  /// Field label for Future Dreams in Make Profile sheet.
  ///
  /// In en, this message translates to:
  /// **'Future Dreams'**
  String get makeProfileFutureDreamsLabel;

  /// Hint text for Future Dreams field in Make Profile sheet.
  ///
  /// In en, this message translates to:
  /// **'What are you working toward?'**
  String get makeProfileFutureDreamsHint;

  /// Submit button label in Make Profile sheet.
  ///
  /// In en, this message translates to:
  /// **'Save Profile'**
  String get makeProfileSaveButton;

  /// Course icon category title.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get courseIconCategorySchool;

  /// Course icon category title.
  ///
  /// In en, this message translates to:
  /// **'Humanity & Lang'**
  String get courseIconCategoryHumanityLang;

  /// Course icon category title.
  ///
  /// In en, this message translates to:
  /// **'Society & Law'**
  String get courseIconCategorySocietyLaw;

  /// Course icon category title.
  ///
  /// In en, this message translates to:
  /// **'Science & Space'**
  String get courseIconCategoryScienceSpace;

  /// Course icon category title.
  ///
  /// In en, this message translates to:
  /// **'Tech & Build'**
  String get courseIconCategoryTechBuild;

  /// Course icon category title.
  ///
  /// In en, this message translates to:
  /// **'Agri & Marine'**
  String get courseIconCategoryAgriMarine;

  /// Course icon category title.
  ///
  /// In en, this message translates to:
  /// **'Medical'**
  String get courseIconCategoryMedical;

  /// Course icon category title.
  ///
  /// In en, this message translates to:
  /// **'Sports & Health'**
  String get courseIconCategorySportsHealth;

  /// Course icon category title.
  ///
  /// In en, this message translates to:
  /// **'Art & Travel'**
  String get courseIconCategoryArtTravel;

  /// Error message when file picker fails.
  ///
  /// In en, this message translates to:
  /// **'Failed to pick file: {error}'**
  String contactFailedToPickFile(String error);

  /// Auth error in contact page.
  ///
  /// In en, this message translates to:
  /// **'Authentication error. Please sign in again.'**
  String get contactAuthError;

  /// Status message while warming up backend in contact page.
  ///
  /// In en, this message translates to:
  /// **'Connecting to support service...'**
  String get contactConnecting;

  /// Backend timeout message in contact page.
  ///
  /// In en, this message translates to:
  /// **'The support service is taking longer than usual to start. Please try again in a moment, or email us directly at support@lefture.com.'**
  String get contactSlowService;

  /// Status message while sending inquiry.
  ///
  /// In en, this message translates to:
  /// **'Sending inquiry...'**
  String get contactSending;

  /// Status message while preparing file upload.
  ///
  /// In en, this message translates to:
  /// **'Preparing file upload...'**
  String get contactPreparingUpload;

  /// Status message while uploading attachment.
  ///
  /// In en, this message translates to:
  /// **'Uploading attachment...'**
  String get contactUploadingAttachment;

  /// Status message while compressing a picked image attachment.
  ///
  /// In en, this message translates to:
  /// **'Compressing image...'**
  String get contactCompressingAttachment;

  /// Status message while submitting ticket.
  ///
  /// In en, this message translates to:
  /// **'Submitting support ticket...'**
  String get contactSubmittingTicket;

  /// Timeout error message in contact page.
  ///
  /// In en, this message translates to:
  /// **'Connection timed out. Please check your network and try again, or email us at support@lefture.com.'**
  String get contactTimeoutError;

  /// General submission error message in contact page.
  ///
  /// In en, this message translates to:
  /// **'Submission failed: {error}. You can also email us at support@lefture.com.'**
  String contactSubmissionError(String error);

  /// App bar title when inquiry is sent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get contactTitleSent;

  /// App bar title for contact page.
  ///
  /// In en, this message translates to:
  /// **'Contact Us'**
  String get contactTitle;

  /// Heading on contact page form.
  ///
  /// In en, this message translates to:
  /// **'How can we help you?'**
  String get contactHelpTitle;

  /// Subtitle instructions on contact page form.
  ///
  /// In en, this message translates to:
  /// **'Please choose a category and specify your question or bug report below. We will reply to your email shortly.'**
  String get contactHelpSubtitle;

  /// Dropdown label for category in contact page.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get contactCategoryLabel;

  /// Category option for Bug Report.
  ///
  /// In en, this message translates to:
  /// **'Bug Report'**
  String get contactCategoryBug;

  /// Category option for Request / Feedback.
  ///
  /// In en, this message translates to:
  /// **'Request / Feedback'**
  String get contactCategoryFeedback;

  /// Category option for Account / Login.
  ///
  /// In en, this message translates to:
  /// **'Account / Login'**
  String get contactCategoryAccount;

  /// Category option for Other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get contactCategoryOther;

  /// Text area label for message details.
  ///
  /// In en, this message translates to:
  /// **'Message Details'**
  String get contactMessageDetailsLabel;

  /// Validation error when message details is empty.
  ///
  /// In en, this message translates to:
  /// **'Please enter your message details'**
  String get contactMessageRequired;

  /// Label for attachment section.
  ///
  /// In en, this message translates to:
  /// **'Attachment (Optional)'**
  String get contactAttachmentLabel;

  /// Button text to upload attachment.
  ///
  /// In en, this message translates to:
  /// **'Upload Screenshot or File'**
  String get contactUploadButton;

  /// Submit button label on contact page.
  ///
  /// In en, this message translates to:
  /// **'Send Inquiry'**
  String get contactSubmitButton;

  /// Success screen headline.
  ///
  /// In en, this message translates to:
  /// **'Inquiry Sent'**
  String get contactSuccessTitle;

  /// Success screen body description.
  ///
  /// In en, this message translates to:
  /// **'Your inquiry has been successfully sent. A confirmation email has been sent to your inbox. We will review your message and reply via email.'**
  String get contactSuccessDescription;

  /// Label for ticket code on success screen.
  ///
  /// In en, this message translates to:
  /// **'Ticket Code'**
  String get contactTicketCodeLabel;

  /// Button to return after inquiry sent.
  ///
  /// In en, this message translates to:
  /// **'Back to Settings'**
  String get contactBackToSettingsButton;

  /// User guidance paragraph in error dialog.
  ///
  /// In en, this message translates to:
  /// **'Please wait a moment and try again. If the issue persists, please take a screenshot of this screen and contact us via Contact Us.'**
  String get appErrorDialogGuidance;

  /// Technical details header in error dialog and error box.
  ///
  /// In en, this message translates to:
  /// **'Technical Details:'**
  String get appErrorDialogTechnicalDetails;

  /// Button text to navigate to contact page from error dialog.
  ///
  /// In en, this message translates to:
  /// **'Contact Support'**
  String get appErrorDialogContactSupport;

  /// Button text to close error dialog.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get appErrorDialogClose;

  /// User guidance paragraph in inline error box.
  ///
  /// In en, this message translates to:
  /// **'Please wait a moment and try again. If the issue persists, please take a screenshot and contact support.'**
  String get appErrorBoxGuidance;

  /// Message displayed in the top banner when device is offline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get offlineBannerMessage;

  /// Status text in recording mini player when actively recording.
  ///
  /// In en, this message translates to:
  /// **'Recording...'**
  String get recordingMiniPlayerRecording;

  /// Status text in recording mini player when recording is paused.
  ///
  /// In en, this message translates to:
  /// **'Recording Paused'**
  String get recordingMiniPlayerPaused;

  /// Dialog title when asking to delete a course.
  ///
  /// In en, this message translates to:
  /// **'Delete Course?'**
  String get courseDeleteDialogTitle;

  /// Confirmation message when asking to delete a course.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{title}\"? All lectures inside this course, and everything generated from them, will be deleted too.'**
  String courseDeleteDialogMessage(String title);

  /// Dialog title when asking to delete a lecture.
  ///
  /// In en, this message translates to:
  /// **'Delete Lecture?'**
  String get lectureDeleteDialogTitle;

  /// Confirmation message when asking to delete a lecture.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{title}\"? This action will remove the lecture and all its generated contents.'**
  String lectureDeleteDialogMessage(String title);

  /// Dialog title when asking to delete an announcement.
  ///
  /// In en, this message translates to:
  /// **'Delete Announcement?'**
  String get announcementDeleteDialogTitle;

  /// Confirmation message when asking to delete an announcement.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{title}\"?'**
  String announcementDeleteDialogMessage(String title);

  /// Default action button text in spaceship announcement modal.
  ///
  /// In en, this message translates to:
  /// **'Got It'**
  String get spaceshipAnnouncementGotIt;

  /// Divider text separating password auth and social sign in.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get authOrDivider;

  /// Generic Edit button label.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEditButton;

  /// Generic Delete button label.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDeleteButton;

  /// Title text on error screen when legal document fails to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this document'**
  String get legalDocumentLoadErrorTitle;

  /// Subtitle text on error screen when legal document fails to load.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get legalDocumentLoadErrorSubtitle;

  /// Generic Retry button label.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetryButton;

  /// Effective date label shown at top of legal documents.
  ///
  /// In en, this message translates to:
  /// **'Effective Date: {date}'**
  String legalDocumentEffectiveDate(String date);

  /// Title of the modal bottom sheet shown when a selection spans multiple transcript sections.
  ///
  /// In en, this message translates to:
  /// **'Select Transcript Section'**
  String get broadSelectionSheetTitle;

  /// Description text inside the broad selection modal bottom sheet.
  ///
  /// In en, this message translates to:
  /// **'Multiple sections are included in your selection. Select which section you would like to view:'**
  String get broadSelectionSheetDescription;

  /// Semantic label for the back button on the pre-signup introduction slides.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get introBackButton;

  /// Semantic label for the language-switch button on the pre-signup introduction slides (top-right, replaces a skip button).
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get introLanguageButton;

  /// Button label to advance to the next introduction slide (slides 1 and 2 of 3).
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get introNextButton;

  /// Small uppercase kicker/eyebrow label above the hero title on slide 1 of the introduction.
  ///
  /// In en, this message translates to:
  /// **'Welcome to leFture'**
  String get introHeroEyebrow;

  /// First line of the two-line hero title on slide 1. Continues into introHeroTitleLine2.
  ///
  /// In en, this message translates to:
  /// **'Record your lectures,'**
  String get introHeroTitleLine1;

  /// Second line of the two-line hero title on slide 1, rendered in a gold accent color. Continues from introHeroTitleLine1 ('Record your lectures, for your futures.').
  ///
  /// In en, this message translates to:
  /// **'for your futures.'**
  String get introHeroTitleLine2;

  /// Emotional hook subtitle on slide 1, right under the hero title. Punchy, one short sentence.
  ///
  /// In en, this message translates to:
  /// **'Dull lectures are now your entertainment.'**
  String get introHeroSubtitle;

  /// Tiny ambient uppercase label under the animated waveform/orbit visual on slide 1, describing what the animation depicts (a recording turning into the user's own galaxy of study material).
  ///
  /// In en, this message translates to:
  /// **'recording → your universe'**
  String get introHeroStageLabel;

  /// Small uppercase kicker/eyebrow label above the headline on slide 2 (the 3 value-proposition cards).
  ///
  /// In en, this message translates to:
  /// **'Three kinds of magic waiting for you'**
  String get introMagicEyebrow;

  /// Two-line headline on slide 2, introducing the three value cards below it. The \n marks the line break between the two short lines.
  ///
  /// In en, this message translates to:
  /// **'Just hit record.\nWe’ll build your playground.'**
  String get introMagicHeadline;

  /// Small pill/badge label naming the app's 'Review Cards' feature, shown above the card title on slide 2's first value card. This is the feature's proper name, keep it exactly as-is (matches the feature name used elsewhere in the app) rather than translating it as a generic phrase.
  ///
  /// In en, this message translates to:
  /// **'Review Cards'**
  String get introMagicCard1Tag;

  /// Bold title of the first value card on slide 2 (about the Review Cards feature).
  ///
  /// In en, this message translates to:
  /// **'Right after class, review made easy'**
  String get introMagicCard1Title;

  /// Short supporting description under the first value card's title on slide 2.
  ///
  /// In en, this message translates to:
  /// **'The moment you stop recording, key points are already distilled into cards.'**
  String get introMagicCard1Desc;

  /// Small pill/badge label naming the app's 'Deep Notes' feature, shown above the card title on slide 2's second value card. This is the feature's proper name, keep it exactly as-is rather than translating it as a generic phrase.
  ///
  /// In en, this message translates to:
  /// **'Deep Notes'**
  String get introMagicCard2Tag;

  /// Bold title of the second value card on slide 2 (about the Deep Notes feature).
  ///
  /// In en, this message translates to:
  /// **'Detailed notes, complete understanding'**
  String get introMagicCard2Title;

  /// Short supporting description under the second value card's title on slide 2.
  ///
  /// In en, this message translates to:
  /// **'Missed something? No worries — thorough notes have you covered.'**
  String get introMagicCard2Desc;

  /// Small pill/badge label naming the app's 'Fun Facts' feature, shown above the card title on slide 2's third value card. This is the feature's proper name, keep it exactly as-is rather than translating it as a generic phrase.
  ///
  /// In en, this message translates to:
  /// **'Fun Facts'**
  String get introMagicCard3Tag;

  /// Bold title of the third value card on slide 2 (about the Fun Facts feature).
  ///
  /// In en, this message translates to:
  /// **'Fun facts that hit your curiosity dead-on'**
  String get introMagicCard3Title;

  /// Short supporting description under the third value card's title on slide 2.
  ///
  /// In en, this message translates to:
  /// **'Delivered to spark exactly the kind of ‘huh, neat!’ you love.'**
  String get introMagicCard3Desc;

  /// Large bold headline on slide 3 (the final CTA slide), right under the animated logo. The \n marks the line break between the two short lines.
  ///
  /// In en, this message translates to:
  /// **'Learning excitement\nlike you\'ve never felt before.'**
  String get introCtaLead;

  /// Supporting subtext on slide 3, under the lead headline. The \n marks the line break.
  ///
  /// In en, this message translates to:
  /// **'Start today\nto truly enjoy every single lecture.'**
  String get introCtaSub;

  /// Primary call-to-action button label on slide 3, leading to the sign-up screen. Should feel inviting and energetic, not a generic 'Sign up' or 'Get started'.
  ///
  /// In en, this message translates to:
  /// **'Get started with leFture'**
  String get introCtaButton;

  /// Label for today in history/transaction lists
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dateToday;

  /// Label for yesterday in history/transaction lists
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get dateYesterday;

  /// Back button label on the post-signup onboarding wizard.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get onboardingBackButton;

  /// Skip button label on the onboarding tutorial step.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkipButton;

  /// Next button label on the onboarding wizard.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNextButton;

  /// Continue button label on the onboarding wizard.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get onboardingContinueButton;

  /// Final button label on the last onboarding step.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingGetStartedButton;

  /// Small eyebrow label above the title on the onboarding intro/bridge step.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get onboardingIntroEyebrow;

  /// Title on the onboarding intro/bridge step shown right after sign-up, before the setup steps begin.
  ///
  /// In en, this message translates to:
  /// **'Let\'s set up your leFture'**
  String get onboardingIntroTitle;

  /// Subtitle on the onboarding intro/bridge step.
  ///
  /// In en, this message translates to:
  /// **'A few quick steps and you\'ll be ready to record your first lecture.'**
  String get onboardingIntroSubtitle;

  /// Small hint under the primary button on the onboarding intro/bridge step.
  ///
  /// In en, this message translates to:
  /// **'Takes about 2 minutes'**
  String get onboardingIntroHint;

  /// Title of waypoint 1 (Language) on the onboarding intro/bridge step's roadmap.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get onboardingIntroStep1Title;

  /// Description of waypoint 1 (Language) on the onboarding intro/bridge step's roadmap.
  ///
  /// In en, this message translates to:
  /// **'Choose your display and recording language'**
  String get onboardingIntroStep1Desc;

  /// Title of waypoint 2 (Profile) on the onboarding intro/bridge step's roadmap.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get onboardingIntroStep2Title;

  /// Description of waypoint 2 (Profile) on the onboarding intro/bridge step's roadmap.
  ///
  /// In en, this message translates to:
  /// **'Tell us your major, interests, and goals'**
  String get onboardingIntroStep2Desc;

  /// Title of waypoint 3 (Permissions) on the onboarding intro/bridge step's roadmap.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get onboardingIntroStep3Title;

  /// Description of waypoint 3 (Permissions) on the onboarding intro/bridge step's roadmap.
  ///
  /// In en, this message translates to:
  /// **'Allow recording and notifications'**
  String get onboardingIntroStep3Desc;

  /// Title of waypoint 4 (Plan) on the onboarding intro/bridge step's roadmap. There are now multiple plans (Free/Entry/Standard/Premium) to choose from, so wording must not imply only one option.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get onboardingIntroStep4Title;

  /// Description of waypoint 4 (Plan) on the onboarding intro/bridge step's roadmap.
  ///
  /// In en, this message translates to:
  /// **'Pick the plan that fits you'**
  String get onboardingIntroStep4Desc;

  /// Small eyebrow label above the title on the onboarding language step.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get onboardingLanguageEyebrow;

  /// Title on the onboarding language step.
  ///
  /// In en, this message translates to:
  /// **'Set your languages'**
  String get onboardingLanguageTitle;

  /// Subtitle on the onboarding language step.
  ///
  /// In en, this message translates to:
  /// **'Choose the language leFture shows, and the language you\'ll be recording in.'**
  String get onboardingLanguageSubtitle;

  /// Row title for the display-language picker on the onboarding language step.
  ///
  /// In en, this message translates to:
  /// **'Display Language'**
  String get onboardingLanguageDisplayLabel;

  /// Row description for the display-language picker on the onboarding language step.
  ///
  /// In en, this message translates to:
  /// **'Language for the app UI and generated content'**
  String get onboardingLanguageDisplayDesc;

  /// Row title for the recording-language picker on the onboarding language step.
  ///
  /// In en, this message translates to:
  /// **'Recording Language'**
  String get onboardingLanguageRecordingLabel;

  /// Row description for the recording-language picker on the onboarding language step.
  ///
  /// In en, this message translates to:
  /// **'Language of the lectures you record'**
  String get onboardingLanguageRecordingDesc;

  /// Footer note on the onboarding language step informing users they can change language settings later.
  ///
  /// In en, this message translates to:
  /// **'You can change these anytime later from Settings in your Account page.'**
  String get onboardingLanguageFooterNote;

  /// Small eyebrow label above the title on the onboarding permissions step.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get onboardingPermissionsEyebrow;

  /// Title on the onboarding permissions step. Deliberately vague about the count since it differs by platform (2 on iOS, 3 on Android).
  ///
  /// In en, this message translates to:
  /// **'leFture needs a few permissions'**
  String get onboardingPermissionsTitle;

  /// Subtitle on the onboarding permissions step.
  ///
  /// In en, this message translates to:
  /// **'leFture needs these to record safely in the background.'**
  String get onboardingPermissionsSubtitle;

  /// Microphone permission row title on the onboarding permissions step.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get onboardingPermissionsMicTitle;

  /// Microphone permission row subtitle on the onboarding permissions step.
  ///
  /// In en, this message translates to:
  /// **'So leFture can hear your lecture and transcribe it live.'**
  String get onboardingPermissionsMicSubtitle;

  /// Notification permission row title on the onboarding permissions step.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get onboardingPermissionsNotifTitle;

  /// Notification permission row subtitle on the onboarding permissions step.
  ///
  /// In en, this message translates to:
  /// **'So we can let you know as soon as your lecture analysis is ready.'**
  String get onboardingPermissionsNotifSubtitle;

  /// Battery-optimization-exemption permission row title on the onboarding permissions step. Android only.
  ///
  /// In en, this message translates to:
  /// **'Run reliably in the background'**
  String get onboardingPermissionsBackgroundTitle;

  /// Battery-optimization-exemption permission row subtitle on the onboarding permissions step. Android only.
  ///
  /// In en, this message translates to:
  /// **'Some phones stop recording apps running in the background unless this is allowed.'**
  String get onboardingPermissionsBackgroundSubtitle;

  /// Small tappable chip on a not-yet-granted permission row, on both the onboarding step and the account settings permissions page.
  ///
  /// In en, this message translates to:
  /// **'Tap to allow'**
  String get onboardingPermissionsNotGrantedLabel;

  /// Small tappable chip shown instead of onboardingPermissionsNotGrantedLabel once a permission is permanently denied/restricted — tapping opens app Settings instead of the (now unavailable) system prompt.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get onboardingPermissionsOpenSettingsLabel;

  /// Title of the dialog shown before the system microphone permission prompt, when the user tries to continue past the onboarding permissions step without having been asked yet.
  ///
  /// In en, this message translates to:
  /// **'Microphone access is required'**
  String get onboardingPermissionsMicDialogTitle;

  /// Body of the pre-permission microphone dialog. Explains why mic access is essential; does not tell the user what to choose.
  ///
  /// In en, this message translates to:
  /// **'leFture can\'t record, transcribe, or generate study materials without microphone access. On the next screen, please respond to the permission request.'**
  String get onboardingPermissionsMicDialogMessage;

  /// Sole button on the pre-permission microphone dialog — no cancel/dismiss option (Apple 5.1.1(iv) requires the only way past a custom pre-permission message be the real system prompt). Deliberately neutral wording (not "Allow"/"Enable") — triggers the system permission prompt next, never grants anything itself.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get onboardingPermissionsMicDialogContinue;

  /// Title of the dialog shown on RecordingPage when microphone permission was already permanently denied, so the system prompt can no longer be shown — the only way forward is the Settings app.
  ///
  /// In en, this message translates to:
  /// **'Microphone access is off'**
  String get recordingMicSettingsDialogTitle;

  /// Body of the RecordingPage microphone Settings-redirect dialog.
  ///
  /// In en, this message translates to:
  /// **'leFture can\'t record without microphone access. Turn it on in Settings to start recording.'**
  String get recordingMicSettingsDialogMessage;

  /// Dismiss button on the RecordingPage microphone Settings-redirect dialog — just closes the dialog, no further nagging.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get recordingMicSettingsDialogLater;

  /// Confirm button on the RecordingPage microphone Settings-redirect dialog — opens the OS app-settings screen via openAppSettings().
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get recordingMicSettingsDialogOpenSettings;

  /// Title of the blocking dialog shown when the required battery-optimization-exemption permission isn't granted.
  ///
  /// In en, this message translates to:
  /// **'Background permission needed'**
  String get onboardingPermissionsRequiredDialogTitle;

  /// Body of the blocking required-permission dialog.
  ///
  /// In en, this message translates to:
  /// **'leFture needs this to keep recording once the app moves to the background. Please allow it to continue.'**
  String get onboardingPermissionsRequiredDialogMessage;

  /// Sole dismiss button on the blocking required-permission dialog — no bypass option, matches the row's own retry chip being the only way forward.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get onboardingPermissionsRequiredDialogButton;

  /// Message shown when all permissions are granted.
  ///
  /// In en, this message translates to:
  /// **'All permissions granted'**
  String get onboardingPermissionsAllGranted;

  /// Button label while permissions request is in progress.
  ///
  /// In en, this message translates to:
  /// **'Requesting permissions...'**
  String get onboardingPermissionsRequesting;

  /// Button label to request all permissions at once.
  ///
  /// In en, this message translates to:
  /// **'Allow All Permissions'**
  String get onboardingPermissionsAllowAll;

  /// Small eyebrow label above the title on the onboarding profile step.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get onboardingProfileEyebrow;

  /// Title on the onboarding profile step.
  ///
  /// In en, this message translates to:
  /// **'Tell us about yourself'**
  String get onboardingProfileTitle;

  /// Subtitle on the onboarding profile step.
  ///
  /// In en, this message translates to:
  /// **'leFture tailors your lecture notes and fun facts based on who you are.'**
  String get onboardingProfileSubtitle;

  /// Small progress counter above each question on the onboarding profile step, e.g. 'Profile · 1 of 3'.
  ///
  /// In en, this message translates to:
  /// **'Profile · {current} of {total}'**
  String onboardingProfileStepCounter(int current, int total);

  /// Title of the first onboarding profile question (maps to the Interests field).
  ///
  /// In en, this message translates to:
  /// **'What are you into?'**
  String get onboardingProfileInterestsTitle;

  /// Subtitle of the first onboarding profile question.
  ///
  /// In en, this message translates to:
  /// **'Helps leFture tailor your fun facts and examples.'**
  String get onboardingProfileInterestsSubtitle;

  /// Title of the second onboarding profile question (maps to the Future Dreams field).
  ///
  /// In en, this message translates to:
  /// **'Where are you headed?'**
  String get onboardingProfileDreamsTitle;

  /// Subtitle of the second onboarding profile question.
  ///
  /// In en, this message translates to:
  /// **'Long-term goals, a dream career, anything you\'re working toward.'**
  String get onboardingProfileDreamsSubtitle;

  /// Title of the third, required onboarding profile question (maps to the Bio field).
  ///
  /// In en, this message translates to:
  /// **'Anything else that\'s you?'**
  String get onboardingProfileBioTitle;

  /// Subtitle of the third onboarding profile question.
  ///
  /// In en, this message translates to:
  /// **'Your personality, values, or what you\'re grinding on right now.'**
  String get onboardingProfileBioSubtitle;

  /// Small note under the required Bio question on the onboarding profile step.
  ///
  /// In en, this message translates to:
  /// **'Required — this is what makes your content actually personal.'**
  String get onboardingProfileBioRequiredNote;

  /// Small eyebrow label above the title on the onboarding plan step.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get onboardingPlanEyebrow;

  /// Title on the onboarding plan step.
  ///
  /// In en, this message translates to:
  /// **'Choose your plan'**
  String get onboardingPlanTitle;

  /// Subtitle on the onboarding plan step.
  ///
  /// In en, this message translates to:
  /// **'Pick the plan that fits your study pace. You can change it anytime.'**
  String get onboardingPlanSubtitle;

  /// Title on the final onboarding step.
  ///
  /// In en, this message translates to:
  /// **'You\'re all set'**
  String get onboardingDoneTitle;

  /// Subtitle on the final onboarding step, leading into the empty-home Profile → Course → Lecture checklist.
  ///
  /// In en, this message translates to:
  /// **'Let\'s create a course and record your first lecture!'**
  String get onboardingDoneSubtitle;

  /// Pipeline task label: Transcribing audio.
  ///
  /// In en, this message translates to:
  /// **'Transcribing audio'**
  String get pipelineTaskTranscribeMaster;

  /// Pipeline task label: Preparing transcript.
  ///
  /// In en, this message translates to:
  /// **'Preparing transcript'**
  String get pipelineTaskCheckAndAssemble;

  /// Pipeline task label: Extracting key topics.
  ///
  /// In en, this message translates to:
  /// **'Extracting key topics'**
  String get pipelineTaskCoreExtraction;

  /// Pipeline task label: Classifying speaker roles.
  ///
  /// In en, this message translates to:
  /// **'Classifying speaker roles'**
  String get pipelineTaskRoleClassification;

  /// Pipeline task label: Finding announcements.
  ///
  /// In en, this message translates to:
  /// **'Finding announcements'**
  String get pipelineTaskAnnouncementGeneration;

  /// Pipeline task label: Mapping topics.
  ///
  /// In en, this message translates to:
  /// **'Mapping topics'**
  String get pipelineTaskTopicMapping;

  /// Pipeline task label: Generating review cards.
  ///
  /// In en, this message translates to:
  /// **'Generating review cards'**
  String get pipelineTaskReviewCardGeneration;

  /// Pipeline task label: Designing topic art.
  ///
  /// In en, this message translates to:
  /// **'Designing topic art'**
  String get pipelineTaskImagePromptGeneration;

  /// Pipeline task label: Rendering topic arts.
  ///
  /// In en, this message translates to:
  /// **'Rendering topic arts'**
  String get pipelineTaskImageRendering;

  /// Pipeline task label: Brainstorming fun facts.
  ///
  /// In en, this message translates to:
  /// **'Brainstorming fun facts'**
  String get pipelineTaskFunFactBrainstorming;

  /// Pipeline task label: Searching fun facts.
  ///
  /// In en, this message translates to:
  /// **'Searching fun facts'**
  String get pipelineTaskFunFactSearch;

  /// Pipeline task label: Writing fun facts.
  ///
  /// In en, this message translates to:
  /// **'Writing fun facts'**
  String get pipelineTaskFunFactsGeneration;

  /// Pipeline task label: Writing deep notes.
  ///
  /// In en, this message translates to:
  /// **'Writing deep notes'**
  String get pipelineTaskDetailContentsGeneration;

  /// Pipeline task label: Generating diagrams.
  ///
  /// In en, this message translates to:
  /// **'Generating diagrams'**
  String get pipelineTaskFigureGeneration;

  /// Pipeline task label: Finalizing.
  ///
  /// In en, this message translates to:
  /// **'Finalizing'**
  String get pipelineTaskFinalizeJob;

  /// One-time callout bubble pointing at the tutorial lecture card on the home screen, shown only until it's opened for the first time.
  ///
  /// In en, this message translates to:
  /// **'Check out this lecture about the app!'**
  String get homeTutorialCalloutMessage;

  /// One-time callout bubble pointing at the Review Cards button in the tutorial lecture viewer, shown until review cards are opened.
  ///
  /// In en, this message translates to:
  /// **'Check out the Review Cards!'**
  String get lectureViewerTutorialReviewCardsCallout;

  /// Title of the dialog for editing a keyword and definition
  ///
  /// In en, this message translates to:
  /// **'Edit Keyword'**
  String get editKeywordDialogTitle;

  /// Label for the keyword term field
  ///
  /// In en, this message translates to:
  /// **'Term'**
  String get editKeywordTermLabel;

  /// Hint text for the keyword term field
  ///
  /// In en, this message translates to:
  /// **'Enter term...'**
  String get editKeywordTermHint;

  /// Label for the keyword definition field
  ///
  /// In en, this message translates to:
  /// **'Definition / Notes'**
  String get editKeywordDefinitionLabel;

  /// Hint text for the keyword definition field
  ///
  /// In en, this message translates to:
  /// **'Enter definition or notes...'**
  String get editKeywordDefinitionHint;

  /// Save button text in the keyword edit dialog
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get editKeywordSaveButton;

  /// Cancel button text in the keyword edit dialog
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get editKeywordCancelButton;

  /// Title of the full-screen overlay shown when the app is in maintenance mode (server-side kill switch).
  ///
  /// In en, this message translates to:
  /// **'Under Maintenance'**
  String get appGateMaintenanceTitle;

  /// Fallback body text for the maintenance overlay, used when no custom message is configured on the backend.
  ///
  /// In en, this message translates to:
  /// **'We\'re currently performing server maintenance. Please try again in a little while.'**
  String get appGateMaintenanceDefaultMessage;

  /// Button on the maintenance/update-required overlay that dismisses it for the rest of this session.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get appGateContinueButton;

  /// Small disclaimer line below the Continue/Later button indicating that some features might not be available.
  ///
  /// In en, this message translates to:
  /// **'Some features may be unavailable'**
  String get appGatePartialFeaturesUnavailableDisclaimer;

  /// Title of the full-screen overlay shown when the installed app version is older than the backend's minimum supported version.
  ///
  /// In en, this message translates to:
  /// **'Update Required'**
  String get appGateUpdateTitle;

  /// Fallback body text for the update-required overlay, used when no custom message is configured on the backend.
  ///
  /// In en, this message translates to:
  /// **'You\'re using an older version of the app. Some features may not work correctly. Please update to the latest version.'**
  String get appGateUpdateDefaultMessage;

  /// Primary button on the update-required overlay, opens the App Store listing.
  ///
  /// In en, this message translates to:
  /// **'Update Now'**
  String get appGateUpdateButton;

  /// Secondary button on the update-required overlay, dismisses it for the rest of this session without updating.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get appGateUpdateLaterButton;

  /// Snackbar shown when tapping the update-required overlay's Update button fails to launch the App Store URL.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the App Store. Please update from the App Store app directly.'**
  String get appGateOpenStoreFailedSnackbar;

  /// Persistent top banner shown (in place of the offline banner) while the device is online but the app is in maintenance mode and the user has dismissed the full-screen maintenance overlay to keep browsing. Reminds them why some features aren't working, without falsely claiming they're offline.
  ///
  /// In en, this message translates to:
  /// **'Under maintenance — some features unavailable'**
  String get maintenanceBannerMessage;

  /// Title of the lightweight confirmation dialog shown every time the user taps Sign Out on the My Account page, before any of the more detailed unsynced-data/offline warnings.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutConfirmTitle;

  /// Body of the lightweight sign-out confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'You\'ll need to sign in again to use the app.'**
  String get signOutConfirmMessage;

  /// Confirm button of the lightweight sign-out confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOutConfirmButton;

  /// Cancel button of the lightweight sign-out confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get signOutConfirmCancelButton;

  /// Title of the dialog shown when the user taps Sign Out while a recording is active or paused. Signing out wipes this device's local data, so it must not happen mid-recording.
  ///
  /// In en, this message translates to:
  /// **'Recording in progress'**
  String get signOutBlockedByRecordingTitle;

  /// Body of the dialog shown when the user taps Sign Out during a recording.
  ///
  /// In en, this message translates to:
  /// **'Please stop and save the current recording before signing out.'**
  String get signOutBlockedByRecordingMessage;

  /// Only button of the dialog shown when signing out is blocked because a recording is in progress. Just dismisses the dialog.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get signOutBlockedByRecordingConfirmButton;

  /// Text of the non-dismissible progress dialog shown while the app pushes pending changes to the server before signing out.
  ///
  /// In en, this message translates to:
  /// **'Sending your unsynced changes…'**
  String get signOutSyncingMessage;

  /// Title of the confirmation dialog shown before signing out when some local changes could not be sent to the server. Signing out deletes this account's local data from the device.
  ///
  /// In en, this message translates to:
  /// **'Unsynced data will be deleted'**
  String get signOutPendingTitle;

  /// First paragraph of the sign-out confirmation dialog, followed by one or both of the lines counting what is still unsynced.
  ///
  /// In en, this message translates to:
  /// **'Signing out deletes this account\'s data from this device. The following could not be sent to the server yet:'**
  String get signOutPendingIntro;

  /// Line in the sign-out confirmation dialog counting queued edits (completion toggles, edits, deletions) that have not reached the server.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} unsynced change} other{{count} unsynced changes}}'**
  String signOutPendingChangesLine(int count);

  /// Line in the sign-out confirmation dialog counting lectures whose recorded audio is still not uploaded. Emphasises that this audio is unrecoverable once deleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} recording whose audio has not finished uploading. The audio exists only on this device and cannot be recovered.} other{{count} recordings whose audio has not finished uploading. The audio exists only on this device and cannot be recovered.}}'**
  String signOutPendingRecordingsLine(int count);

  /// Title of the confirmation dialog shown when the user signs out with no network connection.
  ///
  /// In en, this message translates to:
  /// **'Sign out while offline?'**
  String get signOutOfflineTitle;

  /// Paragraph added to the sign-out confirmation dialog when the device is offline. Signing in requires the network, so an offline sign-out locks the user out until they reconnect.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline, so nothing can be synced right now, and you won\'t be able to sign back in until you have a connection again.'**
  String get signOutOfflineLine;

  /// Destructive confirm button of the sign-out confirmation dialog. Deletes the local data (including anything unsynced) and signs the user out.
  ///
  /// In en, this message translates to:
  /// **'Delete and sign out'**
  String get signOutDiscardConfirmButton;

  /// Cancel button of the sign-out confirmation dialog. Keeps the user signed in so pending data can finish syncing.
  ///
  /// In en, this message translates to:
  /// **'Stay signed in'**
  String get signOutStayCancelButton;

  /// Error message shown when a user tries to sign in via social auth on the sign-in page without an existing account.
  ///
  /// In en, this message translates to:
  /// **'Account not found. Please register from the sign-up page with a username.'**
  String get signInUserNotFoundMessage;

  /// Title of the modal dialog displaying credit consumption rates based on recording duration.
  ///
  /// In en, this message translates to:
  /// **'Credit Usage Guide'**
  String get creditRateModalTitle;

  /// Description in the credit usage guide explaining that consumption depends on audio length.
  ///
  /// In en, this message translates to:
  /// **'Credits consumed depend on the duration of your recorded audio.'**
  String get creditRateModalDescription;

  /// Header for the recording duration column in the credit rate table.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get creditRateTableDurationHeader;

  /// Header for the credits consumed column in the credit rate table.
  ///
  /// In en, this message translates to:
  /// **'Credits'**
  String get creditRateTableCreditsHeader;

  /// Duration label for under 30 minutes in the credit rate table.
  ///
  /// In en, this message translates to:
  /// **'Under 30 min'**
  String get creditRateRow1Duration;

  /// Duration label for 30 minutes to 1.5 hours in the credit rate table.
  ///
  /// In en, this message translates to:
  /// **'30 min – 1.5 hours'**
  String get creditRateRow2Duration;

  /// Duration label for 1.5 to 2.5 hours in the credit rate table.
  ///
  /// In en, this message translates to:
  /// **'1.5 – 2.5 hours'**
  String get creditRateRow3Duration;

  /// Duration label for 2.5 to 3.5 hours in the credit rate table.
  ///
  /// In en, this message translates to:
  /// **'2.5 – 3.5 hours'**
  String get creditRateRow4Duration;

  /// Credits count label in the credit rate table row.
  ///
  /// In en, this message translates to:
  /// **'{count} credits'**
  String creditRateRowCredits(int count);

  /// Notice at the bottom of the credit rate table stating the 3.5-hour maximum recording limit.
  ///
  /// In en, this message translates to:
  /// **'※ Maximum recording duration is 3.5 hours. Recordings longer than 3.5 hours cannot be processed.'**
  String get creditRateMaxDurationNotice;

  /// Close button label for the credit rate table modal.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get creditRateModalCloseButton;

  /// Buy credits button label in the credit rate table modal.
  ///
  /// In en, this message translates to:
  /// **'Buy Credits'**
  String get creditRateModalBuyCreditsButton;

  /// Android-only replacement for creditRateModalBuyCreditsButton. Avoids any 'buy/purchase' wording since the destination page has no in-app purchase capability on Android.
  ///
  /// In en, this message translates to:
  /// **'View Credit Options'**
  String get creditRateModalBuyCreditsButtonAndroid;

  /// Title of the full-screen notice shown instead of the recording / credit purchase pages while the account is suspended by the operator for a Terms of Service violation.
  ///
  /// In en, this message translates to:
  /// **'Account Suspended'**
  String get accountSuspendedTitle;

  /// Body text of the account-suspended notice. Explains what still works (viewing) and what doesn't, and invites the user to contact support.
  ///
  /// In en, this message translates to:
  /// **'This account has been suspended due to a violation of our Terms of Service. You can still view your existing lectures and notes, but recording, analysis, credit purchases, and plan changes are unavailable. If you believe this is a mistake, please contact support.'**
  String get accountSuspendedBody;

  /// Button on the account-suspended notice that opens the in-app contact form.
  ///
  /// In en, this message translates to:
  /// **'Contact Support'**
  String get accountSuspendedContactButton;

  /// Banner shown at the top of the Plans page while suspended. Cancelling a paid subscription (switching to Free) must stay possible, so this explains that only that action still works.
  ///
  /// In en, this message translates to:
  /// **'Your account is suspended. You can cancel your subscription here, but other plan changes are unavailable.'**
  String get accountSuspendedPlansNotice;

  /// Disabled floating button label on the Plans page when a paid plan is centered while the account is suspended.
  ///
  /// In en, this message translates to:
  /// **'Unavailable While Suspended'**
  String get plansSuspendedButton;

  /// Title of the panel shown when an error has no friendly mapping (an unexpected failure). Deliberately takes the blame off the user — the previous generic 'Something went wrong' implied the user had done something. Keep the reassurance; the em dash may be replaced by locale-appropriate punctuation.
  ///
  /// In en, this message translates to:
  /// **'That\'s on us — not you.'**
  String get snagTitle;

  /// Body of the unexpected-error panel. {action} is the same actionName phrase AppErrorDialog already takes (e.g. 'starting the analysis'), so the message stays specific about what failed instead of collapsing to a generic sentence.
  ///
  /// In en, this message translates to:
  /// **'Something broke on our side while {action}. Our developer has already been notified automatically and is on it. Try again in a few minutes.'**
  String snagBody(String action);

  /// Variant of snagBody used when the call site has no actionName to interpolate.
  ///
  /// In en, this message translates to:
  /// **'Something broke on our side. Our developer has already been notified automatically and is on it. Try again in a few minutes.'**
  String get snagBodyNoAction;

  /// Extra reassurance line shown in the status-card variant when the failed operation did not destroy user data (e.g. a recording is still on the device). Only shown when that is actually true.
  ///
  /// In en, this message translates to:
  /// **'Nothing was lost.'**
  String get snagNothingLost;

  /// Status line in the status-card variant confirming the error report reached the developer. {time} is the local time the report was accepted.
  ///
  /// In en, this message translates to:
  /// **'Reported · {time}'**
  String snagReported(String time);

  /// Shown in place of snagReported when the device is offline, so the app never claims the developer has been notified when the report is still sitting in the local queue.
  ///
  /// In en, this message translates to:
  /// **'Will report when you\'re back online'**
  String get snagReportQueued;

  /// Invitation shown next to the reference code, offering the contact form as an escape hatch for a user who is blocked right now.
  ///
  /// In en, this message translates to:
  /// **'Can\'t wait? Contact us with this code.'**
  String get snagEscape;

  /// Button/link that opens the in-app contact form from the unexpected-error panel.
  ///
  /// In en, this message translates to:
  /// **'Contact us'**
  String get snagContactButton;

  /// Button on the unexpected-error panel that retries the failed operation.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get snagRetryButton;

  /// One-line variant used in snackbars and tight inline slots where the full panel does not fit. Keeps the 'our side, not yours' reassurance and drops the retry advice.
  ///
  /// In en, this message translates to:
  /// **'{action} didn\'t work — our side, not yours. We\'ve been notified.'**
  String snagShort(String action);

  /// Label above the raw error block. This block is compiled out of App Store builds — it renders only when isTestMode or kDebugMode is set — so it is for the developer's own device, never for users. {code} is the AppError code, e.g. BACKEND_REJECTED.
  ///
  /// In en, this message translates to:
  /// **'Technical details · {code}'**
  String snagTechnicalDetails(String code);

  /// Dev-only action that copies the full AppError payload (code, origin, fingerprint, raw) to the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy report'**
  String get snagCopyReport;

  /// Friendly message for AppErrorCode.OFFLINE. Replaces the hardcoded English string that used to live in AppErrorUtils.getFriendlyErrorMessage, which could not be localized.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Please check your network and try again.'**
  String get errOffline;

  /// Friendly message for AppErrorCode.TIMEOUT.
  ///
  /// In en, this message translates to:
  /// **'The server is taking longer than usual to respond. Please try again in a moment.'**
  String get errTimeout;

  /// Friendly message for AppErrorCode.SESSION_EXPIRED.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please sign in again.'**
  String get errSessionExpired;

  /// Friendly message for AppErrorCode.INVALID_CREDENTIALS.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email address or password.'**
  String get errInvalidCredentials;

  /// Friendly message for AppErrorCode.EMAIL_NOT_CONFIRMED.
  ///
  /// In en, this message translates to:
  /// **'Please verify your email address before signing in.'**
  String get errEmailNotConfirmed;

  /// Friendly message for AppErrorCode.EMAIL_ALREADY_REGISTERED.
  ///
  /// In en, this message translates to:
  /// **'An account with this email address already exists.'**
  String get errEmailAlreadyRegistered;

  /// Friendly message for AppErrorCode.WEAK_PASSWORD.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters long.'**
  String get errWeakPassword;

  /// Friendly message for AppErrorCode.INVALID_EMAIL.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address.'**
  String get errInvalidEmail;

  /// Friendly message for AppErrorCode.MISSING_EMAIL.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email address.'**
  String get errMissingEmail;

  /// Friendly message for AppErrorCode.MISSING_PASSWORD.
  ///
  /// In en, this message translates to:
  /// **'Please enter a password.'**
  String get errMissingPassword;

  /// Friendly message for AppErrorCode.RATE_LIMITED.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Please wait a few minutes before trying again.'**
  String get errRateLimited;

  /// Friendly message for AppErrorCode.SAME_PASSWORD.
  ///
  /// In en, this message translates to:
  /// **'Your new password must be different from your old password.'**
  String get errSamePassword;

  /// Friendly message for AppErrorCode.SAME_EMAIL.
  ///
  /// In en, this message translates to:
  /// **'Your new email must be different from your current email.'**
  String get errSameEmail;

  /// Friendly message for AppErrorCode.ACCOUNT_SUSPENDED. The full explanation lives on the account-suspended notice; this is the one-line inline form.
  ///
  /// In en, this message translates to:
  /// **'This account has been suspended.'**
  String get errAccountSuspended;

  /// AI chat. Ported from the web app string "chatNewConversation".
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get aiChatNewConversation;

  /// AI chat. Ported from the web app string "chatHistory".
  ///
  /// In en, this message translates to:
  /// **'Conversations'**
  String get aiChatHistory;

  /// AI chat. Ported from the web app string "chatInputPlaceholder".
  ///
  /// In en, this message translates to:
  /// **'Ask anything…'**
  String get aiChatInputPlaceholder;

  /// AI chat. Ported from the web app string "chatInputPlaceholderFollowUp".
  ///
  /// In en, this message translates to:
  /// **'Ask a follow-up…'**
  String get aiChatInputPlaceholderFollowUp;

  /// AI chat. Ported from the web app string "chatSend".
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get aiChatSend;

  /// Tooltip for the button that jumps to the latest chat message.
  ///
  /// In en, this message translates to:
  /// **'Jump to latest message'**
  String get aiChatJumpToBottom;

  /// AI chat. Ported from the web app string "chatStageThinking".
  ///
  /// In en, this message translates to:
  /// **'Thinking...'**
  String get aiChatStageThinking;

  /// AI chat. Ported from the web app string "chatStageSearching".
  ///
  /// In en, this message translates to:
  /// **'Searching your lecture notes…'**
  String get aiChatStageSearching;

  /// AI chat. Ported from the web app string "chatStageSearchingWeb".
  ///
  /// In en, this message translates to:
  /// **'Searching the web…'**
  String get aiChatStageSearchingWeb;

  /// AI chat. Ported from the web app string "chatStageSearchingChats".
  ///
  /// In en, this message translates to:
  /// **'Looking through past chats…'**
  String get aiChatStageSearchingChats;

  /// AI chat. Ported from the web app string "chatStageSearchingWebWithQuery".
  ///
  /// In en, this message translates to:
  /// **'Searching the web for \"{query}\"…'**
  String aiChatStageSearchingWebWithQuery(String query);

  /// AI chat. Ported from the web app string "chatStageSearchingNotesWithQuery".
  ///
  /// In en, this message translates to:
  /// **'Searching lecture notes for \"{query}\"…'**
  String aiChatStageSearchingNotesWithQuery(String query);

  /// AI chat. Ported from the web app string "chatStageSearchingTranscriptWithQuery".
  ///
  /// In en, this message translates to:
  /// **'Searching lecture transcript for \"{query}\"…'**
  String aiChatStageSearchingTranscriptWithQuery(String query);

  /// AI chat. Ported from the web app string "chatStageSearchingChatsWithQuery".
  ///
  /// In en, this message translates to:
  /// **'Looking through past chats for \"{query}\"…'**
  String aiChatStageSearchingChatsWithQuery(String query);

  /// AI chat. Ported from the web app string "chatStageReadingTranscript".
  ///
  /// In en, this message translates to:
  /// **'Checking lecture transcript…'**
  String get aiChatStageReadingTranscript;

  /// AI chat. Ported from the web app string "chatStageReadingNotes".
  ///
  /// In en, this message translates to:
  /// **'Checking lecture materials…'**
  String get aiChatStageReadingNotes;

  /// AI chat. Ported from the web app string "chatStageReasoning".
  ///
  /// In en, this message translates to:
  /// **'Thinking it through…'**
  String get aiChatStageReasoning;

  /// AI chat. Ported from the web app string "chatStageWriting".
  ///
  /// In en, this message translates to:
  /// **'Writing…'**
  String get aiChatStageWriting;

  /// Status shown when the answer is ready but background attachment indexing/analysis is finishing before finalizing.
  ///
  /// In en, this message translates to:
  /// **'Finalizing document indexing. Please wait a moment…'**
  String get aiChatStageIndexingAttachments;

  /// Status shown while compressing/organizing extensive materials before generating reply.
  ///
  /// In en, this message translates to:
  /// **'Organizing relevant materials…'**
  String get aiChatStageOrganizingMaterials;

  /// AI chat. Ported from the web app string "chatReconnecting".
  ///
  /// In en, this message translates to:
  /// **'Connection lost. Waiting for the reply to finish…'**
  String get aiChatReconnecting;

  /// AI chat. Ported from the web app string "chatCreditsUsed".
  ///
  /// In en, this message translates to:
  /// **'{credits} credits'**
  String aiChatCreditsUsed(String credits);

  /// No description provided for @codeBlockCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get codeBlockCopy;

  /// No description provided for @codeBlockCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get codeBlockCopied;

  /// AI chat. Ported from the web app string "chatActionCopy".
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get aiChatActionCopy;

  /// AI chat. Ported from the web app string "chatActionCopied".
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get aiChatActionCopied;

  /// AI chat. Ported from the web app string "chatActionMore".
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get aiChatActionMore;

  /// AI chat. Ported from the web app string "chatActionDetails".
  ///
  /// In en, this message translates to:
  /// **'Reply details'**
  String get aiChatActionDetails;

  /// AI chat. Ported from the web app string "chatDetailSentAt".
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get aiChatDetailSentAt;

  /// AI chat. Ported from the web app string "chatDetailCredits".
  ///
  /// In en, this message translates to:
  /// **'Credits used'**
  String get aiChatDetailCredits;

  /// AI chat. Ported from the web app string "chatDetailNoCharge".
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get aiChatDetailNoCharge;

  /// AI chat. Ported from the web app string "chatDetailSources".
  ///
  /// In en, this message translates to:
  /// **'Sources used'**
  String get aiChatDetailSources;

  /// AI chat. Ported from the web app string "chatDetailSourcesCount".
  ///
  /// In en, this message translates to:
  /// **'{count}'**
  String aiChatDetailSourcesCount(String count);

  /// AI chat answer details: label of the row showing how many Learning Galaxy stars were born from this exchange. The row is hidden when no star was born.
  ///
  /// In en, this message translates to:
  /// **'Stars created'**
  String get aiChatDetailStars;

  /// AI chat answer details: number of Learning Galaxy stars born from this exchange (Japanese adds the counter word 個).
  ///
  /// In en, this message translates to:
  /// **'{count}'**
  String aiChatDetailStarsCount(String count);

  /// AI chat. Ported from the web app string "chatShowMore".
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get aiChatShowMore;

  /// AI chat. Ported from the web app string "chatShowLess".
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get aiChatShowLess;

  /// AI chat. Ported from the web app string "chatActionEdit".
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get aiChatActionEdit;

  /// AI chat. Ported from the web app string "chatActionRegenerate".
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get aiChatActionRegenerate;

  /// AI chat. Ported from the web app string "chatEditing".
  ///
  /// In en, this message translates to:
  /// **'Editing this message — the {turns} exchange(s) after it will be deleted'**
  String aiChatEditing(String turns);

  /// AI chat. Ported from the web app string "chatEditingWithAttachments".
  ///
  /// In en, this message translates to:
  /// **'Editing this message — the {turns} exchange(s) after it and {count} attached material(s) will be deleted'**
  String aiChatEditingWithAttachments(String turns, String count);

  /// AI chat. Ported from the web app string "chatEditingLast".
  ///
  /// In en, this message translates to:
  /// **'Editing this message'**
  String get aiChatEditingLast;

  /// AI chat. Ported from the web app string "chatEditCancel".
  ///
  /// In en, this message translates to:
  /// **'Stop editing'**
  String get aiChatEditCancel;

  /// AI chat. Ported from the web app string "chatEditConfirmTitle".
  ///
  /// In en, this message translates to:
  /// **'Send this edit?'**
  String get aiChatEditConfirmTitle;

  /// AI chat. Ported from the web app string "chatEditConfirmBody".
  ///
  /// In en, this message translates to:
  /// **'The {turns} exchange(s) after this message will be deleted, along with the materials attached in them: {titles}. Credits already used are not refunded.'**
  String aiChatEditConfirmBody(String turns, String titles);

  /// AI chat. Ported from the web app string "chatEditConfirmSend".
  ///
  /// In en, this message translates to:
  /// **'Delete and send'**
  String get aiChatEditConfirmSend;

  /// AI chat. Ported from the web app string "chatStop".
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get aiChatStop;

  /// AI chat. Ported from the web app string "chatStopping".
  ///
  /// In en, this message translates to:
  /// **'Stopping…'**
  String get aiChatStopping;

  /// AI chat. Ported from the web app string "chatStopped".
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get aiChatStopped;

  /// AI chat. Ported from the web app string "chatStopFailed".
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t stop the reply. Please try again.'**
  String get aiChatStopFailed;

  /// AI chat. Ported from the web app string "chatStoppedAttachments".
  ///
  /// In en, this message translates to:
  /// **'Because the reply was stopped, {titles} could not be read. Please attach it again.'**
  String aiChatStoppedAttachments(String titles);

  /// AI chat. Ported from the web app string "chatDetailStatus".
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get aiChatDetailStatus;

  /// AI chat. Ported from the web app string "chatDetailStatusStopped".
  ///
  /// In en, this message translates to:
  /// **'Stopped partway'**
  String get aiChatDetailStatusStopped;

  /// AI chat. Ported from the web app string "chatActionReport".
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get aiChatActionReport;

  /// AI chat. Ported from the web app string "chatReportAttach".
  ///
  /// In en, this message translates to:
  /// **'Attach this reply and the question before it'**
  String get aiChatReportAttach;

  /// AI chat. Ported from the web app string "chatReportQuestion".
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get aiChatReportQuestion;

  /// AI chat. Ported from the web app string "chatReportReply".
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get aiChatReportReply;

  /// AI chat. Ported from the web app string "reportCategoryLabel".
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get aiReportCategoryLabel;

  /// AI chat. Ported from the web app string "reportCategoryInappropriate".
  ///
  /// In en, this message translates to:
  /// **'Inappropriate answer'**
  String get aiReportCategoryInappropriate;

  /// AI chat. Ported from the web app string "reportCategoryIncorrect".
  ///
  /// In en, this message translates to:
  /// **'Incorrect content'**
  String get aiReportCategoryIncorrect;

  /// AI chat. Ported from the web app string "reportCategoryBug".
  ///
  /// In en, this message translates to:
  /// **'Bug'**
  String get aiReportCategoryBug;

  /// AI chat. Ported from the web app string "reportCategoryFeedback".
  ///
  /// In en, this message translates to:
  /// **'Feedback or request'**
  String get aiReportCategoryFeedback;

  /// AI chat. Ported from the web app string "reportCategoryAccount".
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get aiReportCategoryAccount;

  /// AI chat. Ported from the web app string "reportCategoryOther".
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get aiReportCategoryOther;

  /// AI chat. Ported from the web app string "reportMessageLabel".
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get aiReportMessageLabel;

  /// AI chat. Ported from the web app string "reportMessagePlaceholder".
  ///
  /// In en, this message translates to:
  /// **'Tell us what happened and what you expected.'**
  String get aiReportMessagePlaceholder;

  /// AI chat. Ported from the web app string "reportAttachPreview".
  ///
  /// In en, this message translates to:
  /// **'Preview what will be sent'**
  String get aiReportAttachPreview;

  /// AI chat. Ported from the web app string "reportAutoNote".
  ///
  /// In en, this message translates to:
  /// **'Which reply this is, and when it was sent, are always included.'**
  String get aiReportAutoNote;

  /// AI chat. Ported from the web app string "reportSubmit".
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get aiReportSubmit;

  /// AI chat. Ported from the web app string "reportSending".
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get aiReportSending;

  /// AI chat. Ported from the web app string "reportFailed".
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the report. Please try again.'**
  String get aiReportFailed;

  /// AI chat. Ported from the web app string "reportSentTitle".
  ///
  /// In en, this message translates to:
  /// **'Report sent'**
  String get aiReportSentTitle;

  /// AI chat. Ported from the web app string "reportSentBody".
  ///
  /// In en, this message translates to:
  /// **'Thank you. Your reference code is {code}. We will email you a confirmation.'**
  String aiReportSentBody(String code);

  /// AI chat. Ported from the web app string "chatReplyFailed".
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t generate a reply. No credits were used.'**
  String get aiChatReplyFailed;

  /// AI chat. Ported from the web app string "chatResend".
  ///
  /// In en, this message translates to:
  /// **'Send again'**
  String get aiChatResend;

  /// AI chat. Ported from the web app string "chatSourcePreviewEmpty".
  ///
  /// In en, this message translates to:
  /// **'No text preview available for this source.'**
  String get aiChatSourcePreviewEmpty;

  /// AI chat. Ported from the web app string "chatClose".
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get aiChatClose;

  /// AI chat. Ported from the web app string "chatOpenExternalWeb".
  ///
  /// In en, this message translates to:
  /// **'Open web page'**
  String get aiChatOpenExternalWeb;

  /// AI chat. Ported from the web app string "chatOpenInLecture".
  ///
  /// In en, this message translates to:
  /// **'View full context in lecture'**
  String get aiChatOpenInLecture;

  /// AI chat. Ported from the web app string "chatNotSent".
  ///
  /// In en, this message translates to:
  /// **'Not sent'**
  String get aiChatNotSent;

  /// AI chat. Ported from the web app string "chatErrorInsufficientCredits".
  ///
  /// In en, this message translates to:
  /// **'Chat needs at least {min} credits.'**
  String aiChatErrorInsufficientCredits(String min);

  /// AI chat. Ported from the web app string "chatErrorRateLimited".
  ///
  /// In en, this message translates to:
  /// **'You\'re sending messages quickly. Wait a moment and try again.'**
  String get aiChatErrorRateLimited;

  /// AI chat. Ported from the web app string "chatErrorBlockedCooldown".
  ///
  /// In en, this message translates to:
  /// **'Chat is temporarily unavailable for this account.'**
  String get aiChatErrorBlockedCooldown;

  /// AI chat. Ported from the web app string "chatErrorTooLong".
  ///
  /// In en, this message translates to:
  /// **'Your message is too long. Keep it under {max} characters.'**
  String aiChatErrorTooLong(String max);

  /// AI chat. Ported from the web app string "chatErrorSelectedTooLong".
  ///
  /// In en, this message translates to:
  /// **'The selected text is too long. Select a passage under {max} characters.'**
  String aiChatErrorSelectedTooLong(String max);

  /// AI chat. Ported from the web app string "chatErrorThreadBusy".
  ///
  /// In en, this message translates to:
  /// **'A reply is still being written in this chat. Try again when it finishes.'**
  String get aiChatErrorThreadBusy;

  /// AI chat. Ported from the web app string "chatErrorThreadNotFound".
  ///
  /// In en, this message translates to:
  /// **'This conversation no longer exists.'**
  String get aiChatErrorThreadNotFound;

  /// AI chat. Ported from the web app string "chatErrorSuspended".
  ///
  /// In en, this message translates to:
  /// **'This account is suspended, so chat is unavailable.'**
  String get aiChatErrorSuspended;

  /// AI chat. Ported from the web app string "chatErrorNetwork".
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the server. Check your connection and try again.'**
  String get aiChatErrorNetwork;

  /// AI chat. Ported from the web app string "chatErrorGeneric".
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get aiChatErrorGeneric;

  /// AI chat. Ported from the web app string "chatLoadFailed".
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this conversation.'**
  String get aiChatLoadFailed;

  /// AI chat. Ported from the web app string "chatBuyCredits".
  ///
  /// In en, this message translates to:
  /// **'Add credits'**
  String get aiChatBuyCredits;

  /// AI chat. Ported from the web app string "chatDismiss".
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get aiChatDismiss;

  /// AI chat. Ported from the web app string "chatEmptyTitle".
  ///
  /// In en, this message translates to:
  /// **'What would you like to explore?'**
  String get aiChatEmptyTitle;

  /// AI chat. Ported from the web app string "chatEmptySubtitle".
  ///
  /// In en, this message translates to:
  /// **'Ask about your lectures, connect ideas across classes, or think through anything on your mind.'**
  String get aiChatEmptySubtitle;

  /// AI chat. Ported from the web app string "chatSuggestionLatest".
  ///
  /// In en, this message translates to:
  /// **'Summarize the key ideas from my latest lecture'**
  String get aiChatSuggestionLatest;

  /// AI chat. Ported from the web app string "chatSuggestionQuiz".
  ///
  /// In en, this message translates to:
  /// **'Quiz me on what I learned this week'**
  String get aiChatSuggestionQuiz;

  /// AI chat. Ported from the web app string "chatSuggestionGoals".
  ///
  /// In en, this message translates to:
  /// **'How does what I\'m learning connect to my goals?'**
  String get aiChatSuggestionGoals;

  /// AI chat. Ported from the web app string "chatSuggestionThisLecture".
  ///
  /// In en, this message translates to:
  /// **'What are the most important points of this lecture?'**
  String get aiChatSuggestionThisLecture;

  /// AI chat. Ported from the web app string "chatSuggestionSelection".
  ///
  /// In en, this message translates to:
  /// **'Explain this in simpler words'**
  String get aiChatSuggestionSelection;

  /// AI chat. Ported from the web app string "chatSourcesLabel".
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get aiChatSourcesLabel;

  /// AI chat. Ported from the web app string "chatAttachedLecture".
  ///
  /// In en, this message translates to:
  /// **'About {title}'**
  String aiChatAttachedLecture(String title);

  /// AI chat. Chip shown when the chat was opened from a course page; the chat will be about that course. {title} is the course name.
  ///
  /// In en, this message translates to:
  /// **'About {title}'**
  String aiChatAttachedCourse(String title);

  /// AI chat. Ported from the web app string "chatRemoveAttachment".
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get aiChatRemoveAttachment;

  /// AI chat. Ported from the web app string "chatThreadsEmpty".
  ///
  /// In en, this message translates to:
  /// **'No conversations yet.'**
  String get aiChatThreadsEmpty;

  /// AI chat. Ported from the web app string "chatThreadUntitled".
  ///
  /// In en, this message translates to:
  /// **'New conversation'**
  String get aiChatThreadUntitled;

  /// AI chat. Ported from the web app string "chatRename".
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get aiChatRename;

  /// AI chat. Ported from the web app string "chatDelete".
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get aiChatDelete;

  /// AI chat. Ported from the web app string "chatDeleteConfirmTitle".
  ///
  /// In en, this message translates to:
  /// **'Delete this conversation?'**
  String get aiChatDeleteConfirmTitle;

  /// AI chat. Ported from the web app string "chatDeleteConfirmMessage".
  ///
  /// In en, this message translates to:
  /// **'It will be removed from your conversations. This can\'t be undone.'**
  String get aiChatDeleteConfirmMessage;

  /// AI chat. Ported from the web app string "chatAiDisclaimer".
  ///
  /// In en, this message translates to:
  /// **'AI can make mistakes. Check important details against your lecture.'**
  String get aiChatAiDisclaimer;

  /// AI chat. Ported from the web app string "chatSourceDeepNote".
  ///
  /// In en, this message translates to:
  /// **'Deep Note'**
  String get aiChatSourceDeepNote;

  /// AI chat. Ported from the web app string "chatSourceReviewCard".
  ///
  /// In en, this message translates to:
  /// **'Review Card'**
  String get aiChatSourceReviewCard;

  /// AI chat. Ported from the web app string "chatSourceKeyword".
  ///
  /// In en, this message translates to:
  /// **'Keyword'**
  String get aiChatSourceKeyword;

  /// AI chat. Ported from the web app string "chatSourceAnnouncement".
  ///
  /// In en, this message translates to:
  /// **'Announcement'**
  String get aiChatSourceAnnouncement;

  /// AI chat. Ported from the web app string "chatSourceTranscript".
  ///
  /// In en, this message translates to:
  /// **'Transcript'**
  String get aiChatSourceTranscript;

  /// AI chat. Ported from the web app string "chatSourceTopic".
  ///
  /// In en, this message translates to:
  /// **'Topic'**
  String get aiChatSourceTopic;

  /// AI chat. Ported from the web app string "chatSourceFunFact".
  ///
  /// In en, this message translates to:
  /// **'Fun Fact'**
  String get aiChatSourceFunFact;

  /// AI chat. Ported from the web app string "chatSourceLectureSummary".
  ///
  /// In en, this message translates to:
  /// **'Lecture summary'**
  String get aiChatSourceLectureSummary;

  /// AI chat. Ported from the web app string "chatSourceCourse".
  ///
  /// In en, this message translates to:
  /// **'Course'**
  String get aiChatSourceCourse;

  /// AI chat. Ported from the web app string "chatSourceChat".
  ///
  /// In en, this message translates to:
  /// **'Past chat'**
  String get aiChatSourceChat;

  /// AI chat. Ported from the web app string "chatSourceWeb".
  ///
  /// In en, this message translates to:
  /// **'Web'**
  String get aiChatSourceWeb;

  /// AI chat. Ported from the web app string "chatSourceMoment".
  ///
  /// In en, this message translates to:
  /// **'My note'**
  String get aiChatSourceMoment;

  /// AI chat. Ported from the web app string "chatPlanExcludedSources".
  ///
  /// In en, this message translates to:
  /// **'Not searched by chat on your current plan: {items}'**
  String aiChatPlanExcludedSources(String items);

  /// AI chat. Ported from the web app string "chatPlanExcludedSourcesSeparator".
  ///
  /// In en, this message translates to:
  /// **', '**
  String get aiChatPlanExcludedSourcesSeparator;

  /// AI chat. Ported from the web app string "chatStageReadingAttachments".
  ///
  /// In en, this message translates to:
  /// **'Reading your materials…'**
  String get aiChatStageReadingAttachments;

  /// AI chat. Ported from the web app string "chatStageReadingAttachment".
  ///
  /// In en, this message translates to:
  /// **'Checking your materials…'**
  String get aiChatStageReadingAttachment;

  /// AI chat. Ported from the web app string "chatSourceAttachment".
  ///
  /// In en, this message translates to:
  /// **'Attachment'**
  String get aiChatSourceAttachment;

  /// AI chat. Ported from the web app string "chatAttach".
  ///
  /// In en, this message translates to:
  /// **'Attach'**
  String get aiChatAttach;

  /// AI chat. Ported from the web app string "chatAttachTextHint".
  ///
  /// In en, this message translates to:
  /// **'Paste long text as a material'**
  String get aiChatAttachTextHint;

  /// AI chat. Ported from the web app string "chatAttachmentEditorTitle".
  ///
  /// In en, this message translates to:
  /// **'Attach text'**
  String get aiChatAttachmentEditorTitle;

  /// AI chat. Ported from the web app string "chatAttachmentEditorEditTitle".
  ///
  /// In en, this message translates to:
  /// **'Edit attachment'**
  String get aiChatAttachmentEditorEditTitle;

  /// AI chat. Ported from the web app string "chatAttachmentTitlePlaceholder".
  ///
  /// In en, this message translates to:
  /// **'Name (leave blank and the AI will name it)'**
  String get aiChatAttachmentTitlePlaceholder;

  /// AI chat. Ported from the web app string "chatAttachmentContentPlaceholder".
  ///
  /// In en, this message translates to:
  /// **'Paste the text here'**
  String get aiChatAttachmentContentPlaceholder;

  /// AI chat. Ported from the web app string "chatAttachmentPasteNotice".
  ///
  /// In en, this message translates to:
  /// **'Text longer than {max} characters is added as a material.'**
  String aiChatAttachmentPasteNotice(String max);

  /// AI chat. Ported from the web app string "chatAttachmentEditorNote".
  ///
  /// In en, this message translates to:
  /// **'You can edit it until you send it, but not afterwards. The AI makes a table of contents and reads the parts it needs.'**
  String get aiChatAttachmentEditorNote;

  /// AI chat. Ported from the web app string "chatAttachmentAdd".
  ///
  /// In en, this message translates to:
  /// **'Attach'**
  String get aiChatAttachmentAdd;

  /// AI chat. Ported from the web app string "chatAttachmentConvert".
  ///
  /// In en, this message translates to:
  /// **'Attach as a material'**
  String get aiChatAttachmentConvert;

  /// AI chat. Ported from the web app string "chatAttachmentSave".
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get aiChatAttachmentSave;

  /// AI chat. Ported from the web app string "chatAttachmentTooLong".
  ///
  /// In en, this message translates to:
  /// **'A material can be up to {max} characters.'**
  String aiChatAttachmentTooLong(String max);

  /// AI chat. Ported from the web app string "chatAttachmentChars".
  ///
  /// In en, this message translates to:
  /// **'{count} chars'**
  String aiChatAttachmentChars(String count);

  /// AI chat. Ported from the web app string "chatAttachmentUntitled".
  ///
  /// In en, this message translates to:
  /// **'Material'**
  String get aiChatAttachmentUntitled;

  /// AI chat. Ported from the web app string "chatAttachmentLimitPerMessage".
  ///
  /// In en, this message translates to:
  /// **'You can attach up to {max} materials at a time.'**
  String aiChatAttachmentLimitPerMessage(String max);

  /// AI chat. Ported from the web app string "chatAttachmentProcessing".
  ///
  /// In en, this message translates to:
  /// **'Checking'**
  String get aiChatAttachmentProcessing;

  /// Badge shown on compressed attachments in chat.
  ///
  /// In en, this message translates to:
  /// **'Condensed'**
  String get aiChatAttachmentCondensed;

  /// AI chat. Ported from the web app string "chatAttachmentBlocked".
  ///
  /// In en, this message translates to:
  /// **'This material could not be used'**
  String get aiChatAttachmentBlocked;

  /// AI chat. Ported from the web app string "chatAttachmentFailed".
  ///
  /// In en, this message translates to:
  /// **'Could not be read'**
  String get aiChatAttachmentFailed;

  /// AI chat. Ported from the web app string "chatAttachmentRemove".
  ///
  /// In en, this message translates to:
  /// **'Remove from this conversation'**
  String get aiChatAttachmentRemove;

  /// AI chat. Ported from the web app string "chatAttachmentRemoveConfirm".
  ///
  /// In en, this message translates to:
  /// **'Once removed, the AI will no longer read this material. It stays visible in the conversation.'**
  String get aiChatAttachmentRemoveConfirm;

  /// AI chat. Ported from the web app string "chatAttachmentRemoveFailed".
  ///
  /// In en, this message translates to:
  /// **'Could not remove it. Please try again.'**
  String get aiChatAttachmentRemoveFailed;

  /// AI chat. Ported from the web app string "chatAttachmentContents".
  ///
  /// In en, this message translates to:
  /// **'Contents'**
  String get aiChatAttachmentContents;

  /// AI chat. Ported from the web app string "chatAttachmentContentsCount".
  ///
  /// In en, this message translates to:
  /// **'Contents ({count} sections)'**
  String aiChatAttachmentContentsCount(String count);

  /// AI chat. Ported from the web app string "chatAttachmentFullText".
  ///
  /// In en, this message translates to:
  /// **'Full text'**
  String get aiChatAttachmentFullText;

  /// AI chat. Ported from the web app string "chatAttachmentsTitle".
  ///
  /// In en, this message translates to:
  /// **'Materials in this conversation'**
  String get aiChatAttachmentsTitle;

  /// AI chat. Ported from the web app string "chatAttachmentsEmpty".
  ///
  /// In en, this message translates to:
  /// **'No materials yet. Attach one with the + in the message box.'**
  String get aiChatAttachmentsEmpty;

  /// AI chat. Ported from the web app string "chatAttachmentsCount".
  ///
  /// In en, this message translates to:
  /// **'Materials {count}'**
  String aiChatAttachmentsCount(String count);

  /// AI chat. Ported from the web app string "chatAttachmentSections".
  ///
  /// In en, this message translates to:
  /// **'{count} sections'**
  String aiChatAttachmentSections(String count);

  /// AI chat. Ported from the web app string "chatAttachmentsOpen".
  ///
  /// In en, this message translates to:
  /// **'Materials in this conversation ({count})'**
  String aiChatAttachmentsOpen(String count);

  /// AI chat. Ported from the web app string "chatAttachSelect".
  ///
  /// In en, this message translates to:
  /// **'Materials in this conversation'**
  String get aiChatAttachSelect;

  /// AI chat. Ported from the web app string "chatAttachSelectHint".
  ///
  /// In en, this message translates to:
  /// **'Attach in full or mention one (you can also type @ in the message box)'**
  String get aiChatAttachSelectHint;

  /// AI chat. Ported from the web app string "chatAttachSelectNone".
  ///
  /// In en, this message translates to:
  /// **'No materials in this conversation yet'**
  String get aiChatAttachSelectNone;

  /// AI chat. Ported from the web app string "chatAttachLongText".
  ///
  /// In en, this message translates to:
  /// **'Long text'**
  String get aiChatAttachLongText;

  /// AI chat. Ported from the web app string "chatAttachFile".
  ///
  /// In en, this message translates to:
  /// **'Attach a file'**
  String get aiChatAttachFile;

  /// AI chat. Ported from the web app string "chatAttachFileHint".
  ///
  /// In en, this message translates to:
  /// **'PDF, Word, PowerPoint, images, or text files'**
  String get aiChatAttachFileHint;

  /// AI chat. New for the app (the web app picks files with one button).
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get aiChatAttachCamera;

  /// AI chat. New for the app (the web app picks files with one button).
  ///
  /// In en, this message translates to:
  /// **'Photograph notes or a whiteboard'**
  String get aiChatAttachCameraHint;

  /// AI chat. New for the app (the web app picks files with one button).
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get aiChatAttachPhoto;

  /// AI chat. New for the app (the web app picks files with one button).
  ///
  /// In en, this message translates to:
  /// **'Choose from your photo library'**
  String get aiChatAttachPhotoHint;

  /// AI chat. New for the app (the web app picks files with one button).
  ///
  /// In en, this message translates to:
  /// **'Could not open it. Allow access to the camera and photos in Settings, then try again.'**
  String get aiChatAttachPickFailed;

  /// AI chat. Ported from the web app string "aiSettingsButton".
  ///
  /// In en, this message translates to:
  /// **'AI chat settings'**
  String get aiSettingsButton;

  /// AI chat. Ported from the web app string "chatAttachmentFullRead".
  ///
  /// In en, this message translates to:
  /// **'Read in full'**
  String get aiChatAttachmentFullRead;

  /// AI chat. Ported from the web app string "chatAttachmentTocRead".
  ///
  /// In en, this message translates to:
  /// **'Read via contents'**
  String get aiChatAttachmentTocRead;

  /// AI chat. Ported from the web app string "chatAttachmentSelectedTotal".
  ///
  /// In en, this message translates to:
  /// **'Read in full: {used} / {max} tokens'**
  String aiChatAttachmentSelectedTotal(String used, String max);

  /// AI chat. Ported from the web app string "chatAttachmentTokens".
  ///
  /// In en, this message translates to:
  /// **'about {count} tokens'**
  String aiChatAttachmentTokens(String count);

  /// AI chat. Ported from the web app string "chatAttachmentCostPerTurn".
  ///
  /// In en, this message translates to:
  /// **'about +{credits} credits per message'**
  String aiChatAttachmentCostPerTurn(String credits);

  /// AI chat. Ported from the web app string "chatAttachmentTooLongToSelect".
  ///
  /// In en, this message translates to:
  /// **'Too long to read in full. The AI reads it through its contents and search.'**
  String get aiChatAttachmentTooLongToSelect;

  /// AI chat. Ported from the web app string "chatAttachmentSelectionLimit".
  ///
  /// In en, this message translates to:
  /// **'Together with the selected materials this exceeds the limit ({max} tokens). Turn off \"Read in full\" for another material first.'**
  String aiChatAttachmentSelectionLimit(String max);

  /// AI chat. Ported from the web app string "chatAttachmentSelectFailed".
  ///
  /// In en, this message translates to:
  /// **'Could not change it. Please try again.'**
  String get aiChatAttachmentSelectFailed;

  /// AI chat. Ported from the web app string "chatAttachmentListHint".
  ///
  /// In en, this message translates to:
  /// **'Tap a material to attach it in full or mention it. The AI reads materials attached in full completely every time (until you remove them). Mentioning tells the AI which material your message is about, and it looks up the parts it needs. Even without either, the AI knows each material\'s name and summary.'**
  String get aiChatAttachmentListHint;

  /// AI chat. Ported from the web app string "chatAttachmentUnselect".
  ///
  /// In en, this message translates to:
  /// **'Stop reading in full'**
  String get aiChatAttachmentUnselect;

  /// AI chat. Ported from the web app string "chatErrorEmptyAttachment".
  ///
  /// In en, this message translates to:
  /// **'An empty material cannot be attached.'**
  String get aiChatErrorEmptyAttachment;

  /// AI chat. Ported from the web app string "chatErrorAttachmentTooLong".
  ///
  /// In en, this message translates to:
  /// **'A material can be up to {max} characters.'**
  String aiChatErrorAttachmentTooLong(String max);

  /// AI chat. Ported from the web app string "chatErrorTooManyAttachments".
  ///
  /// In en, this message translates to:
  /// **'You can attach up to {max} materials at a time.'**
  String aiChatErrorTooManyAttachments(String max);

  /// AI chat. Ported from the web app string "chatErrorThreadAttachmentLimit".
  ///
  /// In en, this message translates to:
  /// **'A conversation can hold up to {max} materials. Remove ones you no longer need, or attach it in a new conversation.'**
  String aiChatErrorThreadAttachmentLimit(String max);

  /// AI chat. Ported from the web app string "chatFileErrorUpload".
  ///
  /// In en, this message translates to:
  /// **'Upload failed (code {status}). Check your connection, then remove it and attach it again'**
  String aiChatFileErrorUpload(String status);

  /// AI chat. Ported from the web app string "chatFileUploadingShort".
  ///
  /// In en, this message translates to:
  /// **'Uploading'**
  String get aiChatFileUploadingShort;

  /// AI chat. Ported from the web app string "chatDraftPreviewBadge".
  ///
  /// In en, this message translates to:
  /// **'File to send'**
  String get aiChatDraftPreviewBadge;

  /// AI chat. Ported from the web app string "chatDraftPreviewOpen".
  ///
  /// In en, this message translates to:
  /// **'View {name}'**
  String aiChatDraftPreviewOpen(String name);

  /// AI chat. Ported from the web app string "chatDraftPreviewOffice".
  ///
  /// In en, this message translates to:
  /// **'Word and PowerPoint files cannot be shown here. After sending, you can open the text and the original file from the materials list.'**
  String get aiChatDraftPreviewOffice;

  /// AI chat. Ported from the web app string "chatDraftPreviewVisionPages".
  ///
  /// In en, this message translates to:
  /// **'Read as images: {pages}'**
  String aiChatDraftPreviewVisionPages(String pages);

  /// AI chat. Ported from the web app string "chatMentionNewFull".
  ///
  /// In en, this message translates to:
  /// **'New attachment (in full)'**
  String get aiChatMentionNewFull;

  /// AI chat. Ported from the web app string "chatMentionToFull".
  ///
  /// In en, this message translates to:
  /// **'Attach in full'**
  String get aiChatMentionToFull;

  /// AI chat. Ported from the web app string "chatMentionToMention".
  ///
  /// In en, this message translates to:
  /// **'Mention only'**
  String get aiChatMentionToMention;

  /// AI chat. Ported from the web app string "chatAttachPendingFull".
  ///
  /// In en, this message translates to:
  /// **'Attached in full'**
  String get aiChatAttachPendingFull;

  /// AI chat. Ported from the web app string "chatAttachPendingMention".
  ///
  /// In en, this message translates to:
  /// **'Mentioned'**
  String get aiChatAttachPendingMention;

  /// AI chat. Ported from the web app string "chatAttachUndo".
  ///
  /// In en, this message translates to:
  /// **'Remove from message'**
  String get aiChatAttachUndo;

  /// AI chat. Ported from the web app string "chatAttachmentSelectedPending".
  ///
  /// In en, this message translates to:
  /// **'Read in full after sending: {used} / {max} tokens'**
  String aiChatAttachmentSelectedPending(String used, String max);

  /// AI chat. Ported from the web app string "chatAttachmentOverLimitNote".
  ///
  /// In en, this message translates to:
  /// **'Above the limit, the materials read in full the longest will stop being read in full.'**
  String get aiChatAttachmentOverLimitNote;

  /// AI chat. Ported from the web app string "chatAttachPinned".
  ///
  /// In en, this message translates to:
  /// **'Reading in full'**
  String get aiChatAttachPinned;

  /// AI chat. Ported from the web app string "chatAttachFull".
  ///
  /// In en, this message translates to:
  /// **'Attach in full'**
  String get aiChatAttachFull;

  /// AI chat. Ported from the web app string "chatAttachFullHint".
  ///
  /// In en, this message translates to:
  /// **'The AI reads it completely every turn (until you remove it)'**
  String get aiChatAttachFullHint;

  /// AI chat. Ported from the web app string "chatAttachMention".
  ///
  /// In en, this message translates to:
  /// **'Mention'**
  String get aiChatAttachMention;

  /// AI chat. Ported from the web app string "chatAttachMentionHint".
  ///
  /// In en, this message translates to:
  /// **'Tells the AI your message is about this material'**
  String get aiChatAttachMentionHint;

  /// AI chat. Ported from the web app string "chatAttachView".
  ///
  /// In en, this message translates to:
  /// **'View contents'**
  String get aiChatAttachView;

  /// AI chat. Ported from the web app string "chatAttachUnpinHint".
  ///
  /// In en, this message translates to:
  /// **'From now on, the AI reads only the parts it needs via contents and search'**
  String get aiChatAttachUnpinHint;

  /// AI chat. Ported from the web app string "chatPinnedSummary".
  ///
  /// In en, this message translates to:
  /// **'{count} read in full · about +{credits} credits per message ({percent}% of the limit)'**
  String aiChatPinnedSummary(String count, String credits, String percent);

  /// AI chat. Ported from the web app string "chatMentionPickerTitle".
  ///
  /// In en, this message translates to:
  /// **'Materials in this conversation'**
  String get aiChatMentionPickerTitle;

  /// AI chat. Ported from the web app string "chatMentionPickerHint".
  ///
  /// In en, this message translates to:
  /// **'Enter to mention'**
  String get aiChatMentionPickerHint;

  /// AI chat. Ported from the web app string "chatMentionPickerEmpty".
  ///
  /// In en, this message translates to:
  /// **'No matching materials'**
  String get aiChatMentionPickerEmpty;

  /// AI chat. Ported from the web app string "chatMentionRemoved".
  ///
  /// In en, this message translates to:
  /// **'Removed material'**
  String get aiChatMentionRemoved;

  /// AI chat. Ported from the web app string "chatMentionFullTag".
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get aiChatMentionFullTag;

  /// AI chat. Ported from the web app string "chatNoticeUnpinned".
  ///
  /// In en, this message translates to:
  /// **'Over the limit for materials read in full ({max} tokens), so {titles} is no longer read in full. Mention it with @ and the AI will look up the parts it needs.'**
  String aiChatNoticeUnpinned(String max, String titles);

  /// AI chat. Ported from the web app string "chatNoticeTooLong".
  ///
  /// In en, this message translates to:
  /// **'{titles} is too long to read in full. The AI will look up the parts it needs via contents and search.'**
  String aiChatNoticeTooLong(String titles);

  /// AI chat. Ported from the web app string "chatErrorTooManyMentions".
  ///
  /// In en, this message translates to:
  /// **'You can point to up to {max} materials per message.'**
  String aiChatErrorTooManyMentions(String max);

  /// AI chat. Ported from the web app string "chatFileCompressing".
  ///
  /// In en, this message translates to:
  /// **'Shrinking…'**
  String get aiChatFileCompressing;

  /// AI chat. Ported from the web app string "chatFileUploading".
  ///
  /// In en, this message translates to:
  /// **'Uploading {percent}%'**
  String aiChatFileUploading(String percent);

  /// AI chat. Ported from the web app string "chatFileReading".
  ///
  /// In en, this message translates to:
  /// **'Reading…'**
  String get aiChatFileReading;

  /// AI chat. Ported from the web app string "chatFileImage".
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get aiChatFileImage;

  /// AI chat. Ported from the web app string "chatFilePages".
  ///
  /// In en, this message translates to:
  /// **'{count} pages'**
  String aiChatFilePages(String count);

  /// AI chat. Ported from the web app string "chatFileSlides".
  ///
  /// In en, this message translates to:
  /// **'{count} slides'**
  String aiChatFileSlides(String count);

  /// AI chat. Ported from the web app string "chatFileVisionCount".
  ///
  /// In en, this message translates to:
  /// **'{count} read as images'**
  String aiChatFileVisionCount(String count);

  /// AI chat. Ported from the web app string "chatFileNotReadyHint".
  ///
  /// In en, this message translates to:
  /// **'You can send once your files are ready (remove any that could not be read)'**
  String get aiChatFileNotReadyHint;

  /// AI chat. Ported from the web app string "chatFileErrorUnsupported".
  ///
  /// In en, this message translates to:
  /// **'This file type is not supported. Choose a PDF, Word (.docx), PowerPoint (.pptx), image, or text file.'**
  String get aiChatFileErrorUnsupported;

  /// AI chat. Ported from the web app string "chatFileErrorTooLarge".
  ///
  /// In en, this message translates to:
  /// **'Too large (max {max} MB)'**
  String aiChatFileErrorTooLarge(String max);

  /// AI chat. Ported from the web app string "chatFileErrorTooLargeMedia".
  ///
  /// In en, this message translates to:
  /// **'Too large because it contains video or audio (max {max} MB). Remove them and save it again'**
  String aiChatFileErrorTooLargeMedia(String max);

  /// AI chat. Ported from the web app string "chatFileErrorEncrypted".
  ///
  /// In en, this message translates to:
  /// **'Password-protected PDFs cannot be read'**
  String get aiChatFileErrorEncrypted;

  /// AI chat. Ported from the web app string "chatFileErrorEmpty".
  ///
  /// In en, this message translates to:
  /// **'No text or images were found'**
  String get aiChatFileErrorEmpty;

  /// AI chat. Ported from the web app string "chatFileErrorTooManyPages".
  ///
  /// In en, this message translates to:
  /// **'Too many pages (max {max}). Save only the part you need'**
  String aiChatFileErrorTooManyPages(String max);

  /// AI chat. Ported from the web app string "chatFileErrorTooManyImages".
  ///
  /// In en, this message translates to:
  /// **'Too many parts to read as images (max {max}). Save only the part you need'**
  String aiChatFileErrorTooManyImages(String max);

  /// AI chat. Ported from the web app string "chatFileErrorTooLong".
  ///
  /// In en, this message translates to:
  /// **'Too much text (max {max} characters). Save only the part you need'**
  String aiChatFileErrorTooLong(String max);

  /// AI chat. Ported from the web app string "chatFileErrorTooComplex".
  ///
  /// In en, this message translates to:
  /// **'Too complex to read'**
  String get aiChatFileErrorTooComplex;

  /// AI chat. Ported from the web app string "chatFileErrorTooManyDrafts".
  ///
  /// In en, this message translates to:
  /// **'Too many files waiting to be sent. Remove some first'**
  String get aiChatFileErrorTooManyDrafts;

  /// AI chat. Ported from the web app string "chatFileErrorDecode".
  ///
  /// In en, this message translates to:
  /// **'This image could not be read. Save it as JPEG or PNG and try again'**
  String get aiChatFileErrorDecode;

  /// AI chat. Ported from the web app string "chatFileErrorCorrupt".
  ///
  /// In en, this message translates to:
  /// **'The file could not be opened'**
  String get aiChatFileErrorCorrupt;

  /// AI chat. Ported from the web app string "chatFileErrorGeneric".
  ///
  /// In en, this message translates to:
  /// **'Could not prepare this file. Remove it and attach it again'**
  String get aiChatFileErrorGeneric;

  /// AI chat. Ported from the web app string "chatAttachmentOpenFile".
  ///
  /// In en, this message translates to:
  /// **'Open original file'**
  String get aiChatAttachmentOpenFile;

  /// AI chat. Ported from the web app string "chatAttachmentOpenFileFailed".
  ///
  /// In en, this message translates to:
  /// **'Could not open the file. Please try again.'**
  String get aiChatAttachmentOpenFileFailed;

  /// AI chat. Ported from the web app string "chatAttachmentImageLoading".
  ///
  /// In en, this message translates to:
  /// **'Loading image…'**
  String get aiChatAttachmentImageLoading;

  /// AI chat. Ported from the web app string "chatErrorAttachmentNotReady".
  ///
  /// In en, this message translates to:
  /// **'An attached file is no longer available. Remove it and attach it again.'**
  String get aiChatErrorAttachmentNotReady;

  /// AI chat. Elapsed time shown next to the thinking indicator after 5 seconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} sec'**
  String aiChatElapsedSeconds(String seconds);

  /// AI chat. Elapsed time shown next to the thinking indicator after 5 seconds.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min {seconds} sec'**
  String aiChatElapsedMinutesSeconds(String minutes, String seconds);

  /// AI self-portrait / AI memory. Ported from the web app string "spPageTitle".
  ///
  /// In en, this message translates to:
  /// **'Self-portrait'**
  String get selfPortraitPageTitle;

  /// AI self-portrait / AI memory. Ported from the web app string "spPageSubtitle".
  ///
  /// In en, this message translates to:
  /// **'What we\'ve come to know about you, a little more each time you talk'**
  String get selfPortraitPageSubtitle;

  /// AI self-portrait / AI memory. Ported from the web app string "spLoadError".
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this. Please try again in a moment.'**
  String get selfPortraitLoadError;

  /// AI self-portrait / AI memory. Ported from the web app string "spActionFailed".
  ///
  /// In en, this message translates to:
  /// **'That didn\'t work. Please try again.'**
  String get selfPortraitActionFailed;

  /// AI self-portrait / AI memory. Ported from the web app string "spNowSection".
  ///
  /// In en, this message translates to:
  /// **'Me, right now'**
  String get selfPortraitNowSection;

  /// AI self-portrait / AI memory. Ported from the web app string "spWrittenFromChats".
  ///
  /// In en, this message translates to:
  /// **'Written from your conversations'**
  String get selfPortraitWrittenFromChats;

  /// AI self-portrait / AI memory. Ported from the web app string "spDividerCaption".
  ///
  /// In en, this message translates to:
  /// **'What your conversations have shown'**
  String get selfPortraitDividerCaption;

  /// AI self-portrait / AI memory. Ported from the web app string "spRecentSection".
  ///
  /// In en, this message translates to:
  /// **'Recently discovered'**
  String get selfPortraitRecentSection;

  /// AI self-portrait / AI memory. Ported from the web app string "spNew".
  ///
  /// In en, this message translates to:
  /// **'NEW'**
  String get selfPortraitNew;

  /// AI self-portrait / AI memory. Ported from the web app string "spConnectedTopics".
  ///
  /// In en, this message translates to:
  /// **'Connected from'**
  String get selfPortraitConnectedTopics;

  /// AI self-portrait / AI memory. Ported from the web app string "spQuote".
  ///
  /// In en, this message translates to:
  /// **'“{text}”'**
  String selfPortraitQuote(String text);

  /// AI self-portrait / AI memory. Ported from the web app string "spConfirmBanner".
  ///
  /// In en, this message translates to:
  /// **'There\'s something to check'**
  String get selfPortraitConfirmBanner;

  /// AI self-portrait / AI memory. Ported from the web app string "spConfirmPendingCount".
  ///
  /// In en, this message translates to:
  /// **'{count} to keep or remove'**
  String selfPortraitConfirmPendingCount(String count);

  /// AI self-portrait / AI memory. Ported from the web app string "spProposalTitle".
  ///
  /// In en, this message translates to:
  /// **'Suggested rewrite of {field}'**
  String selfPortraitProposalTitle(String field);

  /// AI self-portrait / AI memory. Ported from the web app string "spTabsLabel".
  ///
  /// In en, this message translates to:
  /// **'Switch between self-portrait and records'**
  String get selfPortraitTabsLabel;

  /// AI self-portrait / AI memory. Ported from the web app string "spTabTraits".
  ///
  /// In en, this message translates to:
  /// **'Self-portrait'**
  String get selfPortraitTabTraits;

  /// AI self-portrait / AI memory. Ported from the web app string "spTabRecords".
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get selfPortraitTabRecords;

  /// AI self-portrait / AI memory. Ported from the web app string "spFootnote".
  ///
  /// In en, this message translates to:
  /// **'The AI adds to this little by little from what you talk about in chat. If something looks off, open it to edit or remove it.'**
  String get selfPortraitFootnote;

  /// AI self-portrait / AI memory. Ported from the web app string "spOther".
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get selfPortraitOther;

  /// AI self-portrait / AI memory. Ported from the web app string "spEmptyTraits".
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet. As you chat, this fills in little by little.'**
  String get selfPortraitEmptyTraits;

  /// AI self-portrait / AI memory. Ported from the web app string "spEmptyRecords".
  ///
  /// In en, this message translates to:
  /// **'When you talk about things you made or progress you made, they\'re kept here with a date.'**
  String get selfPortraitEmptyRecords;

  /// AI self-portrait / AI memory. Ported from the web app string "spLatest".
  ///
  /// In en, this message translates to:
  /// **'Latest {date}'**
  String selfPortraitLatest(String date);

  /// AI self-portrait / AI memory. Ported from the web app string "spMoreCount".
  ///
  /// In en, this message translates to:
  /// **'{count} more'**
  String selfPortraitMoreCount(String count);

  /// AI self-portrait / AI memory. Ported from the web app string "spFromConversations".
  ///
  /// In en, this message translates to:
  /// **'From {count} conversations'**
  String selfPortraitFromConversations(String count);

  /// AI self-portrait / AI memory. Ported from the web app string "spItemActions".
  ///
  /// In en, this message translates to:
  /// **'Open this item'**
  String get selfPortraitItemActions;

  /// AI self-portrait / AI memory. Ported from the web app string "spEditedByYou".
  ///
  /// In en, this message translates to:
  /// **'Edited by you'**
  String get selfPortraitEditedByYou;

  /// AI self-portrait / AI memory. Ported from the web app string "spActionEdit".
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get selfPortraitActionEdit;

  /// AI self-portrait / AI memory. Ported from the web app string "spActionEditHint".
  ///
  /// In en, this message translates to:
  /// **'Rewrite it in your own words. The AI won\'t change it after that'**
  String get selfPortraitActionEditHint;

  /// AI self-portrait / AI memory. Ported from the web app string "spActionReject".
  ///
  /// In en, this message translates to:
  /// **'Not me'**
  String get selfPortraitActionReject;

  /// AI self-portrait / AI memory. Ported from the web app string "spActionRejectHint".
  ///
  /// In en, this message translates to:
  /// **'The AI misread you. It won\'t write anything with the same meaning again'**
  String get selfPortraitActionRejectHint;

  /// AI self-portrait / AI memory. Ported from the web app string "spRejectReasonLabel".
  ///
  /// In en, this message translates to:
  /// **'What\'s off? (optional)'**
  String get selfPortraitRejectReasonLabel;

  /// AI self-portrait / AI memory. Ported from the web app string "spRejectReasonPlaceholder".
  ///
  /// In en, this message translates to:
  /// **'e.g. I only present because it\'s my role'**
  String get selfPortraitRejectReasonPlaceholder;

  /// AI self-portrait / AI memory. Ported from the web app string "spActionDiscard".
  ///
  /// In en, this message translates to:
  /// **'Don\'t keep this'**
  String get selfPortraitActionDiscard;

  /// AI self-portrait / AI memory. Ported from the web app string "spActionDiscardHint".
  ///
  /// In en, this message translates to:
  /// **'Even if it\'s true, don\'t keep it. Removes this item and the notes it came from'**
  String get selfPortraitActionDiscardHint;

  /// AI self-portrait / AI memory. Ported from the web app string "spDiscardConfirmTitle".
  ///
  /// In en, this message translates to:
  /// **'Remove this item?'**
  String get selfPortraitDiscardConfirmTitle;

  /// AI self-portrait / AI memory. Ported from the web app string "spDiscardConfirmMessage".
  ///
  /// In en, this message translates to:
  /// **'The AI notes it came from are removed too. This can\'t be undone.'**
  String get selfPortraitDiscardConfirmMessage;

  /// AI self-portrait / AI memory. Ported from the web app string "spDiscardConfirmButton".
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get selfPortraitDiscardConfirmButton;

  /// AI self-portrait / AI memory. Ported from the web app string "spPendingNotice".
  ///
  /// In en, this message translates to:
  /// **'Until you decide, this isn\'t used anywhere, not in chat or fun facts.'**
  String get selfPortraitPendingNotice;

  /// AI self-portrait / AI memory. Ported from the web app string "spKeep".
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get selfPortraitKeep;

  /// AI self-portrait / AI memory. Ported from the web app string "spDontKeep".
  ///
  /// In en, this message translates to:
  /// **'Don\'t keep'**
  String get selfPortraitDontKeep;

  /// AI self-portrait / AI memory. Ported from the web app string "spEvidenceSection".
  ///
  /// In en, this message translates to:
  /// **'Where this came from'**
  String get selfPortraitEvidenceSection;

  /// AI self-portrait / AI memory. Ported from the web app string "spOpenChat".
  ///
  /// In en, this message translates to:
  /// **'Open conversation'**
  String get selfPortraitOpenChat;

  /// AI self-portrait / AI memory. Ported from the web app string "spHistorySection".
  ///
  /// In en, this message translates to:
  /// **'How it changed'**
  String get selfPortraitHistorySection;

  /// AI self-portrait / AI memory. Ported from the web app string "spUntil".
  ///
  /// In en, this message translates to:
  /// **'Until {date}: '**
  String selfPortraitUntil(String date);

  /// AI self-portrait / AI memory. Ported from the web app string "spConfirmSheetTitle".
  ///
  /// In en, this message translates to:
  /// **'Things to check'**
  String get selfPortraitConfirmSheetTitle;

  /// AI self-portrait / AI memory. Ported from the web app string "spSensitiveAsk".
  ///
  /// In en, this message translates to:
  /// **'This touches on {area}, so please decide whether to keep it'**
  String selfPortraitSensitiveAsk(String area);

  /// AI self-portrait / AI memory. Ported from the web app string "spAreaReligion".
  ///
  /// In en, this message translates to:
  /// **'religion'**
  String get selfPortraitAreaReligion;

  /// AI self-portrait / AI memory. Ported from the web app string "spAreaHealth".
  ///
  /// In en, this message translates to:
  /// **'health'**
  String get selfPortraitAreaHealth;

  /// AI self-portrait / AI memory. Ported from the web app string "spAreaSexuality".
  ///
  /// In en, this message translates to:
  /// **'sexuality'**
  String get selfPortraitAreaSexuality;

  /// AI self-portrait / AI memory. Ported from the web app string "spAreaPolitics".
  ///
  /// In en, this message translates to:
  /// **'politics'**
  String get selfPortraitAreaPolitics;

  /// AI self-portrait / AI memory. Ported from the web app string "spAreaEthnicity".
  ///
  /// In en, this message translates to:
  /// **'background'**
  String get selfPortraitAreaEthnicity;

  /// AI self-portrait / AI memory. Ported from the web app string "spAreaSensitive".
  ///
  /// In en, this message translates to:
  /// **'something personal'**
  String get selfPortraitAreaSensitive;

  /// AI self-portrait / AI memory. Ported from the web app string "spProposalNow".
  ///
  /// In en, this message translates to:
  /// **'Now: '**
  String get selfPortraitProposalNow;

  /// AI self-portrait / AI memory. Ported from the web app string "spProposalAccept".
  ///
  /// In en, this message translates to:
  /// **'Use this'**
  String get selfPortraitProposalAccept;

  /// AI self-portrait / AI memory. Ported from the web app string "spProposalReject".
  ///
  /// In en, this message translates to:
  /// **'Keep mine'**
  String get selfPortraitProposalReject;

  /// AI self-portrait / AI memory. Ported from the web app string "spConfirmEmpty".
  ///
  /// In en, this message translates to:
  /// **'Nothing to check right now.'**
  String get selfPortraitConfirmEmpty;

  /// AI self-portrait / AI memory. Ported from the web app string "spLinkSub".
  ///
  /// In en, this message translates to:
  /// **'A profile the AI adds to from what you talk about'**
  String get selfPortraitLinkSub;

  /// AI self-portrait / AI memory. Ported from the web app string "aiSettingsTitle".
  ///
  /// In en, this message translates to:
  /// **'What the AI remembers'**
  String get aiSettingsTitle;

  /// AI chat settings: section label for choosing the chat color theme (match page / light / dark).
  ///
  /// In en, this message translates to:
  /// **'Chat appearance'**
  String get chatThemeSection;

  /// AI chat appearance option: the chat follows the page it is opened on (light on reading pages, dark elsewhere).
  ///
  /// In en, this message translates to:
  /// **'Match page'**
  String get chatThemePage;

  /// AI chat appearance option: always light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get chatThemeLight;

  /// AI chat appearance option: always dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get chatThemeDark;

  /// AI chat settings: explanation under the chat appearance options.
  ///
  /// In en, this message translates to:
  /// **'Match page uses a light chat on reading pages and a dark chat elsewhere. Saved on this device.'**
  String get chatThemeNote;

  /// AI self-portrait / AI memory. Ported from the web app string "aiSettingsPageTitle".
  ///
  /// In en, this message translates to:
  /// **'AI chat settings'**
  String get aiSettingsPageTitle;

  /// AI self-portrait / AI memory. Ported from the web app string "aiSettingsPageIntro".
  ///
  /// In en, this message translates to:
  /// **'What the AI keeps in mind when it talks with you. Stored separately from your self-portrait.'**
  String get aiSettingsPageIntro;

  /// AI self-portrait / AI memory. Ported from the web app string "aiMemoStyleSection".
  ///
  /// In en, this message translates to:
  /// **'How to explain'**
  String get aiMemoStyleSection;

  /// AI self-portrait / AI memory. Ported from the web app string "aiMemoSituationSection".
  ///
  /// In en, this message translates to:
  /// **'Right now'**
  String get aiMemoSituationSection;

  /// AI self-portrait / AI memory. Ported from the web app string "aiMemoUntil".
  ///
  /// In en, this message translates to:
  /// **'until {date}'**
  String aiMemoUntil(String date);

  /// AI self-portrait / AI memory. Ported from the web app string "aiMemoEmpty".
  ///
  /// In en, this message translates to:
  /// **'Nothing yet'**
  String get aiMemoEmpty;

  /// AI self-portrait / AI memory. Ported from the web app string "aiMemoDelete".
  ///
  /// In en, this message translates to:
  /// **'Remove this note'**
  String get aiMemoDelete;

  /// AI self-portrait / AI memory. Ported from the web app string "aiMemoOneTimeNote".
  ///
  /// In en, this message translates to:
  /// **'Requests just for one conversation, like “fewer formulas this time,” aren\'t kept here.'**
  String get aiMemoOneTimeNote;

  /// AI self-portrait / AI memory. Ported from the web app string "aiMoreSection".
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get aiMoreSection;

  /// AI self-portrait / AI memory. Ported from the web app string "aiNotesLink".
  ///
  /// In en, this message translates to:
  /// **'AI notes'**
  String get aiNotesLink;

  /// AI self-portrait / AI memory. Ported from the web app string "aiNotesLinkSub".
  ///
  /// In en, this message translates to:
  /// **'{count} things noticed in conversations · material for your self-portrait'**
  String aiNotesLinkSub(String count);

  /// Link to the full AI notes page.
  ///
  /// In en, this message translates to:
  /// **'View and manage all notes'**
  String get aiNotesViewAll;

  /// Count of AI notes stored.
  ///
  /// In en, this message translates to:
  /// **'{count} notes stored'**
  String aiNotesCount(String count);

  /// AI self-portrait / AI memory. Ported from the web app string "aiMemoryIntro".
  ///
  /// In en, this message translates to:
  /// **'Things the AI noticed while you talked. When several notes point the same way, they\'re added to your self-portrait. A one-off stays here and doesn\'t become part of it.'**
  String get aiMemoryIntro;

  /// AI self-portrait / AI memory. Ported from the web app string "aiMemoryEmpty".
  ///
  /// In en, this message translates to:
  /// **'No notes yet.'**
  String get aiMemoryEmpty;

  /// AI self-portrait / AI memory. Ported from the web app string "aiMemoryDeleteNote".
  ///
  /// In en, this message translates to:
  /// **'Remove this note'**
  String get aiMemoryDeleteNote;

  /// AI self-portrait / AI memory. Ported from the web app string "aiMemoryForgetAll".
  ///
  /// In en, this message translates to:
  /// **'Remove all AI notes'**
  String get aiMemoryForgetAll;

  /// AI self-portrait / AI memory. Ported from the web app string "aiMemoryForgetAllNote".
  ///
  /// In en, this message translates to:
  /// **'Your self-portrait and explanation notes stay. You can remove those individually on their own screens.'**
  String get aiMemoryForgetAllNote;

  /// AI self-portrait / AI memory. Ported from the web app string "aiMemoryForgetConfirmMessage".
  ///
  /// In en, this message translates to:
  /// **'This removes {count} notes. It can\'t be undone.'**
  String aiMemoryForgetConfirmMessage(String count);

  /// AI self-portrait / AI memory. Ported from the web app string "accountAiSettingsSub".
  ///
  /// In en, this message translates to:
  /// **'Explanation notes · AI notes'**
  String get accountAiSettingsSub;

  /// AI chat settings. Section for standing notes in the current conversation.
  ///
  /// In en, this message translates to:
  /// **'In this chat'**
  String get chatNotesSection;

  /// AI chat settings. Subtitle for notes in the current conversation.
  ///
  /// In en, this message translates to:
  /// **'Goals, context, and style agreed on in this conversation'**
  String get chatNotesSectionSub;

  /// Category badge for style preferences in chat notes.
  ///
  /// In en, this message translates to:
  /// **'Response style'**
  String get chatNotesCategoryStyle;

  /// Category badge for context in chat notes.
  ///
  /// In en, this message translates to:
  /// **'Context'**
  String get chatNotesCategoryContext;

  /// Category badge for purpose in chat notes.
  ///
  /// In en, this message translates to:
  /// **'Purpose'**
  String get chatNotesCategoryPurpose;

  /// Category badge for unresolved items in chat notes.
  ///
  /// In en, this message translates to:
  /// **'Unresolved'**
  String get chatNotesCategoryUnresolved;

  /// Empty state when thread has no notes yet.
  ///
  /// In en, this message translates to:
  /// **'No notes yet (summarized notes will appear here as the conversation grows).'**
  String get chatNotesEmpty;

  /// Empty state when no thread is active yet.
  ///
  /// In en, this message translates to:
  /// **'Notes will appear here once the conversation begins.'**
  String get chatNotesNoThread;

  /// AI self-portrait / AI memory. Ported from the web app string "aboutYouSection".
  ///
  /// In en, this message translates to:
  /// **'ABOUT YOU'**
  String get selfPortraitCoverBio;

  /// AI self-portrait / AI memory. Ported from the web app string "noBioYet".
  ///
  /// In en, this message translates to:
  /// **'No description set yet.'**
  String get selfPortraitCoverBioEmpty;

  /// AI self-portrait / AI memory. Ported from the web app string "interestsSection".
  ///
  /// In en, this message translates to:
  /// **'INTERESTS'**
  String get selfPortraitCoverInterests;

  /// AI self-portrait / AI memory. Ported from the web app string "noInterestsYet".
  ///
  /// In en, this message translates to:
  /// **'No interests set yet.'**
  String get selfPortraitCoverInterestsEmpty;

  /// AI self-portrait / AI memory. Ported from the web app string "futureDreamsSection".
  ///
  /// In en, this message translates to:
  /// **'FUTURE DREAMS'**
  String get selfPortraitCoverFutureGoals;

  /// AI self-portrait / AI memory. Ported from the web app string "noFutureDreamsYet".
  ///
  /// In en, this message translates to:
  /// **'No future dream set yet.'**
  String get selfPortraitCoverFutureGoalsEmpty;

  /// AI self-portrait / AI memory. Ported from the web app string "save".
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get selfPortraitSave;

  /// AI self-portrait / AI memory. Ported from the web app string "saving".
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get selfPortraitSaving;

  /// AI self-portrait / AI memory. Ported from the web app string "edit".
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get selfPortraitEdit;

  /// Label of the HUD button on the Learning Galaxy page that opens the galaxy parameter panel (development builds only).
  ///
  /// In en, this message translates to:
  /// **'TUNE'**
  String get galaxyTunerButton;

  /// Title of the panel for tuning how the galaxy is drawn (development builds only).
  ///
  /// In en, this message translates to:
  /// **'Galaxy parameters'**
  String get galaxyTunerTitle;

  /// Slider label: total number of stars drawn in the galaxy.
  ///
  /// In en, this message translates to:
  /// **'Total stars'**
  String get galaxyTunerTotalStars;

  /// Shows how the total stars are split between the galaxy core and the spiral arms.
  ///
  /// In en, this message translates to:
  /// **'Core {bulge} · Arms {disk}'**
  String galaxyTunerStarsSplit(String bulge, String disk);

  /// Slider label: fraction of stars placed in the central bulge.
  ///
  /// In en, this message translates to:
  /// **'Share in the core'**
  String get galaxyTunerBulgeShare;

  /// Slider label: number of spiral arms.
  ///
  /// In en, this message translates to:
  /// **'Spiral arms'**
  String get galaxyTunerArms;

  /// Slider label: overall galaxy radius.
  ///
  /// In en, this message translates to:
  /// **'Radius'**
  String get galaxyTunerRadius;

  /// Slider label: thickness of the galaxy disk.
  ///
  /// In en, this message translates to:
  /// **'Disk thickness'**
  String get galaxyTunerThickness;

  /// Slider label: size of the central bulge relative to the radius.
  ///
  /// In en, this message translates to:
  /// **'Core size'**
  String get galaxyTunerBulgeRadius;

  /// Slider label: size of the empty gap between the core and the arms.
  ///
  /// In en, this message translates to:
  /// **'Inner gap'**
  String get galaxyTunerInnerHole;

  /// Slider label: number of colored gas clouds along the arms.
  ///
  /// In en, this message translates to:
  /// **'Nebula clouds'**
  String get galaxyTunerNebula;

  /// Slider label: number of distant background stars.
  ///
  /// In en, this message translates to:
  /// **'Background stars'**
  String get galaxyTunerBgStars;

  /// Slider label: strength/size of the glow drawn over the galaxy core.
  ///
  /// In en, this message translates to:
  /// **'Core glow'**
  String get galaxyTunerGlow;

  /// Shows the random seed that decides the galaxy's shape.
  ///
  /// In en, this message translates to:
  /// **'Shape seed {seed}'**
  String galaxyTunerSeed(String seed);

  /// Button: pick a new random seed so the galaxy gets a different shape.
  ///
  /// In en, this message translates to:
  /// **'New shape'**
  String get galaxyTunerShuffle;

  /// Button: restore the default galaxy parameters.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get galaxyTunerReset;

  /// Button: copy the current parameter values to the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy values'**
  String get galaxyTunerCopy;

  /// Snackbar shown after the parameter values were copied.
  ///
  /// In en, this message translates to:
  /// **'Copied the values'**
  String get galaxyTunerCopied;

  /// Galaxy growth stage preset: a just-born galaxy (fewest stars).
  ///
  /// In en, this message translates to:
  /// **'Newborn'**
  String get galaxyStageNewborn;

  /// Galaxy growth stage preset: small galaxy.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get galaxyStageSmall;

  /// Galaxy growth stage preset: medium galaxy (first looks like a real galaxy).
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get galaxyStageMedium;

  /// Galaxy growth stage preset: large galaxy (about one year of use).
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get galaxyStageLarge;

  /// Galaxy growth stage preset: huge galaxy (several years of use).
  ///
  /// In en, this message translates to:
  /// **'Huge'**
  String get galaxyStageHuge;

  /// Dev tuner preset: a galaxy drawn with 60,000 stars, larger than the huge preset, to check drawing performance.
  ///
  /// In en, this message translates to:
  /// **'60k stars'**
  String get galaxyStageBeyond;

  /// Growth preview label: how many stars the user has collected, and roughly how many days that takes at the expected pace.
  ///
  /// In en, this message translates to:
  /// **'{count} stars collected · about {days} days at {perDay}/day'**
  String galaxyGrowthEarned(String count, String days, String perDay);

  /// Tooltip: auto-play the galaxy growth simulation (one day every 0.2 seconds, up to two years).
  ///
  /// In en, this message translates to:
  /// **'Play growth'**
  String get galaxyGrowthPlay;

  /// Tooltip: pause the galaxy growth simulation.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get galaxyGrowthPause;

  /// Tooltip: restart the galaxy growth simulation from day 0.
  ///
  /// In en, this message translates to:
  /// **'Play from the start'**
  String get galaxyGrowthRestart;

  /// Button: take the zoom the user set by pinching and make it the default view.
  ///
  /// In en, this message translates to:
  /// **'Use current view as default'**
  String get galaxyTunerUseCurrentZoom;

  /// Development-only badge on the Home galaxy: the current camera zoom and the zoom saved as this galaxy size's Home default.
  ///
  /// In en, this message translates to:
  /// **'Zoom {zoom} (default {saved})'**
  String galaxyHomeZoomBadge(String zoom, String saved);

  /// Development-only button on the Home galaxy: save the current zoom as the Home default for this galaxy size.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get galaxyHomeZoomSave;

  /// Snackbar after saving the Home galaxy zoom (development builds only).
  ///
  /// In en, this message translates to:
  /// **'Set the default view for this size to {zoom}'**
  String galaxyHomeZoomSaved(String zoom);

  /// Slider label: the default camera zoom when the galaxy radius is 1.0. The default zoom is k × radius^(−p).
  ///
  /// In en, this message translates to:
  /// **'Zoom at radius 1.0 (k)'**
  String get galaxyTunerZoomK;

  /// Slider label: how strongly the default zoom changes with the galaxy radius. 1 means inversely proportional.
  ///
  /// In en, this message translates to:
  /// **'Change with radius (p, 1 = inverse)'**
  String get galaxyTunerZoomP;

  /// Shows the current default zoom and the default zoom of each of the five growth stages (newborn / small / medium / large / huge), as a list of numbers.
  ///
  /// In en, this message translates to:
  /// **'Default view now {zoom} · by stage {stages}'**
  String galaxyTunerZoomStages(String zoom, String stages);

  /// Slider label: size and brightness multiplier of each star in the galaxy. Small galaxies use larger stars so they read as stars, not dots.
  ///
  /// In en, this message translates to:
  /// **'Star size'**
  String get galaxyTunerStarScale;

  /// Title at the top of the galaxy page.
  ///
  /// In en, this message translates to:
  /// **'Your galaxy'**
  String get galaxyPageTitle;

  /// Unit after the collected-star count at the top of the galaxy page, e.g. '540 stars'.
  ///
  /// In en, this message translates to:
  /// **'stars'**
  String get galaxyPageStarsUnit;

  /// Heading of the activity card at the bottom of the galaxy page.
  ///
  /// In en, this message translates to:
  /// **'Activity so far'**
  String get galaxyActivityTitle;

  /// Button on the activity card that opens the full stats sheet.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get galaxyActivityMore;

  /// Label on the activity card: how many lectures the user has taken.
  ///
  /// In en, this message translates to:
  /// **'Lectures'**
  String get galaxyStatLectures;

  /// Label on the activity card: chat activity.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get galaxyStatChat;

  /// Small note under the chat count on the activity card.
  ///
  /// In en, this message translates to:
  /// **'Messages you sent'**
  String get galaxyStatChatNote;

  /// Unit after the lecture count.
  ///
  /// In en, this message translates to:
  /// **'lectures'**
  String get galaxyUnitLectures;

  /// Unit after the lecture hours.
  ///
  /// In en, this message translates to:
  /// **'hours'**
  String get galaxyUnitHours;

  /// Unit after the chat message count.
  ///
  /// In en, this message translates to:
  /// **'messages'**
  String get galaxyUnitMessages;

  /// Unit after a star count in the stats sheet.
  ///
  /// In en, this message translates to:
  /// **'stars'**
  String get galaxyUnitStars;

  /// Title of the stats sheet opened from the galaxy page.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get galaxyStatsTitle;

  /// Button that closes the stats sheet.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get galaxyStatsClose;

  /// Section heading in the stats sheet.
  ///
  /// In en, this message translates to:
  /// **'Stars'**
  String get galaxyStatsSectionStars;

  /// Section heading in the stats sheet.
  ///
  /// In en, this message translates to:
  /// **'Lectures'**
  String get galaxyStatsSectionLectures;

  /// Section heading in the stats sheet.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get galaxyStatsSectionChat;

  /// Row in the stats sheet: total stars.
  ///
  /// In en, this message translates to:
  /// **'Stars collected'**
  String get galaxyStatsEarned;

  /// Row in the stats sheet: stars that came from lectures.
  ///
  /// In en, this message translates to:
  /// **'From lectures'**
  String get galaxyStatsFromLectures;

  /// Row in the stats sheet: stars that came from chat.
  ///
  /// In en, this message translates to:
  /// **'From chat'**
  String get galaxyStatsFromChat;

  /// Row in the stats sheet: number of lectures.
  ///
  /// In en, this message translates to:
  /// **'Lectures taken'**
  String get galaxyStatsLectureCount;

  /// Row in the stats sheet: total lecture hours.
  ///
  /// In en, this message translates to:
  /// **'Lecture time'**
  String get galaxyStatsLectureHours;

  /// Row in the stats sheet: number of chat messages the user sent.
  ///
  /// In en, this message translates to:
  /// **'Messages sent'**
  String get galaxyStatsMessages;

  /// Note under the lecture time row.
  ///
  /// In en, this message translates to:
  /// **'Time counts only lectures whose audio length is known.'**
  String get galaxyStatsHoursHint;

  /// Tooltip of the '...' button at the top right of the galaxy page.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get galaxyMenuTooltip;

  /// Menu item on the galaxy page: turn the galaxy's slow automatic rotation on or off.
  ///
  /// In en, this message translates to:
  /// **'Auto-rotate'**
  String get galaxyMenuAutoRotate;

  /// Development-only menu item on the galaxy page that opens the parameter tuner and growth preview.
  ///
  /// In en, this message translates to:
  /// **'Lab'**
  String get galaxyMenuLab;

  /// Tooltip of the reload button on the galaxy page's activity card and Stats sheet.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get galaxyReloadTooltip;

  /// Galaxy page menu item that opens the starry-sky view, where each collected star can be seen up close.
  ///
  /// In en, this message translates to:
  /// **'Into the stars'**
  String get spaceToSpace;

  /// Top-left button in the starry-sky view that returns to the galaxy page.
  ///
  /// In en, this message translates to:
  /// **'Back to the galaxy'**
  String get spaceBackToGalaxy;

  /// Shown in the starry-sky view while the stars are loading.
  ///
  /// In en, this message translates to:
  /// **'Loading your stars…'**
  String get spaceLoading;

  /// Shown in the starry-sky view when the stars could not be loaded.
  ///
  /// In en, this message translates to:
  /// **'Could not load your stars.'**
  String get spaceLoadError;

  /// Shown in the starry-sky view when the user has no stars yet.
  ///
  /// In en, this message translates to:
  /// **'No stars yet.'**
  String get spaceEmpty;

  /// Heading of the starry-sky view.
  ///
  /// In en, this message translates to:
  /// **'Starry sky'**
  String get spaceTitle;

  /// Total number of stars (main stars plus companions) under the starry-sky heading. n is already formatted.
  ///
  /// In en, this message translates to:
  /// **'{n} stars'**
  String spaceStarCount(String n);

  /// Title of the star index (the sheet or side panel listing stars, constellations and nebulae).
  ///
  /// In en, this message translates to:
  /// **'Star index'**
  String get spaceIndexTitle;

  /// Accessibility label of the button that opens or closes the index side panel.
  ///
  /// In en, this message translates to:
  /// **'Show or hide the index'**
  String get spaceIndexToggle;

  /// Index tab listing every star.
  ///
  /// In en, this message translates to:
  /// **'Stars'**
  String get spaceTabStars;

  /// Placeholder of the search field in the star index.
  ///
  /// In en, this message translates to:
  /// **'Search stars'**
  String get spaceSearchPlaceholder;

  /// Filter chip showing stars from every source.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get spaceFilterAll;

  /// Source label: the star came from a lecture.
  ///
  /// In en, this message translates to:
  /// **'Lecture'**
  String get spaceSourceLecture;

  /// Source label: the star came from an AI chat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get spaceSourceChat;

  /// Note under the star filters: counts of main stars and companion stars. main and comp are already formatted.
  ///
  /// In en, this message translates to:
  /// **'{main} main stars, {comp} companions (listed by main star)'**
  String spaceStarNote(String main, String comp);

  /// Accessibility label of the grabber on a collapsed star card; swiping up or tapping shows the rest of the card.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get spaceCardMore;

  /// Accessibility label of the grabber on an expanded star card; swiping down or tapping shrinks it back to title and summary.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get spaceCardLess;

  /// Accessibility label of the close button on a detail card.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get spaceClose;

  /// Meta line on a star detail card: date, source and number of stars (main plus companions).
  ///
  /// In en, this message translates to:
  /// **'{date} · {source} · {n} stars'**
  String spaceStarMeta(String date, String source, String n);

  /// Accessibility label of the strength dots on a companion star.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get spaceStrength;

  /// Button on a star card that opens the lecture the star came from.
  ///
  /// In en, this message translates to:
  /// **'Open the lecture'**
  String get spaceOpenLecture;

  /// Button on a star card that opens the chat the star came from.
  ///
  /// In en, this message translates to:
  /// **'Open the chat'**
  String get spaceOpenThread;

  /// Kind label of a companion star: experience.
  ///
  /// In en, this message translates to:
  /// **'Experience'**
  String get spaceKindExperience;

  /// Kind label of a companion star: trait.
  ///
  /// In en, this message translates to:
  /// **'Trait'**
  String get spaceKindTrait;

  /// Kind label of a companion star: value.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get spaceKindValue;

  /// Kind label of a companion star: interest.
  ///
  /// In en, this message translates to:
  /// **'Interest'**
  String get spaceKindInterest;

  /// Kind label of a companion star: idea.
  ///
  /// In en, this message translates to:
  /// **'Idea'**
  String get spaceKindIdea;

  /// Kind label of a companion star: aspiration.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get spaceKindAspiration;

  /// Kind label of a companion star: insight.
  ///
  /// In en, this message translates to:
  /// **'Insight'**
  String get spaceKindInsight;

  /// Kind label of a companion star from a lecture topic.
  ///
  /// In en, this message translates to:
  /// **'Topic'**
  String get spaceKindTopic;

  /// Index tab listing constellations.
  ///
  /// In en, this message translates to:
  /// **'Constellations'**
  String get spaceTabConstellations;

  /// Index tab listing nebulae.
  ///
  /// In en, this message translates to:
  /// **'Nebulae'**
  String get spaceTabNebulae;

  /// Meta line on a constellation or nebula row: birth date and number of stars.
  ///
  /// In en, this message translates to:
  /// **'{date} · {n} stars'**
  String spaceGroupMeta(String date, String n);

  /// Meta line on a constellation card: birth date and number of stars.
  ///
  /// In en, this message translates to:
  /// **'Born {date} · {n} stars'**
  String spaceConstellationMeta(String date, String n);

  /// Meta line on a nebula card: birth date and number of stars.
  ///
  /// In en, this message translates to:
  /// **'Born {date} · {n} stars'**
  String spaceNebulaMeta(String date, String n);

  /// Chip on a star card linking to the constellation the star belongs to.
  ///
  /// In en, this message translates to:
  /// **'Constellation: {name}'**
  String spaceInConstellation(String name);

  /// Chip on a star card linking to the nebula the star belongs to.
  ///
  /// In en, this message translates to:
  /// **'Nebula: {name}'**
  String spaceInNebula(String name);

  /// Role tag of a constellation's main star.
  ///
  /// In en, this message translates to:
  /// **'Main star'**
  String get spaceCoreStar;

  /// Role tag of a turning-point star in a nebula.
  ///
  /// In en, this message translates to:
  /// **'Turning point'**
  String get spaceTurnStar;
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
      <String>['en', 'ja'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ja':
      return AppLocalizationsJa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
