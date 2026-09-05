/// Represents an Algerian administrative province (wilaya).
///
/// This matches the backend Wilaya reference table. The wilayaId is used
/// when creating reservations.
class Wilaya {
  const Wilaya({
    required this.id,
    required this.code,
    required this.nameFr,
    required this.nameAr,
  });

  final int id;
  final String code;
  final String nameFr;
  final String nameAr;

  /// Algeria's 58 wilayas in the order they appear in the backend seed.
  /// This is static reference data matching the backend Wilaya table.
  static const List<Wilaya> all = [
    Wilaya(id: 1, code: '01', nameFr: 'Adrar', nameAr: 'أدرار'),
    Wilaya(id: 2, code: '02', nameFr: 'Chlef', nameAr: 'الشلف'),
    Wilaya(id: 3, code: '03', nameFr: 'Laghouat', nameAr: 'الأغواط'),
    Wilaya(id: 4, code: '04', nameFr: 'Oum El Bouaghi', nameAr: 'أم البواقي'),
    Wilaya(id: 5, code: '05', nameFr: 'Batna', nameAr: 'باتنة'),
    Wilaya(id: 6, code: '06', nameFr: 'Béjaïa', nameAr: 'بجاية'),
    Wilaya(id: 7, code: '07', nameFr: 'Biskra', nameAr: 'بسكرة'),
    Wilaya(id: 8, code: '08', nameFr: 'Béchar', nameAr: 'بشار'),
    Wilaya(id: 9, code: '09', nameFr: 'Blida', nameAr: 'البليدة'),
    Wilaya(id: 10, code: '10', nameFr: 'Bouira', nameAr: 'البويرة'),
    Wilaya(id: 11, code: '11', nameFr: 'Tamanrasset', nameAr: 'تمنراست'),
    Wilaya(id: 12, code: '12', nameFr: 'Tébessa', nameAr: 'تبسة'),
    Wilaya(id: 13, code: '13', nameFr: 'Tlemcen', nameAr: 'تلمسان'),
    Wilaya(id: 14, code: '14', nameFr: 'Tiaret', nameAr: 'تيارت'),
    Wilaya(id: 15, code: '15', nameFr: 'Tizi Ouzou', nameAr: 'تيزي وزو'),
    Wilaya(id: 16, code: '16', nameFr: 'Alger', nameAr: 'الجزائر'),
    Wilaya(id: 17, code: '17', nameFr: 'Djelfa', nameAr: 'الجلفة'),
    Wilaya(id: 18, code: '18', nameFr: 'Jijel', nameAr: 'جيجل'),
    Wilaya(id: 19, code: '19', nameFr: 'Sétif', nameAr: 'سطيف'),
    Wilaya(id: 20, code: '20', nameFr: 'Saïda', nameAr: 'سعيدة'),
    Wilaya(id: 21, code: '21', nameFr: 'Skikda', nameAr: 'سكيكدة'),
    Wilaya(id: 22, code: '22', nameFr: 'Sidi Bel Abbès', nameAr: 'سيدي بلعباس'),
    Wilaya(id: 23, code: '23', nameFr: 'Annaba', nameAr: 'عنابة'),
    Wilaya(id: 24, code: '24', nameFr: 'Guelma', nameAr: 'قالمة'),
    Wilaya(id: 25, code: '25', nameFr: 'Constantine', nameAr: 'قسنطينة'),
    Wilaya(id: 26, code: '26', nameFr: 'Médéa', nameAr: 'المدية'),
    Wilaya(id: 27, code: '27', nameFr: 'Mostaganem', nameAr: 'مستغانم'),
    Wilaya(id: 28, code: '28', nameFr: "M'Sila", nameAr: 'المسيلة'),
    Wilaya(id: 29, code: '29', nameFr: 'Mascara', nameAr: 'معسكر'),
    Wilaya(id: 30, code: '30', nameFr: 'Ouargla', nameAr: 'ورقلة'),
    Wilaya(id: 31, code: '31', nameFr: 'Oran', nameAr: 'وهران'),
    Wilaya(id: 32, code: '32', nameFr: 'El Bayadh', nameAr: 'البيض'),
    Wilaya(id: 33, code: '33', nameFr: 'Illizi', nameAr: 'إليزي'),
    Wilaya(id: 34, code: '34', nameFr: 'Bordj Bou Arréridj', nameAr: 'برج بوعريريج'),
    Wilaya(id: 35, code: '35', nameFr: 'Boumerdès', nameAr: 'بومرداس'),
    Wilaya(id: 36, code: '36', nameFr: 'El Tarf', nameAr: 'الطارف'),
    Wilaya(id: 37, code: '37', nameFr: 'Tindouf', nameAr: 'تندوف'),
    Wilaya(id: 38, code: '38', nameFr: 'Tissemsilt', nameAr: 'تيسمسيلت'),
    Wilaya(id: 39, code: '39', nameFr: 'El Oued', nameAr: 'الوادي'),
    Wilaya(id: 40, code: '40', nameFr: 'Khenchela', nameAr: 'خنشلة'),
    Wilaya(id: 41, code: '41', nameFr: 'Souk Ahras', nameAr: 'سوق أهراس'),
    Wilaya(id: 42, code: '42', nameFr: 'Tipaza', nameAr: 'تيبازة'),
    Wilaya(id: 43, code: '43', nameFr: 'Mila', nameAr: 'ميلة'),
    Wilaya(id: 44, code: '44', nameFr: 'Aïn Defla', nameAr: 'عين الدفلى'),
    Wilaya(id: 45, code: '45', nameFr: 'Naâma', nameAr: 'النعامة'),
    Wilaya(id: 46, code: '46', nameFr: 'Aïn Témouchent', nameAr: 'عين تموشنت'),
    Wilaya(id: 47, code: '47', nameFr: 'Ghardaïa', nameAr: 'غرداية'),
    Wilaya(id: 48, code: '48', nameFr: 'Relizane', nameAr: 'غليزان'),
    Wilaya(id: 49, code: '49', nameFr: 'Timimoun', nameAr: 'تيميمون'),
    Wilaya(id: 50, code: '50', nameFr: 'Bordj Badji Mokhtar', nameAr: 'برج باجي مختار'),
    Wilaya(id: 51, code: '51', nameFr: 'Ouled Djellal', nameAr: 'أولاد جلال'),
    Wilaya(id: 52, code: '52', nameFr: 'Béni Abbès', nameAr: 'بني عباس'),
    Wilaya(id: 53, code: '53', nameFr: 'In Salah', nameAr: 'عين صالح'),
    Wilaya(id: 54, code: '54', nameFr: 'In Guezzam', nameAr: 'عين قزام'),
    Wilaya(id: 55, code: '55', nameFr: 'Touggourt', nameAr: 'تقرت'),
    Wilaya(id: 56, code: '56', nameFr: 'Djanet', nameAr: 'جانت'),
    Wilaya(id: 57, code: '57', nameFr: "El M'Ghair", nameAr: 'المغير'),
    Wilaya(id: 58, code: '58', nameFr: 'El Meniaa', nameAr: 'المنيعة'),
  ];

  /// Find wilaya by ID. Returns null if not found.
  static Wilaya? findById(int id) {
    try {
      return all.firstWhere((w) => w.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Find wilaya by code (e.g., '16' for Alger). Returns null if not found.
  static Wilaya? findByCode(String code) {
    try {
      return all.firstWhere((w) => w.code == code);
    } catch (_) {
      return null;
    }
  }
}
