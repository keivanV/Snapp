# Safaro (سفرو) — Ride-Hailing Demo App (Flutter)

A polished, feature-rich ride-hailing demo built with Flutter. Persian (RTL) UI, glassmorphism design, dark/light themes, live map, traffic-aware routing, motorbike & car requests, driver rating, trip history, wallet, and a safety/support centre that monitors every moment of a trip.

> Demo notice: drivers, traffic levels and payments are simulated. Maps, search and routing use free public services (OpenStreetMap tiles, Nominatim, OSRM) and degrade gracefully to offline fallbacks.

## Features

**Accounts & profile**
- Phone + OTP login flow (demo: any 4-digit code), onboarding name step
- Profile with avatar styles, loyalty level, saved Home/Work places, emergency contact
- Dark / light mode, notification & sound toggles, auto-share trip

**Requesting a ride**
- Choose origin and destination by **searching a place name** (Nominatim + built-in Tehran gazetteer) or by **picking a point on the map** (center-pin with reverse geocoding)
- Vehicle types: **Motorbike**, Economy, Comfort, Premium — each with live ETA and fare
- Options: women-driver preference, quiet ride, promo codes (`SAFARO20`, `WELCOME`, `FRIDAY`), payment by cash or wallet
- Radar-style driver search, driver card with plate, rating, trip PIN, secure call, live trip sharing, cancel

**Smart routing**
- Real routes from OSRM (with alternatives) or synthetic offline routes
- Time-of-day **traffic model** colours every road segment (free / medium / heavy)
- Shows the **fastest** (by traffic) and **nearest** (shortest distance) routes side by side, with delay estimates and demand-based surge

**During the trip**
- Live driver movement on the map, speed, distance covered, traffic ahead, ETA
- SOS emergency button with operator hand-off

**Support & safety monitoring**
- Every moment is logged as a timestamped event: request → driver assigned → driver arrived → **passenger boarded (PIN verified)** → trip started → checkpoints → traffic changes → deviations/stops → arrival → payment
- Live monitor screen: telemetry (speed, GPS accuracy, route adherence, battery), step tracker, event timeline
- Demo tools to simulate **route deviation** and **unusual stop** and watch the system react
- Operator console demo (all active trips on one live map with alerts)
- Support chat with quick replies, FAQ, report-a-problem and lost-item flows

**After the trip**
- Rate the driver (1–5 stars), pick tags, write a review, add a tip
- Trip history with filters, stats, full trip detail (map, fare breakdown, rating, monitoring report), repeat trip
- Wallet with top-up, promo codes and transactions

**More features**
- Live "nearby drivers" on the map (bikes & cars moving around you; filtered by the selected vehicle type)
- In-trip chat with the driver (quick replies + auto answers)
- Fare breakdown sheet (base, distance, time, demand surge, discount)
- Notification centre with unread badge (ride updates, promos, safety tips, wallet)
- Invite friends: personal referral code + redeem a friend's code for wallet credit
- 7-day spending chart, achievements/badges and favourite drivers

**3D store (walk-in shopping)**
- Tapping a store opens a first-person 3D shop: you walk in through the sliding glass door and the camera glides to each aisle
- Real shelves (style follows the chain: steel / candy-stripe / wood / glass) and **fridges & freezer with glass doors that swing open** with cold mist
- Tap any product → it jumps off the shelf along a curved path (spinning and shrinking) into the 3D basket; the basket bounces, shows `+۱` and the counter badge pops
- Shelves visibly empty as stock drops (live simulation still runs); out-of-stock items show «تمام شد»
- Drag to look around, swipe / arrow buttons / section tabs to walk to another aisle, top-right button switches back to the classic list view
- Pure Flutter (`CustomPainter` + a tiny perspective renderer in `lib/widgets/store_3d_view.dart`) — no new packages

## Visual design system (v3)

