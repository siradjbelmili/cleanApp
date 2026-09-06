// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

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
  String get leaveReservationTitle => 'Quitter la réservation ?';

  @override
  String get leaveReservationMessage =>
      'Les modifications apportées seront perdues.';

  @override
  String get stayOnReservation => 'Rester';

  @override
  String get leaveReservation => 'Quitter';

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
  String get otpSubtitlePrefix => 'أدخل الرمز المكون من 6 أرقام المرسل إلى';

  @override
  String get confirmButton => 'Confirmer';

  @override
  String get resendPrompt => 'Vous n\'avez pas reçu le code ?';

  @override
  String get resendCode => 'Renvoyer le code';

  @override
  String get contactSupportLink => 'Contacter le support';

  @override
  String get nameTitle => 'ما اسمك الأول؟';

  @override
  String get nameSubtitle => 'سنستخدمه لتخصيص تجربتك.';

  @override
  String get nameLabel => 'اسمك الأول';

  @override
  String get namePlaceholder => 'أدخل اسمك هنا';

  @override
  String get summaryTitle => 'ملخص';

  @override
  String get summaryReservoirLabel => 'الخزان';

  @override
  String get summaryTypeRow => 'النوع';

  @override
  String get summaryOrientationRow => 'الاتجاه';

  @override
  String get summaryCapacityRow => 'السعة';

  @override
  String get summaryServicesLabel => 'الخدمات المختارة';

  @override
  String get summaryNoPhotos => 'لم تتم إضافة صور';

  @override
  String get summaryNoNotes => 'لا توجد معلومات إضافية';

  @override
  String get summaryNoAddress => 'لم يتم تحديد العنوان';

  @override
  String get summaryConfirmButton => 'تأكيد الحجز';

  @override
  String get summaryEditButton => 'تعديل حجزي';

  @override
  String get confirmationTitle => 'لقد استلمنا طلبك';

  @override
  String get confirmationBodyLine1 =>
      'يبحث فريقنا حاليًا عن المزود الأنسب لطلبك.';

  @override
  String get confirmationBodyLine2 => 'ستتلقى إشعارًا بمجرد معالجة حجزك.';

  @override
  String get confirmationTrackButton => 'تتبع حجزي';

  @override
  String get confirmationHomeButton => 'العودة إلى الرئيسية';

  @override
  String get reservationsTitle => 'حجوزاتي';

  @override
  String reservationsCount(int count) {
    return '$count حجوزات';
  }

  @override
  String get reservationFilterToutes => 'الكل';

  @override
  String get reservationFilterEnRecherche => 'قيد البحث';

  @override
  String get reservationFilterConfirmees => 'مؤكدة';

  @override
  String get reservationFilterTerminees => 'منتهية';

  @override
  String get reservationFilterAnnulees => 'ملغاة';

  @override
  String get reservationStatusSearching => 'قيد البحث';

  @override
  String get reservationStatusConfirmed => 'مؤكدة';

  @override
  String get reservationStatusCompleted => 'منتهية';

  @override
  String get reservationStatusCancelled => 'ملغاة';

  @override
  String get profileHello => 'مرحبا،';

  @override
  String get profilePersonalInfo => 'المعلومات الشخصية';

  @override
  String get profileLanguage => 'اللغة';

  @override
  String get languagePickerTitle => 'اختر لغتك';

  @override
  String get languagePickerHint => 'تُحفظ اللغة في حسابك وتُطبَّق فوراً.';

  @override
  String get profileAccountTitle => 'حسابي';

  @override
  String get profileMyReservations => 'حجوزاتي';

  @override
  String get profileSettings => 'الإعدادات';

  @override
  String get profileHelp => 'المساعدة';

  @override
  String get profileAbout => 'حول التطبيق';

  @override
  String get settingsNotificationsTitle => 'الإشعارات';

  @override
  String get settingsNotifications => 'الإشعارات المرسلة';

  @override
  String get settingsNotificationsSubtitle => 'تلقي تحديثات حول حجوزاتك';

  @override
  String get settingsNotificationsEnabled => 'تم تفعيل الإشعارات';

  @override
  String get settingsNotificationsDisabled => 'تم إيقاف الإشعارات';

  @override
  String get settingsAboutTitle => 'حول التطبيق';

  @override
  String settingsAppVersion(String version) {
    return 'الإصدار $version';
  }

  @override
  String get settingsVersionInfo =>
      'TempClean يساعدك على إدارة حجوزات تنظيف خزان الماء الخاصة بك.';

  @override
  String get profilePersonalInfoTitle => 'المعلومات الشخصية';

  @override
  String get profileFullNameLabel => 'الاسم الكامل';

  @override
  String get profileFullNamePlaceholder => 'أدخل اسمك الكامل';

  @override
  String get profilePhoneLabel => 'رقم الهاتف';

  @override
  String get profileSave => 'حفظ';

  @override
  String get profileFullNameSaved => 'تم حفظ الاسم الكامل';

  @override
  String get profileErrorLoading =>
      'لا يمكن تحميل الملف الشخصي. حاول مرة أخرى.';

  @override
  String get profileErrorSaving => 'لا يمكن حفظ الملف الشخصي. حاول مرة أخرى.';

  @override
  String get profileSessionExpired => 'انتهت صلاحية جلستك. يرجى إعادة الاتصال.';

  @override
  String get profileInvalidFullName =>
      'يجب أن يحتوي الاسم الكامل على حرف واحد على الأقل.';

  @override
  String get profileLogout => 'تسجيل الخروج';

  @override
  String profileVersion(String version) {
    return 'الإصدار $version';
  }

  @override
  String get reservationScheduledCleaning => 'التنظيف المجدول';

  @override
  String get reservationCleanedOn => 'تم التنظيف في';

  @override
  String get reservationDetailsTitle => 'تفاصيل الحجز';

  @override
  String get reservationYourProvider => 'مقدم الخدمة';

  @override
  String get reservationCall => 'اتصال';

  @override
  String get reservationWhatsApp => 'واتساب';

  @override
  String reservationVerifiedReviews(int count) {
    return '$count تقييمات موثقة';
  }

  @override
  String get reservationSummarySection => 'ملخص الحجز';

  @override
  String get reservationTrackingSection => 'تتبع الحجز';

  @override
  String get reservationAdditionalInfoSection => 'معلومات إضافية';

  @override
  String get reservationCreatedDate => 'تاريخ الحجز';

  @override
  String get reservationTrackingRequestSent => 'تم إرسال الطلب';

  @override
  String get reservationTrackingSearching => 'البحث عن مقدم خدمة';

  @override
  String get reservationTrackingProviderAssigned => 'تم تعيين مقدم الخدمة';

  @override
  String get reservationTrackingAppointmentConfirmed => 'تم تأكيد الموعد';

  @override
  String get reservationTrackingServiceDone => 'اكتملت الخدمة';

  @override
  String get reservationTrackingInProgress => 'جارٍ';

  @override
  String get reservationTrackingSearchingHint =>
      'نبحث حاليًا عن مقدم خدمة متاح.';

  @override
  String reservationPhotosMore(int count) {
    return '+$count';
  }

  @override
  String get cancelReservation => 'إلغاء الحجز';

  @override
  String get cancelReservationTitle => 'إلغاء هذا الحجز؟';

  @override
  String get cancelReservationBody =>
      'هل أنت متأكد أنك تريد إلغاء حجزك؟ لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get cancelReservationWhy => 'لماذا تريد الإلغاء؟';

  @override
  String get cancelReasonWrong => 'أخطأت في الطلب';

  @override
  String get cancelReasonNoNeed => 'لم أعد بحاجة إلى الخدمة';

  @override
  String get cancelReasonOtherProvider => 'وجدت مقدم خدمة آخر';

  @override
  String get cancelReasonOther => 'أخرى';

  @override
  String get cancelConfirm => 'تأكيد الإلغاء';

  @override
  String get cancelBack => 'رجوع';
}
