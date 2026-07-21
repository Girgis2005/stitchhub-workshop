# StitchHub

A management system for a liturgical embroidery workshop — the kind of shop that makes
vestments to measure, where every client needs a different set of body measurements
depending on their rank.

Delivered as **two clients over one API**: a bilingual web dashboard and a native Android
app, both talking to the same Node.js backend.

## The problem it solves

The workshop tracked clients, measurements and orders on paper. Measurements differ by
ecclesiastical rank — a deacon needs five, a priest six, a bishop a different six — so a
single flat form doesn't work. Orders have deadlines that matter, and the owner needs to
see them from a phone while away from the shop.

## Features

**Clients**
- CRUD with search across name, phone, church, district and rank
- Measurement sets that change based on the client's rank

| Rank | Measurements |
|---|---|
| Deacon | height, width, upper chest, lower chest, sleeve length |
| Priest | all of the above + head circumference |
| Bishop | the deacon set + cap |

**Places** — venues with an associated set of 1–5 curtains, each with its own dimensions

**Products** — catalog with categories and multi-image upload, gallery view with zoom

**Orders** — linked to a client, with status (new / in progress / ready / delivered),
deadline tracking and countdown

**Accounts** — signup with 6-digit email verification, login, password reset, and a profile
carrying store name, logo and cover image

## Architecture

```
server/                 Node.js + Express + SQLite REST API
├── routes/             auth, clients, places, products, categories, orders
└── database.js         schema and setup

views/ + public/js/     Web dashboard (server-rendered HTML + vanilla JS)

flutter_app/lib/
├── screens/            10 screens mirroring the web feature set
├── services/           api, language, theme, offline sync, notifications
└── config/             API base URL, theming
```

**Backend:** Express, SQLite, JWT auth, bcrypt, Nodemailer for verification codes,
Cloudflare Turnstile CAPTCHA on signup, Multer for image uploads, rate limiting.

**Mobile:** Flutter with offline-first operation — a local SQLite mirror lets the app work
with no connection and sync when it returns. Arabic RTL / English switching, light and dark
themes with 24 accent colours, and in-app update checks against the server.

## Running it

**Server**

```bash
npm install
cp .env.example .env      # fill in JWT_SECRET, EMAIL_USER, EMAIL_PASS, TURNSTILE_*
node server/index.js      # http://localhost:3000
```

**Mobile app**

```bash
cd flutter_app
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

`10.0.2.2` is how the Android emulator reaches your host machine. For a physical device,
point it at your machine's LAN address or a tunnel.

Push notifications need a Firebase project: create one, add an Android app with the
matching package name, and drop the downloaded `google-services.json` into
`flutter_app/android/app/`. See `google-services.json.example` for the shape. Only Cloud
Messaging is used — no Firestore, no Storage.

## A note on data

Client records hold names, phone numbers and body measurements, so the database file is
deliberately kept out of version control, as is `server/uploads/`. Configuration lives in
`.env`; `.env.example` documents the required keys without any values.
