# Start.sa

**Saudi Startup and Investment Hub**

Start.sa is an Android app, built with Flutter and Firebase, that brings Saudi startup founders and angel investors together. Two recommender systems suggest the right investors to founders and the right startups to investors.

A graduation project for IT 496 at King Saud University (Fall 2026).

## Features

**For founders**

- Add and manage startups, team members and funding rounds.
- See up to 20 investors that match each open funding round.
- Use the Valuation Calculator to work out a round's pre-money and post-money valuation and the founder's ownership after the round.

**For angel investors**

- Open investment tickets in the Investment Wallet.
- See up to 20 startups that match each open ticket.

**For everyone**

- **For You:** up to 20 recommended startups (for investors) or investors (for founders).
- **Start.sa Hub:** search startups and investors with filters.
- Bookmark startups and investors, or tap the thumbs-down on a recommendation to mark it "Not interested".

## Getting started

You need the Flutter SDK (Dart 3.13.4 or later) and an Android emulator or phone.

```bash
git clone https://github.com/Layanalsaab/2026-GP1-G24.git
cd 2026-GP1-G24
flutter pub get
flutter run
```

## For You server (optional)

The app uses the deployed server. To run it locally, you need Python 3.12 and the Firebase service-account key, which is not stored in the repository.

```bash
cd backend
python3.12 -m venv .venv
.venv/bin/pip install -r requirements-dev.txt -c constraints.txt
export FIREBASE_SERVICE_ACCOUNT_JSON="$(cat /path/to/service-account.json)"
.venv/bin/uvicorn app.main:app --host 0.0.0.0 --port 8000
```

Then run the app with `flutter run --dart-define=FOR_YOU_API_URL=http://10.0.2.2:8000`.

## Tests

```bash
flutter test
cd backend && .venv/bin/pytest
```
