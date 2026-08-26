/// Shared spacing and corner-radius scale so paddings/margins/radii stay
/// consistent across the app instead of being re-typed as magic numbers.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;

  /// Spacing between elements within the same group (e.g. a badge and the
  /// title below it, or two chips next to each other).
  static const double grouped = 12;

  /// Spacing between major sections of the screen (hero -> bookings ->
  /// help -> trust badges).
  static const double section = 32;
}

class AppRadii {
  AppRadii._();

  static const double sm = 8;
  static const double md = 14;
  static const double lg = 16;
  static const double xl = 18;
  static const double pill = 999;
}