# Driver Location Tracking

A cross-platform Flutter application (Android & iOS) for real-time and simulated driver location tracking, offline-first local storage, automatic server synchronization with deduplication, and failure retry handling.

Built using **Clean Architecture**, **Riverpod State Management**, and **SOLID Principles**.

---

## 📌 Table of Contents
1. [Overview & Features](#1-overview--features)
2. [Architecture Decisions & SOLID Compliance](#2-architecture-decisions--solid-compliance)
3. [Tech Stack](#3-tech-stack)
4. [Project Directory Structure](#4-project-directory-structure)
5. [How the System Works](#5-how-the-system-works)
6. [Setup & Execution Instructions](#6-setup--execution-instructions)
7. [Automated Testing](#7-automated-testing)
8. [Reliable Background Location Tracking Architecture (Android & iOS)](#8-reliable-background-location-tracking-architecture-android--ios)

---

## 1. Overview & Features

- **GPS Location Engine**: Real-time position tracking using hardware GPS (`geolocator`) or a realistic GPS Trajectory Simulator with live UI toggling.
- **Offline-First Persistence**: Incoming location updates are immediately stored in a local SQLite database (`sqflite`) with status `pending` when internet is unavailable.
- **Automated Synchronization**: Monitors network connectivity (`connectivity_plus`) and automatically synchronizes pending records to a mock REST API (`POST /api/v1/driver/locations`) when connectivity returns.
- **Deduplication Engine**: Uses UUIDs and high-precision timestamps as server-side idempotency keys to prevent duplicate record insertion.
- **Resilient Failure & Retry Handling**: Server errors (500 Internal Server Error simulation) or network drops update record status to `failed` and increment `retry_count` for subsequent auto-sync cycles.
- **Interactive UI Testing Controls**: Built-in network simulator toggle (Online/Offline) and mock server API failure toggle (500 Error mode) directly on the UI dashboard.
- **Animated Splash Screen & Custom Branding**: Branded splash screen and app logos for Android & iOS.

---

## 2. Architecture Decisions & SOLID Compliance

The codebase is organized into three distinct layers following **Clean Architecture**:

```
                  ┌────────────────────────┐
                  │    Presentation Layer  │ (UI Widgets & Riverpod Notifiers)
                  └───────────┬────────────┘
                              │ Depends on
                              ▼
                  ┌────────────────────────┐
                  │      Domain Layer      │ (Entities, Use Cases, Contracts)
                  └───────────▲────────────┘
                              │ Implemented by
                  ┌───────────┴────────────┐
                  │       Data Layer       │ (Models, DataSources, Repositories)
                  └────────────────────────┘
```

### SOLID Principles Application:
- **Single Responsibility Principle (SRP)**: Distinct use cases for tracking ([StartTrackingUseCase](file:///D:/5.%20Android%20Projects/driver_location_tracking/lib/features/location_tracking/domain/usecases/start_tracking_usecase.dart), [StopTrackingUseCase](file:///D:/5.%20Android%20Projects/driver_location_tracking/lib/features/location_tracking/domain/usecases/stop_tracking_usecase.dart)), location processing ([ProcessLocationUseCase](file:///D:/5.%20Android%20Projects/driver_location_tracking/lib/features/location_tracking/domain/usecases/process_location_usecase.dart)), and auto-sync ([SyncPendingLocationsUseCase](file:///D:/5.%20Android%20Projects/driver_location_tracking/lib/features/location_tracking/domain/usecases/sync_pending_locations_usecase.dart)).
- **Open/Closed Principle (OCP)**: Abstract data sources (`LocationDataSource`, `RemoteLocationDataSource`, `ConnectivityRepository`) allow adding new services without modifying domain logic.
- **Liskov Substitution Principle (LSP)**: `SimulatedLocationDataSource` and `GpsLocationDataSource` fulfill the `LocationDataSource` contract interchangeably.
- **Interface Segregation Principle (ISP)**: Granular, focused contracts for location streams, database operations, and API calls.
- **Dependency Inversion Principle (DIP)**: High-level use cases depend strictly on abstract repository interfaces, wired via Riverpod Dependency Injection ([di_providers.dart](file:///D:/5.%20Android%20Projects/driver_location_tracking/lib/features/location_tracking/presentation/providers/di_providers.dart)).

---

## 3. Tech Stack

| Technology | Purpose |
| :--- | :--- |
| **Flutter 3.x / Dart 3.x** | Cross-platform framework for Android & iOS |
| **Flutter Riverpod (^2.6.1)** | Declarative, compile-safe state management & DI |
| **sqflite (^2.4.2)** | Local SQLite database for offline storage |
| **sqflite_common_ffi** | Cross-platform SQLite engine for desktop & automated testing |
| **geolocator (^13.0.4)** | Real device GPS position updates |
| **connectivity_plus (^6.1.5)**| Real-time network connectivity monitoring |
| **uuid (^4.6.0)** | Idempotency keys for deduplication |
| **mocktail (^1.0.5)** | Null-safe mocking for unit testing |

---

## 4. Project Directory Structure

```
lib/
├── main.dart                             # Application entrypoint & ProviderScope setup
├── core/                                 # Shared utilities & database helpers
│   ├── database/
│   │   └── database_helper.dart         # SQLite DB helper (Mobile & Test FFI compatible)
│   ├── error/
│   │   └── failures.dart                # Domain Failure & Exception hierarchy
│   └── widgets/
│       └── app_logo.dart                # Vector/PNG app branding logo
├── features/
│   ├── splash/                           # Splash Screen feature
│   │   └── presentation/
│   │       └── screens/
│   │           └── splash_screen.dart   # Animated splash screen with DB warmup
│   └── location_tracking/
│       ├── domain/                       # Business Domain Layer (Framework Independent)
│       │   ├── entities/
│       │   │   └── location_point.dart  # LocationPoint entity & SyncStatus enum
│       │   ├── repositories/
│       │   │   ├── location_repository.dart
│       │   │   └── connectivity_repository.dart
│       │   └── usecases/
│       │       ├── start_tracking_usecase.dart
│       │       ├── stop_tracking_usecase.dart
│       │       ├── process_location_usecase.dart
│       │       └── sync_pending_locations_usecase.dart
│       ├── data/                         # Infrastructure & Data Layer
│       │   ├── models/
│       │   │   └── location_point_model.dart # DTO for SQLite map & JSON serialization
│       │   ├── datasources/
│       │   │   ├── local_location_datasource.dart   # SQLite queries
│       │   │   ├── remote_location_datasource.dart  # Mock REST API with deduplication
│       │   │   └── location_datasource.dart         # GPS & Trajectory Simulator streams
│       │   └── repositories/
│       │       ├── location_repository_impl.dart
│       │       └── connectivity_repository_impl.dart
│       └── presentation/                 # Presentation & UI Layer
│           ├── providers/
│           │   ├── di_providers.dart        # Riverpod DI declarations
│           │   └── tracking_providers.dart  # TrackingNotifier, ConnectivityNotifier, SyncNotifier
│           ├── widgets/
│           │   ├── status_badge.dart        # Color-coded badge (Pending/Syncing/Synced/Failed)
│           │   └── location_item_tile.dart  # Queue list item tile
│           └── screens/
│               └── dashboard_screen.dart    # Main Driver Dashboard Screen
test/
├── unit/
│   └── sync_pending_locations_usecase_test.dart # Automated unit tests
└── widget_test.dart                      # Smoke widget tests
```

---

## 5. How the System Works

1. **Location Fix Generation**:
   - Location fixes are produced by `SimulatedLocationDataSource` (emitting updates along a route every 3 seconds) or `GpsLocationDataSource` (hardware GPS).
2. **Offline-First Processing (`ProcessLocationUseCase`)**:
   - Every location fix is saved immediately into the SQLite database with status `pending`.
3. **Immediate Sync Attempt**:
   - If device is **Online**, the app attempts immediate HTTP transmission to the Mock REST API.
   - If transmission succeeds, database status updates to `synced`.
   - If device is **Offline** or request fails, status remains `pending` or `failed`.
4. **Auto-Synchronization Engine (`SyncPendingLocationsUseCase`)**:
   - When `ConnectivityRepository` detects network transition to **Online**, auto-sync triggers.
   - Unsynced records (`pending` or `failed`) are queried and sent in order.
   - Idempotency key (UUID) check on the server ensures zero duplicate submissions.
   - If server returns 500 error, `retry_count` is incremented and record is retried on subsequent sync loops.

---

## 6. Setup & Execution Instructions

### Prerequisites
- Flutter SDK 3.x installed (`flutter doctor`).
- Android Studio / VS Code with Flutter extension.
- Connected Android/iOS device or emulator.

### Step-by-Step Setup

1. **Clone the repository & fetch dependencies**:
   ```bash
   flutter pub get
   ```

2. **Run on Android or iOS device/emulator**:
   ```bash
   flutter run
   ```

3. **Testing Dashboard Features**:
   - Tap **START LOCATION TRACKING** to begin generating fixes.
   - Toggle **Simulate Offline** to verify location points save locally as orange `Pending` badges.
   - Toggle **Go Online** to observe auto-sync flush pending records into green `Synced` badges.
   - Toggle **Simulate API Server Failure (500)** to verify error logs and red `Failed (x1)` badges.

---

## 7. Automated Testing

Run the automated test suite covering offline storage, auto-sync, retry counts, deduplication, and widget rendering:

```bash
flutter test
```

### Included Tests:
1. **Offline Storage Test**: Verifies location points are saved locally with `PENDING` status and remote sync is NOT triggered when offline.
2. **Auto-Sync Test**: Verifies returning online triggers auto-sync for pending local records.
3. **Failure & Retry Test**: Verifies server 500 failure marks status as `FAILED` and increments `retryCount`.
4. **Widget Smoke Test**: Verifies app startup, splash screen animation, and dashboard navigation.

---

## 8. Reliable Background Location Tracking Architecture (Android & iOS)

When the Flutter app is minimized or the device screen is locked, mobile OS operating systems restrict background GPS collection. The production background tracking architecture for iOS and Android is detailed below:

### 8.1 Android Background Location Architecture
Android requires a **Foreground Service with an Ongoing Notification** to keep location streams active while backgrounded or locked:

- **Manifest Permissions (`AndroidManifest.xml`)**:
  ```xml
  <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
  <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
  <uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION" />
  <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
  <uses-permission android:name="android.permission.FOREGROUND_SERVICE_LOCATION" />
  <uses-permission android:name="android.permission.WAKE_LOCK" />
  <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
  ```
- **Foreground Service Type**: Declare `android:foregroundServiceType="location"` for Android 14+ compatibility.
- **Doze Mode Safeguards**:
  - Request user to disable battery optimizations (`ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`).
  - Acquire partial `WakeLock` inside foreground service execution handler.
  - Listen for `ACTION_BOOT_COMPLETED` to resume tracking if device reboots during a shift.

### 8.2 iOS Background Location Architecture
iOS requires `UIBackgroundModes` configuration and CoreLocation options:

- **`Info.plist` Configuration**:
  ```xml
  <key>UIBackgroundModes</key>
  <array>
      <string>location</string>
      <string>fetch</string>
      <string>processing</string>
  </array>
  <key>NSLocationWhenInUseUsageDescription</key>
  <string>Driver location is required for live delivery tracking.</string>
  <key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
  <string>Continuous location tracking is required in the background.</string>
  ```
- **CoreLocation Engine Rules**:
  1. `allowsBackgroundLocationUpdates = true`: Enables background location delivery.
  2. `showsBackgroundLocationIndicator = true`: Displays blue status bar indicator (Mandatory by Apple guidelines).
  3. `pausesLocationUpdatesAutomatically = false`: Prevents iOS from suspending updates when stationary at traffic lights.
  4. `activityType = .automotiveNavigation`: Optimizes battery and GPS hardware algorithms for drivers.

### 8.3 Background Isolate & Offline Flusher
- **Background Dart Isolate**: Background background services (`flutter_background_service`) run on an isolated Dart VM thread annotated `@pragma('vm:entry-point')`.
- **Database Thread-Safety**: Incoming fixes write directly into local SQLite (`sqflite`).
- **Background Network Sync**: If background network request fails, point remains queued in SQLite until connection restores.
