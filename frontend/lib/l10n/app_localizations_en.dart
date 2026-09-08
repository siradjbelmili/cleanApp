// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String heroGreeting(String userName) {
    return 'Bonjour, $userName 👋';
  }

  @override
  String get heroHeadline => 'Besoin de nettoyer votre réservoir d\'eau ?';

  @override
  String get heroSubtitle =>
      'Réservez un nettoyage professionnel en quelques clics.';

  @override
  String get heroCta => 'Réserver maintenant';

  @override
  String get recentBookingsTitle => 'Réservations récentes';

  @override
  String get seeAll => 'Voir tout';

  @override
  String get homeNoReservations => 'No reservations yet';

  @override
  String get needHelpTitle => 'Besoin d\'aide ?';

  @override
  String get supportTitle => 'Contacter le support';

  @override
  String get supportSubtitlePrefix => 'Notre équipe est disponible ';

  @override
  String get supportSubtitleBold => '7j/7';

  @override
  String get supportSubtitleSuffix => ' pour vous aider.';

  @override
  String get contactButton => 'Contacter';

  @override
  String get trustVerifiedTechs => 'Techniciens vérifiés';

  @override
  String get trustCertifiedWater => 'Eau certifiée';

  @override
  String get trustPunctual => 'Ponctuel garanti';

  @override
  String get navHome => 'Accueil';

  @override
  String get navReservations => 'Réservations';

  @override
  String get navProfile => 'Profil';

  @override
  String get reservationTitle => 'Réserver un nettoyage';

  @override
  String get addressLabel => 'Adresse';

  @override
  String get addressPlaceholder => 'Ex: 12 Rue Didouche Mourad, Alger';

  @override
  String get useCurrentLocation => 'Utiliser ma position actuelle';

  @override
  String get tankTypeLabel => 'Type de réservoir';

  @override
  String get tankTypeCiterne => 'Citerne';

  @override
  String get tankTypeBacheAEau => 'Bâche à eau';

  @override
  String get orientationLabel => 'Orientation du réservoir';

  @override
  String get orientationVerticale => 'Verticale';

  @override
  String get orientationHorizontale => 'Horizontale';

  @override
  String get capacityLabel => 'Capacité du réservoir';

  @override
  String get capacityPickerTitle => 'Choisir la capacité';

  @override
  String get serviceLabel => 'Prestation souhaitée';

  @override
  String get cleaningService => 'Nettoyage et désinfection';

  @override
  String get cleaningServiceSubtitle => 'Nettoyage complet du réservoir';

  @override
  String get filterService => 'Installation d\'un filtre';

  @override
  String get filterServiceSubtitle => 'Pose et raccordement d\'un filtre à eau';

  @override
  String get pumpService => 'Maintenance de la pompe';

  @override
  String get pumpServiceSubtitle =>
      'Vérification et entretien du système de pompage.';

  @override
  String get paintingService => 'Peinture';

  @override
  String get paintingServiceSubtitle => 'Peinture et protection du réservoir';

  @override
  String get tamponService => 'Installation d\'un tampon';

  @override
  String get tamponServiceSubtitle => 'Pose et installation d\'un tampon';

  @override
  String get simpleFilter => 'Filtre simple';

  @override
  String get doubleFilter => 'Filtre double';

  @override
  String get tripleFilter => 'Filtre triple';

  @override
  String get photosLabel => 'Photos du réservoir';

  @override
  String get photosHelper =>
      'Ajoutez des photos de l\'intérieur et de l\'extérieur du réservoir';

  @override
  String get addPhotos => 'Ajouter des photos';

  @override
  String get photosMaxHint => 'Jusqu\'à 5 photos';

  @override
  String get additionalInfoLabel => 'Informations complémentaires';

  @override
  String get optionalBadge => 'Optionnel';

  @override
  String get additionalInfoPlaceholder =>
      'Décrivez votre réservoir ou signalez tout problème particulier...';

  @override
  String get additionalInfoHint =>
      'Ces informations aideront le technicien à mieux préparer son intervention.';

  @override
  String get estimatedPriceLabel => 'Prix estimé';

  @override
  String get paymentAfterService => 'Paiement après le service';

  @override
  String get continueButton => 'Continuer';

  @override
  String get leaveReservationTitle => 'Leave reservation?';

  @override
  String get leaveReservationMessage => 'Any changes you made will be lost.';

  @override
  String get stayOnReservation => 'Stay';

  @override
  String get leaveReservation => 'Leave';

  @override
  String get appDisplayName => 'TempClean';

  @override
  String get welcomeTitle => 'Bienvenue 👋';

  @override
  String get welcomeSubtitle =>
      'Connectez-vous avec votre numéro de téléphone pour continuer.';

  @override
  String get phoneNumberLabel => 'Numéro de téléphone';

  @override
  String get phoneNumberPlaceholder => '5X XX XX XX';

  @override
  String get legalPrefix => 'En continuant, vous acceptez nos ';

  @override
  String get legalTerms => 'Conditions d\'utilisation';

  @override
  String get legalAnd => ' et notre ';

  @override
  String get legalPrivacy => 'Politique de confidentialité';

  @override
  String get otpTitle => 'Vérification du numéro';

  @override
  String get otpSubtitlePrefix => 'Enter the 6-digit code sent to';

  @override
  String get confirmButton => 'Confirmer';

  @override
  String get resendPrompt => 'Vous n\'avez pas reçu le code ?';

  @override
  String get resendCode => 'Renvoyer le code';

  @override
  String get contactSupportLink => 'Contacter le support';

  @override
  String get nameTitle => 'What is your first name?';

  @override
  String get nameSubtitle => 'We will use it to personalize your experience.';

  @override
  String get nameLabel => 'Your first name';

  @override
  String get namePlaceholder => 'Enter your name here';

  @override
  String get summaryTitle => 'Summary';

  @override
  String get summaryReservoirLabel => 'RESERVOIR';

  @override
  String get summaryTypeRow => 'Type';

  @override
  String get summaryOrientationRow => 'Orientation';

  @override
  String get summaryCapacityRow => 'Capacity';

  @override
  String get summaryServicesLabel => 'SELECTED SERVICES';

  @override
  String get summaryNoPhotos => 'No photos added';

  @override
  String get summaryNoNotes => 'No additional information';

  @override
  String get summaryNoAddress => 'No address provided';

  @override
  String get summaryConfirmButton => 'Confirm reservation';

  @override
  String get summaryEditButton => 'Edit my reservation';

  @override
  String get confirmationTitle => 'Request recorded';

  @override
  String get confirmationBodyLine1 =>
      'Your request has been recorded. We are preparing your service and will let you know as soon as your team is confirmed.';

  @override
  String get confirmationBodyLine2 =>
      'You can track the progress of your service at any time.';

  @override
  String get confirmationTrackButton => 'Track my reservation';

  @override
  String get confirmationHomeButton => 'Back to home';

  @override
  String get reservationsTitle => 'My reservations';

  @override
  String reservationsCount(int count) {
    return '$count reservations';
  }

  @override
  String get reservationFilterToutes => 'All';

  @override
  String get commonRetry => 'Try again';

  @override
  String get errorSessionExpired =>
      'Your session has expired. Please log in again.';

  @override
  String get errorLoadReservations => 'Could not load your reservations.';

  @override
  String get errorLoadReservationsConnection =>
      'Could not load your reservations. Check your connection.';

  @override
  String get errorLoadDetails => 'Could not load the reservation details.';

  @override
  String get errorLoadDetailsConnection =>
      'Could not load the reservation details. Check your connection.';

  @override
  String get errorCancelConnection =>
      'Could not cancel the reservation. Check your connection.';

  @override
  String get reservationHistoryEmpty => 'No reservations yet';

  @override
  String get errorUnexpectedRetry => 'Something went wrong. Please try again.';

  @override
  String get errorUnexpectedConnection =>
      'Something went wrong. Check your connection and try again.';

  @override
  String get errorCreateReservation =>
      'Could not create the reservation. Please try again.';

  @override
  String get errorServicesUnavailable =>
      'Services unavailable. Please try again.';

  @override
  String get errorInvalidPhone => 'Please enter a valid phone number.';

  @override
  String get errorDialogTitle => 'Error';

  @override
  String get commonOk => 'OK';

  @override
  String get summaryTankCardTitle => 'Tank';

  @override
  String get summaryCoordinatesRow => 'Coordinates';

  @override
  String get summaryServicesCardTitle => 'Selected services';

  @override
  String get summaryAdditionalInfoCardTitle => 'Additional information';

  @override
  String get summaryPhotosCardTitle => 'Photos';

  @override
  String get summaryFinalPriceNote =>
      'The final price will be confirmed after validation by our team.';

  @override
  String get summaryUploadingPhotos => 'Uploading photos…';

  @override
  String summaryUploadingPhotosProgress(Object current, Object total) {
    return 'Uploading photos… ($current/$total)';
  }

  @override
  String get summaryConfirming => 'Confirming reservation…';

  @override
  String get locationTitle => 'Where is your water tank located?';

  @override
  String get locationSearchButton => 'Search';

  @override
  String get locationSelectedPosition => 'Selected position';

  @override
  String get locationOpenSettings => 'Settings';

  @override
  String get locationSearchHint => 'Type an address then tap \"Search\".';

  @override
  String get locationEnableAction => 'Enable';

  @override
  String get locationResolvingAddress => 'Looking up address…';

  @override
  String get locationEditAction => 'Edit';

  @override
  String get reservationFilterEnRecherche => 'Searching';

  @override
  String get reservationFilterConfirmees => 'Confirmed';

  @override
  String get reservationFilterTerminees => 'Completed';

  @override
  String get reservationFilterAnnulees => 'Cancelled';

  @override
  String get reservationStatusSearching => 'Searching';

  @override
  String get reservationStatusConfirmed => 'Confirmed';

  @override
  String get reservationStatusCompleted => 'Completed';

  @override
  String get reservationStatusCancelled => 'Cancelled';

  @override
  String get profileHello => 'Hello,';

  @override
  String get profilePersonalInfo => 'Personal information';

  @override
  String get profileLanguage => 'Language';

  @override
  String get languagePickerTitle => 'Choose your language';

  @override
  String get languagePickerHint =>
      'Your language is saved to your account and applied immediately.';

  @override
  String get profileAccountTitle => 'My account';

  @override
  String get profileMyReservations => 'My reservations';

  @override
  String get profileSettings => 'Settings';

  @override
  String get profileHelp => 'Help';

  @override
  String get profileAbout => 'About';

  @override
  String get helpFaqTitle => 'Frequently asked questions';

  @override
  String get helpContactTitle => 'Contact support';

  @override
  String get helpWhatsAppTitle => 'Chat with us';

  @override
  String get helpWhatsAppSubtitle => 'Quick answers via WhatsApp';

  @override
  String get helpWhatsAppUnavailable =>
      'WhatsApp is not available on this device.';

  @override
  String get helpCallTitle => 'Call support';

  @override
  String get helpCallSubtitle => 'Speak with our team directly';

  @override
  String get helpCallUnavailable =>
      'Phone calls are not available on this device.';

  @override
  String get helpEmailTitle => 'Send an email';

  @override
  String get helpEmailSubtitle => 'Get help via email';

  @override
  String get helpEmailUnavailable => 'Email is not available on this device.';

  @override
  String get helpSupportHoursTitle => 'Support hours';

  @override
  String get helpSupportHours => '7j/7 from 8h to 20h';

  @override
  String get helpVersionInfo => 'Need more help? Contact us anytime.';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsEmptyTitle => 'No notifications';

  @override
  String get notificationsEmptySubtitle =>
      'You\'ll see updates about your reservations here.';

  @override
  String get helpQ1 => 'How do I book a cleaning?';

  @override
  String get helpQ2 => 'How can I track my reservation?';

  @override
  String get helpQ3 => 'Can I cancel my reservation?';

  @override
  String get helpQ4 => 'How much does a cleaning cost?';

  @override
  String get helpQ5 => 'Where do you operate?';

  @override
  String get helpQ6 => 'How do I contact support?';

  @override
  String get helpA1 =>
      'Go to the home screen and tap \"Book now\". Fill in your tank details, select the services you need, and confirm your reservation. You will receive a confirmation once the request is submitted.';

  @override
  String get helpA2 =>
      'Open the app and go to \"My reservations\" from the bottom navigation. You will see the status of each reservation: searching, confirmed, in progress, or completed.';

  @override
  String get helpA3 =>
      'Yes, you can cancel a reservation from the reservation details screen. Tap \"Cancel reservation\" and select a reason. Please note that cancellations may not be possible after the service has started.';

  @override
  String get helpA4 =>
      'The price depends on your tank type, capacity, and the services you select. You will see an estimated price before confirming your reservation. Payment is made after the service is completed.';

  @override
  String get helpA5 =>
      'We currently operate in Algeria. Enter your address when booking and we will confirm if we can serve your location.';

  @override
  String get helpA6 =>
      'You can reach our support team through the contact options on this screen. We are available 7 days a week to help you.';

  @override
  String get settingsNotificationsTitle => 'Notifications';

  @override
  String get settingsNotifications => 'Push notifications';

  @override
  String get settingsNotificationsSubtitle =>
      'Receive updates about your reservations';

  @override
  String get settingsNotificationsEnabled => 'Notifications enabled';

  @override
  String get settingsNotificationsDisabled => 'Notifications disabled';

  @override
  String get settingsAboutTitle => 'About';

  @override
  String settingsAppVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsVersionInfo =>
      'TempClean helps you manage your water tank cleaning reservations.';

  @override
  String get profilePersonalInfoTitle => 'Personal information';

  @override
  String get profileFullNameLabel => 'Full name';

  @override
  String get profileFullNamePlaceholder => 'Enter your full name';

  @override
  String get profilePhoneLabel => 'Phone number';

  @override
  String get profileSave => 'Save';

  @override
  String get profileFullNameSaved => 'Full name saved';

  @override
  String get profileErrorLoading => 'Unable to load profile. Please try again.';

  @override
  String get profileErrorSaving => 'Unable to save profile. Please try again.';

  @override
  String get profileSessionExpired =>
      'Your session has expired. Please log in again.';

  @override
  String get profileInvalidFullName =>
      'Full name must contain at least one character.';

  @override
  String get profileFirstNameLabel => 'First name';

  @override
  String get profileFirstNamePlaceholder => 'Enter your first name';

  @override
  String get profileLastNameLabel => 'Last name';

  @override
  String get profileLastNamePlaceholder => 'Enter your last name';

  @override
  String get profileInvalidFirstName => 'First name is required.';

  @override
  String get profileInvalidNameLength =>
      'Full name must not exceed 120 characters.';

  @override
  String get profilePhoneReadOnlyHint => 'Phone number cannot be changed.';

  @override
  String get profileFallbackName => 'User';

  @override
  String get profileAvatarImageLabel => 'Profile photo';

  @override
  String get profileAvatarEditLabel => 'Edit profile photo';

  @override
  String get profileAvatarGalleryAction => 'Choose from gallery';

  @override
  String get profileAvatarRemoveAction => 'Remove photo';

  @override
  String get profileAvatarCancelAction => 'Cancel';

  @override
  String get profileAvatarSaved => 'Profile photo updated';

  @override
  String get profileAvatarRemoved => 'Profile photo removed';

  @override
  String get profileAvatarSaveError =>
      'Could not load this photo. Please try again.';

  @override
  String get profileAvatarUploading => 'Uploading photo…';

  @override
  String get profileAvatarRemoveError =>
      'Could not remove the photo. Please try again.';

  @override
  String get profileLogout => 'Log out';

  @override
  String profileVersion(String version) {
    return 'Version $version';
  }

  @override
  String get reservationScheduledCleaning => 'Scheduled cleaning';

  @override
  String get reservationCleanedOn => 'Cleaned on';

  @override
  String reservationScheduledAt(String date, String time) {
    return 'Scheduled for $date at $time';
  }

  @override
  String get reservationDetailsTitle => 'Reservation details';

  @override
  String get reservationYourProvider => 'Your provider';

  @override
  String get reservationCall => 'Call';

  @override
  String get reservationWhatsApp => 'WhatsApp';

  @override
  String reservationVerifiedReviews(int count) {
    return '$count verified reviews';
  }

  @override
  String get reservationSummarySection => 'Reservation summary';

  @override
  String get reservationTrackingSection => 'Reservation tracking';

  @override
  String get reservationAdditionalInfoSection => 'Additional information';

  @override
  String get reservationCreatedDate => 'Reservation date';

  @override
  String get reservationTrackingRequestSent => 'Request sent';

  @override
  String get reservationTrackingSearching => 'Your team is getting ready';

  @override
  String get reservationTrackingProviderAssigned => 'Provider assigned';

  @override
  String get reservationTrackingAppointmentConfirmed => 'Appointment confirmed';

  @override
  String get reservationTrackingServiceDone => 'Service completed';

  @override
  String get reservationTrackingInProgress => 'In progress';

  @override
  String get reservationTrackingSearchingHint =>
      'We are organizing your service with a team suited to your request.';

  @override
  String reservationPhotosMore(int count) {
    return '+$count';
  }

  @override
  String get cancelReservation => 'Cancel reservation';

  @override
  String get cancelReservationTitle => 'Cancel this reservation?';

  @override
  String get cancelReservationBody =>
      'Are you sure you want to cancel your reservation? This action cannot be undone.';

  @override
  String get cancelReservationWhy => 'Why do you want to cancel?';

  @override
  String get cancelReasonWrong => 'I made a mistake';

  @override
  String get cancelReasonNoNeed => 'I no longer need the service';

  @override
  String get cancelReasonOtherProvider => 'I found another provider';

  @override
  String get cancelReasonOther => 'Other';

  @override
  String get cancelConfirm => 'Confirm cancellation';

  @override
  String get reservationErrorAddressRequired => 'Address required';

  @override
  String get reservationErrorCapacityRequired => 'Capacity required';

  @override
  String get reservationErrorServiceRequired => 'Service required';

  @override
  String get reservationErrorFilterTypeRequired => 'Filter type required';

  @override
  String get reservationErrorPaintDimensions => 'Paint dimensions required';

  @override
  String get reservationErrorSelectService => 'Select at least one service';

  @override
  String reservationErrorPhotosMinimum(int count) {
    return 'Add at least $count photos of the tank';
  }

  @override
  String get reservationPaintSectionTitle => 'Lining dimensions';

  @override
  String get reservationLengthLabel => 'Length';

  @override
  String get reservationWidthLabel => 'Width';

  @override
  String get reservationHeightLabel => 'Height';

  @override
  String get reservationMeasurementConfirm => 'Confirm';

  @override
  String get reservationMeasurementConfirmed => 'Confirmed';

  @override
  String get reservationCapacityHint => 'Example: 2 000';

  @override
  String reservationPhotosCount(int count, int total) {
    return '$count/$total photos';
  }

  @override
  String reservationPhotosMissing(int count) {
    return '$count more photo(s) needed';
  }

  @override
  String reservationMissingFieldsSummary(String fields) {
    return 'Missing fields: $fields';
  }

  @override
  String get cancelBack => 'Back';
}
