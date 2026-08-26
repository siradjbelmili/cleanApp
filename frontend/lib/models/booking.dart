/// Simple data model for a booking shown on the Home screen.
///
/// This is intentionally plain (no backend/JSON logic yet) — just enough
/// structure to feed the [BookingCard] widget with mock data.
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

  /// Static mock data standing in for a future API call.
  /// Date is shown as a date only — never a time.
  static const Booking mock = Booking(
    status: 'En recherche',
    title: 'Nettoyage + maintenance',
    tags: ['Bache a eau', '5000L',],
    location: 'Constantine, Ain Smara',
    date: '29 Juil 2026',
  );
}