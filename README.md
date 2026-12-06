# DayFlow

### Your Workspace, Organized in One Place.

**DayFlow** is a cross-platform productivity and collaboration application designed to help students, professionals, and teams manage their daily activities in one integrated digital workspace.

Built with Flutter, Firebase, and Supabase, DayFlow combines task management, calendar scheduling, file sharing, and real-time communication in a single mobile application.

\<p align="center">
&#x20; \<img src="dayflow_logo.jpg" width="110" alt="DayFlow Logo">
\</p>

\<p align="center">
&#x20; \<strong>Cross-Platform Mobile Application\</strong>\<br>
&#x20; Android \&nbsp;•\&nbsp; iOS
\</p>

---

## Project Overview

DayFlow is developed to provide a centralized workspace where users can organize personal activities and collaborate with other people.

The application focuses on usability, cloud-based data management, authentication, and collaborative features.

This project demonstrates the implementation of modern mobile application development, backend integration, cloud storage, and cross-platform deployment.

## Application Features

| Feature            | Description                                                          |
| ------------------ | -------------------------------------------------------------------- |
| Authentication     | Secure user authentication with Google Sign-In.                      |
| Task Management    | Create, organize, and manage daily tasks.                            |
| Calendar           | Organize schedules and view activities through a calendar interface. |
| Personal Workspace | Manage personal files and activities.                                |
| Shared Workspace   | Share files and collaborate with other members.                      |
| Private Chat       | One-to-one communication between users.                              |
| Group Chat         | Group communication for collaborative activities.                    |
| File Management    | Upload, access, and share documents.                                 |
| User Profiles      | Manage user profile information.                                     |
| Invitation System  | Invite other users using invitation codes and links.                 |

## Technology Stack

### Mobile Development

- **Flutter** — Cross-platform mobile application development.
- **Dart** — Primary programming language.
- **Material Design** — Mobile user interface components.

### Backend & Cloud Services

- **Firebase Authentication** — User authentication and Google Sign-In.
- **Cloud Firestore** — Cloud-based database for application data.
- **Supabase Storage** — File storage and management.
- **Firebase JWT Integration** — Authentication token integration for protected storage access.

### Development Tools

- **Visual Studio Code** — Development environment.
- **Android SDK** — Android application build tools.
- **Git & GitHub** — Version control and source code management.
- **FlutterFire CLI** — Firebase configuration for Flutter.

## System Architecture

DayFlow uses a cloud-integrated architecture with Flutter as the client application and Firebase and Supabase as backend services.

```text
              DAYFLOW MOBILE APP
                     |
              Flutter / Dart
                     |
          +----------+----------+
          |                     |
    Firebase Services      Supabase
          |                     |
    +-----+------+          Storage
    |            |             |
 Firebase     Cloud         File Upload
   Auth      Firestore      & Management
    |            |
 Google       Application
 Sign-In         Data
```

### Architecture Components

| Component        | Responsibility                                                             |
| ---------------- | -------------------------------------------------------------------------- |
| Flutter          | Mobile application interface and application logic.                        |
| Firebase Auth    | Authentication and user identity management.                               |
| Cloud Firestore  | Stores user profiles, tasks, chat data, and workspace information.         |
| Supabase Storage | Stores uploaded documents and shared files.                                |
| JWT              | Provides authenticated access between Firebase users and Supabase Storage. |

## Application Screens

The application is organized into several main functional areas:

- Authentication and user onboarding.
- Home and productivity dashboard.
- Task management.
- Calendar and scheduling.
- Personal and shared file workspace.
- Private and group messaging.
- User profile and account settings.

> Screenshots can be added here to document the application's actual UI and development progress.

## Installation

### Requirements

- Flutter SDK
- Dart SDK
- Android Studio or Visual Studio Code
- Firebase project configuration

### Run Locally

Clone the repository containing the Flutter source code:

```bash
git clone https://github.com/sonysuhadi/Dayflow.git
cd Dayflow
```

Install dependencies:

```bash
flutter pub get
```

Run the application:

```bash
flutter run
```

Build Android APK:

```bash
flutter build apk --release
```

Build Android App Bundle:

```bash
flutter build appbundle --release
```

> Firebase configuration and required environment settings must be configured before running the application.

## Download Application

| Platform | Distribution                                                                           |
| -------- | -------------------------------------------------------------------------------------- |
| Android  | [Download APK](https://drive.google.com/file/d/12wCaxSXZwm9K4DF-rG7TBbB-kXhNQI2T/view) |
| iOS      | [Download IPA](https://drive.google.com/file/d/1rBWTSfExjpCDqx4fk877n2M1oSOzC9_2/view) |

**iOS Note:** IPA installation requires a compatible signing and sideloading method. Direct installation through Safari is not supported in the same way as Android APK installation.

## Project Structure

### Download Website Repository

```text
dayflow-download/
├── index.html
├── dayflow_logo.jpg
└── README.md
```

### Mobile Application Repository

```text
Dayflow/
├── android/
├── ios/
├── lib/
│   ├── features/
│   ├── core/
│   ├── shared/
│   └── main.dart
├── assets/
├── test/
├── pubspec.yaml
└── README.md
```

*The mobile application structure above is a conceptual overview; actual folders depend on the current source code.*

## Development Highlights

This project involves practical implementation of:

- Cross-platform mobile development using Flutter and Dart.
- Third-party authentication integration.
- Cloud database integration.
- Cloud file storage and access policies.
- JWT-based authentication between backend services.
- Real-time collaborative application features.
- Responsive mobile UI development.
- Android APK and iOS IPA build and distribution.

## Future Development

Potential improvements for future releases include:

- Push notifications.
- Improved offline support.
- Enhanced workspace collaboration.
- Application performance optimization.
- Automated testing and CI/CD pipeline.

## Developer

**Sony Kurniawan Suhadi**

Computer Engineering | Mobile Application Development | IoT & Software Development

GitHub: [@sonysuhadi](https://github.com/sonysuhadi)

Project Repository: [DayFlow](https://github.com/sonysuhadi/Dayflow)

Download Website: [DayFlow Download](https://sonysuhadi.github.io/dayflow-download/)

---

\<p align="center">   \<strong>DayFlow\</strong>\<br>   Built to make everyday work more organized. \</p>

\<p align="center">   © 2026 DayFlow. All rights reserved. \</p>
