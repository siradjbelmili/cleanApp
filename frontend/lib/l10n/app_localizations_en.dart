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
  String get confirmationTitle => 'We have received\nyour request';

  @override
  String get confirmationBodyLine1 =>
      'Our team is currently looking for the most suitable provider for your request.';

  @override
  String get confirmationBodyLine2 =>
      'You will receive a notification as soon as your reservation is handled.';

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
  String get reservationTrackingSearching => 'Looking for a provider';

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
      'We are currently looking for an available provider.';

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
  String get cancelBack => 'Back';
}
