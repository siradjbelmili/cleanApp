class Booking {
  final String status;
  final String title;
  final List<String> tags;
  final String location;
  final String date;

  const Booking({
    required this.status,
    required this.title,
    required this.tags,
    required this.location,
    required this.date,
  });

  static const Booking mock = Booking(
    status: 'En recherche',
    title: 'Nettoyage + maintenance',
    tags: ['Réservoir 1500L', 'Inspection', 'Désinfection'],
    location: 'Paris 11',
    date: 'Aujourd’hui · 14:30',
  );
}
