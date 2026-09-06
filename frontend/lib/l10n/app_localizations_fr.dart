// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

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
  String get paintingService => 'Peinture résine';

  @override
  String get paintingServiceSubtitle =>
      'Peinture de protection du réservoir (fourniture et pose)';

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
  String get leaveReservationTitle => 'Quitter la réservation ?';

  @override
  String get leaveReservationMessage =>
      'Les modifications apportées seront perdues.';

  @override
  String get stayOnReservation => 'Annuler';

  @override
  String get leaveReservation => 'Quitter';

  @override
  String get appDisplayName => 'TempClean';

  @override
  String get welcomeTitle => 'Connectez-vous à TempClean';

  @override
  String get welcomeSubtitle => 'Entrez votre numéro pour continuer.';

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
  String get otpSubtitlePrefix => 'Entrez le code à 6 chiffres envoyé au';

  @override
  String get confirmButton => 'Confirmer';

  @override
  String get resendPrompt => 'Vous n\'avez pas reçu le code ?';

  @override
  String get resendCode => 'Renvoyer le code';

  @override
  String get contactSupportLink => 'Contacter le support';

  @override
  String get nameTitle => 'Quel est votre prénom ?';

  @override
  String get nameSubtitle =>
      'Nous l\'utiliserons pour personnaliser votre expérience.';

  @override
  String get nameLabel => 'Votre prénom';

  @override
  String get namePlaceholder => 'Entrez votre nom ici';

  @override
  String get summaryTitle => 'Récapitulatif';

  @override
  String get summaryReservoirLabel => 'RÉSERVOIR';

  @override
  String get summaryTypeRow => 'Type';

  @override
  String get summaryOrientationRow => 'Orientation';

  @override
  String get summaryCapacityRow => 'Capacité';

  @override
  String get summaryServicesLabel => 'SERVICES SÉLECTIONNÉS';

  @override
  String get summaryNoPhotos => 'Aucune photo ajoutée';

  @override
  String get summaryNoNotes => 'Aucune information ajoutée';

  @override
  String get summaryNoAddress => 'Adresse non renseignée';

  @override
  String get summaryConfirmButton => 'Confirmer la réservation';

  @override
  String get summaryEditButton => 'Modifier ma réservation';

  @override
  String get confirmationTitle => 'Nous avons bien reçu\nvotre demande';

  @override
  String get confirmationBodyLine1 =>
      'Notre équipe recherche actuellement le prestataire le plus adapté à votre demande.';

  @override
  String get confirmationBodyLine2 =>
      'Vous recevrez une notification dès que votre réservation sera prise en charge.';

  @override
  String get confirmationTrackButton => 'Suivre ma réservation';

  @override
  String get confirmationHomeButton => 'Retour à l\'accueil';

  @override
  String get reservationsTitle => 'Mes réservations';

  @override
  String reservationsCount(int count) {
    return '$count réservations';
  }

  @override
  String get reservationFilterToutes => 'Toutes';

  @override
  String get reservationFilterEnRecherche => 'En recherche';

  @override
  String get reservationFilterConfirmees => 'Confirmées';

  @override
  String get reservationFilterTerminees => 'Terminées';

  @override
  String get reservationFilterAnnulees => 'Annulées';

  @override
  String get reservationStatusSearching => 'En recherche';

  @override
  String get reservationStatusConfirmed => 'Confirmée';

  @override
  String get reservationStatusCompleted => 'Terminée';

  @override
  String get reservationStatusCancelled => 'Annulée';

  @override
  String get profileHello => 'Bonjour,';

  @override
  String get profilePersonalInfo => 'Informations personnelles';

  @override
  String get profileLanguage => 'Langue';

  @override
  String get languagePickerTitle => 'Choisissez votre langue';

  @override
  String get languagePickerHint =>
      'La langue est enregistrée sur votre compte et appliquée immédiatement.';

  @override
  String get profileAccountTitle => 'Mon compte';

  @override
  String get profileMyReservations => 'Mes réservations';

  @override
  String get profileSettings => 'Paramètres';

  @override
  String get profileHelp => 'Aide';

  @override
  String get profileAbout => 'À propos';

  @override
  String get settingsNotificationsTitle => 'Notifications';

  @override
  String get settingsNotifications => 'Notifications push';

  @override
  String get settingsNotificationsSubtitle =>
      'Recevez des mises à jour sur vos réservations';

  @override
  String get settingsNotificationsEnabled => 'Notifications activées';

  @override
  String get settingsNotificationsDisabled => 'Notifications désactivées';

  @override
  String get settingsAboutTitle => 'À propos';

  @override
  String settingsAppVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsVersionInfo =>
      'TempClean vous aide à gérer vos réservations de nettoyage de réservoir d\'eau.';

  @override
  String get profilePersonalInfoTitle => 'Informations personnelles';

  @override
  String get profileFullNameLabel => 'Nom complet';

  @override
  String get profileFullNamePlaceholder => 'Entrez votre nom complet';

  @override
  String get profilePhoneLabel => 'Numéro de téléphone';

  @override
  String get profileSave => 'Enregistrer';

  @override
  String get profileFullNameSaved => 'Nom complet enregistré';

  @override
  String get profileErrorLoading =>
      'Impossible de charger le profil. Veuillez réessayer.';

  @override
  String get profileErrorSaving =>
      'Impossible d\'enregistrer le profil. Veuillez réessayer.';

  @override
  String get profileSessionExpired =>
      'Votre session a expiré. Veuillez vous reconnecter.';

  @override
  String get profileInvalidFullName =>
      'Le nom complet doit contenir au moins un caractère.';

  @override
  String get profileLogout => 'Déconnexion';

  @override
  String profileVersion(String version) {
    return 'Version $version';
  }

  @override
  String get reservationScheduledCleaning => 'Nettoyage prévu';

  @override
  String get reservationCleanedOn => 'Nettoyé le';

  @override
  String get reservationDetailsTitle => 'Détails de la réservation';

  @override
  String get reservationYourProvider => 'Votre prestataire';

  @override
  String get reservationCall => 'Appeler';

  @override
  String get reservationWhatsApp => 'WhatsApp';

  @override
  String reservationVerifiedReviews(int count) {
    return '$count avis vérifiés';
  }

  @override
  String get reservationSummarySection => 'Résumé de la réservation';

  @override
  String get reservationTrackingSection => 'Suivi de la réservation';

  @override
  String get reservationAdditionalInfoSection => 'Informations supplémentaires';

  @override
  String get reservationCreatedDate => 'Date de réservation';

  @override
  String get reservationTrackingRequestSent => 'Demande envoyée';

  @override
  String get reservationTrackingSearching => 'Recherche d\'un prestataire';

  @override
  String get reservationTrackingProviderAssigned => 'Prestataire attribué';

  @override
  String get reservationTrackingAppointmentConfirmed => 'Rendez-vous confirmé';

  @override
  String get reservationTrackingServiceDone => 'Service terminé';

  @override
  String get reservationTrackingInProgress => 'En cours';

  @override
  String get reservationTrackingSearchingHint =>
      'Nous recherchons actuellement un prestataire disponible.';

  @override
  String reservationPhotosMore(int count) {
    return '+$count';
  }

  @override
  String get cancelReservation => 'Annuler la réservation';

  @override
  String get cancelReservationTitle => 'Annuler cette réservation ?';

  @override
  String get cancelReservationBody =>
      'Êtes-vous sûr de vouloir annuler votre réservation ? Cette action est irréversible.';

  @override
  String get cancelReservationWhy => 'Pourquoi souhaitez-vous annuler ?';

  @override
  String get cancelReasonWrong => 'Je me suis trompé';

  @override
  String get cancelReasonNoNeed => 'Je n\'ai plus besoin du service';

  @override
  String get cancelReasonOtherProvider => 'J\'ai trouvé un autre prestataire';

  @override
  String get cancelReasonOther => 'Autre';

  @override
  String get cancelConfirm => 'Confirmer l\'annulation';

  @override
  String get cancelBack => 'Retour';
}
