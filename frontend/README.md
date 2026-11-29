# TempClean — Flutter app

The mobile client for [TempClean](../README.md): book a professional water-tank cleaning in Algeria, get a live price estimate and track your reservation.

## Highlights

- Phone number + OTP login, tokens kept in secure storage
- Reservation flow: tank type, orientation, capacity, services, photos and location (address, GPS or map pin)
- Reservation history, details and live status tracking
- Profile with avatar and language preference
- French, English and Arabic (`lib/l10n`)

## Project structure

```
lib/
├── screens/     # Home, reservation flow, history, profile, auth
├── services/    # API clients, auth state, location, storage
├── models/      # Reservation, pricing, user profile
├── widgets/     # Reusable UI components
├── theme/       # Colors, spacing, typography
└── l10n/        # FR / EN / AR translations
```

## Run it

```bash
flutter pub get
flutter run
```

The app talks to the API in [`../backend`](../backend) — start it first (see the main README).

## Tests

```bash
flutter test
```