- **Livelier palette** – white + green (Snapp-style): fresh green accents on clean white backgrounds in light mode (the default) and deep green-black in dark mode. The map gets an atmosphere overlay (colour wash, vignette, bottom fade, slow light sweep), tinted tiles and a radar-pulse "you are here" marker (`widgets/map_fx.dart`).
- **Ride ⇄ Shop switcher** – a glass pill (`widgets/mode_switcher.dart`) at the top of both map screens. One tap flips the whole first tab between the ride map and the store map (slide + scale + fade); the bottom navigation bar changes its first item (سفر / فروشگاه) and accent colour with it. The wallet, trips, support and profile tabs are shared. Switching is disabled while a ride is in progress.
- **Cleaner routes** (`widgets/route_layer.dart`) – soft glow + white casing + gradient core; the line draws itself when it appears; a comet-like light flows along the part still to be travelled; other route options are thin muted lines; the already-driven part turns grey. While the driver is approaching, the trip route is quiet and only the approach route is vivid.
- **Less clutter** – fewer and smaller nearby vehicles, compact round pins with a pulsing halo, thinner dotted walking links, one-row vehicle picker and a slim traffic chip in the planning panel.
- **Every store looks different** – each chain has its own identity in the 2D shelf view *and* the 3D tour:
  - **افق کوروش** (hyper): warehouse – steel columns, orange racking beams, hazard-stripe base, hanging sale pennants, yellow safety lines; angled header.
  - **جانبو** (jumbo): festive – sunburst + confetti header with scalloped edge, polka-dot floor, balloons, colourful bunting, "تخفیف" starbursts.
  - **هفت** (local): cosy corner shop – brick walls, glowing string lights, framed pictures, plants, woven rug, hanging herbs; awning under the header.
  - **دیلی** (fresh): modern & airy – cool LED rings, living green walls, glowing floor rings, glass windows; very round header with bubbles.
  Each chain also has its own wall/floor/ceiling colours (charcoal warehouse · sunny yellow · wood & brick · mint & white), a colour grade over the whole scene, big wall signage (brand panels, price boards, chalkboard menu with jars), page background colour, and its own sky, fog, vignette and floor (`store_3d_view.dart`) and header pattern (`chain_style.dart`).
- **Aurora background** – drifting colour glows + faint dot grid on every main screen (`widgets/fx.dart`).
- **Glass cards / buttons / floating navigation bar** – gradient glass surfaces, glossy buttons with spring press feedback, sliding gradient indicator.
- **Motion helpers** – `ShineSweep`, `Floating`, `PopIn`, `GlowPulse`, `StarField`, `FadeSlide`, depth page transitions.

## New pro features (v4)

- **Live order tracking** (`screens/order_tracking_screen.dart`) – after a store checkout you land on a live map: status timeline (ثبت → جمع‌آوری → بسته‌بندی → پیک در راه → تحویل), countdown ETA, a courier that rides from the store to you along the glowing route, courier card with call/chat, and a delivery notification.
- **Safaro Club + daily lucky wheel** (`screens/club_screen.dart`) – points for every ride (+10) and store order (+5), four levels (برنزی / نقره‌ای / طلایی / الماس) with a progress bar, a once-a-day spinning prize wheel (wallet credit or bonus points), and exchange of points for wallet credit. Shortcut tile on the ride map + card in the profile.
- **Scheduled rides** (`screens/schedule_screen.dart`) – from the planning panel tap «رزرو برای بعد», pick day + time and the booking is saved (persisted). Manage bookings from the profile; «شروع الان» re-opens the plan for that trip.
- **Split the fare** – the fare-details sheet now lets you divide the fare between 1–4 passengers and copies a ready "your share" message.

## Android location (important)

`flutter create` does not add location permissions. After creating the platform folders run
`setup.bat` (Windows) / `./setup.sh`, or add these lines inside `<manifest>` of
`android/app/src/main/AndroidManifest.xml`, just above `<application`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
```

Then fully reinstall the app (stop + `flutter run`), not hot-reload.

## Getting started

Requirements: Flutter 3.22+ (Dart 3.3+).

```bash
# Linux / macOS
chmod +x setup.sh && ./setup.sh

# Windows
setup.bat

flutter run
```

The setup script runs `flutter create .` (to generate the `android/`, `ios/`, `web/` folders), adds the Android `INTERNET` permission, and runs `flutter pub get`.

Manual alternative:

```bash
flutter create --project-name safaro --org com.example --platforms=android,ios,web .
flutter pub get
flutter run
```

Add this line to `android/app/src/main/AndroidManifest.xml` (above `<application`) if it is missing:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

## Location

The app reads the device GPS for the pickup point (tap the location button on the map). On the web, allow location access when the browser asks (works on `localhost`/HTTPS). Android needs the location permissions in `AndroidManifest.xml` (added by `setup.sh`):

```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
```

## Contact

- Website: https://keivanvafaee.ir
- Telegram: [@keyvan767](https://t.me/keyvan767)

## Project structure

```
lib/
├── main.dart                 # app entry, theme + RTL locale
├── core/                     # theme, Persian/Jalali formatting, visual helpers
├── models/models.dart        # Place, Trip, Driver, RouteOption, TripEvent, ...
├── services/geo_service.dart # search, reverse geocode, routing, traffic model
├── state/app_state.dart      # app state + ride lifecycle simulation
├── widgets/                  # glass cards, buttons, route_layer, mode_switcher, dialogs, store_3d_view (3D shop)
└── screens/                  # splash, login, map home, search, rating,
                              # history, wallet, profile, support, monitor, operator
```

## Using real services in production

- Replace the simulated driver/ride lifecycle in `AppState` with your backend (WebSocket / Firebase).
- Replace the demo traffic model in `Traffic` with a real traffic provider.
- Use your own tile server, OSRM and Nominatim instances (the public ones have usage limits and are for demos only).
- Add real SMS OTP and a payment gateway.

## Credits

Map data © OpenStreetMap contributors · Routing by OSRM · Search by Nominatim.
