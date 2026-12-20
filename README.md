<div align="center">
  <img src="assets/readme-banner.jpg" alt="SecondHand banner showing a premium dark car and motorcycle showroom with the tagline Drive Better, Buy Smarter." width="100%" />

  <p><strong>A refined marketplace for pre-owned cars and motorcycles.</strong></p>

  <p>
    <a href="https://flutter-secondhand.vercel.app/">Live Web Demo</a>
    &nbsp;·&nbsp;
    <a href="https://github.com/bahtiarabdulhakim/flutter-secondhand">Source Code</a>
  </p>

  <p>
    <img src="https://img.shields.io/badge/Flutter-3.47.2-02569B?logo=flutter&logoColor=white" alt="Flutter 3.47.2" />
    <img src="https://img.shields.io/badge/Dart-3.13.2-0175C2?logo=dart&logoColor=white" alt="Dart 3.13.2" />
    <img src="https://img.shields.io/badge/Platform-Android%20%7C%20Web-557128" alt="Android and Web" />
    <a href="https://github.com/bahtiarabdulhakim/flutter-secondhand/actions/workflows/release-apk.yml">
      <img src="https://github.com/bahtiarabdulhakim/flutter-secondhand/actions/workflows/release-apk.yml/badge.svg" alt="Build SecondHand APK workflow status" />
    </a>
  </p>
</div>

---

## About the Project

**SecondHand** is a Flutter-based vehicle marketplace concept for discovering pre-owned cars and motorcycles. It brings vehicle listings, essential specifications, and account features into one application, with a visual direction inspired by premium showrooms while remaining approachable.

> **Drive Better, Buy Smarter.**

This project is developed as part of a university-level Flutter application project.

## Highlights

- **Car and motorcycle listings** — browse vehicles from two main categories.
- **Vehicle discovery** — explore listings with category, availability, sorting, and other home-page controls.
- **Vehicle details** — review information such as model, year, transmission, mileage, fuel type, price, and description.
- **Photo viewing** — open vehicle photos and zoom in for a closer look.
- **Account access** — register and sign in with email and password, with a password-reset flow.
- **Personal features** — access favorites and profile-related pages.
- **Communication pages** — includes chat, inbox, and notification modules.
- **Staff tools** — includes a vehicle management form for staff workflows.
- **Theme support** — switch between available light and dark appearances.

Some authentication options and platform-specific services require matching Firebase and OAuth configuration before they can be used on every platform.

## Tech Stack

| Area | Tools |
| --- | --- |
| Framework | Flutter |
| Language | Dart |
| Authentication and backend services | Firebase Core, Firebase Authentication |
| State management | Provider |
| Networking | Dio |
| Image interaction | PhotoView, Image Picker |
| Navigation and external links | `url_launcher` |
| UI and motion | Material, Google Fonts, Lottie, Expandable Page View, Smooth Page Indicator |
| Communication and sharing | ChatView, `share_plus` |
| Vehicle feedback | `flutter_rating_bar` |
| Android CI build | GitHub Actions |

## App Modules

The main application code is organized around page-level features and reusable support code.

```text
lib/
├── services/       # App services and supporting logic
├── theme/          # Shared theme and visual styling
├── widgets/        # Reusable UI components
├── auth_gate.dart  # Authentication-based app entry
├── home_page.dart  # Vehicle discovery and listings
├── detail_page.dart
├── favorite_page.dart
├── profile_page.dart
├── chat_page.dart
├── inbox_page.dart
├── notification_page.dart
├── login_page.dart
└── main.dart

assets/
├── animations/
├── images/
└── team/

.github/
└── workflows/
    ├── dart.yml
    ├── deploy.yml
    └── release-apk.yml
```

## Getting Started

### Requirements

- Flutter SDK **3.47.2** or a compatible stable version.
- Dart SDK compatible with the project's SDK constraint.
- A configured Firebase project for authentication and Firebase-backed services.
- Android SDK only when building or running the Android app locally. The APK release workflow can build in GitHub Actions instead.

### 1. Clone the repository

```bash
git clone https://github.com/bahtiarabdulhakim/flutter-secondhand.git
cd flutter-secondhand
```

### 2. Install dependencies

```bash
flutter pub get
```

### 3. Configure Firebase

Make sure the Firebase configuration belongs to the Firebase project used by your team. Depending on the target platform, this includes the generated Flutter options and the Android Firebase configuration file.

Do not publish private credentials, service-account keys, signing keys, or keystore passwords in the repository.

### 4. Run the web application

```bash
flutter run -d chrome
```

To run on an Android device locally, install and configure the Android SDK first, then use:

```bash
flutter run
```

## Build an Android APK with GitHub Actions

The repository includes a manual workflow for building a release APK without running the Android build on your local machine.

1. Open the repository on GitHub.
2. Select **Actions**.
3. Choose **Build SecondHand APK**.
4. Click **Run workflow** and select the `main` branch.
5. Open the completed workflow run.
6. Download **SecondHand-Release-APK** from the **Artifacts** section.

The workflow runs `flutter build apk --release` and uploads the generated APK as a workflow artifact.

## Web Demo

Explore the deployed web version: **[SecondHand Web Demo](https://flutter-secondhand.vercel.app/)**.

## Screenshots

Screenshots of the latest application build can be added here as the UI is finalized. Use repository-relative image paths so previews remain available to everyone browsing the repository.

<!-- Example:
<p align="center">
  <img src="assets/screenshots/home.png" alt="SecondHand home page displaying vehicle listings." width="32%" />
  <img src="assets/screenshots/detail.png" alt="SecondHand vehicle detail page." width="32%" />
  <img src="assets/screenshots/profile.png" alt="SecondHand user profile page." width="32%" />
</p>
-->

---

<div align="center">
  <strong>SECONDHAND</strong><br />
  <sub>Drive Better, Buy Smarter.</sub>
</div>
