import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

/**
 * Algeria's 58 wilayas (administrative provinces), including the 10
 * created in the 2021 reorganization (codes 49-58). This is reference
 * data only — no reservation/user data is touched by this script.
 */
const wilayas: Array<{
  code: string;
  nameFr: string;
  nameAr: string;
  nameEn: string;
}> = [
  { code: '01', nameFr: 'Adrar', nameAr: 'أدرار', nameEn: 'Adrar' },
  { code: '02', nameFr: 'Chlef', nameAr: 'الشلف', nameEn: 'Chlef' },
  { code: '03', nameFr: 'Laghouat', nameAr: 'الأغواط', nameEn: 'Laghouat' },
  {
    code: '04',
    nameFr: 'Oum El Bouaghi',
    nameAr: 'أم البواقي',
    nameEn: 'Oum El Bouaghi',
  },
  { code: '05', nameFr: 'Batna', nameAr: 'باتنة', nameEn: 'Batna' },
  { code: '06', nameFr: 'Béjaïa', nameAr: 'بجاية', nameEn: 'Bejaia' },
  { code: '07', nameFr: 'Biskra', nameAr: 'بسكرة', nameEn: 'Biskra' },
  { code: '08', nameFr: 'Béchar', nameAr: 'بشار', nameEn: 'Bechar' },
  { code: '09', nameFr: 'Blida', nameAr: 'البليدة', nameEn: 'Blida' },
  { code: '10', nameFr: 'Bouira', nameAr: 'البويرة', nameEn: 'Bouira' },
  {
    code: '11',
    nameFr: 'Tamanrasset',
    nameAr: 'تمنراست',
    nameEn: 'Tamanrasset',
  },
  { code: '12', nameFr: 'Tébessa', nameAr: 'تبسة', nameEn: 'Tebessa' },
  { code: '13', nameFr: 'Tlemcen', nameAr: 'تلمسان', nameEn: 'Tlemcen' },
  { code: '14', nameFr: 'Tiaret', nameAr: 'تيارت', nameEn: 'Tiaret' },
  {
    code: '15',
    nameFr: 'Tizi Ouzou',
    nameAr: 'تيزي وزو',
    nameEn: 'Tizi Ouzou',
  },
  { code: '16', nameFr: 'Alger', nameAr: 'الجزائر', nameEn: 'Algiers' },
  { code: '17', nameFr: 'Djelfa', nameAr: 'الجلفة', nameEn: 'Djelfa' },
  { code: '18', nameFr: 'Jijel', nameAr: 'جيجل', nameEn: 'Jijel' },
  { code: '19', nameFr: 'Sétif', nameAr: 'سطيف', nameEn: 'Setif' },
  { code: '20', nameFr: 'Saïda', nameAr: 'سعيدة', nameEn: 'Saida' },
  { code: '21', nameFr: 'Skikda', nameAr: 'سكيكدة', nameEn: 'Skikda' },
  {
    code: '22',
    nameFr: 'Sidi Bel Abbès',
    nameAr: 'سيدي بلعباس',
    nameEn: 'Sidi Bel Abbes',
  },
  { code: '23', nameFr: 'Annaba', nameAr: 'عنابة', nameEn: 'Annaba' },
  { code: '24', nameFr: 'Guelma', nameAr: 'قالمة', nameEn: 'Guelma' },
  {
    code: '25',
    nameFr: 'Constantine',
    nameAr: 'قسنطينة',
    nameEn: 'Constantine',
  },
  { code: '26', nameFr: 'Médéa', nameAr: 'المدية', nameEn: 'Medea' },
  { code: '27', nameFr: 'Mostaganem', nameAr: 'مستغانم', nameEn: 'Mostaganem' },
  { code: '28', nameFr: "M'Sila", nameAr: 'المسيلة', nameEn: "M'Sila" },
  { code: '29', nameFr: 'Mascara', nameAr: 'معسكر', nameEn: 'Mascara' },
  { code: '30', nameFr: 'Ouargla', nameAr: 'ورقلة', nameEn: 'Ouargla' },
  { code: '31', nameFr: 'Oran', nameAr: 'وهران', nameEn: 'Oran' },
  { code: '32', nameFr: 'El Bayadh', nameAr: 'البيض', nameEn: 'El Bayadh' },
  { code: '33', nameFr: 'Illizi', nameAr: 'إليزي', nameEn: 'Illizi' },
  {
    code: '34',
    nameFr: 'Bordj Bou Arréridj',
    nameAr: 'برج بوعريريج',
    nameEn: 'Bordj Bou Arreridj',
  },
  { code: '35', nameFr: 'Boumerdès', nameAr: 'بومرداس', nameEn: 'Boumerdes' },
  { code: '36', nameFr: 'El Tarf', nameAr: 'الطارف', nameEn: 'El Tarf' },
  { code: '37', nameFr: 'Tindouf', nameAr: 'تندوف', nameEn: 'Tindouf' },
  {
    code: '38',
    nameFr: 'Tissemsilt',
    nameAr: 'تيسمسيلت',
    nameEn: 'Tissemsilt',
  },
  { code: '39', nameFr: 'El Oued', nameAr: 'الوادي', nameEn: 'El Oued' },
  { code: '40', nameFr: 'Khenchela', nameAr: 'خنشلة', nameEn: 'Khenchela' },
  {
    code: '41',
    nameFr: 'Souk Ahras',
    nameAr: 'سوق أهراس',
    nameEn: 'Souk Ahras',
  },
  { code: '42', nameFr: 'Tipaza', nameAr: 'تيبازة', nameEn: 'Tipaza' },
  { code: '43', nameFr: 'Mila', nameAr: 'ميلة', nameEn: 'Mila' },
  {
    code: '44',
    nameFr: 'Aïn Defla',
    nameAr: 'عين الدفلى',
    nameEn: 'Ain Defla',
  },
  { code: '45', nameFr: 'Naâma', nameAr: 'النعامة', nameEn: 'Naama' },
  {
    code: '46',
    nameFr: 'Aïn Témouchent',
    nameAr: 'عين تموشنت',
    nameEn: 'Ain Temouchent',
  },
  { code: '47', nameFr: 'Ghardaïa', nameAr: 'غرداية', nameEn: 'Ghardaia' },
  { code: '48', nameFr: 'Relizane', nameAr: 'غليزان', nameEn: 'Relizane' },
  { code: '49', nameFr: 'Timimoun', nameAr: 'تيميمون', nameEn: 'Timimoun' },
  {
    code: '50',
    nameFr: 'Bordj Badji Mokhtar',
    nameAr: 'برج باجي مختار',
    nameEn: 'Bordj Badji Mokhtar',
  },
  {
    code: '51',
    nameFr: 'Ouled Djellal',
    nameAr: 'أولاد جلال',
    nameEn: 'Ouled Djellal',
  },
  {
    code: '52',
    nameFr: 'Béni Abbès',
    nameAr: 'بني عباس',
    nameEn: 'Beni Abbes',
  },
  { code: '53', nameFr: 'In Salah', nameAr: 'عين صالح', nameEn: 'In Salah' },
  {
    code: '54',
    nameFr: 'In Guezzam',
    nameAr: 'عين قزام',
    nameEn: 'In Guezzam',
  },
  { code: '55', nameFr: 'Touggourt', nameAr: 'تقرت', nameEn: 'Touggourt' },
  { code: '56', nameFr: 'Djanet', nameAr: 'جانت', nameEn: 'Djanet' },
  { code: '57', nameFr: "El M'Ghair", nameAr: 'المغير', nameEn: "El M'Ghair" },
  { code: '58', nameFr: 'El Meniaa', nameAr: 'المنيعة', nameEn: 'El Meniaa' },
];

