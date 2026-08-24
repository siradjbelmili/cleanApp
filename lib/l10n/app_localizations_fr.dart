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
}
