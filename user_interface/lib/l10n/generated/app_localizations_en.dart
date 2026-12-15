// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get signInWelcomeTitle => 'Welcome back';

  @override
  String get signInSubtitle => 'Sign in to continue your learning journey';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get signInErrorEmailEmpty => 'Please enter your email address.';

  @override
  String get signInErrorPasswordEmpty => 'Please enter your password.';

  @override
  String get forgotPasswordLink => 'Forgot password?';

  @override
  String get signInButton => 'Sign In';

  @override
  String get authDividerOr => 'or';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get continueWithApple => 'Continue with Apple';

  @override
  String get continueWithEmail => 'Continue with email';

  @override
  String get signInNoAccountPrompt => 'Don\'t have an account? ';

  @override
  String get createAccountLink => 'Create Account';

  @override
  String get signUpSuccessSnackbar =>
      'Account created! Please check your email to verify.';

  @override
  String get signUpErrorAgreeTerms =>
      'Please agree to the Terms and Conditions';

  @override
  String get signUpTitle => 'Join leFture';

  @override
  String get signUpSubtitle => 'Start your learning journey today';

  @override
  String get usernameLabel => 'Username';

  @override
  String get signUpErrorUsernameEmpty => 'Please enter a username';

  @override
  String get signUpErrorUsernameTooShort =>
      'Username must contain at least 1 letter or number';

  @override
  String get authErrorEmailRequired => 'Please enter your email';

  @override
  String get authErrorEmailInvalid => 'Please enter a valid email';

  @override
  String get confirmPasswordLabel => 'Confirm Password';

  @override
  String get signUpErrorPasswordEmpty => 'Please enter a password';

  @override
  String get passwordErrorTooShort => 'Password must be at least 8 characters';

  @override
  String get confirmPasswordErrorEmpty => 'Please confirm your password';

  @override
  String get passwordsMismatchError => 'Passwords do not match';

  @override
  String get signUpAgreementPrefix => 'I agree to the ';

  @override
  String get termsAndConditionsLink => 'Terms and Conditions';

  @override
  String get signUpAgreementMiddle => ' and ';

  @override
  String get privacyPolicyLink => 'Privacy Policy';

  @override
  String get signUpAgreementSuffix => '';

  @override
  String get signUpSubmitButton => 'Create Account';

  @override
  String get signUpHasAccountPrompt => 'Already have an account? ';

  @override
  String get signInLink => 'Sign In';

  @override
  String get forgotPasswordStatusWaking => 'Waking up email service...';

  @override
  String get forgotPasswordStatusSending => 'Sending reset link...';

  @override
  String get forgotPasswordErrorSlowServer =>
      'The email service is taking longer than usual to start.';

  @override
  String get forgotPasswordSuccessTitle => 'Check your email';

  @override
  String get forgotPasswordTitle => 'Forgot password?';

  @override
  String forgotPasswordSuccessMessage(String email) {
    return 'We\'ve sent a password reset link to $email';
  }

  @override
  String get forgotPasswordSubtitle =>
      'No worries, enter your email and we\'ll send you a reset link';

  @override
  String get forgotPasswordRetryButton => 'Didn\'t get it? Try again';

  @override
  String get forgotPasswordHaveLinkButton => 'I have a reset link';

  @override
  String get sendResetLinkButton => 'Send Reset Link';

  @override
  String get rememberedPasswordPrompt => 'Remembered your password? ';

  @override
  String get resetPasswordLinkInvalidTitle => 'Link invalid or expired';

  @override
  String get requestNewLinkButton => 'Request a New Link';

  @override
  String get resetPasswordSuccessTitle => 'Password updated';

  @override
  String get resetPasswordSuccessMessage =>
      'Your password has been updated successfully. You\'re all set!';

  @override
  String get goToDashboardButton => 'Go to Dashboard';

  @override
  String get resetPasswordTitle => 'Set a new password';

  @override
  String get resetPasswordSubtitle =>
      'Your new password must be different from previously used passwords';

  @override
  String get newPasswordLabel => 'New Password';

  @override
  String get resetPasswordErrorEmpty => 'Please enter a new password';

  @override
  String get confirmNewPasswordLabel => 'Confirm New Password';

  @override
  String get confirmNewPasswordErrorEmpty => 'Please confirm your new password';

  @override
  String get resetPasswordButton => 'Reset Password';

  @override
  String get passwordReqMinLength => 'At least 8 characters';

  @override
  String get passwordReqUpperLower => 'Upper & lowercase letters';

  @override
  String get passwordReqDigit => 'At least one number';

  @override
  String get passwordReqSymbol => 'At least one symbol';

  @override
  String get passwordStrengthWeak => 'Weak';

  @override
  String get passwordStrengthFair => 'Fair';

  @override
  String get passwordStrengthGood => 'Good';

  @override
  String get passwordStrengthStrong => 'Strong';

  @override
  String get recordingCourseLabel => 'Course';

  @override
  String get recordingNoCourseSelected => 'No course selected';

  @override
  String get recordingRealtimeOnBadge => 'Realtime ON';

  @override
  String get recordingRealtimeOffBadge => 'Realtime OFF';

  @override
  String get recordingNoCourseWarning =>
      'No course selected. Automated AI analysis will not start unless a course is assigned. Please select a course before or after uploading to start analysis.';

  @override
  String get recordingDurationWarningBanner =>
      'You\'ve been recording for 3 hours. Recording will automatically pause at 3.5 hours.';

  @override
  String get recordingDurationLimitBanner =>
      'This recording reached the maximum length (3.5 hours) and has been paused. You can review and upload what you have so far.';

  @override
  String get recordingOrDivider => 'OR';

  @override
  String get recordingFileAccessError =>
      'Unable to access the selected file. Please try another file.';

  @override
  String recordingFileSelectError(String error) {
    return 'Failed to select file: $error';
  }

  @override
  String get recordingProcessingAudioFile => 'Processing audio file...';

  @override
  String get recordingFileSelected => 'File selected';

  @override
  String get recordingSelectAudioFile => 'Select audio file';

  @override
  String get recordingDiscardDialogTitle => 'Discard Recording?';

  @override
  String get recordingDiscardDialogMessage =>
      'This will delete the current recording. This action cannot be undone.';

  @override
  String get recordingCancelButton => 'Cancel';

  @override
  String get recordingDiscardConfirmButton => 'Discard';

  @override
  String get recordingConsentDialogTitle => 'Get Consent Before Recording';

  @override
  String get recordingConsentDialogMessage =>
      'Please make sure to get consent from the people around you before you start recording.';

  @override
  String get recordingConsentDialogCheckboxLabel => 'Don\'t show this again';

  @override
  String get recordingConsentDialogConfirmButton => 'OK';

  @override
  String get recordingConsentInfoTooltip => 'About recording consent laws';

  @override
  String get recordingConsentInfoDialogTitle => 'About Recording Consent Laws';

  @override
  String get recordingConsentInfoDialogBody =>
      'Rules about recording consent vary by country and region. The following is general information, not legal advice. Please check the law that applies where you are recording.\n\nUnited States\nThese 12 states require consent from everyone present (\"all-party consent\"): California, Connecticut, Delaware, Florida, Illinois, Maryland, Massachusetts, Montana, New Hampshire, Oregon, Pennsylvania, and Washington.\nOther states and DC use \"one-party consent\", meaning it\'s legal if one participant in the conversation consents.\n\nOutside the United States\nMany countries, including Germany, France, Canada, the Netherlands, and Italy, also require consent from everyone present, or require that the person recording be a participant in the conversation.\n\nEven for lectures, recording without the consent of the instructor or other students may violate laws like these. Always get consent from the people around you before recording.';

  @override
  String get recordingConsentInfoDialogCloseButton => 'Close';

  @override
  String get aiSharingConsentDialogTitle => 'About AI Data Processing';

  @override
  String get aiSharingConsentDialogMessage =>
      'Your recorded audio and some of your profile are sent to outside AI services (Cloudflare, Google, OpenAI) to make transcripts, notes, and summaries. Your name and email address are not sent.';

  @override
  String get aiSharingConsentDialogPrivacyPolicyLink => 'Privacy Policy';

  @override
  String get aiSharingConsentDialogContactLink => 'Contact Us';

  @override
  String get aiSharingConsentDialogCancelButton => 'Cancel';

  @override
  String get aiSharingConsentDialogAgreeButton => 'Agree & Continue';

  @override
  String get aiSharingConsentDialogUpdatedNotice =>
      'We\'ve updated which AI services your recordings are sent to (OpenAI added). Please review the details and agree again.';

  @override
  String get aiChatConsentDialogTitle => 'About AI Chat Data Processing';

  @override
  String get aiChatConsentDialogMessage =>
      'What you type in the chat, files you attach, the parts of your lecture notes that relate to your question, and some of your profile (such as your username) are sent to outside AI services (Anthropic, Google, OpenAI) and search services (Brave, Tavily) to write the answer. Your full name and email address are not sent (unless they are in what you type or attach).';

  @override
  String get recordingDiscardButtonLabel => 'Discard Recording';

  @override
  String get recordingSettingsSectionTitle => 'Settings';

  @override
  String get recordingTitleFieldLabel => 'Lecture title (Optional)';

  @override
  String get recordingTitleFieldHint => '✨ Auto (AI will generate title)';

  @override
  String get recordingAutoStartAnalysisTitle => 'Auto-start analysis';

  @override
  String get recordingAutoStartAnalysisSubtitle =>
      'Automatically start processing tasks after upload completes.';

  @override
  String get recordingRealtimeTranscribeTitle => 'Realtime transcribe';

  @override
  String get recordingRealtimeTranscribeSubtitle =>
      'Transcribe audio stream in realtime as you record.';

  @override
  String get recordingCourseRequiredDialogTitle => 'Select a course first';

  @override
  String get recordingCourseRequiredDialogMessage =>
      'Please choose a course for this lecture. Without one, analysis can\'t start and your notes won\'t be generated.';

  @override
  String get recordingCourseRequiredSelectButton => 'Select course';

  @override
  String get recordingRealtimeLockedDialogTitle =>
      'Can\'t change while recording';

  @override
  String get recordingRealtimeLockedDialogMessage =>
      'Realtime transcribe can only be turned on or off before you start recording. Stop and start a new recording to change this setting.';

  @override
  String get recordingRealtimeCreditsDialogTitle => 'Not enough credits';

  @override
  String get recordingRealtimeCreditsDialogMessage =>
      'Realtime transcription requires at least 30 remaining credits.';

  @override
  String get recordingRealtimeCreditsDialogConfirm => 'View Credits';

  @override
  String get recordingRealtimeUpgradeDialogTitle => 'Max plan required';

  @override
  String get recordingRealtimeUpgradeDialogMessage =>
      'Realtime transcription during recording is available on the Max plan.';

  @override
  String get recordingRealtimeUnresolvedDialogTitle =>
      'Couldn\'t verify your plan';

  @override
  String get recordingRealtimeUnresolvedDialogMessage =>
      'We couldn\'t confirm your subscription status. Check your connection and try again.';

  @override
  String get recordingRealtimeDowngradedBannerRequiresUpgrade =>
      'Realtime transcription is off for this recording — it requires the Max plan. We\'ll transcribe it after you finish recording instead.';

  @override
  String get recordingRealtimeDowngradedBannerInsufficientCredits =>
      'Realtime transcription is off for this recording — not enough credits. We\'ll transcribe it after you finish recording instead.';

  @override
  String get recordingRealtimeDowngradedBannerUnresolved =>
      'Realtime transcription is off for this recording — we couldn\'t confirm your plan. We\'ll transcribe it after you finish recording instead.';

  @override
  String get upgradeRequiredViewPlansButton => 'View Plans';

  @override
  String get recordingSpeechModelDialogTitle => 'Speech model required';

  @override
  String get recordingSpeechModelDialogMessage =>
      'Realtime transcription needs this language\'s on-device speech model. Download it now?';

  @override
  String get recordingSpeechModelDownloadConfirm => 'Download';

  @override
  String get recordingSpeechModelDownloadTooltip => 'Download speech model';

  @override
  String get recordingSpeechModelPauseTooltip => 'Pause download';

  @override
  String get recordingSpeechModelResumeTooltip => 'Resume download';

  @override
  String get recordingSpeechModelRetryTooltip => 'Retry download';

  @override
  String get recordingSelectCourseBeforeUploadSnackbar =>
      'Please select a course before uploading';

  @override
  String get recordingUploadingStatus => 'Uploading...';

  @override
  String get recordingUploadButtonLabel => 'Upload Recording';

  @override
  String get recordingRequestingPermissionStatus =>
      'Requesting microphone permission...';

  @override
  String get recordingGenericErrorFallback => 'Error';

  @override
  String get recordingOpenSettingsButton => 'Open Settings';

  @override
  String get recordingTryAgainButton => 'Try Again';

  @override
  String get recordingStatusPaused => 'Paused';

  @override
  String get recordingStatusRecording => 'Recording...';

  @override
  String get recordingStatusReady => 'Ready to record';

  @override
  String get recordingLanguageRowTitle => 'Recording language';

  @override
  String get recordingLanguageRowSubtitle =>
      'Language used for transcription and analysis.';

  @override
  String recordingAsrModelErrorPrefix(String message) {
    return '⚠️ $message';
  }

  @override
  String get recordingOnDeviceModelSubtitle =>
      'On-device speech model used for live captions.';

  @override
  String get recordingMomentFunLabel => 'Interesting moment';

  @override
  String get recordingMomentDifficultLabel => 'Difficult moment';

  @override
  String get recordingMomentRevisitLabel => 'Revisit later';

  @override
  String get recordingMomentNoteLabel => 'Note';

  @override
  String get recordingLiveTranscriptHeader => 'LIVE TRANSCRIPTION';

  @override
  String get recordingLiveListeningLabel => 'Listening';

  @override
  String get recordingLiveWaitingForSpeechLabel => 'Waiting for speech';

  @override
  String get recordingLivePausedLabel => 'Paused';

  @override
  String get recordingLivePreparingLabel => 'Getting ready...';

  @override
  String get recordingLiveTranscribingLabel => 'Transcribing';

  @override
  String get recordingLiveDroppedNotice =>
      'This device couldn\'t keep up, so part of the live text is missing. The full transcript will still arrive after the recording.';

  @override
  String get recordingLiveSkippedGapNotice =>
      'Live text was paused here to save battery. The full transcript arrives in about a minute.';

  @override
  String get recordingWaitingForAudio => 'Waiting for audio...';

  @override
  String get recordingRealtimeOffHint =>
      'Turn on Realtime Transcribe (Settings, Voice tab) to see live captions here.';

  @override
  String get recordingReactionFunLabel => 'Interesting';

  @override
  String get recordingReactionDifficultLabel => 'Difficult';

  @override
  String get recordingReactionRevisitLabel => 'Revisit';

  @override
  String get recordingNoteInputHint => 'Jot a quick note...';

  @override
  String get recordingMomentsEmptyHint =>
      'Tap a reaction or add a note below — it\'ll show up here.';

  @override
  String get coursePickerTitle => 'Select Course';

  @override
  String get coursePickerCancelButton => 'Cancel';

  @override
  String get coursePickerSearchHint => 'Search courses...';

  @override
  String coursePickerErrorLoading(String error) {
    return 'Error: $error';
  }

  @override
  String get coursePickerEmptyNoCourses => 'No courses yet';

  @override
  String get coursePickerEmptySearchResults => 'No results';

  @override
  String get coursePickerConfirmButton => 'Confirm';

  @override
  String get coursePickerContinueWithoutCourseButton =>
      'Continue without Course';

  @override
  String lectureViewerErrorPrefix(String error) {
    return 'Error: $error';
  }

  @override
  String get lectureViewerLectureNotFound => 'Lecture not found';

  @override
  String get lectureViewerUntitledLecture => 'Untitled Lecture';

  @override
  String get lectureViewerCourseCodeFallback => 'N/A';

  @override
  String get lectureViewerSummaryPlaceholder =>
      'This lecture is still being analyzed. The summary will appear here once it\'s ready.';

  @override
  String lectureViewerAnnouncementsChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count announcements',
      one: '$count announcement',
    );
    return '$_temp0';
  }

  @override
  String lectureViewerKeywordsChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count keywords',
      one: '$count keyword',
    );
    return '$_temp0';
  }

  @override
  String lectureViewerTopicsChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count topics',
      one: '$count topic',
    );
    return '$_temp0';
  }

  @override
  String get lectureViewerReviewCardsTitle => 'Review Cards';

  @override
  String get lectureViewerDeepNotesTitle => 'Deep Notes';

  @override
  String get lectureViewerFunFactHeader => 'FUN FACT';

  @override
  String get lectureViewerFunFactSourcesButton => 'Sources';

  @override
  String get lectureViewerTranscriptButtonLabel => 'Transcript & Audio';

  @override
  String get lectureViewerFunFactLinkOpenFailedSnackbar =>
      'Couldn\'t open the link.';

  @override
  String lectureViewerReactionUpdateFailedSnackbar(String error) {
    return 'Failed to update reaction: $error';
  }

  @override
  String get lectureViewerUntitledTerm => 'Untitled term';

  @override
  String get lectureViewerAnnouncementsSheetTitle => 'Announcements';

  @override
  String get lectureViewerKeywordsSheetTitle => 'Keywords';

  @override
  String get lectureViewerTopicsSheetTitle => 'Topics';

  @override
  String get lectureViewerTopicCardReviewCards => 'Review Cards';

  @override
  String get lectureViewerTopicCardDeepNotes => 'Deep Notes';

  @override
  String get lectureViewerTopicEmptyState => 'No topics available yet';

  @override
  String get lectureViewerInfoSheetEmptyState => 'Nothing here yet';

  @override
  String get lectureViewerPartialFailureBanner =>
      'Some content couldn\'t be generated';

  @override
  String get lectureViewerPipelineDetailsSheetTitle => 'Analysis progress';

  @override
  String get pipelineStepsCancelledLabel => 'Cancelled';

  @override
  String get pipelineStepsRetryingAutomaticallyLabel =>
      'Retrying automatically…';

  @override
  String get pipelineStepsInProgressLabel => 'In progress';

  @override
  String pipelineStepsRetryConfirmMessageSimple(String step) {
    return 'This will redo \"$step\".';
  }

  @override
  String pipelineStepsRetryConfirmMessageWithDownstream(
    String step,
    String downstreamSteps,
  ) {
    return 'This will redo \"$step\" and re-run everything that depends on it:\n$downstreamSteps.';
  }

  @override
  String get pipelineStepsRetryDialogTitle => 'Retry from here?';

  @override
  String get pipelineStepsRetryConfirmButton => 'Retry';

  @override
  String pipelineStepsRetryFailedSnackbar(String error) {
    return 'Retry failed: $error';
  }

  @override
  String get pipelineStepsRetryTooltip => 'Retry from here';

  @override
  String get pipelineStepsRetryingLabel => 'Retrying...';

  @override
  String get pipelineStepsRetryThisStepButton => 'Retry this step';

  @override
  String get notStartedNoActivePlanTitle => 'No Active Plan';

  @override
  String get notStartedOutOfCreditsTitle => 'Out of Credits';

  @override
  String get notStartedNoAllocationMessage =>
      'You need to select a plan before you can analyze lectures.';

  @override
  String get notStartedOutOfCreditsMessage =>
      'You\'ve used up your credits for this period. Check your balance or wait for your next renewal.';

  @override
  String get notStartedCancelButton => 'Cancel';

  @override
  String get notStartedViewCreditsButton => 'View Credits';

  @override
  String get notStartedReadyTitle => 'Ready to Analyze';

  @override
  String get notStartedReadySubtitle =>
      'The audio is ready. Generate transcript, summary, and notes with AI.';

  @override
  String get notStartedAudioPreviewLoading => 'Loading audio preview...';

  @override
  String get notStartedAudioPreviewFailed => 'Couldn\'t load audio preview.';

  @override
  String get notStartedNoCourseWarning =>
      'This lecture isn\'t assigned to a course yet. Analysis can\'t start until it is.';

  @override
  String get notStartedChooseCourseButton => 'Choose Course';

  @override
  String get notStartedEditTooltip => 'Edit title & course';

  @override
  String get notStartedUploadingWarning =>
      'Still uploading the audio. Analysis will start automatically once the upload finishes.';

  @override
  String notStartedUploadRetryingWarning(String error) {
    return 'Still uploading the audio — the connection seems unstable, so we\'re retrying in the background: $error\nAnalysis will start automatically once the upload finishes.';
  }

  @override
  String get notStartedUploadingLabel => 'Uploading audio...';

  @override
  String get notStartedCancelUploadButton => 'Cancel';

  @override
  String get notStartedUploadStoppedWarning =>
      'Upload stopped. The recording is still on this device — resume anytime.';

  @override
  String get notStartedResumeUploadButton => 'Resume';

  @override
  String get notStartedUploadStoppedLabel => 'Upload stopped';

  @override
  String get notStartedStartingLabel => 'Starting...';

  @override
  String get notStartedStartAnalysisButton => 'Start Analysis';

  @override
  String notStartedErrorPrefix(String error) {
    return 'Error: $error';
  }

  @override
  String notStartedAutoStartFailedWarning(String error) {
    return 'We tried to start analysis automatically after upload, but it failed and will keep retrying in the background: $error\nYou can also start it manually below.';
  }

  @override
  String get notStartedAnalysisStartingTitle => 'Starting analysis...';

  @override
  String get notStartedAnalysisStartingSubtitle =>
      'This should only take a moment.';

  @override
  String recoveryBannerTitle(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString recordings weren\'t saved',
      one: '1 recording wasn\'t saved',
    );
    return '$_temp0';
  }

  @override
  String get recoveryBannerSubtitle =>
      'The audio is still on your device. Tap to review it.';

  @override
  String recoveryListSheetTitle(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString unsaved recordings',
      one: '1 unsaved recording',
    );
    return '$_temp0';
  }

  @override
  String get recoverySafeTitle => 'Your recording is safe';

  @override
  String get recoverySafeSubtitle =>
      'leFture didn\'t finish saving this recording last time — probably the app was closed or crashed. Nothing is lost: listen to it below, then choose what to do.';

  @override
  String recoveryStartedAtLabel(String datetime) {
    return 'Started $datetime';
  }

  @override
  String recoveryDurationLabel(String duration) {
    return 'Length: $duration';
  }

  @override
  String get recoveryRealtimeOnLabel => 'Realtime transcription was on';

  @override
  String get recoveryRealtimeOffLabel => 'Realtime transcription was off';

  @override
  String get recoveryViewDetails => 'View details';

  @override
  String get recoveryHideDetails => 'Hide details';

  @override
  String get recoveryDetailStartedAt => 'Started';

  @override
  String get recoveryDetailDuration => 'Duration';

  @override
  String get recoveryDetailLanguage => 'Language';

  @override
  String get recoveryDetailRealtime => 'Realtime transcription';

  @override
  String get recoveryStatusOn => 'On';

  @override
  String get recoveryStatusOff => 'Off';

  @override
  String recoveryEncodingLabel(int percent) {
    return 'Preparing playback... $percent%';
  }

  @override
  String get recoveryEncodingFailedTitle => 'Couldn\'t prepare this recording';

  @override
  String get recoveryEncodingFailedRetryButton => 'Try Again';

  @override
  String get recoveryTranscriptSectionTitle => 'Transcript';

  @override
  String get recoveryMomentsSectionTitle => 'Reactions';

  @override
  String get recoveryStartAnalysisButton => 'Start Analysis';

  @override
  String get recoveryDeleteButton => 'Delete';

  @override
  String get recoveryUploadOnlyButton => 'Upload Only';

  @override
  String get recoveryEditTooltip => 'Edit title & course';

  @override
  String get recoveryDeleteConfirmTitle => 'Delete this recording?';

  @override
  String get recoveryDeleteConfirmMessage =>
      'This can\'t be undone. The audio was never uploaded, so deleting it here removes it for good.';

  @override
  String get recoveryDeleteConfirmButton => 'Delete';

  @override
  String get recoveryCancelButton => 'Cancel';

  @override
  String get topicPreviewSaveTooltip => 'Save';

  @override
  String get topicPreviewLikeTooltip => 'Like';

  @override
  String get topicPreviewReadNoteButton => 'Read Note';

  @override
  String get processingViewStartOverDialogTitle => 'Start Over?';

  @override
  String get processingViewStartOverDialogMessage =>
      'This restarts the whole analysis from scratch. Progress that\'s already completed will be discarded.';

  @override
  String get processingViewStartOverConfirmButton => 'Start Over';

  @override
  String get processingViewFailedTitle => 'Analysis Failed';

  @override
  String get taskFailureNoSpeechTitle => 'No speech detected';

  @override
  String get taskFailureNoSpeechMessage =>
      'We couldn\'t hear anyone speaking in this recording, so there\'s nothing to analyze. Check that the microphone picked up the lecture.';

  @override
  String get taskFailureAudioNotUploadedTitle => 'Audio not uploaded';

  @override
  String get taskFailureAudioNotUploadedMessage =>
      'This lecture\'s audio hasn\'t reached the server yet. Keep the app open until the upload finishes, then try again.';

  @override
  String get processingViewAnalyzingTitle => 'Analyzing Lecture...';

  @override
  String processingViewStepsCompletedLabel(int completed, int total) {
    return '$completed / $total steps completed';
  }

  @override
  String get processingViewHoldToRestartHint =>
      'Hold the icon above to start over from scratch.';

  @override
  String get processingViewStopButton => 'Stop';

  @override
  String get processingViewStoppingLabel => 'Stopping...';

  @override
  String get processingViewStopDialogTitle => 'Stop analysis?';

  @override
  String get processingViewStopDialogMessage =>
      'This stops the current analysis. Any steps already completed are kept, and you can start it again manually at any time.';

  @override
  String get processingViewStopConfirmButton => 'Stop';

  @override
  String processingViewStopFailedSnackbar(String error) {
    return 'Failed to stop: $error';
  }

  @override
  String get processingViewStartingOverLabel => 'Starting over...';

  @override
  String get processingViewStartOverFromScratchButton =>
      'Start over from scratch';

  @override
  String get statusViewProcessingLabel => 'Processing...';

  @override
  String get statusViewFailedLabel => 'Failed';

  @override
  String get statusScaffoldSyncingTitle => 'Syncing Audio...';

  @override
  String get statusScaffoldSyncingMessage =>
      'Please wait for the upload to complete.';

  @override
  String get statusScaffoldErrorTitle => 'Couldn\'t Load Status';

  @override
  String get statusScaffoldErrorMessage =>
      'We couldn\'t confirm whether analysis has started. Please check your connection and try again.';

  @override
  String get statusScaffoldErrorRetryButton => 'Retry';

  @override
  String get creditDetailTitle => 'Credits';

  @override
  String get creditDetailRefreshTooltip => 'Refresh';

  @override
  String get creditDetailLoadErrorMessage =>
      'Could not load credit info. Check your connection and try again.';

  @override
  String get creditDetailRetryButton => 'Retry';

  @override
  String get creditDetailCurrentPlanTitle => 'Current Plan';

  @override
  String get creditDetailActiveBadge => 'ACTIVE';

  @override
  String get creditDetailActivePlanFallback => 'Active Plan';

  @override
  String creditDetailCreditsPerMonth(int credits) {
    return '$credits credits / month';
  }

  @override
  String get creditDetailFullAccessSubtitle =>
      'Enjoy full access to your lecture companion features.';

  @override
  String get creditDetailMonthlyCreditsTitle => 'Monthly Credits';

  @override
  String creditDetailResetsOn(String date) {
    return 'Resets on $date';
  }

  @override
  String creditDetailPendingPlanNote(String planName, String date) {
    return 'Switching to $planName on $date';
  }

  @override
  String get creditDetailNoActivePlanTitle => 'No active plan';

  @override
  String get creditDetailNoActivePlanSubtitle =>
      'Choose a plan to start generating lecture materials.';

  @override
  String get creditDetailViewPlansUnsubscribedButton => 'View Plans';

  @override
  String get creditDetailViewPlansButton => 'View & Change Plans';

  @override
  String get creditDetailViewPlansButtonAndroid => 'View Plans';

  @override
  String get creditDetailViewPaidPlansButton => 'View Paid Plans';

  @override
  String get creditDetailBuyCreditsLink => 'Buy Credits ＞';

  @override
  String get creditDetailBuyCreditsLinkAndroid => 'Additional Credits ＞';

  @override
  String get purchaseCreditsTitle => 'Buy Credits';

  @override
  String get purchaseCreditsTitleAndroid => 'Additional Credits';

  @override
  String get purchaseCreditsTagline => 'Add credits anytime. Never expire.';

  @override
  String get purchaseCreditsCurrentBalance => 'Current Balance';

  @override
  String get purchaseCreditsDisclosure =>
      'Payment will be charged to your Apple ID account at confirmation of purchase. Purchased additional credits never expire and are automatically used when monthly credits run out.';

  @override
  String get purchaseCreditsDisclosureAndroid =>
      'Additional credits can only be purchased on our website at <gold>lefture.tech</gold>. <b>In-app purchases are not available on Android</b> — please visit <gold>lefture.tech</gold> in a browser to buy credits.';

  @override
  String get purchaseCreditsNoExpiration => 'Never Expires';

  @override
  String purchaseCreditsPackLectures(int count) {
    return 'Approx. $count lectures';
  }

  @override
  String get purchaseCreditsPackBestValue => 'BEST VALUE';

  @override
  String get purchaseCreditsPackPopular => 'MOST POPULAR';

  @override
  String get purchaseCreditsPackStarter => 'STARTER';

  @override
  String get creditDetailExtraCreditsTitle => 'Additional Credits';

  @override
  String creditDetailExtraCreditsBalance(int credits) {
    return '$credits credits available';
  }

  @override
  String creditDetailBuyCreditsPackButton(int credits, String price) {
    return '$credits Credits — $price';
  }

  @override
  String get creditDetailBuyCreditsLoadError =>
      'Could not load credit packs. Pull to refresh and try again.';

  @override
  String get creditDetailPlansLoadError =>
      'Could not load plans. Pull to refresh and try again.';

  @override
  String creditDetailPlanActivatedSnackbar(String planName) {
    return '$planName activated!';
  }

  @override
  String get creditDetailActivateErrorTitle => 'Could not activate plan';

  @override
  String get creditDetailOkButton => 'OK';

  @override
  String creditDetailPlanSubtitle(int credits, int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '/ $months months',
      one: '/ month',
    );
    return '$credits credits $_temp0';
  }

  @override
  String get creditDetailPriceFree => '\$0';

  @override
  String get creditDetailUsageHistoryTitle => 'Usage History';

  @override
  String get creditDetailHourlySummaryLabel => 'Hourly summary';

  @override
  String get creditDetailUsageHistoryLoadError =>
      'Could not load usage history.';

  @override
  String get creditDetailNoUsageActivity =>
      'No recent usage activity recorded.';

  @override
  String creditDetailViewMoreButton(int count) {
    return 'View More ($count more)';
  }

  @override
  String creditDetailCreditsSuffix(String delta) {
    return '$delta credits';
  }

  @override
  String get creditDetailHistoryRenewed => 'Renewed';

  @override
  String get creditDetailHistoryPlanChanged => 'Plan Changed';

  @override
  String get activityRecordsTitleSaved => 'Saved';

  @override
  String get activityRecordsTitleLikes => 'Likes';

  @override
  String get activityRecordsTitleDislikes => 'Dislikes';

  @override
  String get activityRecordsTitleAnnouncements => 'Announcements';

  @override
  String get activityRecordsTitleTrash => 'Trash';

  @override
  String get activityRecordsEmptyTrashLabel => 'Empty Trash';

  @override
  String get activityRecordsTrashRetentionBanner =>
      'Items in Trash will be permanently deleted after 30 days.';

  @override
  String get activityRecordsFilterAll => 'All';

  @override
  String get activityRecordsFilterReviewCards => 'Review Cards';

  @override
  String get activityRecordsFilterDeepNotes => 'Deep Notes';

  @override
  String get activityRecordsFilterKeywords => 'Keywords';

  @override
  String get activityRecordsFilterFunFacts => 'Fun Facts';

  @override
  String get activityRecordsFilterActive => 'Active';

  @override
  String get activityRecordsFilterCompleted => 'Completed';

  @override
  String get activityRecordsFilterCourses => 'Courses';

  @override
  String get activityRecordsFilterLectures => 'Lectures';

  @override
  String activityRecordsItemsFoundCount(int count) {
    return '$count items found';
  }

  @override
  String get activityRecordsNoFilterMatch => 'No items match this filter.';

  @override
  String activityRecordsLoadFailed(String error) {
    return 'Failed to load records: $error';
  }

  @override
  String activityRecordsDeletedOnLabel(String date, String type) {
    return 'Deleted on $date · $type';
  }

  @override
  String get activityRecordsRestoredSnackbar => 'Item restored successfully.';

  @override
  String activityRecordsDeleteItemDialogTitle(String title) {
    return 'Delete $title?';
  }

  @override
  String get activityRecordsDeleteItemDialogMessage =>
      'This item will be permanently deleted from both the local database and the cloud. This action cannot be undone.';

  @override
  String get activityRecordsCancelButton => 'Cancel';

  @override
  String get activityRecordsDeleteButton => 'Delete';

  @override
  String get activityRecordsItemDeletedSnackbar => 'Item permanently deleted.';

  @override
  String get activityRecordsEmptyTrashDialogTitle => 'Empty Trash?';

  @override
  String get activityRecordsEmptyTrashDialogMessage =>
      'All soft-deleted lectures, courses, announcements, and AI chats will be permanently deleted from both the local database and the cloud. This action cannot be undone.';

  @override
  String get activityRecordsEmptyTrashSuccessSnackbar =>
      'Trash emptied successfully.';

  @override
  String activityRecordsEmptyTrashPartialFailureSnackbar(
    int deletedCount,
    int failedCount,
  ) {
    return '$deletedCount item(s) deleted, $failedCount failed and remain in trash for retry.';
  }

  @override
  String get activityRecordsTypeLabelCourse => 'Course';

  @override
  String get activityRecordsTypeLabelLecture => 'Lecture';

  @override
  String get activityRecordsTypeLabelAnnouncement => 'Announcement';

  @override
  String get activityRecordsTypeLabelChat => 'Chat';

  @override
  String get activityRecordsTypeLabelItem => 'Item';

  @override
  String get activityRecordsUndoUnsaved => 'Unsaved • Tap to undo';

  @override
  String get activityRecordsUndoUnreacted => 'Unreacted • Tap to undo';

  @override
  String get activityRecordsContentTypeReviewCard => 'Review Card';

  @override
  String get activityRecordsContentTypeDeepNote => 'Deep Note';

  @override
  String get activityRecordsContentTypeKeyword => 'Keyword';

  @override
  String get activityRecordsContentTypeFunFact => 'Fun Fact';

  @override
  String get activityRecordsContentTypeDefault => 'Content';

  @override
  String get myAccountTitle => 'My Account';

  @override
  String get myAccountSectionProfile => 'Profile';

  @override
  String get myAccountSectionActivity => 'Activity';

  @override
  String get myAccountSectionApplication => 'Application';

  @override
  String get myAccountSectionSettings => 'Settings';

  @override
  String get myAccountDefaultDisplayName => 'Explorer';

  @override
  String get myAccountSaveNameTooltip => 'Save';

  @override
  String get myAccountCancelEditTooltip => 'Cancel';

  @override
  String get myAccountEditNameTooltip => 'Edit Name';

  @override
  String get myAccountAboutYouLabel => 'ABOUT YOU';

  @override
  String get myAccountAboutYouPlaceholder => 'No description set yet.';

  @override
  String get myAccountInterestsLabel => 'INTERESTS';

  @override
  String get myAccountInterestsPlaceholder => 'No interests set yet.';

  @override
  String get myAccountFutureDreamsLabel => 'FUTURE DREAMS';

  @override
  String get myAccountFutureDreamsPlaceholder => 'No future dream set yet.';

  @override
  String get myAccountCreditsUnavailable => 'Credits unavailable';

  @override
  String get myAccountLoadingCredits => 'Loading credits…';

  @override
  String get myAccountTransmissionsTitle => 'Transmissions';

  @override
  String get myAccountTransmissionsSubtitle => 'What\'s new & updates';

  @override
  String get myAccountIntroductionTitle => 'App Introduction';

  @override
  String get myAccountIntroductionSubtitle => 'Replay introduction slides';

  @override
  String get myAccountOnboardingTitle => 'Onboarding';

  @override
  String get myAccountOnboardingSubtitle => 'Revisit initial setup';

  @override
  String get myAccountTutorialTitle => 'Tutorial';

  @override
  String get myAccountTutorialSubtitle => 'Interactive guide';

  @override
  String get myAccountTutorialComingSoonSnackbar =>
      'Tutorial will be available in a future update.';

  @override
  String get myAccountNewBadge => 'NEW';

  @override
  String get myAccountNoTransmissionsSnackbar =>
      'No transmissions available at this time.';

  @override
  String get myAccountSavedSubtitle => 'Review Cards · Deep Notes · Keywords';

  @override
  String get myAccountLikesDislikesSubtitle =>
      'Review Cards · Deep Notes · Fun Facts';

  @override
  String get myAccountAnnouncementsSubtitle => 'Including completed ones';

  @override
  String get myAccountTrashSubtitle => 'Deleted courses, lectures & AI chats';

  @override
  String get myAccountRecordingLanguageTitle => 'Recording Language';

  @override
  String get myAccountDisplayLanguageTitle => 'Display Language';

  @override
  String get myAccountPermissionsTitle => 'Permissions';

  @override
  String get myAccountPermissionsSubtitle =>
      'Microphone, notifications, background';

  @override
  String get permissionsSettingsPageTitle => 'Permissions';

  @override
  String get myAccountPrivacyPolicyTitle => 'Privacy Policy';

  @override
  String get myAccountTermsOfServiceTitle => 'Terms of Service';

  @override
  String get myAccountContactUsTitle => 'Contact Us';

  @override
  String get myAccountChangeEmailTitle => 'Change Email';

  @override
  String get myAccountChangePasswordTitle => 'Change Password';

  @override
  String get myAccountChangeLoginMethodTitle => 'Change Login Method';

  @override
  String get myAccountChangeAccountTitle => 'Change Account';

  @override
  String get myAccountSignOutTitle => 'Sign Out';

  @override
  String get myAccountDeleteAccountTitle => 'Delete Account';

  @override
  String get deleteAccountDialogTitle => 'Delete Account?';

  @override
  String get deleteAccountDialogWarningMessage =>
      'Are you absolutely sure you want to delete your account? All your recorded lectures, transcripts, and personal profile data will be permanently deleted. This action cannot be undone.';

  @override
  String get deleteAccountDialogWakingBackendStatus =>
      'Waking up backend service...';

  @override
  String get deleteAccountDialogDeletingStatus => 'Deleting account...';

  @override
  String get deleteAccountDialogSlowBackendError =>
      'The backend service is taking longer than usual to start. Please try again in a moment.';

  @override
  String get deleteAccountDialogPasswordPrompt =>
      'Enter your password to confirm:';

  @override
  String get deleteAccountDialogPasswordLabel => 'Password';

  @override
  String deleteAccountDialogEmailPrompt(String email) {
    return 'Type your email to confirm ($email):';
  }

  @override
  String get deleteAccountDialogEmailLabel => 'Email Address';

  @override
  String deleteAccountDialogUsernamePrompt(String username) {
    return 'Type your username to confirm ($username):';
  }

  @override
  String get deleteAccountDialogUsernameLabel => 'Username';

  @override
  String get deleteAccountDialogCancelButton => 'Cancel';

  @override
  String get deleteAccountDialogConfirmButton => 'Delete Account';

  @override
  String get plansTitle => 'Plans & Pricing';

  @override
  String get plansTagline => 'Get premium access on leFture';

  @override
  String get plansCurrentPlanBadge => 'CURRENT PLAN';

  @override
  String get plansNextPlanBadge => 'NEXT PLAN';

  @override
  String get plansMostPopularBadge => '★ MOST POPULAR';

  @override
  String get plansRecommendedBadge => '★ RECOMMENDED';

  @override
  String get plansUltimateBadge => '✦ ULTIMATE';

  @override
  String trialDurationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String trialDurationWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks',
      one: '1 week',
    );
    return '$_temp0';
  }

  @override
  String trialDurationMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months',
      one: '1 month',
    );
    return '$_temp0';
  }

  @override
  String trialDurationYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years',
      one: '1 year',
    );
    return '$_temp0';
  }

  @override
  String plansFreeTrialBadge(String duration) {
    return 'FREE TRIAL · $duration';
  }

  @override
  String plansFreeTrialPriceNote(String duration) {
    return 'Free for $duration, then billed automatically. Cancel anytime.';
  }

  @override
  String plansStartFreeTrialButton(String duration) {
    return 'Try Free for $duration';
  }

  @override
  String get plansCurrentPlanButton => 'Current Plan';

  @override
  String get plansContinueWithCurrentPlanButton => 'Continue with Current Plan';

  @override
  String plansContinueWithPlanButton(String planName) {
    return 'Continue with $planName Plan';
  }

  @override
  String get plansScheduledButton => 'Already Scheduled';

  @override
  String get plansRevertButton => 'Keep Current Plan';

  @override
  String get plansUnavailableButton => 'Not Available';

  @override
  String get plansContinueButton => 'Continue';

  @override
  String get plansUpgradeButton => 'Upgrade';

  @override
  String get plansDowngradeButton => 'Downgrade';

  @override
  String get plansManageSubscriptionButton => 'Manage Subscription';

  @override
  String get plansManageSubscriptionTitle => 'Manage Your Subscription';

  @override
  String get plansManageSubscriptionMessage =>
      'Switching to the Free plan means canceling your current subscription, which Apple requires you to do from your device: open Settings, tap your name, then Subscriptions (or open the App Store app and tap your profile, then Subscriptions). Your current plan stays active — and your credits stay available — until the end of the current billing period.';

  @override
  String get plansWebSubscriptionActiveTitle =>
      'You have an active web subscription';

  @override
  String get plansWebSubscriptionActiveMessage =>
      'You\'re currently subscribed through the website. If you continue with this Apple purchase, your web subscription will be canceled automatically and you\'ll be refunded for the unused time on it.';

  @override
  String get plansWebSubscriptionActiveConfirmButton => 'Continue with Apple';

  @override
  String get plansWebSubscriptionActiveCancelButton => 'Cancel';

  @override
  String get plansWebSubscriptionCancelFailedTitle =>
      'Your web subscription is still active';

  @override
  String get plansWebSubscriptionCancelFailedMessage =>
      'Your new plan is active, but we couldn\'t automatically cancel your web subscription just now. We\'ll keep retrying automatically — no action is needed from you.';

  @override
  String get plansDisclosure =>
      'leFture subscriptions renew automatically each month unless canceled at least 24 hours before the end of the current period. Payment will be charged to your Apple ID account at confirmation of purchase. You can manage or cancel your subscription anytime in your device\'s account settings. Plan downgrades take effect at the start of your next billing period, not immediately — your current plan and credits stay active until then.';

  @override
  String get plansDisclosureAndroid =>
      'Paid plans can only be purchased on our website at <gold>lefture.tech</gold>. <b>In-app purchases are not available on Android</b> — please visit <gold>lefture.tech</gold> in a browser to subscribe.';

  @override
  String get plansStartFreeButton => 'Start with the Free plan';

  @override
  String get plansDowngradeDialogTitle => 'Plan Change Scheduled';

  @override
  String get plansDowngradeDialogMessage =>
      'Your plan will switch at the start of your next billing period — not right now. Until then, you\'ll keep your current plan and credits, and you can change your mind anytime.';

  @override
  String get plansRevertGuideDialogTitle => 'Cancel the Scheduled Change';

  @override
  String get plansRevertGuideDialogMessage =>
      'To cancel this scheduled change and stay on your current plan, open your subscription settings in the App Store and select your current plan again.';

  @override
  String get plansRevertGuideDialogDismissButton => 'Not Now';

  @override
  String get plansRevertGuideDialogOpenButton => 'Open App Store';

  @override
  String plansUpgradeDialogTitle(String planName) {
    return 'Welcome to $planName!';
  }

  @override
  String get plansUpgradeDialogMessage =>
      'Your new plan is active now, and your credits are on their way.';

  @override
  String get plansUpgradeDialogButton => 'Let\'s go!';

  @override
  String get plansFeatureReviewCardsFunFacts =>
      'Review Cards & Fun Facts generation';

  @override
  String get plansFeatureDeepNotes => 'DeepNotes (detailed notes) generation';

  @override
  String get plansFeatureTranscriptSourceSearch =>
      'Transcript, audio playback & source search';

  @override
  String get plansFeatureKeywordsAnnouncements =>
      'Keyword & announcement generation';

  @override
  String get plansFeatureRealtimeTranscription => 'Real-time transcription';

  @override
  String plansCreditsPerMonth(String credits) {
    return '$credits credits / month';
  }

  @override
  String plansWeeklyLecturesEstimate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Approx. $count lectures / week',
      one: 'Approx. $count lecture / week',
    );
    return '$_temp0';
  }

  @override
  String get plansRestorePurchasesButton => 'Restore Purchases';

  @override
  String get plansRestorePurchasesTitle => 'Restore Purchases';

  @override
  String get plansRestorePurchasesSuccessMessage => 'Purchases restored';

  @override
  String get plansRestorePurchasesNotFound => 'No active subscriptions found.';

  @override
  String get plansRestorePurchasesAlreadyInUse =>
      'This purchase is already linked to another account.';

  @override
  String get plansRestorePurchasesErrorMessage =>
      'Couldn\'t restore purchases. Please try again.';

  @override
  String get plansRedeemCodeButton => 'Redeem Code';

  @override
  String get plansRedeemCodeTitle => 'Redeem Code';

  @override
  String get plansRedeemCodePendingMessage =>
      'Your code was redeemed. It may take a few minutes for your plan to update.';

  @override
  String get plansRedeemCodeCheckingMessage => 'Checking your code…';

  @override
  String get plansRedeemCodeApplyingMessage =>
      'Code accepted. Updating your plan…';

  @override
  String get plansRedeemCodeNotDetectedMessage =>
      'We couldn\'t confirm a redeemed code. If you closed the code screen without redeeming, there\'s nothing to do. If you did redeem a code, tap Restore Purchases.';

  @override
  String get plansRedeemCodeCloseButton => 'Close';

  @override
  String get plansRedeemCodeErrorMessage =>
      'Couldn\'t open code redemption. Please try again.';

  @override
  String get plansLoadError => 'Couldn\'t load plans. Please try again.';

  @override
  String get plansPurchaseErrorTitle => 'Something Went Wrong';

  @override
  String get plansPurchaseErrorMessage =>
      'We couldn\'t complete that. Please try again.';

  @override
  String get plansDeviceAlreadyClaimedTitle => 'Free Trial Already Used';

  @override
  String get plansDeviceAlreadyClaimedMessage =>
      'The free trial has already been used on this device. To record lectures, please subscribe to a plan or sign in with your original account.\n\nIf you need help, please contact support.';

  @override
  String get plansContactSupportButton => 'Contact Support';

  @override
  String get changePasswordResetSentTitle => 'Reset Link Sent';

  @override
  String changePasswordResetSentMessage(String email) {
    return 'We have sent a password reset link to your email address ($email). Please check your inbox and click the link to set your new password.';
  }

  @override
  String get changePasswordCloseButton => 'Close';

  @override
  String get changePasswordTitle => 'Change Password';

  @override
  String get changePasswordSubtitle =>
      'Enter your current password to verify your identity and send a reset link to your email.';

  @override
  String get changePasswordSlowServerError =>
      'The email service is taking longer than usual to start. Please try again in a moment.';

  @override
  String get changePasswordCurrentPasswordLabel => 'Current Password';

  @override
  String get changePasswordCurrentPasswordRequiredError =>
      'Please enter your current password';

  @override
  String get changeEmailDifferentRequiredError =>
      'New email must be different from current email';

  @override
  String get changeEmailSendingVerificationStatus =>
      'Sending verification email...';

  @override
  String get changeEmailVerificationSentTitle => 'Verification Email Sent';

  @override
  String get changeEmailVerificationSentMessage =>
      'A verification link has been sent to both your current email and new email. Please verify the change from both boxes to complete the update.';

  @override
  String get changeEmailTitle => 'Change Email';

  @override
  String changeEmailCurrentEmailLabel(String email) {
    return 'Your current email address is $email';
  }

  @override
  String get changeEmailNewLabel => 'New Email Address';

  @override
  String get changeEmailRequiredError => 'Please enter a new email';

  @override
  String get changeEmailInvalidError => 'Please enter a valid email address';

  @override
  String get changeEmailConfirmButton => 'Confirm Change';

  @override
  String get userProfileDetailTitle => 'Profile';

  @override
  String get userProfileDetailEditTooltip => 'Edit Profile';

  @override
  String changeAuthProviderCurrentLabel(String provider) {
    return 'Current: $provider';
  }

  @override
  String get changeAuthProviderUnknownProvider => 'Unknown';

  @override
  String get changeAuthProviderFooterNote =>
      '※ Changing your login method will update your authentication settings. You can switch back anytime.';

  @override
  String changeAccountCurrentLabel(String value) {
    return 'Current: $value';
  }

  @override
  String changeAccountButtonLabel(String provider) {
    return 'Choose a different $provider account';
  }

  @override
  String get courseSheetSaveButton => 'Save';

  @override
  String get courseNoAnnouncementsLabel => 'No announcements yet';

  @override
  String get coursePageTitle => 'Courses';

  @override
  String get coursePageBackToCoursesLabel => 'Courses';

  @override
  String get coursePageNewCourseButton => 'New Course';

  @override
  String coursePageLoadError(String error) {
    return 'Error: $error';
  }

  @override
  String get coursePageEmptyTitle => 'No courses yet';

  @override
  String get coursePageEmptySubtitle =>
      'Create your first course to get started';

  @override
  String get coursePageNoYearLabel => 'No Year';

  @override
  String get coursePageNoTermLabel => 'No Term';

  @override
  String get coursePageTopicMapTitle => 'Topic Map';

  @override
  String get coursePageTopicMapRecreatingLabel => 'Recreating…';

  @override
  String get coursePageTopicMapRecreateLabel => 'Recreate Topic Map';

  @override
  String get coursePageTopicMapOpenLabel => 'Open Topic Map';

  @override
  String get coursePageTopicMapNotGeneratedLabel => 'Not generated yet';

  @override
  String get coursePageTopicMapLockedLabel => 'Requires Lite plan';

  @override
  String get coursePageLecturesTitle => 'Lectures';

  @override
  String get coursePageNoLecturesYet => 'No lectures recorded yet';

  @override
  String get coursePageNewLectureButton => 'New Lecture';

  @override
  String get coursePageRecreateTopicMapDialogTitle => 'Recreate Topic Map?';

  @override
  String get coursePageRecreateTopicMapDialogMessage =>
      'Do you want to recreate the topic map? This repairs it after recent lecture changes and may take a few minutes.';

  @override
  String get coursePageRecreateConfirmButton => 'Recreate';

  @override
  String get coursePageRecreateErrorTitle => 'Could not recreate topic map';

  @override
  String get coursePageOkButton => 'OK';

  @override
  String get coursePageOfflineSnackbar =>
      'You\'re offline. Showing cached data.';

  @override
  String get courseCreateSheetEditTitle => 'Edit Course';

  @override
  String get courseCreateSheetNewTitle => 'Create Course';

  @override
  String get courseCreateSheetDesignPreviewLabel => 'Design Preview';

  @override
  String get courseCreateSheetPreviewTitlePlaceholder => 'New Course Title';

  @override
  String get courseCreateSheetPreviewSubtitle => 'Visual Representation';

  @override
  String get courseCreateSheetColorLabel => 'Course Color';

  @override
  String get courseCreateSheetIconLabel => 'Course Icon';

  @override
  String get courseCreateSheetYearLabel => 'Year';

  @override
  String get courseCreateSheetYearHint => 'e.g. 2026';

  @override
  String get courseCreateSheetTermLabel => 'Term';

  @override
  String get courseCreateSheetTermHint => 'e.g. Fall';

  @override
  String get courseCreateSheetTitleLabel => 'Course Title *';

  @override
  String get courseCreateSheetTitleHint =>
      'e.g. Introduction to Computer Science';

  @override
  String get courseCreateSheetMoreInfoLabel => 'More Info';

  @override
  String get courseCreateSheetCodeLabel => 'Course Code';

  @override
  String get courseCreateSheetCodeHint => 'e.g. CS101';

  @override
  String get courseCreateSheetProfessorLabel => 'Professor';

  @override
  String get courseCreateSheetProfessorHint => 'e.g. Dr. Smith';

  @override
  String get courseCreateSheetSchoolLabel => 'School';

  @override
  String get courseCreateSheetSchoolHint => 'e.g. UCLA';

  @override
  String get courseCreateSheetSubjectLabel => 'Subject';

  @override
  String get courseCreateSheetSubjectHint => 'e.g. Computer Science';

  @override
  String get courseCreateSheetSummaryLabel => 'Summary';

  @override
  String get courseCreateSheetSummaryHint => 'What is this course about?';

  @override
  String get courseCreateSheetTitleRequiredError => 'Course title is required';

  @override
  String get courseCreateSheetCustomColorDialogTitle => 'Custom Color';

  @override
  String get courseCreateSheetHueLabel => 'Hue';

  @override
  String get courseCreateSheetLightnessLabel => 'Lightness';

  @override
  String get courseCreateSheetHexLabel => 'Hex Color Code';

  @override
  String get courseCreateSheetCancelButton => 'Cancel';

  @override
  String get courseCreateSheetOkButton => 'OK';

  @override
  String get lectureEditSheetChangeCourseDialogTitle => 'Change Course?';

  @override
  String get lectureEditSheetChangeCourseDialogMessage =>
      'Changing the course of this lecture will modify Topic Map structures and might affect synchronization. Are you sure you want to proceed?';

  @override
  String get lectureEditSheetProceedButton => 'Proceed';

  @override
  String get lectureEditSheetTitle => 'Edit Lecture';

  @override
  String get lectureEditSheetCourseLabel => 'Course';

  @override
  String get lectureEditSheetNoCourseLabel => 'No Course (Unassigned)';

  @override
  String get lectureTileUnassignedCourse => 'Course unassigned';

  @override
  String get lectureEditSheetUnknownCourseFallback => 'Unknown Course';

  @override
  String get lectureEditSheetDateTimeLabel => 'Lecture Date & Time';

  @override
  String get lectureEditSheetTitleFieldLabel => 'Title';

  @override
  String lectureEditSheetTitleFieldDefaultSuffix(String title) {
    return '$title (Default)';
  }

  @override
  String get announcementEditSheetTitleRequiredError =>
      'Title cannot be empty.';

  @override
  String get announcementEditSheetTitle => 'Edit Announcement';

  @override
  String get announcementEditSheetTypeLabel => 'Type';

  @override
  String get announcementEditSheetTitleFieldLabel => 'Title';

  @override
  String get announcementEditSheetTitleFieldHint => 'Announcement title';

  @override
  String get announcementEditSheetDescriptionFieldLabel => 'Description';

  @override
  String get announcementEditSheetDescriptionFieldHint =>
      'Additional details (optional)';

  @override
  String get announcementEditSheetTypeTodo => 'Todo';

  @override
  String get announcementEditSheetTypeEvent => 'Event';

  @override
  String get announcementEditSheetTypeHint => 'Hint';

  @override
  String get announcementEditSheetTypeInfo => 'Info';

  @override
  String get courseDetailsSheetCreatedLabel => 'Created';

  @override
  String get audioPlayerBarTopicIndexTitle => 'Topic Index';

  @override
  String audioPlayerBarTopicLabel(int index) {
    return 'Topic $index';
  }

  @override
  String get audioPlayerBarDownloadingMessage =>
      'Downloading audio from storage…';

  @override
  String audioPlayerBarLoadErrorMessage(String error) {
    return 'Failed to load audio: $error';
  }

  @override
  String get audioPlayerBarPreparingMessage => 'Preparing audio player…';

  @override
  String get audioPlayerBarPreviousTopicTooltip =>
      'Previous Topic / Restart Topic';

  @override
  String get audioPlayerBarRewindTooltip => 'Rewind 10s';

  @override
  String get audioPlayerBarForwardTooltip => 'Forward 10s';

  @override
  String get audioPlayerBarNextTopicTooltip => 'Next Topic';

  @override
  String get audioPlayerBarTopicIndexMenuTooltip => 'Topic Index Menu';

  @override
  String announcementTranscriptModalErrorPrefix(String error) {
    return 'Error: $error';
  }

  @override
  String get announcementTranscriptModalLectureNotFound => 'Lecture not found';

  @override
  String get announcementTranscriptModalAutoScrollOnTooltip =>
      'Auto-scroll Mode (5s Resume)';

  @override
  String get announcementTranscriptModalAutoScrollOffTooltip =>
      'Auto-scroll Disabled (OFF)';

  @override
  String get announcementTranscriptModalOfflineMessage =>
      'You\'re offline. Transcript will load once you\'re back online.';

  @override
  String announcementTranscriptModalUnavailableError(String error) {
    return 'Transcript unavailable: $error';
  }

  @override
  String get announcementTranscriptModalGeneratingMessage =>
      'Transcript is being generated…';

  @override
  String announcementTranscriptModalTopicLabel(int index) {
    return 'Topic $index';
  }

  @override
  String get announcementTranscriptModalLectureFallbackTitle => 'Lecture';

  @override
  String get announcementTranscriptModalOfflineErrorShort => 'You\'re offline';

  @override
  String transcriptPageLectureLoadError(String error) {
    return 'Error loading lecture: $error';
  }

  @override
  String get transcriptPageLectureNotFound => 'Lecture not found';

  @override
  String get transcriptPageTitle => 'Transcript & Audio';

  @override
  String get transcriptPageAutoScrollOnTooltip =>
      'Auto-scroll Mode (5s Resume)';

  @override
  String get transcriptPageAutoScrollOffTooltip => 'Auto-scroll Disabled (OFF)';

  @override
  String get transcriptPageOfflineMessage =>
      'You\'re offline. Transcript will load once you\'re back online.';

  @override
  String transcriptPageUnavailableError(String error) {
    return 'Transcript unavailable: $error';
  }

  @override
  String get transcriptPageGeneratingMessage => 'No transcript available.';

  @override
  String transcriptPageTopicLabel(int index) {
    return 'Topic $index';
  }

  @override
  String get transcriptPageOfflineErrorShort => 'You\'re offline';

  @override
  String get cardSelectionToolbarHighlightLabel => 'Highlight';

  @override
  String get cardSelectionToolbarNoteLabel => 'Note';

  @override
  String get cardSelectionToolbarCopyLabel => 'Copy';

  @override
  String get cardSelectionToolbarSourceLabel => 'Source';

  @override
  String get cardSelectionToolbarAskLabel => 'Ask AI';

  @override
  String get cardSelectionToolbarLikeLabel => 'Like';

  @override
  String get cardSelectionToolbarDislikeLabel => 'Dislike';

  @override
  String get cardSelectionToolbarSaveLabel => 'Save';

  @override
  String get noteToolbarHintText => 'Add a note...';

  @override
  String get cardSelectionToolbarSourceNotFoundMessage =>
      'No source found for the selection.';

  @override
  String get cardSelectionToolbarCopiedToClipboardMessage =>
      'Copied to clipboard';

  @override
  String get reviewCardsViewerNoCardsYet => 'No review cards yet';

  @override
  String get reviewCardsViewerRetryImageTooltip => 'Retry image download';

  @override
  String get reviewCardsViewerViewListTooltip => 'View List';

  @override
  String reviewCardsViewerPageCounter(int current, int total) {
    return '$current / $total';
  }

  @override
  String get reviewCardsViewerListSheetTitle => 'Review Cards List';

  @override
  String get reviewCardsViewerNavigationHint =>
      'Tap left / right  •  Swipe to flip';

  @override
  String get reviewCardTypeHook => 'Hook';

  @override
  String get reviewCardTypeCoreWhy => 'Core Why';

  @override
  String get reviewCardTypeGotcha => 'Gotcha';

  @override
  String get reviewCardTypeNextAction => 'Next Action';

  @override
  String get aiDisclaimerText =>
      '* AI-generated content may contain inaccuracies';

  @override
  String get changeAvatarSheetTitle => 'Change Avatar';

  @override
  String get changeAvatarSelectFromLibrary => 'Select from Library';

  @override
  String get changeAvatarTabIcons => 'Icons';

  @override
  String get changeAvatarTabBackgrounds => 'Backgrounds';

  @override
  String get changeAvatarInitialsLabel => 'Initials';

  @override
  String get changeAvatarBgStyleVivid => 'Vivid';

  @override
  String get changeAvatarBgStylePastel => 'Pastel';

  @override
  String get changeAvatarBgStyleDark => 'Dark';

  @override
  String get changeAvatarSave => 'Save';

  @override
  String get changeAvatarRestoreSocialAccount => 'Restore Social Account Photo';

  @override
  String get changeAvatarSavedSuccess => 'Avatar updated successfully';

  @override
  String get changeAvatarUploading => 'Uploading image...';

  @override
  String get reviewCardsDashboardGeneratingMessage =>
      'Review cards are being generated…';

  @override
  String get reviewCardsDashboardTitle => 'Review Cards';

  @override
  String get deepNotesListTitle => 'Deep Notes';

  @override
  String get deepNotesDetailNoNotesAvailable => 'No notes available';

  @override
  String get deepNotesDetailViewListTooltip => 'View List';

  @override
  String deepNotesDetailPageCounter(int current, int total) {
    return '$current / $total';
  }

  @override
  String get deepNotesDetailListSheetTitle => 'Deep Notes List';

  @override
  String get deepNotesDetailPullPrevHint => 'Pull or tap to previous note';

  @override
  String get deepNotesDetailPullNextHint => 'Pull or tap to next note';

  @override
  String get deepNotesDetailContentGeneratingPlaceholder =>
      'Deep notes for this topic are still being generated…';

  @override
  String get deepNotesListGeneratingMessage =>
      'Deep notes are being generated…';

  @override
  String get deepNotesLockedDialogTitle => 'Deep Notes not generated';

  @override
  String get deepNotesLockedDialogMessage =>
      'Deep Notes were not generated for this lecture. Upgrade to Lite or above to automatically generate notes for all topics in future lectures.';

  @override
  String get deepNotesLockedCaption => 'Not generated · Free plan';

  @override
  String get deepNotesTutorialNotice =>
      '※ Full Deep Notes requires Lite plan or above (unlocked for tutorial)';

  @override
  String get deepNotesSkippedPlanLimitTitle => 'Analyzed under Free Plan';

  @override
  String get deepNotesSkippedPlanLimitDescription =>
      'Analyzed on the Free plan, so Deep Notes were only generated for the first topic.';

  @override
  String get deepNotesSkippedPlanLimitCaption =>
      'Analyzed on Free plan (No Deep Notes)';

  @override
  String get deepNotesSkippedTopicNotice =>
      'Deep Notes for this topic were not generated because this lecture was analyzed under the Free plan.';

  @override
  String get termSheetLabel => 'Lecture keyword';

  @override
  String get keywordsLockedDialogTitle => 'Keywords not generated';

  @override
  String get keywordsLockedDialogMessage =>
      'Keywords were not extracted for this lecture. Upgrade to Core or above to automatically extract keywords in future lectures.';

  @override
  String get announcementsLockedDialogTitle => 'Announcements not generated';

  @override
  String get announcementsLockedDialogMessage =>
      'Announcements were not extracted for this lecture. Upgrade to Core or above to automatically extract announcements in future lectures.';

  @override
  String get topicMapLockedDialogTitle => 'Topic Map not generated';

  @override
  String get topicMapLockedDialogMessage =>
      'A Topic Map has not been built for this course. Upgrade to Lite or above to automatically build Topic Maps in future lectures.';

  @override
  String get transcriptLockedDialogTitle => 'Transcript & Audio requires Core';

  @override
  String get transcriptLockedDialogMessage =>
      'Viewing transcripts and listening to audio is exclusive to the Core plan. Upgrade to access them immediately, including for this lecture.';

  @override
  String get announcementsSheetLockedBanner =>
      'Announcement extraction is exclusive to the Core plan. Upgrade to automatically extract them in future lectures.';

  @override
  String get homeOfflineSnackBarMessage =>
      'You\'re offline. Showing cached data.';

  @override
  String get initialSyncErrorTitle =>
      'Couldn\'t finish setting up your account';

  @override
  String get initialSyncErrorMessage =>
      'We couldn\'t reach the server to load your data. Please check your internet connection and try again.';

  @override
  String get initialSyncErrorRetryButton => 'Try Again';

  @override
  String get initialSyncErrorRetrying => 'Retrying…';

  @override
  String get homeRecordLectureButton => 'Record Lecture';

  @override
  String get homeAnnouncementsSheetTitle => 'Announcements';

  @override
  String get homeAnnouncementsEmptyMessage =>
      'No announcements — you\'re all caught up!';

  @override
  String homeAnnouncementsSheetLoadError(String error) {
    return 'Error: $error';
  }

  @override
  String get homeEmptyAnnouncementMessage1 => 'Keep exploring the universe!';

  @override
  String get homeEmptyAnnouncementMessage2 =>
      'Every star started as stardust. Keep going.';

  @override
  String get homeEmptyAnnouncementMessage3 =>
      'Your galaxy is quiet for now — the next lecture will light it up.';

  @override
  String get homeEmptyAnnouncementMessage4 =>
      'No news is good news. Time to learn something new?';

  @override
  String get homeEmptyAnnouncementMessage5 =>
      'The universe is patient. So can you be.';

  @override
  String get homeCoursesSectionTitle => 'Courses';

  @override
  String get homeRecentLecturesSectionTitle => 'RECENT LECTURES';

  @override
  String get funFactsUntitledLecture => 'Untitled Lecture';

  @override
  String get funFactsUnknownLecture => 'Unknown Lecture';

  @override
  String funFactsUpdateReactionFailed(String error) {
    return 'Failed to update reaction: $error';
  }

  @override
  String get funFactsDefaultCardTitle => 'We are made of star-stuff';

  @override
  String get funFactsDefaultCardBody =>
      'You are made of star-stuff ✨ The carbon, oxygen, and iron in your body were forged in exploding stars billions of years ago. The history of the cosmos lives inside you.';

  @override
  String get funFactsDefaultCardFooter => 'Cosmic Origin · Carl Sagan';

  @override
  String get makeProfileBioEmptyError =>
      'Tell us a little about yourself first';

  @override
  String get makeProfileSheetTitle => 'Make Your Profile';

  @override
  String get makeProfileSheetSubtitle =>
      'This helps leFture personalize your fun facts and study material.';

  @override
  String get makeProfileChangeAvatarComingSoon => 'Change Avatar (Coming Soon)';

  @override
  String get makeProfileUsernameHint => 'e.g. Shogo';

  @override
  String get makeProfileAboutYouLabel => 'About You *';

  @override
  String get makeProfileAboutYouHint =>
      'Who are you, what do you study, how do you like to learn?';

  @override
  String get makeProfileInterestsLabel => 'Interests';

  @override
  String get makeProfileInterestsHint => 'e.g. astronomy, guitar, history';

  @override
  String get makeProfileFutureDreamsLabel => 'Future Dreams';

  @override
  String get makeProfileFutureDreamsHint => 'What are you working toward?';

  @override
  String get makeProfileSaveButton => 'Save Profile';

  @override
  String get courseIconCategorySchool => 'School';

  @override
  String get courseIconCategoryHumanityLang => 'Humanity & Lang';

  @override
  String get courseIconCategorySocietyLaw => 'Society & Law';

  @override
  String get courseIconCategoryScienceSpace => 'Science & Space';

  @override
  String get courseIconCategoryTechBuild => 'Tech & Build';

  @override
  String get courseIconCategoryAgriMarine => 'Agri & Marine';

  @override
  String get courseIconCategoryMedical => 'Medical';

  @override
  String get courseIconCategorySportsHealth => 'Sports & Health';

  @override
  String get courseIconCategoryArtTravel => 'Art & Travel';

  @override
  String contactFailedToPickFile(String error) {
    return 'Failed to pick file: $error';
  }

  @override
  String get contactAuthError => 'Authentication error. Please sign in again.';

  @override
  String get contactConnecting => 'Connecting to support service...';

  @override
  String get contactSlowService =>
      'The support service is taking longer than usual to start. Please try again in a moment, or email us directly at support@lefture.com.';

  @override
  String get contactSending => 'Sending inquiry...';

  @override
  String get contactPreparingUpload => 'Preparing file upload...';

  @override
  String get contactUploadingAttachment => 'Uploading attachment...';

  @override
  String get contactCompressingAttachment => 'Compressing image...';

  @override
  String get contactSubmittingTicket => 'Submitting support ticket...';

  @override
  String get contactTimeoutError =>
      'Connection timed out. Please check your network and try again, or email us at support@lefture.com.';

  @override
  String contactSubmissionError(String error) {
    return 'Submission failed: $error. You can also email us at support@lefture.com.';
  }

  @override
  String get contactTitleSent => 'Sent';

  @override
  String get contactTitle => 'Contact Us';

  @override
  String get contactHelpTitle => 'How can we help you?';

  @override
  String get contactHelpSubtitle =>
      'Please choose a category and specify your question or bug report below. We will reply to your email shortly.';

  @override
  String get contactCategoryLabel => 'Category';

  @override
  String get contactCategoryBug => 'Bug Report';

  @override
  String get contactCategoryFeedback => 'Request / Feedback';

  @override
  String get contactCategoryAccount => 'Account / Login';

  @override
  String get contactCategoryOther => 'Other';

  @override
  String get contactMessageDetailsLabel => 'Message Details';

  @override
  String get contactMessageRequired => 'Please enter your message details';

  @override
  String get contactAttachmentLabel => 'Attachment (Optional)';

  @override
  String get contactUploadButton => 'Upload Screenshot or File';

  @override
  String get contactSubmitButton => 'Send Inquiry';

  @override
  String get contactSuccessTitle => 'Inquiry Sent';

  @override
  String get contactSuccessDescription =>
      'Your inquiry has been successfully sent. A confirmation email has been sent to your inbox. We will review your message and reply via email.';

  @override
  String get contactTicketCodeLabel => 'Ticket Code';

  @override
  String get contactBackToSettingsButton => 'Back to Settings';

  @override
  String get appErrorDialogGuidance =>
      'Please wait a moment and try again. If the issue persists, please take a screenshot of this screen and contact us via Contact Us.';

  @override
  String get appErrorDialogTechnicalDetails => 'Technical Details:';

  @override
  String get appErrorDialogContactSupport => 'Contact Support';

  @override
  String get appErrorDialogClose => 'Close';

  @override
  String get appErrorBoxGuidance =>
      'Please wait a moment and try again. If the issue persists, please take a screenshot and contact support.';

  @override
  String get offlineBannerMessage => 'You\'re offline';

  @override
  String get recordingMiniPlayerRecording => 'Recording...';

  @override
  String get recordingMiniPlayerPaused => 'Recording Paused';

  @override
  String get courseDeleteDialogTitle => 'Delete Course?';

  @override
  String courseDeleteDialogMessage(String title) {
    return 'Are you sure you want to delete \"$title\"? All lectures inside this course, and everything generated from them, will be deleted too.';
  }

  @override
  String get lectureDeleteDialogTitle => 'Delete Lecture?';

  @override
  String lectureDeleteDialogMessage(String title) {
    return 'Are you sure you want to delete \"$title\"? This action will remove the lecture and all its generated contents.';
  }

  @override
  String get announcementDeleteDialogTitle => 'Delete Announcement?';

  @override
  String announcementDeleteDialogMessage(String title) {
    return 'Are you sure you want to delete \"$title\"?';
  }

  @override
  String get spaceshipAnnouncementGotIt => 'Got It';

  @override
  String get authOrDivider => 'or';

  @override
  String get commonEditButton => 'Edit';

  @override
  String get commonDeleteButton => 'Delete';

  @override
  String get legalDocumentLoadErrorTitle => 'Couldn\'t load this document';

  @override
  String get legalDocumentLoadErrorSubtitle =>
      'Check your connection and try again.';

  @override
  String get commonRetryButton => 'Retry';

  @override
  String legalDocumentEffectiveDate(String date) {
    return 'Effective Date: $date';
  }

  @override
  String get broadSelectionSheetTitle => 'Select Transcript Section';

  @override
  String get broadSelectionSheetDescription =>
      'Multiple sections are included in your selection. Select which section you would like to view:';

  @override
  String get introBackButton => 'Back';

  @override
  String get introLanguageButton => 'Language';

  @override
  String get introNextButton => 'Next';

  @override
  String get introHeroEyebrow => 'Welcome to leFture';

  @override
  String get introHeroTitleLine1 => 'Record your lectures,';

  @override
  String get introHeroTitleLine2 => 'for your futures.';

  @override
  String get introHeroSubtitle => 'Dull lectures are now your entertainment.';

  @override
  String get introHeroStageLabel => 'recording → your universe';

  @override
  String get introMagicEyebrow => 'Three kinds of magic waiting for you';

  @override
  String get introMagicHeadline =>
      'Just hit record.\nWe’ll build your playground.';

  @override
  String get introMagicCard1Tag => 'Review Cards';

  @override
  String get introMagicCard1Title => 'Right after class, review made easy';

  @override
  String get introMagicCard1Desc =>
      'The moment you stop recording, key points are already distilled into cards.';

  @override
  String get introMagicCard2Tag => 'Deep Notes';

  @override
  String get introMagicCard2Title => 'Detailed notes, complete understanding';

  @override
  String get introMagicCard2Desc =>
      'Missed something? No worries — thorough notes have you covered.';

  @override
  String get introMagicCard3Tag => 'Fun Facts';

  @override
  String get introMagicCard3Title =>
      'Fun facts that hit your curiosity dead-on';

  @override
  String get introMagicCard3Desc =>
      'Delivered to spark exactly the kind of ‘huh, neat!’ you love.';

  @override
  String get introCtaLead =>
      'Learning excitement\nlike you\'ve never felt before.';

  @override
  String get introCtaSub => 'Start today\nto truly enjoy every single lecture.';

  @override
  String get introCtaButton => 'Get started with leFture';

  @override
  String get dateToday => 'Today';

  @override
  String get dateYesterday => 'Yesterday';

  @override
  String get onboardingBackButton => 'Back';

  @override
  String get onboardingSkipButton => 'Skip';

  @override
  String get onboardingNextButton => 'Next';

  @override
  String get onboardingContinueButton => 'Continue';

  @override
  String get onboardingGetStartedButton => 'Get started';

  @override
  String get onboardingIntroEyebrow => 'Welcome';

  @override
  String get onboardingIntroTitle => 'Let\'s set up your leFture';

  @override
  String get onboardingIntroSubtitle =>
      'A few quick steps and you\'ll be ready to record your first lecture.';

  @override
  String get onboardingIntroHint => 'Takes about 2 minutes';

  @override
  String get onboardingIntroStep1Title => 'Language';

  @override
  String get onboardingIntroStep1Desc =>
      'Choose your display and recording language';

  @override
  String get onboardingIntroStep2Title => 'Profile';

  @override
  String get onboardingIntroStep2Desc =>
      'Tell us your major, interests, and goals';

  @override
  String get onboardingIntroStep3Title => 'Permissions';

  @override
  String get onboardingIntroStep3Desc => 'Allow recording and notifications';

  @override
  String get onboardingIntroStep4Title => 'Plan';

  @override
  String get onboardingIntroStep4Desc => 'Pick the plan that fits you';

  @override
  String get onboardingLanguageEyebrow => 'Language';

  @override
  String get onboardingLanguageTitle => 'Set your languages';

  @override
  String get onboardingLanguageSubtitle =>
      'Choose the language leFture shows, and the language you\'ll be recording in.';

  @override
  String get onboardingLanguageDisplayLabel => 'Display Language';

  @override
  String get onboardingLanguageDisplayDesc =>
      'Language for the app UI and generated content';

  @override
  String get onboardingLanguageRecordingLabel => 'Recording Language';

  @override
  String get onboardingLanguageRecordingDesc =>
      'Language of the lectures you record';

  @override
  String get onboardingLanguageFooterNote =>
      'You can change these anytime later from Settings in your Account page.';

  @override
  String get onboardingPermissionsEyebrow => 'Permissions';

  @override
  String get onboardingPermissionsTitle => 'leFture needs a few permissions';

  @override
  String get onboardingPermissionsSubtitle =>
      'leFture needs these to record safely in the background.';

  @override
  String get onboardingPermissionsMicTitle => 'Microphone';

  @override
  String get onboardingPermissionsMicSubtitle =>
      'So leFture can hear your lecture and transcribe it live.';

  @override
  String get onboardingPermissionsNotifTitle => 'Notifications';

  @override
  String get onboardingPermissionsNotifSubtitle =>
      'So we can let you know as soon as your lecture analysis is ready.';

  @override
  String get onboardingPermissionsBackgroundTitle =>
      'Run reliably in the background';

  @override
  String get onboardingPermissionsBackgroundSubtitle =>
      'Some phones stop recording apps running in the background unless this is allowed.';

  @override
  String get onboardingPermissionsNotGrantedLabel => 'Tap to allow';

  @override
  String get onboardingPermissionsOpenSettingsLabel => 'Open Settings';

  @override
  String get onboardingPermissionsMicDialogTitle =>
      'Microphone access is required';

  @override
  String get onboardingPermissionsMicDialogMessage =>
      'leFture can\'t record, transcribe, or generate study materials without microphone access. On the next screen, please respond to the permission request.';

  @override
  String get onboardingPermissionsMicDialogContinue => 'Continue';

  @override
  String get recordingMicSettingsDialogTitle => 'Microphone access is off';

  @override
  String get recordingMicSettingsDialogMessage =>
      'leFture can\'t record without microphone access. Turn it on in Settings to start recording.';

  @override
  String get recordingMicSettingsDialogLater => 'Later';

  @override
  String get recordingMicSettingsDialogOpenSettings => 'Open Settings';

  @override
  String get onboardingPermissionsRequiredDialogTitle =>
      'Background permission needed';

  @override
  String get onboardingPermissionsRequiredDialogMessage =>
      'leFture needs this to keep recording once the app moves to the background. Please allow it to continue.';

  @override
  String get onboardingPermissionsRequiredDialogButton => 'Got it';

  @override
  String get onboardingPermissionsAllGranted => 'All permissions granted';

  @override
  String get onboardingPermissionsRequesting => 'Requesting permissions...';

  @override
  String get onboardingPermissionsAllowAll => 'Allow All Permissions';

  @override
  String get onboardingProfileEyebrow => 'Profile';

  @override
  String get onboardingProfileTitle => 'Tell us about yourself';

  @override
  String get onboardingProfileSubtitle =>
      'leFture tailors your lecture notes and fun facts based on who you are.';

  @override
  String onboardingProfileStepCounter(int current, int total) {
    return 'Profile · $current of $total';
  }

  @override
  String get onboardingProfileInterestsTitle => 'What are you into?';

  @override
  String get onboardingProfileInterestsSubtitle =>
      'Helps leFture tailor your fun facts and examples.';

  @override
  String get onboardingProfileDreamsTitle => 'Where are you headed?';

  @override
  String get onboardingProfileDreamsSubtitle =>
      'Long-term goals, a dream career, anything you\'re working toward.';

  @override
  String get onboardingProfileBioTitle => 'Anything else that\'s you?';

  @override
  String get onboardingProfileBioSubtitle =>
      'Your personality, values, or what you\'re grinding on right now.';

  @override
  String get onboardingProfileBioRequiredNote =>
      'Required — this is what makes your content actually personal.';

  @override
  String get onboardingPlanEyebrow => 'Plan';

  @override
  String get onboardingPlanTitle => 'Choose your plan';

  @override
  String get onboardingPlanSubtitle =>
      'Pick the plan that fits your study pace. You can change it anytime.';

  @override
  String get onboardingDoneTitle => 'You\'re all set';

  @override
  String get onboardingDoneSubtitle =>
      'Let\'s create a course and record your first lecture!';

  @override
  String get pipelineTaskTranscribeMaster => 'Transcribing audio';

  @override
  String get pipelineTaskCheckAndAssemble => 'Preparing transcript';

  @override
  String get pipelineTaskCoreExtraction => 'Extracting key topics';

  @override
  String get pipelineTaskRoleClassification => 'Classifying speaker roles';

  @override
  String get pipelineTaskAnnouncementGeneration => 'Finding announcements';

  @override
  String get pipelineTaskTopicMapping => 'Mapping topics';

  @override
  String get pipelineTaskReviewCardGeneration => 'Generating review cards';

  @override
  String get pipelineTaskImagePromptGeneration => 'Designing topic art';

  @override
  String get pipelineTaskImageRendering => 'Rendering topic arts';

  @override
  String get pipelineTaskFunFactBrainstorming => 'Brainstorming fun facts';

  @override
  String get pipelineTaskFunFactSearch => 'Searching fun facts';

  @override
  String get pipelineTaskFunFactsGeneration => 'Writing fun facts';

  @override
  String get pipelineTaskDetailContentsGeneration => 'Writing deep notes';

  @override
  String get pipelineTaskFigureGeneration => 'Generating diagrams';

  @override
  String get pipelineTaskFinalizeJob => 'Finalizing';

  @override
  String get homeTutorialCalloutMessage =>
      'Check out this lecture about the app!';

  @override
  String get lectureViewerTutorialReviewCardsCallout =>
      'Check out the Review Cards!';

  @override
  String get editKeywordDialogTitle => 'Edit Keyword';

  @override
  String get editKeywordTermLabel => 'Term';

  @override
  String get editKeywordTermHint => 'Enter term...';

  @override
  String get editKeywordDefinitionLabel => 'Definition / Notes';

  @override
  String get editKeywordDefinitionHint => 'Enter definition or notes...';

  @override
  String get editKeywordSaveButton => 'Save';

  @override
  String get editKeywordCancelButton => 'Cancel';

  @override
  String get appGateMaintenanceTitle => 'Under Maintenance';

  @override
  String get appGateMaintenanceDefaultMessage =>
      'We\'re currently performing server maintenance. Please try again in a little while.';

  @override
  String get appGateContinueButton => 'Continue';

  @override
  String get appGatePartialFeaturesUnavailableDisclaimer =>
      'Some features may be unavailable';

  @override
  String get appGateUpdateTitle => 'Update Required';

  @override
  String get appGateUpdateDefaultMessage =>
      'You\'re using an older version of the app. Some features may not work correctly. Please update to the latest version.';

  @override
  String get appGateUpdateButton => 'Update Now';

  @override
  String get appGateUpdateLaterButton => 'Later';

  @override
  String get appGateOpenStoreFailedSnackbar =>
      'Couldn\'t open the App Store. Please update from the App Store app directly.';

  @override
  String get maintenanceBannerMessage =>
      'Under maintenance — some features unavailable';

  @override
  String get signOutConfirmTitle => 'Sign out?';

  @override
  String get signOutConfirmMessage =>
      'You\'ll need to sign in again to use the app.';

  @override
  String get signOutConfirmButton => 'Sign Out';

  @override
  String get signOutConfirmCancelButton => 'Cancel';

  @override
  String get signOutBlockedByRecordingTitle => 'Recording in progress';

  @override
  String get signOutBlockedByRecordingMessage =>
      'Please stop and save the current recording before signing out.';

  @override
  String get signOutBlockedByRecordingConfirmButton => 'OK';

  @override
  String get signOutSyncingMessage => 'Sending your unsynced changes…';

  @override
  String get signOutPendingTitle => 'Unsynced data will be deleted';

  @override
  String get signOutPendingIntro =>
      'Signing out deletes this account\'s data from this device. The following could not be sent to the server yet:';

  @override
  String signOutPendingChangesLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unsynced changes',
      one: '$count unsynced change',
    );
    return '$_temp0';
  }

  @override
  String signOutPendingRecordingsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count recordings whose audio has not finished uploading. The audio exists only on this device and cannot be recovered.',
      one:
          '$count recording whose audio has not finished uploading. The audio exists only on this device and cannot be recovered.',
    );
    return '$_temp0';
  }

  @override
  String get signOutOfflineTitle => 'Sign out while offline?';

  @override
  String get signOutOfflineLine =>
      'You\'re offline, so nothing can be synced right now, and you won\'t be able to sign back in until you have a connection again.';

  @override
  String get signOutDiscardConfirmButton => 'Delete and sign out';

  @override
  String get signOutStayCancelButton => 'Stay signed in';

  @override
  String get signInUserNotFoundMessage =>
      'Account not found. Please register from the sign-up page with a username.';

  @override
  String get creditRateModalTitle => 'Credit Usage Guide';

  @override
  String get creditRateModalDescription =>
      'Credits consumed depend on the duration of your recorded audio.';

  @override
  String get creditRateTableDurationHeader => 'Duration';

  @override
  String get creditRateTableCreditsHeader => 'Credits';

  @override
  String get creditRateRow1Duration => 'Under 30 min';

  @override
  String get creditRateRow2Duration => '30 min – 1.5 hours';

  @override
  String get creditRateRow3Duration => '1.5 – 2.5 hours';

  @override
  String get creditRateRow4Duration => '2.5 – 3.5 hours';

  @override
  String creditRateRowCredits(int count) {
    return '$count credits';
  }

  @override
  String get creditRateMaxDurationNotice =>
      '※ Maximum recording duration is 3.5 hours. Recordings longer than 3.5 hours cannot be processed.';

  @override
  String get creditRateModalCloseButton => 'Close';

  @override
  String get creditRateModalBuyCreditsButton => 'Buy Credits';

  @override
  String get creditRateModalBuyCreditsButtonAndroid => 'View Credit Options';

  @override
  String get accountSuspendedTitle => 'Account Suspended';

  @override
  String get accountSuspendedBody =>
      'This account has been suspended due to a violation of our Terms of Service. You can still view your existing lectures and notes, but recording, analysis, credit purchases, and plan changes are unavailable. If you believe this is a mistake, please contact support.';

  @override
  String get accountSuspendedContactButton => 'Contact Support';

  @override
  String get accountSuspendedPlansNotice =>
      'Your account is suspended. You can cancel your subscription here, but other plan changes are unavailable.';

  @override
  String get plansSuspendedButton => 'Unavailable While Suspended';

  @override
  String get snagTitle => 'That\'s on us — not you.';

  @override
  String snagBody(String action) {
    return 'Something broke on our side while $action. Our developer has already been notified automatically and is on it. Try again in a few minutes.';
  }

  @override
  String get snagBodyNoAction =>
      'Something broke on our side. Our developer has already been notified automatically and is on it. Try again in a few minutes.';

  @override
  String get snagNothingLost => 'Nothing was lost.';

  @override
  String snagReported(String time) {
    return 'Reported · $time';
  }

  @override
  String get snagReportQueued => 'Will report when you\'re back online';

  @override
  String get snagEscape => 'Can\'t wait? Contact us with this code.';

  @override
  String get snagContactButton => 'Contact us';

  @override
  String get snagRetryButton => 'Try again';

  @override
  String snagShort(String action) {
    return '$action didn\'t work — our side, not yours. We\'ve been notified.';
  }

  @override
  String snagTechnicalDetails(String code) {
    return 'Technical details · $code';
  }

  @override
  String get snagCopyReport => 'Copy report';

  @override
  String get errOffline =>
      'No internet connection. Please check your network and try again.';

  @override
  String get errTimeout =>
      'The server is taking longer than usual to respond. Please try again in a moment.';

  @override
  String get errSessionExpired =>
      'Your session has expired. Please sign in again.';

  @override
  String get errInvalidCredentials => 'Incorrect email address or password.';

  @override
  String get errEmailNotConfirmed =>
      'Please verify your email address before signing in.';

  @override
  String get errEmailAlreadyRegistered =>
      'An account with this email address already exists.';

  @override
  String get errWeakPassword => 'Password must be at least 6 characters long.';

  @override
  String get errInvalidEmail => 'Please enter a valid email address.';

  @override
  String get errMissingEmail => 'Please enter your email address.';

  @override
  String get errMissingPassword => 'Please enter a password.';

  @override
  String get errRateLimited =>
      'Too many requests. Please wait a few minutes before trying again.';

  @override
  String get errSamePassword =>
      'Your new password must be different from your old password.';

  @override
  String get errSameEmail =>
      'Your new email must be different from your current email.';

  @override
  String get errAccountSuspended => 'This account has been suspended.';

  @override
  String get aiChatNewConversation => 'New chat';

  @override
  String get aiChatHistory => 'Conversations';

  @override
  String get aiChatInputPlaceholder => 'Ask anything…';

  @override
  String get aiChatInputPlaceholderFollowUp => 'Ask a follow-up…';

  @override
  String get aiChatSend => 'Send';

  @override
  String get aiChatJumpToBottom => 'Jump to latest message';

  @override
  String get aiChatStageThinking => 'Thinking...';

  @override
  String get aiChatStageSearching => 'Searching your lecture notes…';

  @override
  String get aiChatStageSearchingWeb => 'Searching the web…';

  @override
  String get aiChatStageSearchingChats => 'Looking through past chats…';

  @override
  String aiChatStageSearchingWebWithQuery(String query) {
    return 'Searching the web for \"$query\"…';
  }

  @override
  String aiChatStageSearchingNotesWithQuery(String query) {
    return 'Searching lecture notes for \"$query\"…';
  }

  @override
  String aiChatStageSearchingTranscriptWithQuery(String query) {
    return 'Searching lecture transcript for \"$query\"…';
  }

  @override
  String aiChatStageSearchingChatsWithQuery(String query) {
    return 'Looking through past chats for \"$query\"…';
  }

  @override
  String get aiChatStageReadingTranscript => 'Checking lecture transcript…';

  @override
  String get aiChatStageReadingNotes => 'Checking lecture materials…';

  @override
  String get aiChatStageReasoning => 'Thinking it through…';

  @override
  String get aiChatStageWriting => 'Writing…';

  @override
  String get aiChatStageIndexingAttachments =>
      'Finalizing document indexing. Please wait a moment…';

  @override
  String get aiChatStageOrganizingMaterials => 'Organizing relevant materials…';

  @override
  String get aiChatReconnecting =>
      'Connection lost. Waiting for the reply to finish…';

  @override
  String aiChatCreditsUsed(String credits) {
    return '$credits credits';
  }

  @override
  String get codeBlockCopy => 'Copy code';

  @override
  String get codeBlockCopied => 'Code copied';

  @override
  String get aiChatActionCopy => 'Copy';

  @override
  String get aiChatActionCopied => 'Copied';

  @override
  String get aiChatActionMore => 'More';

  @override
  String get aiChatActionDetails => 'Reply details';

  @override
  String get aiChatDetailSentAt => 'Sent';

  @override
  String get aiChatDetailCredits => 'Credits used';

  @override
  String get aiChatDetailNoCharge => 'None';

  @override
  String get aiChatDetailSources => 'Sources used';

  @override
  String aiChatDetailSourcesCount(String count) {
    return '$count';
  }

  @override
  String get aiChatDetailStars => 'Stars created';

  @override
  String aiChatDetailStarsCount(String count) {
    return '$count';
  }

  @override
  String get aiChatShowMore => 'Show more';

  @override
  String get aiChatShowLess => 'Show less';

  @override
  String get aiChatActionEdit => 'Edit';

  @override
  String get aiChatActionRegenerate => 'Regenerate';

  @override
  String aiChatEditing(String turns) {
    return 'Editing this message — the $turns exchange(s) after it will be deleted';
  }

  @override
  String aiChatEditingWithAttachments(String turns, String count) {
    return 'Editing this message — the $turns exchange(s) after it and $count attached material(s) will be deleted';
  }

  @override
  String get aiChatEditingLast => 'Editing this message';

  @override
  String get aiChatEditCancel => 'Stop editing';

  @override
  String get aiChatEditConfirmTitle => 'Send this edit?';

  @override
  String aiChatEditConfirmBody(String turns, String titles) {
    return 'The $turns exchange(s) after this message will be deleted, along with the materials attached in them: $titles. Credits already used are not refunded.';
  }

  @override
  String get aiChatEditConfirmSend => 'Delete and send';

  @override
  String get aiChatStop => 'Stop';

  @override
  String get aiChatStopping => 'Stopping…';

  @override
  String get aiChatStopped => 'Stopped';

  @override
  String get aiChatStopFailed => 'Couldn\'t stop the reply. Please try again.';

  @override
  String aiChatStoppedAttachments(String titles) {
    return 'Because the reply was stopped, $titles could not be read. Please attach it again.';
  }

  @override
  String get aiChatDetailStatus => 'Status';

  @override
  String get aiChatDetailStatusStopped => 'Stopped partway';

  @override
  String get aiChatActionReport => 'Report a problem';

  @override
  String get aiChatReportAttach =>
      'Attach this reply and the question before it';

  @override
  String get aiChatReportQuestion => 'Question';

  @override
  String get aiChatReportReply => 'Reply';

  @override
  String get aiReportCategoryLabel => 'Type';

  @override
  String get aiReportCategoryInappropriate => 'Inappropriate answer';

  @override
  String get aiReportCategoryIncorrect => 'Incorrect content';

  @override
  String get aiReportCategoryBug => 'Bug';

  @override
  String get aiReportCategoryFeedback => 'Feedback or request';

  @override
  String get aiReportCategoryAccount => 'Account';

  @override
  String get aiReportCategoryOther => 'Other';

  @override
  String get aiReportMessageLabel => 'Details';

  @override
  String get aiReportMessagePlaceholder =>
      'Tell us what happened and what you expected.';

  @override
  String get aiReportAttachPreview => 'Preview what will be sent';

  @override
  String get aiReportAutoNote =>
      'Which reply this is, and when it was sent, are always included.';

  @override
  String get aiReportSubmit => 'Send report';

  @override
  String get aiReportSending => 'Sending…';

  @override
  String get aiReportFailed => 'Couldn\'t send the report. Please try again.';

  @override
  String get aiReportSentTitle => 'Report sent';

  @override
  String aiReportSentBody(String code) {
    return 'Thank you. Your reference code is $code. We will email you a confirmation.';
  }

  @override
  String get aiChatReplyFailed =>
      'Couldn\'t generate a reply. No credits were used.';

  @override
  String get aiChatResend => 'Send again';

  @override
  String get aiChatSourcePreviewEmpty =>
      'No text preview available for this source.';

  @override
  String get aiChatClose => 'Close';

  @override
  String get aiChatOpenExternalWeb => 'Open web page';

  @override
  String get aiChatOpenInLecture => 'View full context in lecture';

  @override
  String get aiChatNotSent => 'Not sent';

  @override
  String aiChatErrorInsufficientCredits(String min) {
    return 'Chat needs at least $min credits.';
  }

  @override
  String get aiChatErrorRateLimited =>
      'You\'re sending messages quickly. Wait a moment and try again.';

  @override
  String get aiChatErrorBlockedCooldown =>
      'Chat is temporarily unavailable for this account.';

  @override
  String aiChatErrorTooLong(String max) {
    return 'Your message is too long. Keep it under $max characters.';
  }

  @override
  String aiChatErrorSelectedTooLong(String max) {
    return 'The selected text is too long. Select a passage under $max characters.';
  }

  @override
  String get aiChatErrorThreadBusy =>
      'A reply is still being written in this chat. Try again when it finishes.';

  @override
  String get aiChatErrorThreadNotFound => 'This conversation no longer exists.';

  @override
  String get aiChatErrorSuspended =>
      'This account is suspended, so chat is unavailable.';

  @override
  String get aiChatErrorNetwork =>
      'Couldn\'t reach the server. Check your connection and try again.';

  @override
  String get aiChatErrorGeneric => 'Something went wrong. Try again.';

  @override
  String get aiChatLoadFailed => 'Couldn\'t load this conversation.';

  @override
  String get aiChatBuyCredits => 'Add credits';

  @override
  String get aiChatDismiss => 'Dismiss';

  @override
  String get aiChatEmptyTitle => 'What would you like to explore?';

  @override
  String get aiChatEmptySubtitle =>
      'Ask about your lectures, connect ideas across classes, or think through anything on your mind.';

  @override
  String get aiChatSuggestionLatest =>
      'Summarize the key ideas from my latest lecture';

  @override
  String get aiChatSuggestionQuiz => 'Quiz me on what I learned this week';

  @override
  String get aiChatSuggestionGoals =>
      'How does what I\'m learning connect to my goals?';

  @override
  String get aiChatSuggestionThisLecture =>
      'What are the most important points of this lecture?';

  @override
  String get aiChatSuggestionSelection => 'Explain this in simpler words';

  @override
  String get aiChatSourcesLabel => 'Sources';

  @override
  String aiChatAttachedLecture(String title) {
    return 'About $title';
  }

  @override
  String aiChatAttachedCourse(String title) {
    return 'About $title';
  }

  @override
  String get aiChatRemoveAttachment => 'Remove';

  @override
  String get aiChatThreadsEmpty => 'No conversations yet.';

  @override
  String get aiChatThreadUntitled => 'New conversation';

  @override
  String get aiChatRename => 'Rename';

  @override
  String get aiChatDelete => 'Delete';

  @override
  String get aiChatDeleteConfirmTitle => 'Delete this conversation?';

  @override
  String get aiChatDeleteConfirmMessage =>
      'It will be removed from your conversations. This can\'t be undone.';

  @override
  String get aiChatAiDisclaimer =>
      'AI can make mistakes. Check important details against your lecture.';

  @override
  String get aiChatSourceDeepNote => 'Deep Note';

  @override
  String get aiChatSourceReviewCard => 'Review Card';

  @override
  String get aiChatSourceKeyword => 'Keyword';

  @override
  String get aiChatSourceAnnouncement => 'Announcement';

  @override
  String get aiChatSourceTranscript => 'Transcript';

  @override
  String get aiChatSourceTopic => 'Topic';

  @override
  String get aiChatSourceFunFact => 'Fun Fact';

  @override
  String get aiChatSourceLectureSummary => 'Lecture summary';

  @override
  String get aiChatSourceCourse => 'Course';

  @override
  String get aiChatSourceChat => 'Past chat';

  @override
  String get aiChatSourceWeb => 'Web';

  @override
  String get aiChatSourceMoment => 'My note';

  @override
  String aiChatPlanExcludedSources(String items) {
    return 'Not searched by chat on your current plan: $items';
  }

  @override
  String get aiChatPlanExcludedSourcesSeparator => ', ';

  @override
  String get aiChatStageReadingAttachments => 'Reading your materials…';

  @override
  String get aiChatStageReadingAttachment => 'Checking your materials…';

  @override
  String get aiChatSourceAttachment => 'Attachment';

  @override
  String get aiChatAttach => 'Attach';

  @override
  String get aiChatAttachTextHint => 'Paste long text as a material';

  @override
  String get aiChatAttachmentEditorTitle => 'Attach text';

  @override
  String get aiChatAttachmentEditorEditTitle => 'Edit attachment';

  @override
  String get aiChatAttachmentTitlePlaceholder =>
      'Name (leave blank and the AI will name it)';

  @override
  String get aiChatAttachmentContentPlaceholder => 'Paste the text here';

  @override
  String aiChatAttachmentPasteNotice(String max) {
    return 'Text longer than $max characters is added as a material.';
  }

  @override
  String get aiChatAttachmentEditorNote =>
      'You can edit it until you send it, but not afterwards. The AI makes a table of contents and reads the parts it needs.';

  @override
  String get aiChatAttachmentAdd => 'Attach';

  @override
  String get aiChatAttachmentConvert => 'Attach as a material';

  @override
  String get aiChatAttachmentSave => 'Save';

  @override
  String aiChatAttachmentTooLong(String max) {
    return 'A material can be up to $max characters.';
  }

  @override
  String aiChatAttachmentChars(String count) {
    return '$count chars';
  }

  @override
  String get aiChatAttachmentUntitled => 'Material';

  @override
  String aiChatAttachmentLimitPerMessage(String max) {
    return 'You can attach up to $max materials at a time.';
  }

  @override
  String get aiChatAttachmentProcessing => 'Checking';

  @override
  String get aiChatAttachmentCondensed => 'Condensed';

  @override
  String get aiChatAttachmentBlocked => 'This material could not be used';

  @override
  String get aiChatAttachmentFailed => 'Could not be read';

  @override
  String get aiChatAttachmentRemove => 'Remove from this conversation';

  @override
  String get aiChatAttachmentRemoveConfirm =>
      'Once removed, the AI will no longer read this material. It stays visible in the conversation.';

  @override
  String get aiChatAttachmentRemoveFailed =>
      'Could not remove it. Please try again.';

  @override
  String get aiChatAttachmentContents => 'Contents';

  @override
  String aiChatAttachmentContentsCount(String count) {
    return 'Contents ($count sections)';
  }

  @override
  String get aiChatAttachmentFullText => 'Full text';

  @override
  String get aiChatAttachmentsTitle => 'Materials in this conversation';

  @override
  String get aiChatAttachmentsEmpty =>
      'No materials yet. Attach one with the + in the message box.';

  @override
  String aiChatAttachmentsCount(String count) {
    return 'Materials $count';
  }

  @override
  String aiChatAttachmentSections(String count) {
    return '$count sections';
  }

  @override
  String aiChatAttachmentsOpen(String count) {
    return 'Materials in this conversation ($count)';
  }

  @override
  String get aiChatAttachSelect => 'Materials in this conversation';

  @override
  String get aiChatAttachSelectHint =>
      'Attach in full or mention one (you can also type @ in the message box)';

  @override
  String get aiChatAttachSelectNone => 'No materials in this conversation yet';

  @override
  String get aiChatAttachLongText => 'Long text';

  @override
  String get aiChatAttachFile => 'Attach a file';

  @override
  String get aiChatAttachFileHint =>
      'PDF, Word, PowerPoint, images, or text files';

  @override
  String get aiChatAttachCamera => 'Camera';

  @override
  String get aiChatAttachCameraHint => 'Photograph notes or a whiteboard';

  @override
  String get aiChatAttachPhoto => 'Photos';

  @override
  String get aiChatAttachPhotoHint => 'Choose from your photo library';

  @override
  String get aiChatAttachPickFailed =>
      'Could not open it. Allow access to the camera and photos in Settings, then try again.';

  @override
  String get aiSettingsButton => 'AI chat settings';

  @override
  String get aiChatAttachmentFullRead => 'Read in full';

  @override
  String get aiChatAttachmentTocRead => 'Read via contents';

  @override
  String aiChatAttachmentSelectedTotal(String used, String max) {
    return 'Read in full: $used / $max tokens';
  }

  @override
  String aiChatAttachmentTokens(String count) {
    return 'about $count tokens';
  }

  @override
  String aiChatAttachmentCostPerTurn(String credits) {
    return 'about +$credits credits per message';
  }

  @override
  String get aiChatAttachmentTooLongToSelect =>
      'Too long to read in full. The AI reads it through its contents and search.';

  @override
  String aiChatAttachmentSelectionLimit(String max) {
    return 'Together with the selected materials this exceeds the limit ($max tokens). Turn off \"Read in full\" for another material first.';
  }

  @override
  String get aiChatAttachmentSelectFailed =>
      'Could not change it. Please try again.';

  @override
  String get aiChatAttachmentListHint =>
      'Tap a material to attach it in full or mention it. The AI reads materials attached in full completely every time (until you remove them). Mentioning tells the AI which material your message is about, and it looks up the parts it needs. Even without either, the AI knows each material\'s name and summary.';

  @override
  String get aiChatAttachmentUnselect => 'Stop reading in full';

  @override
  String get aiChatErrorEmptyAttachment =>
      'An empty material cannot be attached.';

  @override
  String aiChatErrorAttachmentTooLong(String max) {
    return 'A material can be up to $max characters.';
  }

  @override
  String aiChatErrorTooManyAttachments(String max) {
    return 'You can attach up to $max materials at a time.';
  }

  @override
  String aiChatErrorThreadAttachmentLimit(String max) {
    return 'A conversation can hold up to $max materials. Remove ones you no longer need, or attach it in a new conversation.';
  }

  @override
  String aiChatFileErrorUpload(String status) {
    return 'Upload failed (code $status). Check your connection, then remove it and attach it again';
  }

  @override
  String get aiChatFileUploadingShort => 'Uploading';

  @override
  String get aiChatDraftPreviewBadge => 'File to send';

  @override
  String aiChatDraftPreviewOpen(String name) {
    return 'View $name';
  }

  @override
  String get aiChatDraftPreviewOffice =>
      'Word and PowerPoint files cannot be shown here. After sending, you can open the text and the original file from the materials list.';

  @override
  String aiChatDraftPreviewVisionPages(String pages) {
    return 'Read as images: $pages';
  }

  @override
  String get aiChatMentionNewFull => 'New attachment (in full)';

  @override
  String get aiChatMentionToFull => 'Attach in full';

  @override
  String get aiChatMentionToMention => 'Mention only';

  @override
  String get aiChatAttachPendingFull => 'Attached in full';

  @override
  String get aiChatAttachPendingMention => 'Mentioned';

  @override
  String get aiChatAttachUndo => 'Remove from message';

  @override
  String aiChatAttachmentSelectedPending(String used, String max) {
    return 'Read in full after sending: $used / $max tokens';
  }

  @override
  String get aiChatAttachmentOverLimitNote =>
      'Above the limit, the materials read in full the longest will stop being read in full.';

  @override
  String get aiChatAttachPinned => 'Reading in full';

  @override
  String get aiChatAttachFull => 'Attach in full';

  @override
  String get aiChatAttachFullHint =>
      'The AI reads it completely every turn (until you remove it)';

  @override
  String get aiChatAttachMention => 'Mention';

  @override
  String get aiChatAttachMentionHint =>
      'Tells the AI your message is about this material';

  @override
  String get aiChatAttachView => 'View contents';

  @override
  String get aiChatAttachUnpinHint =>
      'From now on, the AI reads only the parts it needs via contents and search';

  @override
  String aiChatPinnedSummary(String count, String credits, String percent) {
    return '$count read in full · about +$credits credits per message ($percent% of the limit)';
  }

  @override
  String get aiChatMentionPickerTitle => 'Materials in this conversation';

  @override
  String get aiChatMentionPickerHint => 'Enter to mention';

  @override
  String get aiChatMentionPickerEmpty => 'No matching materials';

  @override
  String get aiChatMentionRemoved => 'Removed material';

  @override
  String get aiChatMentionFullTag => 'Full';

  @override
  String aiChatNoticeUnpinned(String max, String titles) {
    return 'Over the limit for materials read in full ($max tokens), so $titles is no longer read in full. Mention it with @ and the AI will look up the parts it needs.';
  }

  @override
  String aiChatNoticeTooLong(String titles) {
    return '$titles is too long to read in full. The AI will look up the parts it needs via contents and search.';
  }

  @override
  String aiChatErrorTooManyMentions(String max) {
    return 'You can point to up to $max materials per message.';
  }

  @override
  String get aiChatFileCompressing => 'Shrinking…';

  @override
  String aiChatFileUploading(String percent) {
    return 'Uploading $percent%';
  }

  @override
  String get aiChatFileReading => 'Reading…';

  @override
  String get aiChatFileImage => 'Image';

  @override
  String aiChatFilePages(String count) {
    return '$count pages';
  }

  @override
  String aiChatFileSlides(String count) {
    return '$count slides';
  }

  @override
  String aiChatFileVisionCount(String count) {
    return '$count read as images';
  }

  @override
  String get aiChatFileNotReadyHint =>
      'You can send once your files are ready (remove any that could not be read)';

  @override
  String get aiChatFileErrorUnsupported =>
      'This file type is not supported. Choose a PDF, Word (.docx), PowerPoint (.pptx), image, or text file.';

  @override
  String aiChatFileErrorTooLarge(String max) {
    return 'Too large (max $max MB)';
  }

  @override
  String aiChatFileErrorTooLargeMedia(String max) {
    return 'Too large because it contains video or audio (max $max MB). Remove them and save it again';
  }

  @override
  String get aiChatFileErrorEncrypted =>
      'Password-protected PDFs cannot be read';

  @override
  String get aiChatFileErrorEmpty => 'No text or images were found';

  @override
  String aiChatFileErrorTooManyPages(String max) {
    return 'Too many pages (max $max). Save only the part you need';
  }

  @override
  String aiChatFileErrorTooManyImages(String max) {
    return 'Too many parts to read as images (max $max). Save only the part you need';
  }

  @override
  String aiChatFileErrorTooLong(String max) {
    return 'Too much text (max $max characters). Save only the part you need';
  }

  @override
  String get aiChatFileErrorTooComplex => 'Too complex to read';

  @override
  String get aiChatFileErrorTooManyDrafts =>
      'Too many files waiting to be sent. Remove some first';

  @override
  String get aiChatFileErrorDecode =>
      'This image could not be read. Save it as JPEG or PNG and try again';

  @override
  String get aiChatFileErrorCorrupt => 'The file could not be opened';

  @override
  String get aiChatFileErrorGeneric =>
      'Could not prepare this file. Remove it and attach it again';

  @override
  String get aiChatAttachmentOpenFile => 'Open original file';

  @override
  String get aiChatAttachmentOpenFileFailed =>
      'Could not open the file. Please try again.';

  @override
  String get aiChatAttachmentImageLoading => 'Loading image…';

  @override
  String get aiChatErrorAttachmentNotReady =>
      'An attached file is no longer available. Remove it and attach it again.';

  @override
  String aiChatElapsedSeconds(String seconds) {
    return '$seconds sec';
  }

  @override
  String aiChatElapsedMinutesSeconds(String minutes, String seconds) {
    return '$minutes min $seconds sec';
  }

  @override
  String get selfPortraitPageTitle => 'Self-portrait';

  @override
  String get selfPortraitPageSubtitle =>
      'What we\'ve come to know about you, a little more each time you talk';

  @override
  String get selfPortraitLoadError =>
      'Couldn\'t load this. Please try again in a moment.';

  @override
  String get selfPortraitActionFailed => 'That didn\'t work. Please try again.';

  @override
  String get selfPortraitNowSection => 'Me, right now';

  @override
  String get selfPortraitWrittenFromChats => 'Written from your conversations';

  @override
  String get selfPortraitDividerCaption => 'What your conversations have shown';

  @override
  String get selfPortraitRecentSection => 'Recently discovered';

  @override
  String get selfPortraitNew => 'NEW';

  @override
  String get selfPortraitConnectedTopics => 'Connected from';

  @override
  String selfPortraitQuote(String text) {
    return '“$text”';
  }

  @override
  String get selfPortraitConfirmBanner => 'There\'s something to check';

  @override
  String selfPortraitConfirmPendingCount(String count) {
    return '$count to keep or remove';
  }

  @override
  String selfPortraitProposalTitle(String field) {
    return 'Suggested rewrite of $field';
  }

  @override
  String get selfPortraitTabsLabel =>
      'Switch between self-portrait and records';

  @override
  String get selfPortraitTabTraits => 'Self-portrait';

  @override
  String get selfPortraitTabRecords => 'Records';

  @override
  String get selfPortraitFootnote =>
      'The AI adds to this little by little from what you talk about in chat. If something looks off, open it to edit or remove it.';

  @override
  String get selfPortraitOther => 'Other';

  @override
  String get selfPortraitEmptyTraits =>
      'Nothing here yet. As you chat, this fills in little by little.';

  @override
  String get selfPortraitEmptyRecords =>
      'When you talk about things you made or progress you made, they\'re kept here with a date.';

  @override
  String selfPortraitLatest(String date) {
    return 'Latest $date';
  }

  @override
  String selfPortraitMoreCount(String count) {
    return '$count more';
  }

  @override
  String selfPortraitFromConversations(String count) {
    return 'From $count conversations';
  }

  @override
  String get selfPortraitItemActions => 'Open this item';

  @override
  String get selfPortraitEditedByYou => 'Edited by you';

  @override
  String get selfPortraitActionEdit => 'Edit';

  @override
  String get selfPortraitActionEditHint =>
      'Rewrite it in your own words. The AI won\'t change it after that';

  @override
  String get selfPortraitActionReject => 'Not me';

  @override
  String get selfPortraitActionRejectHint =>
      'The AI misread you. It won\'t write anything with the same meaning again';

  @override
  String get selfPortraitRejectReasonLabel => 'What\'s off? (optional)';

  @override
  String get selfPortraitRejectReasonPlaceholder =>
      'e.g. I only present because it\'s my role';

  @override
  String get selfPortraitActionDiscard => 'Don\'t keep this';

  @override
  String get selfPortraitActionDiscardHint =>
      'Even if it\'s true, don\'t keep it. Removes this item and the notes it came from';

  @override
  String get selfPortraitDiscardConfirmTitle => 'Remove this item?';

  @override
  String get selfPortraitDiscardConfirmMessage =>
      'The AI notes it came from are removed too. This can\'t be undone.';

  @override
  String get selfPortraitDiscardConfirmButton => 'Remove';

  @override
  String get selfPortraitPendingNotice =>
      'Until you decide, this isn\'t used anywhere, not in chat or fun facts.';

  @override
  String get selfPortraitKeep => 'Keep';

  @override
  String get selfPortraitDontKeep => 'Don\'t keep';

  @override
  String get selfPortraitEvidenceSection => 'Where this came from';

  @override
  String get selfPortraitOpenChat => 'Open conversation';

  @override
  String get selfPortraitHistorySection => 'How it changed';

  @override
  String selfPortraitUntil(String date) {
    return 'Until $date: ';
  }

  @override
  String get selfPortraitConfirmSheetTitle => 'Things to check';

  @override
  String selfPortraitSensitiveAsk(String area) {
    return 'This touches on $area, so please decide whether to keep it';
  }

  @override
  String get selfPortraitAreaReligion => 'religion';

  @override
  String get selfPortraitAreaHealth => 'health';

  @override
  String get selfPortraitAreaSexuality => 'sexuality';

  @override
  String get selfPortraitAreaPolitics => 'politics';

  @override
  String get selfPortraitAreaEthnicity => 'background';

  @override
  String get selfPortraitAreaSensitive => 'something personal';

  @override
  String get selfPortraitProposalNow => 'Now: ';

  @override
  String get selfPortraitProposalAccept => 'Use this';

  @override
  String get selfPortraitProposalReject => 'Keep mine';

  @override
  String get selfPortraitConfirmEmpty => 'Nothing to check right now.';

  @override
  String get selfPortraitLinkSub =>
      'A profile the AI adds to from what you talk about';

  @override
  String get aiSettingsTitle => 'What the AI remembers';

  @override
  String get chatThemeSection => 'Chat appearance';

  @override
  String get chatThemePage => 'Match page';

  @override
  String get chatThemeLight => 'Light';

  @override
  String get chatThemeDark => 'Dark';

  @override
  String get chatThemeNote =>
      'Match page uses a light chat on reading pages and a dark chat elsewhere. Saved on this device.';

  @override
  String get aiSettingsPageTitle => 'AI chat settings';

  @override
  String get aiSettingsPageIntro =>
      'What the AI keeps in mind when it talks with you. Stored separately from your self-portrait.';

  @override
  String get aiMemoStyleSection => 'How to explain';

  @override
  String get aiMemoSituationSection => 'Right now';

  @override
  String aiMemoUntil(String date) {
    return 'until $date';
  }

  @override
  String get aiMemoEmpty => 'Nothing yet';

  @override
  String get aiMemoDelete => 'Remove this note';

  @override
  String get aiMemoOneTimeNote =>
      'Requests just for one conversation, like “fewer formulas this time,” aren\'t kept here.';

  @override
  String get aiMoreSection => 'More';

  @override
  String get aiNotesLink => 'AI notes';

  @override
  String aiNotesLinkSub(String count) {
    return '$count things noticed in conversations · material for your self-portrait';
  }

  @override
  String get aiNotesViewAll => 'View and manage all notes';

  @override
  String aiNotesCount(String count) {
    return '$count notes stored';
  }

  @override
  String get aiMemoryIntro =>
      'Things the AI noticed while you talked. When several notes point the same way, they\'re added to your self-portrait. A one-off stays here and doesn\'t become part of it.';

  @override
  String get aiMemoryEmpty => 'No notes yet.';

  @override
  String get aiMemoryDeleteNote => 'Remove this note';

  @override
  String get aiMemoryForgetAll => 'Remove all AI notes';

  @override
  String get aiMemoryForgetAllNote =>
      'Your self-portrait and explanation notes stay. You can remove those individually on their own screens.';

  @override
  String aiMemoryForgetConfirmMessage(String count) {
    return 'This removes $count notes. It can\'t be undone.';
  }

  @override
  String get accountAiSettingsSub => 'Explanation notes · AI notes';

  @override
  String get chatNotesSection => 'In this chat';

  @override
  String get chatNotesSectionSub =>
      'Goals, context, and style agreed on in this conversation';

  @override
  String get chatNotesCategoryStyle => 'Response style';

  @override
  String get chatNotesCategoryContext => 'Context';

  @override
  String get chatNotesCategoryPurpose => 'Purpose';

  @override
  String get chatNotesCategoryUnresolved => 'Unresolved';

  @override
  String get chatNotesEmpty =>
      'No notes yet (summarized notes will appear here as the conversation grows).';

  @override
  String get chatNotesNoThread =>
      'Notes will appear here once the conversation begins.';

  @override
  String get selfPortraitCoverBio => 'ABOUT YOU';

  @override
  String get selfPortraitCoverBioEmpty => 'No description set yet.';

  @override
  String get selfPortraitCoverInterests => 'INTERESTS';

  @override
  String get selfPortraitCoverInterestsEmpty => 'No interests set yet.';

  @override
  String get selfPortraitCoverFutureGoals => 'FUTURE DREAMS';

  @override
  String get selfPortraitCoverFutureGoalsEmpty => 'No future dream set yet.';

  @override
  String get selfPortraitSave => 'Save';

  @override
  String get selfPortraitSaving => 'Saving…';

  @override
  String get selfPortraitEdit => 'Edit';

  @override
  String get galaxyTunerButton => 'TUNE';

  @override
  String get galaxyTunerTitle => 'Galaxy parameters';

  @override
  String get galaxyTunerTotalStars => 'Total stars';

  @override
  String galaxyTunerStarsSplit(String bulge, String disk) {
    return 'Core $bulge · Arms $disk';
  }

  @override
  String get galaxyTunerBulgeShare => 'Share in the core';

  @override
  String get galaxyTunerArms => 'Spiral arms';

  @override
  String get galaxyTunerRadius => 'Radius';

  @override
  String get galaxyTunerThickness => 'Disk thickness';

  @override
  String get galaxyTunerBulgeRadius => 'Core size';

  @override
  String get galaxyTunerInnerHole => 'Inner gap';

  @override
  String get galaxyTunerNebula => 'Nebula clouds';

  @override
  String get galaxyTunerBgStars => 'Background stars';

  @override
  String get galaxyTunerGlow => 'Core glow';

  @override
  String galaxyTunerSeed(String seed) {
    return 'Shape seed $seed';
  }

  @override
  String get galaxyTunerShuffle => 'New shape';

  @override
  String get galaxyTunerReset => 'Reset';

  @override
  String get galaxyTunerCopy => 'Copy values';

  @override
  String get galaxyTunerCopied => 'Copied the values';

  @override
  String get galaxyStageNewborn => 'Newborn';

  @override
  String get galaxyStageSmall => 'Small';

  @override
  String get galaxyStageMedium => 'Medium';

  @override
  String get galaxyStageLarge => 'Large';

  @override
  String get galaxyStageHuge => 'Huge';

  @override
  String get galaxyStageBeyond => '60k stars';

  @override
  String galaxyGrowthEarned(String count, String days, String perDay) {
    return '$count stars collected · about $days days at $perDay/day';
  }

  @override
  String get galaxyGrowthPlay => 'Play growth';

  @override
  String get galaxyGrowthPause => 'Pause';

  @override
  String get galaxyGrowthRestart => 'Play from the start';

  @override
  String get galaxyTunerUseCurrentZoom => 'Use current view as default';

  @override
  String galaxyHomeZoomBadge(String zoom, String saved) {
    return 'Zoom $zoom (default $saved)';
  }

  @override
  String get galaxyHomeZoomSave => 'Save';

  @override
  String galaxyHomeZoomSaved(String zoom) {
    return 'Set the default view for this size to $zoom';
  }

  @override
  String get galaxyTunerZoomK => 'Zoom at radius 1.0 (k)';

  @override
  String get galaxyTunerZoomP => 'Change with radius (p, 1 = inverse)';

  @override
  String galaxyTunerZoomStages(String zoom, String stages) {
    return 'Default view now $zoom · by stage $stages';
  }

  @override
  String get galaxyTunerStarScale => 'Star size';

  @override
  String get galaxyPageTitle => 'Your galaxy';

  @override
  String get galaxyPageStarsUnit => 'stars';

  @override
  String get galaxyActivityTitle => 'Activity so far';

  @override
  String get galaxyActivityMore => 'Details';

  @override
  String get galaxyStatLectures => 'Lectures';

  @override
  String get galaxyStatChat => 'Chat';

  @override
  String get galaxyStatChatNote => 'Messages you sent';

  @override
  String get galaxyUnitLectures => 'lectures';

  @override
  String get galaxyUnitHours => 'hours';

  @override
  String get galaxyUnitMessages => 'messages';

  @override
  String get galaxyUnitStars => 'stars';

  @override
  String get galaxyStatsTitle => 'Stats';

  @override
  String get galaxyStatsClose => 'Close';

  @override
  String get galaxyStatsSectionStars => 'Stars';

  @override
  String get galaxyStatsSectionLectures => 'Lectures';

  @override
  String get galaxyStatsSectionChat => 'Chat';

  @override
  String get galaxyStatsEarned => 'Stars collected';

  @override
  String get galaxyStatsFromLectures => 'From lectures';

  @override
  String get galaxyStatsFromChat => 'From chat';

  @override
  String get galaxyStatsLectureCount => 'Lectures taken';

  @override
  String get galaxyStatsLectureHours => 'Lecture time';

  @override
  String get galaxyStatsMessages => 'Messages sent';

  @override
  String get galaxyStatsHoursHint =>
      'Time counts only lectures whose audio length is known.';

  @override
  String get galaxyMenuTooltip => 'Menu';

  @override
  String get galaxyMenuAutoRotate => 'Auto-rotate';

  @override
  String get galaxyMenuLab => 'Lab';

  @override
  String get galaxyReloadTooltip => 'Reload';

  @override
  String get spaceToSpace => 'Into the stars';

  @override
  String get spaceBackToGalaxy => 'Back to the galaxy';

  @override
  String get spaceLoading => 'Loading your stars…';

  @override
  String get spaceLoadError => 'Could not load your stars.';

  @override
  String get spaceEmpty => 'No stars yet.';

  @override
  String get spaceTitle => 'Starry sky';

  @override
  String spaceStarCount(String n) {
    return '$n stars';
  }

  @override
  String get spaceIndexTitle => 'Star index';

  @override
  String get spaceIndexToggle => 'Show or hide the index';

  @override
  String get spaceTabStars => 'Stars';

  @override
  String get spaceSearchPlaceholder => 'Search stars';

  @override
  String get spaceFilterAll => 'All';

  @override
  String get spaceSourceLecture => 'Lecture';

  @override
  String get spaceSourceChat => 'Chat';

  @override
  String spaceStarNote(String main, String comp) {
    return '$main main stars, $comp companions (listed by main star)';
  }

  @override
  String get spaceCardMore => 'Show more';

  @override
  String get spaceCardLess => 'Show less';

  @override
  String get spaceClose => 'Close';

  @override
  String spaceStarMeta(String date, String source, String n) {
    return '$date · $source · $n stars';
  }

  @override
  String get spaceStrength => 'Strength';

  @override
  String get spaceOpenLecture => 'Open the lecture';

  @override
  String get spaceOpenThread => 'Open the chat';

  @override
  String get spaceKindExperience => 'Experience';

  @override
  String get spaceKindTrait => 'Trait';

  @override
  String get spaceKindValue => 'Value';

  @override
  String get spaceKindInterest => 'Interest';

  @override
  String get spaceKindIdea => 'Idea';

  @override
  String get spaceKindAspiration => 'Goal';

  @override
  String get spaceKindInsight => 'Insight';

  @override
  String get spaceKindTopic => 'Topic';

  @override
  String get spaceTabConstellations => 'Constellations';

  @override
  String get spaceTabNebulae => 'Nebulae';

  @override
  String spaceGroupMeta(String date, String n) {
    return '$date · $n stars';
  }

  @override
  String spaceConstellationMeta(String date, String n) {
    return 'Born $date · $n stars';
  }

  @override
  String spaceNebulaMeta(String date, String n) {
    return 'Born $date · $n stars';
  }

  @override
  String spaceInConstellation(String name) {
    return 'Constellation: $name';
  }

  @override
  String spaceInNebula(String name) {
    return 'Nebula: $name';
  }

  @override
  String get spaceCoreStar => 'Main star';

  @override
  String get spaceTurnStar => 'Turning point';
}
