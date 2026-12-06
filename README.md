# Offline SOS – Mesh Emergency & Field Communicator

**Offline SOS** is an offline, peer-to-peer (P2P) emergency communication application built with Flutter.

It enables devices to exchange emergency alerts, messages, and important information without requiring internet access, cellular networks, or centralized servers.

The application uses Google Nearby Connections with Bluetooth and Wi-Fi to establish local communication links and relay messages between connected devices.

Designed for emergency situations, disaster response, remote field operations, and areas with limited or unavailable network connectivity.

---

## Project Information

| Information      | Details     |
| ---------------- | ----------- |
| Project Name     | Offline SOS |
| Developer        | aks242424   |
| Framework        | Flutter     |
| Flutter Version  | 3.50.1      |
| Dart Version     | 3.14.0      |
| Flutter Channel  | Stable      |
| Primary Platform | Android     |
| License          | MIT         |

---

## Table of Contents

1. [Features](#features)
2. [Project Structure](#project-structure)
3. [Getting Started](#getting-started)
4. [How to Use](#how-to-use)
5. [Technology Stack](#technology-stack)
6. [Android Permissions](#android-permissions)
7. [Building Release APKs](#building-release-apks)
8. [Testing](#testing)
9. [Limitations](#limitations)
10. [License](#license)

---

## Features

### 1. Peer-to-Peer Mesh Communication

- **Offline Communication:** Works without internet or cellular connectivity.
- **Nearby Connections:** Uses Google Nearby Connections with the `P2P_CLUSTER` strategy (`com.offlinesos.mesh.v1`).
- **Multiple Communication Technologies:** Uses Bluetooth Low Energy, Bluetooth Classic, and local Wi-Fi.
- **Mesh Message Relaying:** Automatically forwards messages across connected devices via `MeshRouter` and `NearbyMeshService`.
- **Multi-Hop Communication:** Supports 3–7 hops (`MeshRouter.computeMaxHops`) calculated dynamically based on alert priority and active peer count.
- **Message Deduplication:** Tracks seen message IDs (`_seenIds`) to drop duplicates and eliminate broadcast echo loops.
- **Persistent Deletion:** Maintains deleted-message tombstones (`_deletedIds`) in `PrefsMeshStorageRepository` so purged messages do not revive upon reconnect or background sync.

### 2. Emergency Alerts and Custom Tags

- **Quick Emergency Actions:**
  - `SOS`
  - `Medical`
  - `Help`
  - `Location`
  - `Safe`
  - `Chat`
- **Priority-Based Routing:** Routes alert tags to the **Alerts** sub-tab and non-alert tags to the **Messages** sub-tab, with per-tag routing overrides.
- **Custom Tags:** Create and edit custom tags with optional default broadcast text and custom alert routing.
- **Configurable Home Screen:** Customize four quick-action slots on the emergency SOS grid.

### 3. Message Management

- **Category-Based Styling:** Message cards visually indicate tags with specific colors and icons.
- **Duplicate Message Folding:** Identical broadcasts from the same sender and category are grouped into a single card with an incrementing repeat counter (`×N`).
- **Location Highlighting:** Attaches live or cached GPS coordinates (`geolocator`) when requested or on location-enabled tags.
- **Node Information:** Displays sender display name, timestamp, and hop count (`H0`, `H1+`).
- **Delivery & Relay Status:** Tracks real-time delivery state (`Relayed to N peer(s)`, `Queued (0 peers reachable)`, `Delivered to <peer>`, `Direct Send Failed`, `Received`).
- **Bulk Selection & Archiving:** Select messages individually or via **Select All**, archive by selection or category, restore from archive, or permanently delete.
- **Configurable Archive Retention:** Automatically purges expired archived messages after `3`, `5`, `7`, `15`, or `30` days.

### 4. Background Operation and Reliability

- **Foreground Service:** Uses `flutter_foreground_task` (`MeshForegroundService`) to maintain an active mesh status notification in the background when enabled.
- **Connection & Discovery Lifecycle:** Handles link initiation, symmetric tie-breaking, duplicate link recovery (`8003`), peer sync, and periodic watchdog checks.
- **Notification Routing:** `MeshNotificationService` filters incoming alerts/messages by `Alerts + Messages`, `Only Alerts`, `Only Messages`, or `Off`.
- **UI Text Scaling:** Adjusts interface text size between `90%` and `120%` (`0.90`–`1.20`).

### 5. Identity and Medical Information

- **4-Digit PIN Lock:** Protects personal/medical details, guardian info, and tag customization.
- **PIN Recovery:** Supports PIN reset via a security question and answer.
- **Personal, Medical & Guardian Details:** Stores display name, full name, phone number, emergency/parent phone, address, ID/medical note, dynamic extra fields, and guardian contact details.

---

## Project Structure

```text
offline_sos/
│
├── android/
│   ├── app/
│   │   ├── src/main/
│   │   │   ├── AndroidManifest.xml
│   │   │   └── res/
│   │   │       └── drawable/
│   │   │           └── ic_notification.png
│   │   └── build.gradle.kts
│   └── build.gradle.kts
│
├── assets/
│   └── icon/
│       └── app_icon.png
│
├── lib/
│   ├── main.dart
│   ├── core/
│   │   ├── models/
│   │   │   ├── sos_message.dart
│   │   │   └── tag_models.dart
│   │   ├── network/
│   │   │   ├── mesh_router.dart
│   │   │   └── nearby_mesh_service.dart
│   │   ├── services/
│   │   │   ├── mesh_foreground_service.dart
│   │   │   ├── mesh_location_service.dart
│   │   │   └── mesh_notification_service.dart
│   │   └── storage/
│   │       ├── mesh_storage_repository.dart
│   │       └── prefs_settings_repository.dart
│   └── features/
│       ├── archive/
│       │   └── archive_tab.dart
│       ├── emergency/
│       │   └── emergency_tab.dart
│       ├── identity/
│       │   └── identity_tab.dart
│       ├── messages/
│       │   └── messages_tab.dart
│       └── settings/
│           └── settings_tab.dart
│
├── test/
│   ├── mesh_router_and_storage_test.dart
│   └── widget_test.dart
│
├── .gitignore
├── analysis_options.yaml
├── pubspec.yaml
└── README.md
```

### Important Files

| File                                               | Description                                                                      |
| -------------------------------------------------- | -------------------------------------------------------------------------------- |
| `lib/main.dart`                                    | App entrypoint, state coordination, mesh lifecycle, and tab wiring               |
| `lib/core/models/sos_message.dart`                 | `SosMessage` model, binary/JSON serialization, and time/alert helpers            |
| `lib/core/models/tag_models.dart`                  | `MeshTagItem`, `CustomTagEntry`, and `ExtraDetailEntry` models                   |
| `lib/core/network/mesh_router.dart`                | Hop-limit calculation (`3`–`7`), duplicate/tombstone checks, and sync forwarding |
| `lib/core/network/nearby_mesh_service.dart`        | Nearby Connections advertising, discovery, link initiation, and payload transfer |
| `lib/core/services/mesh_foreground_service.dart`   | Background foreground service management via `flutter_foreground_task`           |
| `lib/core/services/mesh_location_service.dart`     | GPS position lookup with cached/last-known fallback via `geolocator`             |
| `lib/core/services/mesh_notification_service.dart` | Local alert/message notifications via `flutter_local_notifications`              |
| `lib/core/storage/mesh_storage_repository.dart`    | Message history, archive retention, and tombstone persistence abstraction        |
| `lib/core/storage/prefs_settings_repository.dart`  | Identity, PIN, guardian, tag routing, and app settings persistence               |
| `lib/features/*/*_tab.dart`                        | Modular UI views for SOS, Feed, Archive, Identity, and Settings                  |
| `test/mesh_router_and_storage_test.dart`           | Unit tests for `MeshRouter` and `PrefsMeshStorageRepository`                     |
| `test/widget_test.dart`                            | Widget tests for navigation and UI tab rendering                                 |
| `android/app/src/main/AndroidManifest.xml`         | Android permissions, foreground service declaration, and notification metadata   |
| `pubspec.yaml`                                     | Dependencies and asset configuration                                             |

---

## Getting Started

### Prerequisites

| Requirement     | Version                   |
| --------------- | ------------------------- |
| Flutter SDK     | 3.50.1                    |
| Dart SDK        | 3.14.0                    |
| Flutter Channel | Stable                    |
| Android SDK     | Platform 34 or compatible |
| Development OS  | Windows 10/11 (64-bit)    |
| Target Platform | Android                   |

A physical Android device is recommended for testing Bluetooth, Wi-Fi, and Nearby Connections functionality.

### 1. Clone the Repository

```bash
git clone https://github.com/aks242424/offline_sos.git
cd offline_sos
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Check the Development Environment

```bash
flutter doctor
```

### 4. Run Static Analysis

```bash
flutter analyze
```

### 5. Connect an Android Device

Enable USB debugging on your Android device and connect it to your computer.

Check connected devices:

```bash
flutter devices
```

### 6. Run the Application

```bash
flutter run
```

---

## How to Use

### 1. First-Time Setup

1. Launch Offline SOS.
2. Grant requested runtime permissions:
   - Location / GPS
   - Bluetooth & Nearby Wi-Fi Devices
   - Notifications
3. Navigate to **Identity** to set your display name, guardian details, personal/medical info, and optional 4-digit PIN lock.
4. Navigate to **Settings** to configure notification mode, background mesh service, text scaling, and tag routing.

### 2. Send an Emergency Broadcast

1. Open the **SOS** tab.
2. Select a tag (`SOS`, `Medical`, `Help`, `Location`, `Safe`, `Chat`, or a custom tag), or configure slot tags.
3. Enter an optional custom message.
4. Tap the primary broadcast button or location-attached send action.
5. Check the delivery/relay status indicator directly on the message card.

### 3. Send a Direct Message

1. Tap **Direct Device** on the **SOS** tab when peers are connected.
2. Choose a connected peer or keep mesh broadcast selected.
3. Send the message to target that specific node.

### 4. Manage Messages

1. Open the **Feed** tab.
2. Switch between **Alerts** and **Messages**, filter by tag, or select items individually / with **Select All**.
3. Archive selected messages or archive an entire category at once.

### 5. Manage Archived Messages

1. Open the **Archive** tab.
2. Choose the auto-delete retention period (`3`, `5`, `7`, `15`, or `30` days).
3. Restore or permanently delete archived messages individually or in batch.

---

## Technology Stack

| Technology                                | Purpose                                                                      |
| ----------------------------------------- | ---------------------------------------------------------------------------- |
| Flutter & `material_ui`                   | Application UI framework and Material design components                      |
| Dart                                      | Primary programming language                                                 |
| `nearby_connections`                      | Peer-to-peer device discovery, link negotiation, and binary payload transfer |
| `geolocator`                              | GPS / location coordinates with cached fallback                              |
| `shared_preferences`                      | Local persistence for messages, tombstones, and configuration                |
| `flutter_foreground_task`                 | Android foreground service management                                        |
| `flutter_local_notifications`             | System notifications for incoming mesh alerts and messages                   |
| `permission_handler` & `device_info_plus` | Runtime permission handling and hardware device identification               |

---

## Android Permissions

The application declares and requests Android permissions required for nearby device discovery, communication, and background operation.

| Permission                                                   | Purpose                                                                 |
| ------------------------------------------------------------ | ----------------------------------------------------------------------- |
| `BLUETOOTH_SCAN`                                             | Discover nearby Bluetooth devices                                       |
| `BLUETOOTH_CONNECT`                                          | Connect and communicate with Bluetooth devices                          |
| `BLUETOOTH_ADVERTISE`                                        | Advertise device availability to nearby nodes                           |
| `NEARBY_WIFI_DEVICES`                                        | Support nearby Wi-Fi operations on Android 13+                          |
| `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION`            | Required for BLE/Wi-Fi scanning and GPS coordination                    |
| `FOREGROUND_SERVICE` & `FOREGROUND_SERVICE_CONNECTED_DEVICE` | Maintain background mesh relay operations                               |
| `POST_NOTIFICATIONS`                                         | Post incoming alert notifications and background service status         |
| `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`                       | Request battery optimization exemptions for continuous field operations |

---

## Building Release APKs

### 1. Build Split-ABI APKs

Recommended for smaller individual APK downloads.

```bash
flutter build apk --release --split-per-abi
```

Supported architectures:

- `arm64-v8a`
- `armeabi-v7a`
- `x86_64`

Output directory:

```text
build/app/outputs/flutter-apk/
```

For modern Android devices:

```text
app-arm64-v8a-release.apk
```

### 2. Build Universal APK

Generates a single APK containing all supported architectures.

```bash
flutter build apk --release
```

Output:

```text
build/app/outputs/flutter-apk/app-release.apk
```

### 3. Build Android App Bundle

For Google Play distribution:

```bash
flutter build appbundle --release
```

Output:

```text
build/app/outputs/bundle/release/app-release.aab
```

---

## Testing

Run unit and widget tests:

```bash
flutter test
```

Run static code analysis:

```bash
flutter analyze
```

For real-world mesh communication testing, use multiple physical Android devices with Bluetooth, Wi-Fi, and Location enabled.

---

## Limitations

- Mesh communication requires nearby devices running compatible application versions.
- Communication range depends on Bluetooth and Wi-Fi hardware, terrain, physical barriers, and device capabilities.
- Background execution remains subject to OEM-specific aggressive battery management.
- Android emulators are not suitable for testing physical wireless mesh links.
- Local persistence currently uses `SharedPreferences`, which is lightweight and fast for field logs but unindexed for high-volume relational querying.
- Message delivery depends on available peer paths and intermediate store-and-forward nodes.

---

## License

This project is licensed under the MIT License.

See the [LICENSE](LICENSE) file for details.

---

## Repository

**GitHub:** [https://github.com/aks242424/offline_sos](https://github.com/aks242424/offline_sos)

---

**Offline SOS – Communication When Networks Fail.**

Built with Flutter for emergency communication, disaster response, and off-grid field operations.
