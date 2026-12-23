# Flip Tracker

An Android app for tracking what you make from buying, fixing and selling
controllers and consoles. Built with Flutter.

- Items bought together form one trade with its own tape colour, and each item still has its own profit.
- Add parts to a trade and they come off its profit.
- Mark each item as To fix or Ready to sell, and set an asking price to see what you would make.
- Mark a trade as sold to see what you made on it.
- Trades are listed by the date they were bought. Search, sort, and filter them by status or date, and set a monthly profit goal.
- Tabs split controllers, consoles and everything else, each with its own totals.
- Overview shows profit for this month, this year or all time, by month and by type.

Trades are stored only on the phone. Settings has backup and restore.

## Run and test

```sh
flutter pub get
flutter test
flutter run
```

## Build the app file

```sh
flutter build apk --release
```

The result is `build/app/outputs/flutter-apk/app-release.apk`.

To sign it with the release key, create `android/key.properties` with
`storeFile`, `storePassword`, `keyAlias` and `keyPassword`. Android only
installs an update over the old version when both are signed with the same key.

## Code

- `lib/models.dart`, `lib/stats.dart`, `lib/money.dart`: trades and all the calculations
- `lib/store.dart`: saving, loading and backups
- `lib/*_screen.dart`, `lib/trade_form.dart`, `lib/sheets.dart`: the screens