const cleaningServices = [
  {
    key: 'NETTOYAGE',
    name: 'Nettoyage',
    flatPrice: null,
    unitRate: null,
    sortOrder: 1,
  },
  {
    key: 'FILTRE',
    name: 'Filtre',
    flatPrice: 2500,
    unitRate: null,
    sortOrder: 2,
  },
  {
    key: 'POMPE',
    name: 'Pompe',
    flatPrice: 3500,
    unitRate: null,
    sortOrder: 3,
  },
  {
    key: 'PEINTURE',
    name: 'Peinture',
    flatPrice: null,
    unitRate: 1850,
    sortOrder: 4,
  },
  {
    key: 'TAMPON',
    name: 'Tampon',
    flatPrice: 4000,
    unitRate: null,
    sortOrder: 5,
  },
];

async function main(): Promise<void> {
  for (const wilaya of wilayas) {
    await prisma.wilaya.upsert({
      where: { code: wilaya.code },
      update: wilaya,
      create: wilaya,
    });
  }

  console.log(`Seeded ${wilayas.length} wilayas.`);

  for (const service of cleaningServices) {
    await prisma.cleaningService.upsert({
      where: { key: service.key },
      update: service,
      create: service,
    });
  }

  console.log(`Seeded ${cleaningServices.length} cleaning services.`);
}

main()
  .catch((error: unknown) => {
    console.error(error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
