# 💧 TempClean — Water Tank Cleaning on Demand

[![Tests](https://github.com/siradjbelmili/cleanApp/actions/workflows/tests.yml/badge.svg)](https://github.com/siradjbelmili/cleanApp/actions/workflows/tests.yml)
![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![TypeScript](https://img.shields.io/badge/TypeScript-3178C6?logo=typescript&logoColor=white)
![Fastify](https://img.shields.io/badge/Fastify-000000?logo=fastify&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?logo=postgresql&logoColor=white)

🌐 **Project page:** https://siradjbelmili.github.io/cleanApp/

<p align="center"><img src="docs/screenshots/showcase.webp" alt="TempClean app screens" width="100%"></p>

**TempClean** is a full-stack mobile app that lets people in Algeria book a professional water-tank cleaning in a few taps, and lets verified technicians receive and manage those jobs.

> Built solo, end to end — Flutter mobile app + TypeScript REST API + PostgreSQL.

---

## ✨ Features

**For clients**
- 📱 **Passwordless login** with phone number + one-time code (OTP)
- 🧾 **Smart booking form** — tank type (citerne / bâche à eau), orientation, capacity, and extra services (filter install, pump maintenance, painting, manhole cover)
- 💰 **Live price estimate** calculated from tank type, capacity and selected services
- 📍 **Location picker** — type an address, use current GPS position, or drop a pin on the map (OpenStreetMap)
- 📸 **Photo upload** of the tank (up to 5 photos) so the technician can prepare
- 🔄 **Reservation tracking** — searching → confirmed → completed / cancelled, with history and details
- 🌍 **Three languages** — French, English and Arabic
- 👤 **Profile** with avatar, personal info and language preference

**For technicians (workers)**
- Worker profiles with a **verification flow** (pending → approved / rejected)
- Before / after photos for each job
- Ratings from clients

---

## 🛠 Tech Stack

| Layer | Technologies |
|---|---|
| Mobile app | **Flutter** (Dart), flutter_map, geolocator, image_picker, flutter_secure_storage, i18n (ARB) |
| Backend API | **Node.js 20**, **TypeScript**, **Fastify 5**, Zod validation, JOSE (JWT) |
| Database | **PostgreSQL** with **Prisma ORM** (versioned migrations + seed data) |
| Quality | **Vitest** (backend), **flutter_test** (app), ESLint, Prettier, **GitHub Actions** CI on every push |

---

## 🏗 Architecture

```
cleanApp/
├── backend/                 # TypeScript REST API
│   ├── prisma/              # Schema, migrations, seed (58 wilayas, services)
│   ├── src/
│   │   ├── config/          # Env validation
│   │   ├── middleware/      # Auth guard, rate limiting
│   │   └── modules/
│   │       ├── auth/        # OTP, registration, sessions (access + refresh tokens)
│   │       ├── reservation/ # Booking, pricing, status lifecycle
│   │       ├── uploads/     # Reservation photos & avatars
│   │       ├── user/        # Profile & language preference
│   │       └── worker/      # Worker profiles & verification
│   └── tests/               # 16 API & service test suites
└── frontend/                # Flutter app
    ├── lib/
    │   ├── screens/         # Home, reservation flow, history, profile, auth
    │   ├── services/        # API clients, auth state, location, storage
    │   ├── models/          # Reservation, pricing, user profile…
    │   ├── widgets/         # Reusable UI components
    │   └── l10n/            # FR / EN / AR translations
    └── test/                # 20+ widget & unit tests
```

### Security highlights
- OTP codes are **hashed with a server-side pepper**, expire, and have attempt limits and resend cooldowns
- Short-lived **access tokens + rotating refresh tokens**; tokens stored in secure storage on device
- **Rate limiting** on authentication routes
- All request bodies validated with **Zod**; uploaded files get server-generated keys (no user-controlled paths)

---

## 🚀 Getting Started

### Backend
```bash
cd backend
cp .env.example .env        # fill in your PostgreSQL URL and secrets
npm install
npx prisma migrate dev      # create the database schema
npx prisma db seed          # load wilayas & services
npm run dev                 # API on http://127.0.0.1:3000
```

Run the tests:
```bash
npm test
```

### Mobile app
```bash
cd frontend
flutter pub get
flutter run
```

---

## 📸 Screenshots

| Home | Booking | My reservations |
|:---:|:---:|:---:|
| <img src="docs/screenshots/home.webp" width="230" alt="Home screen"> | <img src="docs/screenshots/booking.webp" width="230" alt="Booking form"> | <img src="docs/screenshots/reservations.webp" width="230" alt="Reservations list"> |
| **Reservation tracking** | **Booking confirmed** | **Technician view** |
| <img src="docs/screenshots/details.webp" width="230" alt="Reservation details"> | <img src="docs/screenshots/confirmation.webp" width="230" alt="Confirmation"> | <img src="docs/screenshots/technician.webp" width="230" alt="Technician job details"> |

---

## 👤 Author

**Siradj Belmili** — [@siradjbelmili](https://github.com/siradjbelmili)
