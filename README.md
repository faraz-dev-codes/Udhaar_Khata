# Udhaar Khata

A Flutter app that helps shopkeepers keep a record of credit (udhaar) and payments for their customers.
## Screenshots

<img src="screenshots/dashboard.png" width="200"> <img src="screenshots/customers.png" width="200">
<img src="screenshots/voice.png" width="200"> <img src="screenshots/summary.png" width="200">
## Features

- Sign up and log in with email verification and password reset
- Dashboard with today's credit given and payments received
- Add, search, edit and delete customers
- Record credit and payment transactions, and correct mistakes
- Voice entry for recording transactions
- Daily summary and customer statements with PDF support
- Local storage with automatic cloud sync when online

## Built with

- Flutter and Riverpod
- Drift (SQLite) for local data
- Firebase Authentication, Cloud Firestore, AI and App Check

## Getting started

1. Install Flutter (Dart SDK 3.14.3 or later).
2. Clone the repository:

   ```bash
   git clone https://github.com/faraz-dev-codes/Udhaar_Khata.git
   cd Udhaar_Khata
   ```

3. Install the packages:

   ```bash
   flutter pub get
   ```

4. To use your own Firebase project, run `flutterfire configure` and enable Email/Password sign-in, Firestore and Firebase AI.
5. Run the app on an Android device or emulator:

   ```bash
   flutter run
   ```

The app uses the App Check debug provider. If App Check is enforced in Firebase, register your device's debug token in the Firebase console.

## Author

Muhammad Faraz