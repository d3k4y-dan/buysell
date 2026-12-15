# BuySell

Buy and sell marketplace for Android, iOS and macOS.

## Stack (all free and open source)
| Layer | Choice |
|---|---|
| App | Flutter, Material 3, provider, http, image_picker, url_launcher, shared_preferences |
| API | Java 21, Spring Boot 3.5, Spring Security with JWT, Spring Data JPA |
| Database | PostgreSQL 16, migrations by Flyway |
| Images | Stored on the server's own disk |
| Contact | Phone dialer, WhatsApp link, email: no API keys |
| Location | flutter_map with OpenStreetMap tiles ([policy](https://operations.osmfoundation.org/policies/tiles/)), Nominatim search through the API ([policy](https://operations.osmfoundation.org/policies/nominatim/)), geolocator for the current position; directions open in Google Maps (no API key) |
| Fonts | Arimo (Arial-compatible) and Manrope (SIL OFL), bundled |
| Run/deploy | Docker Compose |

Docker Engine on Linux is free. Docker Desktop on a Mac has licence terms for larger companies;
Colima is an open-source alternative.

## Run it
1. Backend: `cp .env.example .env`, fill in every value, then `docker compose up --build`.
2. App (needs Flutter 3.33+, Xcode for iOS and macOS, Android SDK for Android):

       cd app
       ./setup.sh
       flutter test
       flutter run -d macos          # or an iOS simulator / Android emulator (flutter devices lists them)
       # physical iPhone or Android phone on the same Wi-Fi:
       flutter run --dart-define=API_URL=http://YOUR-COMPUTER-IP:8080

3. Sign in with ADMIN_EMAIL / ADMIN_PASSWORD to see the Admin tab.

### iPhone notes
- Simulator: `open -a Simulator`, then `flutter run`. No Apple account needed.
- Real iPhone: open `app/ios/Runner.xcworkspace` (or `Runner.xcodeproj`), choose your Apple ID under
  Signing & Capabilities, and use a unique bundle identifier. With a free Apple ID the install
  expires after 7 days. TestFlight and the App Store need the paid Apple Developer Program.
- Allow the local network prompt, or the phone cannot reach your computer.

## Database
`users`, `categories`, `listings`, `listing_images`, `favorites`, `reports`.
See `backend/src/main/resources/db/migration/V1__init.sql`.

## API (all under /api; a bearer token is required except for auth and images)
| Method and path | Purpose |
|---|---|
| POST /auth/register, /auth/login | Account |
| GET, PUT /me | Profile |
| GET /categories | Categories |
| GET /places?q | Address search |
| GET /listings?q&categoryId&condition&city&minPrice&maxPrice&sort&page | Browse and search |
| POST /listings; GET, PUT, DELETE /listings/{id} | Manage a listing |
| POST /listings/{id}/images; DELETE .../images/{imageId} | Photos (max 6, 5 MB each) |
| PUT /listings/{id}/sold, /favorite (?value=true/false) | Sold, saved |
| POST /listings/{id}/report | Report |
| GET /me/listings, /me/favorites; GET /images/{name} | My items, saved, photos |
| GET /admin/stats, /users, /listings, /reports | Admin views |
| PUT /admin/users/{id}/blocked; /admin/listings/{id}/removed, /featured; /admin/reports/{id}/resolve | Admin actions |

## Before going public
- Serve the API over HTTPS (Caddy gives free certificates). Android release builds need it.
- Set your own release signing key for Android.
- Back up the database and the uploads volume.
- Not included yet: email verification, password reset, in-app chat.
- The login limiter is in memory and assumes one API instance. Behind a reverse proxy, configure
  forwarded headers so it sees real client addresses.
- macOS does not resize picked photos, so very large originals are rejected by the 5 MB limit.
- App Store review expects apps with sign-up to offer account deletion, and apps with user posts to
  let people block abusive users. Neither is built yet.
- Google Play and the Apple stores charge developer fees. Direct distribution of the APK is free.
