import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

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
    Locale('ar'),
    Locale('en'),
    Locale('fr'),
  ];

  /// Greeting at the top of the Home screen hero, with the user's first name.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour, {userName} 👋'**
  String heroGreeting(String userName);

  /// Main headline in the Home screen hero banner.
  ///
  /// In fr, this message translates to:
  /// **'Besoin de nettoyer votre réservoir d\'eau ?'**
  String get heroHeadline;

  /// Subtext under the hero headline.
  ///
  /// In fr, this message translates to:
  /// **'Réservez un nettoyage professionnel en quelques clics.'**
  String get heroSubtitle;

  /// Call-to-action button label in the hero banner.
  ///
  /// In fr, this message translates to:
  /// **'Réserver maintenant'**
  String get heroCta;

  /// Section header title above the recent bookings list on Home.
  ///
  /// In fr, this message translates to:
  /// **'Réservations récentes'**
  String get recentBookingsTitle;

  /// Link/button to view all items in a section (used generically across screens).
  ///
  /// In fr, this message translates to:
  /// **'Voir tout'**
  String get seeAll;

  /// Empty state for the recent bookings section on Home.
  ///
  /// In fr, this message translates to:
  /// **'Aucune réservation pour le moment'**
  String get homeNoReservations;

  /// Heading above the support/help card on Home.
  ///
  /// In fr, this message translates to:
  /// **'Besoin d\'aide ?'**
  String get needHelpTitle;

  /// Title inside the support card.
  ///
  /// In fr, this message translates to:
  /// **'Contacter le support'**
  String get supportTitle;

  /// First part of the support card subtitle, before the bold '7j/7'.
  ///
  /// In fr, this message translates to:
  /// **'Notre équipe est disponible '**
  String get supportSubtitlePrefix;

  /// Bold middle part of the support card subtitle.
  ///
  /// In fr, this message translates to:
  /// **'7j/7'**
  String get supportSubtitleBold;

  /// Last part of the support card subtitle, after the bold '7j/7'.
  ///
  /// In fr, this message translates to:
  /// **' pour vous aider.'**
  String get supportSubtitleSuffix;

  /// Button label to contact support.
  ///
  /// In fr, this message translates to:
  /// **'Contacter'**
  String get contactButton;

  /// Trust badge label: verified technicians.
  ///
  /// In fr, this message translates to:
  /// **'Techniciens vérifiés'**
  String get trustVerifiedTechs;

  /// Trust badge label: certified water.
  ///
  /// In fr, this message translates to:
  /// **'Eau certifiée'**
  String get trustCertifiedWater;

  /// Trust badge label: guaranteed punctuality.
  ///
  /// In fr, this message translates to:
  /// **'Ponctuel garanti'**
  String get trustPunctual;

  /// Bottom navigation label: Home tab.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get navHome;

  /// Bottom navigation label: Reservations tab.
  ///
  /// In fr, this message translates to:
  /// **'Réservations'**
  String get navReservations;

  /// Bottom navigation label: Profile tab.
  ///
  /// In fr, this message translates to:
  /// **'Profil'**
  String get navProfile;

  /// Header title on the Reservation form screen.
  ///
  /// In fr, this message translates to:
  /// **'Réserver un nettoyage'**
  String get reservationTitle;

  /// Section label above the address input.
  ///
  /// In fr, this message translates to:
  /// **'Adresse'**
  String get addressLabel;

  /// Placeholder text inside the address input.
  ///
  /// In fr, this message translates to:
  /// **'Ex: 12 Rue Didouche Mourad, Alger'**
  String get addressPlaceholder;

  /// Button to auto-fill the address using device location.
  ///
  /// In fr, this message translates to:
  /// **'Utiliser ma position actuelle'**
  String get useCurrentLocation;

  /// Section label above the tank type segmented control.
  ///
  /// In fr, this message translates to:
  /// **'Type de réservoir'**
  String get tankTypeLabel;

  /// Tank type option: Citerne.
  ///
  /// In fr, this message translates to:
  /// **'Citerne'**
  String get tankTypeCiterne;

  /// Tank type option: Bâche à eau.
  ///
  /// In fr, this message translates to:
  /// **'Bâche à eau'**
  String get tankTypeBacheAEau;

  /// Section label above the orientation selector.
  ///
  /// In fr, this message translates to:
  /// **'Orientation du réservoir'**
  String get orientationLabel;

  /// Tank orientation option: vertical.
  ///
  /// In fr, this message translates to:
  /// **'Verticale'**
  String get orientationVerticale;

  /// Tank orientation option: horizontal.
  ///
  /// In fr, this message translates to:
  /// **'Horizontale'**
  String get orientationHorizontale;

  /// Section label above the capacity dropdown.
  ///
  /// In fr, this message translates to:
  /// **'Capacité du réservoir'**
  String get capacityLabel;

  /// Title of the bottom sheet used to pick a tank capacity.
  ///
  /// In fr, this message translates to:
  /// **'Choisir la capacité'**
  String get capacityPickerTitle;

  /// Section label above the list of selectable services.
  ///
  /// In fr, this message translates to:
  /// **'Prestation souhaitée'**
  String get serviceLabel;

  /// No description provided for @cleaningService.
  ///
  /// In fr, this message translates to:
  /// **'Nettoyage et désinfection'**
  String get cleaningService;

  /// No description provided for @cleaningServiceSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Nettoyage complet du réservoir'**
  String get cleaningServiceSubtitle;

  /// No description provided for @filterService.
  ///
  /// In fr, this message translates to:
  /// **'Installation d\'un filtre'**
  String get filterService;

  /// No description provided for @filterServiceSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Pose et raccordement d\'un filtre à eau'**
  String get filterServiceSubtitle;

  /// No description provided for @pumpService.
  ///
  /// In fr, this message translates to:
  /// **'Maintenance de la pompe'**
  String get pumpService;

  /// No description provided for @pumpServiceSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Vérification et entretien du système de pompage.'**
  String get pumpServiceSubtitle;

  /// No description provided for @paintingService.
  ///
  /// In fr, this message translates to:
  /// **'Peinture résine'**
  String get paintingService;

  /// No description provided for @paintingServiceSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Peinture de protection du réservoir (fourniture et pose)'**
  String get paintingServiceSubtitle;

  /// No description provided for @tamponService.
  ///
  /// In fr, this message translates to:
  /// **'Installation d\'un tampon'**
  String get tamponService;

  /// No description provided for @tamponServiceSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Pose et installation d\'un tampon'**
  String get tamponServiceSubtitle;

  /// No description provided for @simpleFilter.
  ///
  /// In fr, this message translates to:
  /// **'Filtre simple'**
  String get simpleFilter;

  /// No description provided for @doubleFilter.
  ///
  /// In fr, this message translates to:
  /// **'Filtre double'**
  String get doubleFilter;

  /// No description provided for @tripleFilter.
  ///
  /// In fr, this message translates to:
  /// **'Filtre triple'**
  String get tripleFilter;

  /// Section label above the photo upload box.
  ///
  /// In fr, this message translates to:
  /// **'Photos du réservoir'**
  String get photosLabel;

  /// Helper text under the photos section label.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez des photos de l\'intérieur et de l\'extérieur du réservoir'**
  String get photosHelper;

  /// Main label inside the photo upload box.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter des photos'**
  String get addPhotos;

  /// Hint text inside the photo upload box about the max count.
  ///
  /// In fr, this message translates to:
  /// **'Jusqu\'à 5 photos'**
  String get photosMaxHint;

  /// Section label above the additional info text area.
  ///
  /// In fr, this message translates to:
  /// **'Informations complémentaires'**
  String get additionalInfoLabel;

  /// Small badge marking a field as optional.
  ///
  /// In fr, this message translates to:
  /// **'Optionnel'**
  String get optionalBadge;

  /// Placeholder inside the additional info text area.
  ///
  /// In fr, this message translates to:
  /// **'Décrivez votre réservoir ou signalez tout problème particulier...'**
  String get additionalInfoPlaceholder;

  /// Helper hint under the additional info text area.
  ///
  /// In fr, this message translates to:
  /// **'Ces informations aideront le technicien à mieux préparer son intervention.'**
  String get additionalInfoHint;

  /// Label above the estimated price in the bottom bar.
  ///
  /// In fr, this message translates to:
  /// **'Prix estimé'**
  String get estimatedPriceLabel;

  /// Tag next to the price indicating payment happens after service.
  ///
  /// In fr, this message translates to:
  /// **'Paiement après le service'**
  String get paymentAfterService;

  /// Primary CTA button at the bottom of the reservation form.
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get continueButton;

  /// Title of the confirmation dialog shown before leaving the reservation form.
  ///
  /// In fr, this message translates to:
  /// **'Quitter la réservation ?'**
  String get leaveReservationTitle;

  /// Message of the confirmation dialog shown before leaving the reservation form.
  ///
  /// In fr, this message translates to:
  /// **'Les modifications apportées seront perdues.'**
  String get leaveReservationMessage;

  /// Action that closes the leave-reservation confirmation dialog.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get stayOnReservation;

  /// Action that confirms leaving the reservation form.
  ///
  /// In fr, this message translates to:
  /// **'Quitter'**
  String get leaveReservation;

  /// Application name shown on the auth splash screen.
  ///
  /// In fr, this message translates to:
  /// **'TempClean'**
  String get appDisplayName;

  /// Heading on the welcome auth screen.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous à TempClean'**
  String get welcomeTitle;

  /// Subtitle on the welcome auth screen.
  ///
  /// In fr, this message translates to:
  /// **'Entrez votre numéro pour continuer.'**
  String get welcomeSubtitle;

  /// Label above the phone number field.
  ///
  /// In fr, this message translates to:
  /// **'Numéro de téléphone'**
  String get phoneNumberLabel;

  /// Placeholder in the phone number field.
  ///
  /// In fr, this message translates to:
  /// **'5X XX XX XX'**
  String get phoneNumberPlaceholder;

  /// Introductory text for the legal consent footer.
  ///
  /// In fr, this message translates to:
  /// **'En continuant, vous acceptez nos '**
  String get legalPrefix;

  /// Terms of service link text.
  ///
  /// In fr, this message translates to:
  /// **'Conditions d\'utilisation'**
  String get legalTerms;

  /// Connector between the legal links.
  ///
  /// In fr, this message translates to:
  /// **' et notre '**
  String get legalAnd;

  /// Privacy policy link text.
  ///
  /// In fr, this message translates to:
  /// **'Politique de confidentialité'**
  String get legalPrivacy;

  /// Heading on the OTP verification screen.
  ///
  /// In fr, this message translates to:
  /// **'Vérification du numéro'**
  String get otpTitle;

  /// Introductory text above the OTP phone number.
  ///
  /// In fr, this message translates to:
  /// **'Entrez le code à 6 chiffres envoyé au'**
  String get otpSubtitlePrefix;

  /// OTP confirmation button label.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer'**
  String get confirmButton;

  /// Prompt above the resend-code action.
  ///
  /// In fr, this message translates to:
  /// **'Vous n\'avez pas reçu le code ?'**
  String get resendPrompt;

  /// Resend-code action label.
  ///
  /// In fr, this message translates to:
  /// **'Renvoyer le code'**
  String get resendCode;

  /// Support link on the OTP screen.
  ///
  /// In fr, this message translates to:
  /// **'Contacter le support'**
  String get contactSupportLink;

  /// No description provided for @nameTitle.
  ///
  /// In fr, this message translates to:
  /// **'Quel est votre prénom ?'**
  String get nameTitle;

  /// No description provided for @nameSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Nous l\'utiliserons pour personnaliser votre expérience.'**
  String get nameSubtitle;

  /// No description provided for @nameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Votre prénom'**
  String get nameLabel;

  /// No description provided for @namePlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Entrez votre nom ici'**
  String get namePlaceholder;

  /// No description provided for @summaryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Récapitulatif'**
  String get summaryTitle;

  /// No description provided for @summaryReservoirLabel.
  ///
  /// In fr, this message translates to:
  /// **'RÉSERVOIR'**
  String get summaryReservoirLabel;

  /// No description provided for @summaryTypeRow.
  ///
  /// In fr, this message translates to:
  /// **'Type'**
  String get summaryTypeRow;

  /// Summary row label for tank orientation.
  ///
  /// In fr, this message translates to:
  /// **'Orientation'**
  String get summaryOrientationRow;

  /// No description provided for @summaryCapacityRow.
  ///
  /// In fr, this message translates to:
  /// **'Capacité'**
  String get summaryCapacityRow;

  /// No description provided for @summaryServicesLabel.
  ///
  /// In fr, this message translates to:
  /// **'SERVICES SÉLECTIONNÉS'**
  String get summaryServicesLabel;

  /// No description provided for @summaryNoPhotos.
  ///
  /// In fr, this message translates to:
  /// **'Aucune photo ajoutée'**
  String get summaryNoPhotos;

  /// No description provided for @summaryNoNotes.
  ///
  /// In fr, this message translates to:
  /// **'Aucune information ajoutée'**
  String get summaryNoNotes;

  /// No description provided for @summaryNoAddress.
  ///
  /// In fr, this message translates to:
  /// **'Adresse non renseignée'**
  String get summaryNoAddress;

  /// No description provided for @summaryConfirmButton.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer la réservation'**
  String get summaryConfirmButton;

  /// No description provided for @summaryEditButton.
  ///
  /// In fr, this message translates to:
  /// **'Modifier ma réservation'**
  String get summaryEditButton;

  /// No description provided for @confirmationTitle.
  ///
  /// In fr, this message translates to:
  /// **'Demande enregistrée'**
  String get confirmationTitle;

  /// No description provided for @confirmationBodyLine1.
  ///
  /// In fr, this message translates to:
  /// **'Votre demande est bien enregistrée. Nous préparons votre intervention et nous vous informerons dès que votre équipe sera confirmée.'**
  String get confirmationBodyLine1;

  /// No description provided for @confirmationBodyLine2.
  ///
  /// In fr, this message translates to:
  /// **'Vous pourrez suivre l\'avancement de votre intervention à tout moment.'**
  String get confirmationBodyLine2;

  /// No description provided for @confirmationTrackButton.
  ///
  /// In fr, this message translates to:
  /// **'Suivre ma réservation'**
  String get confirmationTrackButton;

  /// No description provided for @confirmationHomeButton.
  ///
  /// In fr, this message translates to:
  /// **'Retour à l\'accueil'**
  String get confirmationHomeButton;

  /// Title of the Reservations history screen header.
  ///
  /// In fr, this message translates to:
  /// **'Mes réservations'**
  String get reservationsTitle;

  /// Reservation count badge in the reservations header.
  ///
  /// In fr, this message translates to:
  /// **'{count} réservations'**
  String reservationsCount(int count);

  /// Filter chip: all reservations.
  ///
  /// In fr, this message translates to:
  /// **'Toutes'**
  String get reservationFilterToutes;

  /// Retry button on error states.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get commonRetry;

  /// Error shown when the session has expired.
  ///
  /// In fr, this message translates to:
  /// **'Session expirée. Veuillez vous reconnecter.'**
  String get errorSessionExpired;

  /// Error when the reservation history cannot be loaded.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger vos réservations.'**
  String get errorLoadReservations;

  /// Offline/connection error loading the reservation history.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger vos réservations. Vérifiez votre connexion.'**
  String get errorLoadReservationsConnection;

  /// Error when reservation details cannot be loaded.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les détails de la réservation.'**
  String get errorLoadDetails;

  /// Offline/connection error loading reservation details.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les détails de la réservation. Vérifiez votre connexion.'**
  String get errorLoadDetailsConnection;

  /// Offline/connection error cancelling a reservation.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'annuler la réservation. Vérifiez votre connexion.'**
  String get errorCancelConnection;

  /// Empty state on the reservation history screen.
  ///
  /// In fr, this message translates to:
  /// **'Aucune réservation pour le moment'**
  String get reservationHistoryEmpty;

  /// Generic error asking the user to try again.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue. Veuillez réessayer.'**
  String get errorUnexpectedRetry;

  /// Generic error mentioning the connection.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue. Veuillez vérifier votre connexion et réessayer.'**
  String get errorUnexpectedConnection;

  /// Error when the reservation cannot be created.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de créer la réservation. Veuillez réessayer.'**
  String get errorCreateReservation;

  /// Error when no cleaning services are available.
  ///
  /// In fr, this message translates to:
  /// **'Services non disponibles. Veuillez réessayer.'**
  String get errorServicesUnavailable;

  /// Validation error for an invalid phone number.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez entrer un numéro de téléphone valide.'**
  String get errorInvalidPhone;

  /// Title of the generic error dialog.
  ///
  /// In fr, this message translates to:
  /// **'Erreur'**
  String get errorDialogTitle;

  /// OK button of the generic error dialog.
  ///
  /// In fr, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// Summary card heading: reservoir tank.
  ///
  /// In fr, this message translates to:
  /// **'Réservoir'**
  String get summaryTankCardTitle;

  /// Summary row label for GPS coordinates.
  ///
  /// In fr, this message translates to:
  /// **'Coordonnées'**
  String get summaryCoordinatesRow;

  /// Summary card heading: selected services.
  ///
  /// In fr, this message translates to:
  /// **'Services sélectionnés'**
  String get summaryServicesCardTitle;

  /// Summary card heading: additional information.
  ///
  /// In fr, this message translates to:
  /// **'Informations complémentaires'**
  String get summaryAdditionalInfoCardTitle;

  /// Summary card heading: photos.
  ///
  /// In fr, this message translates to:
  /// **'Photos'**
  String get summaryPhotosCardTitle;

  /// Note under the estimated price on the summary screen.
  ///
  /// In fr, this message translates to:
  /// **'Le prix final sera confirmé après validation par notre équipe.'**
  String get summaryFinalPriceNote;

  /// Status while reservation photos upload.
  ///
  /// In fr, this message translates to:
  /// **'Envoi des photos…'**
  String get summaryUploadingPhotos;

  /// Status while reservation photos upload, with progress.
  ///
  /// In fr, this message translates to:
  /// **'Envoi des photos… ({current}/{total})'**
  String summaryUploadingPhotosProgress(Object current, Object total);

  /// Status while the reservation is created.
  ///
  /// In fr, this message translates to:
  /// **'Confirmation de la réservation…'**
  String get summaryConfirming;

  /// Heading of the location picker screen.
  ///
  /// In fr, this message translates to:
  /// **'Où se trouve votre réservoir d’eau ?'**
  String get locationTitle;

  /// Search button of the location picker.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher'**
  String get locationSearchButton;

  /// Label of the currently selected map position.
  ///
  /// In fr, this message translates to:
  /// **'Position sélectionnée'**
  String get locationSelectedPosition;

  /// Button opening the app settings when permission is denied.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get locationOpenSettings;

  /// Helper text for the address search field.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez une adresse puis appuyez sur « Rechercher ».'**
  String get locationSearchHint;

  /// Banner button enabling location when permission is not granted.
  ///
  /// In fr, this message translates to:
  /// **'Activer'**
  String get locationEnableAction;

  /// Loading label while the selected address is reverse-geocoded.
  ///
  /// In fr, this message translates to:
  /// **'Recherche de l’adresse…'**
  String get locationResolvingAddress;

  /// Tooltip of the edit-address button.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get locationEditAction;

  /// Filter chip: searching.
  ///
  /// In fr, this message translates to:
  /// **'En recherche'**
  String get reservationFilterEnRecherche;

  /// Filter chip: confirmed.
  ///
  /// In fr, this message translates to:
  /// **'Confirmées'**
  String get reservationFilterConfirmees;

  /// Filter chip: completed.
  ///
  /// In fr, this message translates to:
  /// **'Terminées'**
  String get reservationFilterTerminees;

  /// Filter chip: cancelled.
  ///
  /// In fr, this message translates to:
  /// **'Annulées'**
  String get reservationFilterAnnulees;

  /// Status badge: searching.
  ///
  /// In fr, this message translates to:
  /// **'En recherche'**
  String get reservationStatusSearching;

  /// Status badge: confirmed.
  ///
  /// In fr, this message translates to:
  /// **'Confirmée'**
  String get reservationStatusConfirmed;

  /// Status badge: completed.
  ///
  /// In fr, this message translates to:
  /// **'Terminée'**
  String get reservationStatusCompleted;

  /// Status badge: cancelled.
  ///
  /// In fr, this message translates to:
  /// **'Annulée'**
  String get reservationStatusCancelled;

  /// Greeting line at the top of the Profile screen.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour,'**
  String get profileHello;

  /// Profile menu item: personal information.
  ///
  /// In fr, this message translates to:
  /// **'Informations personnelles'**
  String get profilePersonalInfo;

  /// Profile menu item: language selection.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get profileLanguage;

  /// Heading above the language options on the language selection screen.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez votre langue'**
  String get languagePickerTitle;

  /// Helper text at the bottom of the language selection screen.
  ///
  /// In fr, this message translates to:
  /// **'La langue est enregistrée sur votre compte et appliquée immédiatement.'**
  String get languagePickerHint;

  /// Section title for account-related menu items.
  ///
  /// In fr, this message translates to:
  /// **'Mon compte'**
  String get profileAccountTitle;

  /// Profile menu item: my reservations.
  ///
  /// In fr, this message translates to:
  /// **'Mes réservations'**
  String get profileMyReservations;

  /// Profile menu item: settings.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get profileSettings;

  /// Profile menu item: help.
  ///
  /// In fr, this message translates to:
  /// **'Aide'**
  String get profileHelp;

  /// Profile menu item: about.
  ///
  /// In fr, this message translates to:
  /// **'À propos'**
  String get profileAbout;

  /// Section header for FAQ.
  ///
  /// In fr, this message translates to:
  /// **'Questions fréquentes'**
  String get helpFaqTitle;

  /// Section header for contact options.
  ///
  /// In fr, this message translates to:
  /// **'Contacter le support'**
  String get helpContactTitle;

  /// WhatsApp contact option title.
  ///
  /// In fr, this message translates to:
  /// **'Discuter avec nous'**
  String get helpWhatsAppTitle;

  /// WhatsApp contact option subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Réponses rapides via WhatsApp'**
  String get helpWhatsAppSubtitle;

  /// Error message when WhatsApp cannot be launched.
  ///
  /// In fr, this message translates to:
  /// **'WhatsApp n\'est pas disponible sur cet appareil.'**
  String get helpWhatsAppUnavailable;

  /// Phone call contact option title.
  ///
  /// In fr, this message translates to:
  /// **'Appeler le support'**
  String get helpCallTitle;

  /// Phone call contact option subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Parlez directement avec notre équipe'**
  String get helpCallSubtitle;

  /// Error message when phone calls cannot be launched.
  ///
  /// In fr, this message translates to:
  /// **'Les appels téléphoniques ne sont pas disponibles sur cet appareil.'**
  String get helpCallUnavailable;

  /// Email contact option title.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer un email'**
  String get helpEmailTitle;

  /// Email contact option subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Obtenez de l\'aide par email'**
  String get helpEmailSubtitle;

  /// Error message when email cannot be launched.
  ///
  /// In fr, this message translates to:
  /// **'Les emails ne sont pas disponibles sur cet appareil.'**
  String get helpEmailUnavailable;

  /// Support hours section title.
  ///
  /// In fr, this message translates to:
  /// **'Horaires de support'**
  String get helpSupportHoursTitle;

  /// Support hours text.
  ///
  /// In fr, this message translates to:
  /// **'7j/7 de 8h à 20h'**
  String get helpSupportHours;

  /// Helper text at the bottom of the help screen.
  ///
  /// In fr, this message translates to:
  /// **'Besoin de plus d\'aide ? Contactez-nous à tout moment.'**
  String get helpVersionInfo;

  /// Title of the notifications screen.
  ///
  /// In fr, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// Empty state heading on the notifications screen.
  ///
  /// In fr, this message translates to:
  /// **'Aucune notification'**
  String get notificationsEmptyTitle;

  /// Empty state subtitle on the notifications screen.
  ///
  /// In fr, this message translates to:
  /// **'Vous recevrez ici les mises à jour sur vos réservations.'**
  String get notificationsEmptySubtitle;

  /// FAQ question 1.
  ///
  /// In fr, this message translates to:
  /// **'Comment réserver un nettoyage ?'**
  String get helpQ1;

  /// FAQ question 2.
  ///
  /// In fr, this message translates to:
  /// **'Comment suivre ma réservation ?'**
  String get helpQ2;

  /// FAQ question 3.
  ///
  /// In fr, this message translates to:
  /// **'Puis-je annuler ma réservation ?'**
  String get helpQ3;

  /// FAQ question 4.
  ///
  /// In fr, this message translates to:
  /// **'Combien coûte un nettoyage ?'**
  String get helpQ4;

  /// FAQ question 5.
  ///
  /// In fr, this message translates to:
  /// **'Où proposez-vous vos services ?'**
  String get helpQ5;

  /// FAQ question 6.
  ///
  /// In fr, this message translates to:
  /// **'Comment contacter le support ?'**
  String get helpQ6;

  /// FAQ answer 1.
  ///
  /// In fr, this message translates to:
  /// **'Allez à l\'écran d\'accueil et appuyez sur \"Réserver maintenant\". Remplissez les détails de votre réservoir, sélectionnez les services dont vous avez besoin, et confirmez votre réservation. Vous recevrez une confirmation une fois la demande soumise.'**
  String get helpA1;

  /// FAQ answer 2.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrez l\'application et allez dans \"Mes réservations\" via la navigation en bas. Vous verrez le statut de chaque réservation : en recherche, confirmée, en cours, ou terminée.'**
  String get helpA2;

  /// FAQ answer 3.
  ///
  /// In fr, this message translates to:
  /// **'Oui, vous pouvez annuler une réservation depuis l\'écran des détails. Appuyez sur \"Annuler la réservation\" et sélectionnez une raison. Notez que les annulations peuvent ne pas être possibles après le début du service.'**
  String get helpA3;

  /// FAQ answer 4.
  ///
  /// In fr, this message translates to:
  /// **'Le prix dépend du type de réservoir, de la capacité et des services sélectionnés. Vous verrez un prix estimé avant de confirmer votre réservation. Le paiement s\'effectue après le service.'**
  String get helpA4;

  /// FAQ answer 5.
  ///
  /// In fr, this message translates to:
  /// **'Nous opérons actuellement en Algérie. Entrez votre adresse lors de la réservation et nous confirmerons si nous pouvons desservir votre lieu.'**
  String get helpA5;

  /// FAQ answer 6.
  ///
  /// In fr, this message translates to:
  /// **'Vous pouvez contacter notre équipe de support via les options sur cet écran. Nous sommes disponibles 7j/7 pour vous aider.'**
  String get helpA6;

  /// Section header for notification settings.
  ///
  /// In fr, this message translates to:
  /// **'Notifications'**
  String get settingsNotificationsTitle;

  /// Settings option: push notifications.
  ///
  /// In fr, this message translates to:
  /// **'Notifications push'**
  String get settingsNotifications;

  /// Subtitle for push notifications setting.
  ///
  /// In fr, this message translates to:
  /// **'Recevez des mises à jour sur vos réservations'**
  String get settingsNotificationsSubtitle;

  /// Snackbar message when notifications are enabled.
  ///
  /// In fr, this message translates to:
  /// **'Notifications activées'**
  String get settingsNotificationsEnabled;

  /// Snackbar message when notifications are disabled.
  ///
  /// In fr, this message translates to:
  /// **'Notifications désactivées'**
  String get settingsNotificationsDisabled;

  /// Section header for about information.
  ///
  /// In fr, this message translates to:
  /// **'À propos'**
  String get settingsAboutTitle;

  /// App version in settings.
  ///
  /// In fr, this message translates to:
  /// **'Version {version}'**
  String settingsAppVersion(String version);

  /// Helper text at the bottom of the settings screen.
  ///
  /// In fr, this message translates to:
  /// **'TempClean vous aide à gérer vos réservations de nettoyage de réservoir d\'eau.'**
  String get settingsVersionInfo;

  /// Title of the personal information screen.
  ///
  /// In fr, this message translates to:
  /// **'Informations personnelles'**
  String get profilePersonalInfoTitle;

  /// Label for the full name field.
  ///
  /// In fr, this message translates to:
  /// **'Nom complet'**
  String get profileFullNameLabel;

  /// Placeholder for the full name field.
  ///
  /// In fr, this message translates to:
  /// **'Entrez votre nom complet'**
  String get profileFullNamePlaceholder;

  /// Label for the phone number field.
  ///
  /// In fr, this message translates to:
  /// **'Numéro de téléphone'**
  String get profilePhoneLabel;

  /// Save button label.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get profileSave;

  /// Success message when full name is saved.
  ///
  /// In fr, this message translates to:
  /// **'Nom complet enregistré'**
  String get profileFullNameSaved;

  /// Error message when loading the profile fails.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger le profil. Veuillez réessayer.'**
  String get profileErrorLoading;

  /// Error message when saving the profile fails.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'enregistrer le profil. Veuillez réessayer.'**
  String get profileErrorSaving;

  /// Message when the session has expired.
  ///
  /// In fr, this message translates to:
  /// **'Votre session a expiré. Veuillez vous reconnecter.'**
  String get profileSessionExpired;

  /// Error message when the full name is empty.
  ///
  /// In fr, this message translates to:
  /// **'Le nom complet doit contenir au moins un caractère.'**
  String get profileInvalidFullName;

  /// Label for the first name field.
  ///
  /// In fr, this message translates to:
  /// **'Prénom'**
  String get profileFirstNameLabel;

  /// Placeholder for the first name field.
  ///
  /// In fr, this message translates to:
  /// **'Entrez votre prénom'**
  String get profileFirstNamePlaceholder;

  /// Label for the last name field.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get profileLastNameLabel;

  /// Placeholder for the last name field.
  ///
  /// In fr, this message translates to:
  /// **'Entrez votre nom'**
  String get profileLastNamePlaceholder;

  /// Error message when the first name is empty.
  ///
  /// In fr, this message translates to:
  /// **'Le prénom est obligatoire.'**
  String get profileInvalidFirstName;

  /// Error message when the combined full name exceeds 120 characters.
  ///
  /// In fr, this message translates to:
  /// **'Le nom complet ne doit pas dépasser 120 caractères.'**
  String get profileInvalidNameLength;

  /// Helper text under the read-only phone field.
  ///
  /// In fr, this message translates to:
  /// **'Le numéro de téléphone ne peut pas être modifié.'**
  String get profilePhoneReadOnlyHint;

  /// Fallback display name shown when the user has no stored name.
  ///
  /// In fr, this message translates to:
  /// **'Utilisateur'**
  String get profileFallbackName;

  /// Accessibility label for the profile avatar.
  ///
  /// In fr, this message translates to:
  /// **'Photo de profil'**
  String get profileAvatarImageLabel;

  /// Accessibility label and tooltip for the avatar edit button.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la photo de profil'**
  String get profileAvatarEditLabel;

  /// Bottom-sheet action: pick an avatar from the gallery.
  ///
  /// In fr, this message translates to:
  /// **'Choisir depuis la galerie'**
  String get profileAvatarGalleryAction;

  /// Bottom-sheet action: remove the current avatar photo.
  ///
  /// In fr, this message translates to:
  /// **'Retirer la photo'**
  String get profileAvatarRemoveAction;

  /// Bottom-sheet action: dismiss the avatar options.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get profileAvatarCancelAction;

  /// Snackbar when the avatar is saved.
  ///
  /// In fr, this message translates to:
  /// **'Photo de profil mise à jour'**
  String get profileAvatarSaved;

  /// Snackbar when the avatar is removed.
  ///
  /// In fr, this message translates to:
  /// **'Photo de profil retirée'**
  String get profileAvatarRemoved;

  /// Snackbar when the avatar cannot be read or saved.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger cette photo. Veuillez réessayer.'**
  String get profileAvatarSaveError;

  /// Accessibility label while the avatar is uploading.
  ///
  /// In fr, this message translates to:
  /// **'Envoi de la photo…'**
  String get profileAvatarUploading;

  /// Snackbar when the avatar removal fails.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de retirer la photo. Veuillez réessayer.'**
  String get profileAvatarRemoveError;

  /// Profile button: log out of the account.
  ///
  /// In fr, this message translates to:
  /// **'Déconnexion'**
  String get profileLogout;

  /// App version label at the bottom of the Profile screen.
  ///
  /// In fr, this message translates to:
  /// **'Version {version}'**
  String profileVersion(String version);

  /// Label preceding the scheduled cleaning date/time on a confirmed reservation.
  ///
  /// In fr, this message translates to:
  /// **'Nettoyage prévu'**
  String get reservationScheduledCleaning;

  /// Label preceding the actual completion date on a completed reservation.
  ///
  /// In fr, this message translates to:
  /// **'Nettoyé le'**
  String get reservationCleanedOn;

  /// Scheduled cleaning date and time on a confirmed reservation card.
  ///
  /// In fr, this message translates to:
  /// **'Prévu le {date} à {time}'**
  String reservationScheduledAt(String date, String time);

  /// Title of the reservation details / tracking screen.
  ///
  /// In fr, this message translates to:
  /// **'Détails de la réservation'**
  String get reservationDetailsTitle;

  /// Section title for the assigned provider card.
  ///
  /// In fr, this message translates to:
  /// **'Votre prestataire'**
  String get reservationYourProvider;

  /// Call provider button label. Action is not wired yet.
  ///
  /// In fr, this message translates to:
  /// **'Appeler'**
  String get reservationCall;

  /// WhatsApp provider button label. Action is not wired yet.
  ///
  /// In fr, this message translates to:
  /// **'WhatsApp'**
  String get reservationWhatsApp;

  /// Provider review count, e.g. 122 avis vérifiés.
  ///
  /// In fr, this message translates to:
  /// **'{count} avis vérifiés'**
  String reservationVerifiedReviews(int count);

  /// Section header for the reservation summary card.
  ///
  /// In fr, this message translates to:
  /// **'Résumé de la réservation'**
  String get reservationSummarySection;

  /// Section header for the reservation tracking stepper.
  ///
  /// In fr, this message translates to:
  /// **'Suivi de la réservation'**
  String get reservationTrackingSection;

  /// Section header for additional notes.
  ///
  /// In fr, this message translates to:
  /// **'Informations supplémentaires'**
  String get reservationAdditionalInfoSection;

  /// Label for the reservation creation date.
  ///
  /// In fr, this message translates to:
  /// **'Date de réservation'**
  String get reservationCreatedDate;

  /// Tracking step: request sent.
  ///
  /// In fr, this message translates to:
  /// **'Demande envoyée'**
  String get reservationTrackingRequestSent;

  /// Tracking step: searching for a provider.
  ///
  /// In fr, this message translates to:
  /// **'Votre équipe se prépare'**
  String get reservationTrackingSearching;

  /// Tracking step: provider assigned.
  ///
  /// In fr, this message translates to:
  /// **'Prestataire attribué'**
  String get reservationTrackingProviderAssigned;

  /// Tracking step: appointment confirmed.
  ///
  /// In fr, this message translates to:
  /// **'Rendez-vous confirmé'**
  String get reservationTrackingAppointmentConfirmed;

  /// Tracking step: service completed.
  ///
  /// In fr, this message translates to:
  /// **'Service terminé'**
  String get reservationTrackingServiceDone;

  /// Badge on the current tracking step.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get reservationTrackingInProgress;

  /// Hint shown under the searching tracking step.
  ///
  /// In fr, this message translates to:
  /// **'Nous organisons votre intervention avec une équipe adaptée à votre demande.'**
  String get reservationTrackingSearchingHint;

  /// Overlay on the last photo thumbnail when more photos exist.
  ///
  /// In fr, this message translates to:
  /// **'+{count}'**
  String reservationPhotosMore(int count);

  /// Destructive button that opens the cancel confirmation sheet.
  ///
  /// In fr, this message translates to:
  /// **'Annuler la réservation'**
  String get cancelReservation;

  /// Title of the cancel reservation bottom sheet.
  ///
  /// In fr, this message translates to:
  /// **'Annuler cette réservation ?'**
  String get cancelReservationTitle;

  /// Warning text in the cancel reservation bottom sheet.
  ///
  /// In fr, this message translates to:
  /// **'Êtes-vous sûr de vouloir annuler votre réservation ? Cette action est irréversible.'**
  String get cancelReservationBody;

  /// Prompt above the cancel-reason radio list.
  ///
  /// In fr, this message translates to:
  /// **'Pourquoi souhaitez-vous annuler ?'**
  String get cancelReservationWhy;

  /// Cancel reason: made a mistake.
  ///
  /// In fr, this message translates to:
  /// **'Je me suis trompé'**
  String get cancelReasonWrong;

  /// Cancel reason: no longer need the service.
  ///
  /// In fr, this message translates to:
  /// **'Je n\'ai plus besoin du service'**
  String get cancelReasonNoNeed;

  /// Cancel reason: found another provider.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai trouvé un autre prestataire'**
  String get cancelReasonOtherProvider;

  /// Cancel reason: other.
  ///
  /// In fr, this message translates to:
  /// **'Autre'**
  String get cancelReasonOther;

  /// Confirm cancellation button in the bottom sheet.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer l\'annulation'**
  String get cancelConfirm;

  /// Inline validation error: address missing on the reservation form.
  ///
  /// In fr, this message translates to:
  /// **'Adresse requise'**
  String get reservationErrorAddressRequired;

  /// Inline validation error: tank capacity missing on the reservation form.
  ///
  /// In fr, this message translates to:
  /// **'Capacité requise'**
  String get reservationErrorCapacityRequired;

  /// Validation error: no cleaning service selected.
  ///
  /// In fr, this message translates to:
  /// **'Service requis'**
  String get reservationErrorServiceRequired;

  /// Validation error: filter type not chosen while the filter service is selected.
  ///
  /// In fr, this message translates to:
  /// **'Type de filtre requis'**
  String get reservationErrorFilterTypeRequired;

  /// Validation error: paint measurements missing while the painting service is selected.
  ///
  /// In fr, this message translates to:
  /// **'Dimensions de peinture requises'**
  String get reservationErrorPaintDimensions;

  /// Validation error prompting to select at least one service.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez au moins un service'**
  String get reservationErrorSelectService;

  /// Validation/helper message requiring a minimum number of tank photos.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez au moins {count} photos du réservoir'**
  String reservationErrorPhotosMinimum(int count);

  /// Section title for the paint/coating measurement inputs.
  ///
  /// In fr, this message translates to:
  /// **'Dimensions du revêtement'**
  String get reservationPaintSectionTitle;

  /// Input label for the tank length measurement.
  ///
  /// In fr, this message translates to:
  /// **'Longueur'**
  String get reservationLengthLabel;

  /// Input label for the tank width measurement.
  ///
  /// In fr, this message translates to:
  /// **'Largeur'**
  String get reservationWidthLabel;

  /// Input label for the tank height measurement.
  ///
  /// In fr, this message translates to:
  /// **'Hauteur'**
  String get reservationHeightLabel;

  /// Button confirming the paint measurements.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer'**
  String get reservationMeasurementConfirm;

  /// Button state label once paint measurements are confirmed.
  ///
  /// In fr, this message translates to:
  /// **'Confirmé'**
  String get reservationMeasurementConfirmed;

  /// Hint text for the custom tank capacity field.
  ///
  /// In fr, this message translates to:
  /// **'Exemple: 2 000'**
  String get reservationCapacityHint;

  /// Photo counter below the upload box.
  ///
  /// In fr, this message translates to:
  /// **'{count}/{total} photos'**
  String reservationPhotosCount(int count, int total);

  /// Hint under the photo counter when fewer than the minimum photos were added.
  ///
  /// In fr, this message translates to:
  /// **'Il manque {count} photo(s)'**
  String reservationPhotosMissing(int count);

  /// Banner listing the fields still missing before submitting the reservation.
  ///
  /// In fr, this message translates to:
  /// **'Champs manquants : {fields}'**
  String reservationMissingFieldsSummary(String fields);

  /// Dismiss the cancel reservation bottom sheet.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get cancelBack;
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
      <String>['ar', 'en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
