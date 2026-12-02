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
- **Nearby Connections:** Uses Google Nearby Connections with the `P2P_CLUSTER` strategy.
- **Multiple Communication Technologies:** Uses Bluetooth Low Energy, Bluetooth Classic, and local Wi-Fi.
- **Mesh Message Relaying:** Automatically forwards messages across connected devices.
- **Multi-Hop Communication:** Supports approximately 3–7 hops depending on the active peer network.
- **Message Deduplication:** Uses deterministic message IDs and packet tracking to prevent duplicate messages and broadcast loops.
- **Persistent Deletion:** Maintains deleted-message tombstones using `SharedPreferences` to prevent deleted messages from reappearing after reconnection.

### 2. Emergency Alerts and Custom Tags

- **Quick Emergency Actions:**
  - SOS
  - Location
  - Medical
  - Trapped
  - Safe
  - Chat
  - Food / Water
  - Shelter
- **Priority-Based Routing:** Separates high-priority alerts from regular messages.
- **Custom Tags:** Create operational tags such as `Evac Gate` and `Camp Alpha`.
- **Default Notes:** Assign predefined notes to custom tags.
- **Configurable Home Screen:** Customize four quick-action slots according to mission requirements.

### 3. Message Management

- **Category-Based Styling:** Message cards use colors associated with their respective tags.
- **Duplicate Message Folding:** Identical broadcasts from the same sender are grouped into a single card with an increment counter (`×N`).
- **Location Highlighting:** Displays latitude and longitude using dedicated formatting.
- **Node Information:** Highlights sender and target device information.
- **Delivery Status:** Tracks message states:
  - Sent
  - Received
  - Queued Offline
  - Failed
- **Bulk Selection:** Select individual messages or multiple messages.
- **Category-Based Archiving:** Archive messages by category.
- **Archive Management:** Unarchive or permanently delete archived messages.

### 4. Background Operation and Reliability

- **Foreground Service:** Uses `flutter_foreground_task` to maintain background operations.
- **Wakelocks:** Helps prevent the device from entering sleep during active operation.
- **Wi-Fi Locks:** Supports continued Wi-Fi operations.
- **Quick Reset:** Reinitializes advertising and discovery and clears stale endpoint handshakes.
- **Notification Settings:** Configure notifications to receive:
  - Both Alerts and Messages
  - Alerts Only
  - Messages Only
  - Off
- **Automatic Message Retention:** Configure message cleanup:
  - Never
  - 1 Day
  - 3 Days
  - 7 Days
  - 30 Days

### 5. Identity and Medical Information

- **PIN Protection:** Uses a 4-digit PIN to protect identity editing, Medical ID details, and Tech Mode.
- **PIN Recovery:** Supports security-question-based recovery.
- **Medical Information:** Store and broadcast important emergency information:
  - Emergency contact
  - Blood group
  - Address
  - Guardian phone numbers
- **Guardian Quick Access:** Provides access to emergency guardian contact information without entering the PIN.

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
│   │   └── build.gradle.kts
│   └── build.gradle.kts
│
├── assets/
│   └── icon/
│       └── app_icon.png
│
├── lib/
│   └── main.dart
│
├── test/
│   └── widget_test.dart
│
├── .gitignore
├── analysis_options.yaml
├── pubspec.yaml
└── README.md
```

### Important Files

| File                       | Description                                                  |
| -------------------------- | ------------------------------------------------------------ |
| `lib/main.dart`            | Main application logic, networking, state management, and UI |
| `AndroidManifest.xml`      | Android permissions and service configuration                |
| `assets/icon/app_icon.png` | Application icon                                             |
| `pubspec.yaml`             | Dependencies and asset configuration                         |
| `analysis_options.yaml`    | Dart lint and analysis rules                                 |
| `test/widget_test.dart`    | Flutter widget tests                                         |

---

## Getting Started

### Prerequisites

Install the following development tools:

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
2. Grant the requested permissions:
   - Location / GPS
   - Bluetooth
   - Notifications
3. Navigate to **Settings → Owner**.
4. Configure your display name.
5. Set your 4-digit PIN and security question.

### 2. Send an Emergency Broadcast

1. Open the Emergency screen.
2. Select an emergency tag, such as `SOS`, `Medical`, or `Location`.
3. Enter an optional custom message.
4. Tap the main broadcast button.
5. The message is sent to connected mesh peers.

### 3. Send a Direct Message

1. Tap **Direct Device** above the message input field.
2. Select an active device.
3. Choose **Send Direct** or **Send Location**.

### 4. Manage Messages

1. Open the **Messages** tab.
2. Switch between **Alerts** and **Messages**.
3. Select individual messages or use **Select All**.
4. Tap **Archive (N)** to archive selected messages.
5. Use **By Category** to archive messages belonging to a specific tag.

### 5. Manage Archived Messages

1. Open the **Archive** tab.
2. Select a message.
3. Choose **Unarchive** or **Delete**.
4. For multiple messages, use the batch selection options.

---

## Technology Stack

| Technology                | Purpose                                         |
| ------------------------- | ----------------------------------------------- |
| Flutter                   | Application development framework               |
| Dart                      | Programming language                            |
| Google Nearby Connections | Peer-to-peer device discovery and communication |
| Bluetooth Low Energy      | Nearby device discovery                         |
| Bluetooth Classic         | Wireless communication                          |
| Wi-Fi                     | Local peer-to-peer connectivity                 |
| SharedPreferences         | Local persistent storage                        |
| flutter_foreground_task   | Foreground service management                   |

---

## Android Permissions

The application uses Android permissions required for nearby device discovery, communication, and background operation.

| Permission             | Purpose                                                   |
| ---------------------- | --------------------------------------------------------- |
| `BLUETOOTH_SCAN`       | Discover nearby Bluetooth devices                         |
| `BLUETOOTH_CONNECT`    | Connect and communicate with Bluetooth devices            |
| `BLUETOOTH_ADVERTISE`  | Advertise device availability                             |
| `ACCESS_FINE_LOCATION` | Support location-dependent Bluetooth and Wi-Fi operations |
| `NEARBY_WIFI_DEVICES`  | Support nearby Wi-Fi operations on Android 13+            |
| `FOREGROUND_SERVICE`   | Support foreground services                               |
| `POST_NOTIFICATIONS`   | Display notifications and background service status       |

Actual permissions depend on Android version, target SDK, and the underlying Nearby Connections implementation.

---

## Building Release APKs

### 1. Build Split-ABI APKs

Recommended for smaller APK downloads.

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

For modern Android devices, the ARM64 APK is generally recommended:

```text
app-arm64-v8a-release.apk
```

### 2. Build Universal APK

Generates a single APK containing supported architectures.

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

**Note:** Configure release signing credentials before distributing production builds.

---

## Testing

Run Flutter tests:

```bash
flutter test
```

Run static code analysis:

```bash
flutter analyze
```

For actual mesh communication testing, use multiple physical Android devices with Bluetooth and Wi-Fi enabled.

---

## Limitations

- Mesh communication depends on nearby devices running compatible application functionality.
- Communication range depends on Bluetooth and Wi-Fi hardware, environmental conditions, and device capabilities.
- Background execution is subject to Android battery optimization and foreground-service restrictions.
- Android emulators are not suitable for reliable physical mesh networking tests.
- Message delivery depends on available peer connections and successful forwarding between nodes.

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
