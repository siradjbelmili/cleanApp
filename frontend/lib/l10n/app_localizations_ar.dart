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
  String get homeNoReservations => 'لا توجد حجوزات بعد';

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
  String get confirmationTitle => 'تم تسجيل الطلب';

  @override
  String get confirmationBodyLine1 =>
      'تم تسجيل طلبك بنجاح. نحن نجهّز تدخّلنا وسنخطرك فور تأكيد فريقك.';

  @override
  String get confirmationBodyLine2 => 'يمكنك متابعة تقدّم تدخّلك في أي وقت.';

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
  String get commonRetry => 'إعادة المحاولة';

  @override
  String get errorSessionExpired =>
      'انتهت صلاحية جلستك. يرجى إعادة تسجيل الدخول.';

  @override
  String get errorLoadReservations => 'تعذّر تحميل حجوزاتك.';

  @override
  String get errorLoadReservationsConnection =>
      'تعذّر تحميل حجوزاتك. تحقق من اتصالك.';

  @override
  String get errorLoadDetails => 'تعذّر تحميل تفاصيل الحجز.';

  @override
  String get errorLoadDetailsConnection =>
      'تعذّر تحميل تفاصيل الحجز. تحقق من اتصالك.';

  @override
  String get errorCancelConnection => 'تعذّر إلغاء الحجز. تحقق من اتصالك.';

  @override
  String get reservationHistoryEmpty => 'لا توجد حجوزات حالياً';

  @override
  String get errorUnexpectedRetry => 'حدث خطأ ما. يرجى المحاولة مرة أخرى.';

  @override
  String get errorUnexpectedConnection =>
      'حدث خطأ ما. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get errorCreateReservation => 'تعذّر إنشاء الحجز. حاول مرة أخرى.';

  @override
  String get errorServicesUnavailable => 'الخدمات غير متوفرة. حاول مرة أخرى.';

  @override
  String get errorInvalidPhone => 'يرجى إدخال رقم هاتف صحيح.';

  @override
  String get errorDialogTitle => 'خطأ';

  @override
  String get commonOk => 'حسناً';

  @override
  String get summaryTankCardTitle => 'الخزان';

  @override
  String get summaryCoordinatesRow => 'الإحداثيات';

  @override
  String get summaryServicesCardTitle => 'الخدمات المختارة';

  @override
  String get summaryAdditionalInfoCardTitle => 'معلومات إضافية';

  @override
  String get summaryPhotosCardTitle => 'الصور';

  @override
  String get summaryFinalPriceNote =>
      'سيتم تأكيد السعر النهائي بعد المصادقة من طرف فريقنا.';

  @override
  String get summaryUploadingPhotos => 'جارٍ إرسال الصور…';

  @override
  String summaryUploadingPhotosProgress(Object current, Object total) {
    return 'جارٍ إرسال الصور… ($current/$total)';
  }

  @override
  String get summaryConfirming => 'جارٍ تأكيد الحجز…';

  @override
  String get locationTitle => 'أين يقع خزان المياه الخاص بك؟';

  @override
  String get locationSearchButton => 'بحث';

  @override
  String get locationSelectedPosition => 'الموقع المحدد';

  @override
  String get locationOpenSettings => 'الإعدادات';

  @override
  String get locationSearchHint => 'أدخل العنوان ثم اضغط على «بحث».';

  @override
  String get locationEnableAction => 'تفعيل';

  @override
  String get locationResolvingAddress => 'جارٍ البحث عن العنوان…';

  @override
  String get locationEditAction => 'تعديل';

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
  String get helpFaqTitle => 'أسئلة شائعة';

  @override
  String get helpContactTitle => 'اتصل بالدعم';

  @override
  String get helpWhatsAppTitle => 'تواصل معنا';

  @override
  String get helpWhatsAppSubtitle => 'إجابات سريعة عبر واتساب';

  @override
  String get helpWhatsAppUnavailable => 'واتساب غير متوفر على هذا الجهاز.';

  @override
  String get helpCallTitle => 'اتصل بالدعم';

  @override
  String get helpCallSubtitle => 'تحدث مباشرة مع فريقنا';

  @override
  String get helpCallUnavailable =>
      'المكالمات الهاتفية غير متوفرة على هذا الجهاز.';

  @override
  String get helpEmailTitle => 'إرسال بريد إلكتروني';

  @override
  String get helpEmailSubtitle => 'احصل على مساعدة عبر البريد الإلكتروني';

  @override
  String get helpEmailUnavailable =>
      'البريد الإلكتروني غير متوفر على هذا الجهاز.';

  @override
  String get helpSupportHoursTitle => 'ساعات الدعم';

  @override
  String get helpSupportHours => '7 أيام في الأسبوع من 8 صباحاً إلى 8 مساءً';

  @override
  String get helpVersionInfo =>
      'تحتاج إلى مزيد من المساعدة؟ تواصل معنا في أي وقت.';

  @override
  String get notificationsTitle => 'الإشعارات';

  @override
  String get notificationsEmptyTitle => 'لا توجد إشعارات';

  @override
  String get notificationsEmptySubtitle => 'سترى هنا تحديثات حجوزاتك.';

  @override
  String get helpQ1 => 'كيف أحجز تنظيماً؟';

  @override
  String get helpQ2 => 'كيف يمكنني تتبع حجزي؟';

  @override
  String get helpQ3 => 'هل يمكنني إلغاء حجزي؟';

  @override
  String get helpQ4 => 'كم تكلفة التنظيف؟';

  @override
  String get helpQ5 => 'أين تعملون؟';

  @override
  String get helpQ6 => 'كيف أتصل بالدعم؟';

  @override
  String get helpA1 =>
      'اذهب إلى الشاشة الرئيسية واضغط على \"حجز الآن\". املأ تفاصيل خزانك، واختر الخدمات التي تحتاجها، وأكد حجزك. ستتلقى تأكيداً بمجرد إرسال الطلب.';

  @override
  String get helpA2 =>
      'افتح التطبيق وانتقل إلى \"حجوزاتي\" من التنقل السفلي. سترى حالة كل حجز: قيد البحث، مؤكد، جارٍ، أو منتهٍ.';

  @override
  String get helpA3 =>
      'نعم، يمكنك إلغاء الحجز من شاشة تفاصيل الحجز. اضغط على \"إلغاء الحجز\" واختر سبباً. لاحظ أن الإلغاء قد لا يكون ممكناً بعد بدء الخدمة.';

  @override
  String get helpA4 =>
      'السعر يعتمد على نوع الخزان، السعة، والخدمات المختارة. سترى سعراً تقريبياً قبل تأكيد الحجز. يتم الدفع بعد انتهاء الخدمة.';

  @override
  String get helpA5 =>
      'نحن نعمل حالياً في الجزائر. أدخل عنوانك عند الحجز وسنؤكد إذا كنا نستطيع خدمة موقعك.';

  @override
  String get helpA6 =>
      'يمكنك الاتصال بفريق الدعم لدينا عبر الخيارات الموجودة على هذه الشاشة. نحن متاحون 7 أيام في الأسبوع لمساعدتك.';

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
  String get profileFirstNameLabel => 'الاسم الأول';

  @override
  String get profileFirstNamePlaceholder => 'أدخل اسمك الأول';

  @override
  String get profileLastNameLabel => 'اسم العائلة';

  @override
  String get profileLastNamePlaceholder => 'أدخل اسم عائلتك';

  @override
  String get profileInvalidFirstName => 'الاسم الأول مطلوب.';

  @override
  String get profileInvalidNameLength =>
      'يجب ألا يتجاوز الاسم الكامل 120 حرفاً.';

  @override
  String get profilePhoneReadOnlyHint => 'لا يمكن تغيير رقم الهاتف.';

  @override
  String get profileFallbackName => 'مستخدم';

  @override
  String get profileAvatarImageLabel => 'صورة الملف الشخصي';

  @override
  String get profileAvatarEditLabel => 'تعديل صورة الملف الشخصي';

  @override
  String get profileAvatarGalleryAction => 'اختر من المعرض';

  @override
  String get profileAvatarRemoveAction => 'إزالة الصورة';

  @override
  String get profileAvatarCancelAction => 'إلغاء';

  @override
  String get profileAvatarSaved => 'تم تحديث صورة الملف الشخصي';

  @override
  String get profileAvatarRemoved => 'تمت إزالة صورة الملف الشخصي';

  @override
  String get profileAvatarSaveError => 'تعذر تحميل هذه الصورة. حاول مرة أخرى.';

  @override
  String get profileAvatarUploading => 'جارٍ إرسال الصورة…';

  @override
  String get profileAvatarRemoveError => 'تعذر إزالة الصورة. حاول مرة أخرى.';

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
  String reservationScheduledAt(String date, String time) {
    return 'مجدول في $date الساعة $time';
  }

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
  String get reservationTrackingSearching => 'فريقك يستعد';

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
      'ننظّم تدخّلك مع فريق مناسب لطلبك.';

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
  String get reservationErrorAddressRequired => 'العنوان مطلوب';

  @override
  String get reservationErrorCapacityRequired => 'السعة مطلوبة';

  @override
  String get reservationErrorServiceRequired => 'الخدمة مطلوبة';

  @override
  String get reservationErrorFilterTypeRequired => 'نوع الفلتر مطلوب';

  @override
  String get reservationErrorPaintDimensions => 'أبعاد الطلاء مطلوبة';

  @override
  String get reservationErrorSelectService => 'اختر خدمة واحدة على الأقل';

  @override
  String reservationErrorPhotosMinimum(int count) {
    return 'أضف $count صور للخزان على الأقل';
  }

  @override
  String get reservationPaintSectionTitle => 'أبعاد البطانة';

  @override
  String get reservationLengthLabel => 'الطول';

  @override
  String get reservationWidthLabel => 'العرض';

  @override
  String get reservationHeightLabel => 'الارتفاع';

  @override
  String get reservationMeasurementConfirm => 'تأكيد';

  @override
  String get reservationMeasurementConfirmed => 'تم التأكيد';

  @override
  String get reservationCapacityHint => 'مثال: 2 000';

  @override
  String reservationPhotosCount(int count, int total) {
    return '$count/$total صورة';
  }

  @override
  String reservationPhotosMissing(int count) {
    return 'ينقص $count صورة';
  }

  @override
  String reservationMissingFieldsSummary(String fields) {
    return 'حقول ناقصة: $fields';
  }

  @override
  String get cancelBack => 'رجوع';
}
