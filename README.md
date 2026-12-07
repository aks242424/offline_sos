# Offline SOS

<p align="center">
  <img src="assets/icon/app_icon.png" alt="Offline SOS app icon" width="128">
</p>

Offline SOS is a Flutter application for communicating during emergencies when internet and mobile data may be unavailable. It uses nearby Android devices as a Bluetooth/Wi-Fi mesh, allowing alerts and messages to be delivered directly or forwarded through intermediate nodes.

**Current version:** `1.1.0+2`

## Screenshots

These six screenshots show the SOS, Alerts, Chats, Archive, Identity, and Settings sections, captured from the running app on a physical Android 13 device. The Alerts, Chats, and Archive views are filtered, and device/profile values are obscured, to avoid publishing personal message, location, or medical data. The interface may vary slightly by device and Android version.

<table>
  <tr>
    <td align="center"><img src="assets/screenshots/sos.png" alt="Offline SOS emergency screen" width="220"><br><strong>SOS</strong></td>
    <td align="center"><img src="assets/screenshots/alerts.png" alt="Offline SOS alerts feed with a tag filter applied" width="220"><br><strong>Alerts</strong></td>
    <td align="center"><img src="assets/screenshots/chats.png" alt="Offline SOS chat feed and message composer" width="220"><br><strong>Chats</strong></td>
  </tr>
  <tr>
    <td align="center"><img src="assets/screenshots/archive.png" alt="Offline SOS Archive Vault with right-aligned totals" width="220"><br><strong>Archive</strong></td>
    <td align="center"><img src="assets/screenshots/identity.png" alt="Offline SOS identity screen with private profile values obscured" width="220"><br><strong>Identity</strong></td>
    <td align="center"><img src="assets/screenshots/settings.png" alt="Offline SOS settings screen" width="220"><br><strong>Settings</strong></td>
  </tr>
</table>

## Key Features

- **Offline peer-to-peer mesh:** Uses Google Nearby Connections with `P2P_CLUSTER`.
- **Store-and-forward routing:** Messages can hop through nearby devices.
- **Priority-aware relay:** Alerts receive a wider hop limit than ordinary messages.
- **Duplicate and deletion protection:** Seen message IDs and tombstone IDs prevent repeated delivery and stale messages from reappearing.
- **Emergency broadcasts:** Built-in tags include SOS, Medical, Trapped, Supplies, Location, Safe, Hazard, Shelter, Help, and Battery.
- **Custom tags:** Create, edit, reorder, or remove custom communication categories.
- **Direct messaging:** Select a discovered peer and send a message to that node.
- **Location sharing:** Attach current or cached GPS coordinates to supported broadcasts.
- **Alerts and chat feed:** Separate alert and message views with tag filtering.
- **Archive Vault:** Review message and archive totals, storage usage, and category breakdowns; bulk-select, restore, delete, and configure retention.
- **PIN protection:** Lock personal information and sensitive actions with a 4-digit PIN and security-question recovery.
- **Identity and medical profile:** Store a display name, contact details, guardian information, and extra medical fields.
- **Background operation:** Optional Android foreground service keeps mesh monitoring active.
- **Notifications:** Choose alerts only, messages only, both, or muted.
- **Local settings:** Theme, text scale, date/time formats, notification mode, tag routing, and feed themes are saved on the device.
- **Mesh diagnostics:** Inspect peer, discovery, delivery, storage, and relay state, with recent diagnostic events stored locally.

## How It Works

1. Nearby devices advertise and discover each other using the Nearby Connections plugin.
2. The sender creates an alert, check-in, or chat message with a tag and optional location.
3. Direct messages are sent only to the selected peer. Broadcast messages are delivered locally and may be relayed.
4. `MeshRouter` drops duplicates and deleted/tombstoned messages, limits hop count, and decides whether the message belongs in the local feed.
5. Message history, archive state, deleted IDs, identity fields, and settings are persisted with `SharedPreferences`.

The maximum relay hop limit is dynamically calculated from message priority and peer count. The router supports 3–7 hops.

## App Sections

| Section | Purpose |
| --- | --- |
| **SOS** | Broadcast emergencies, select tags/preset messages, configure quick-action slots, and choose direct peers |
| **Alerts** | View and filter broadcast alerts |
| **Chats** | View chat messages and communicate with nearby peers |
| **Archive** | Restore or permanently remove archived messages and configure retention |
| **Identity** | Manage personal, medical, guardian, and PIN-protected details |
| **Settings** | Configure notifications, background operation, theme, text scale, formats, permissions, tags, and diagnostics |

Alerts and Chats are separate views within the shared feed area of the app.

## Project Structure

```text
offline_sos/
├── android/                 # Android platform configuration
├── assets/icon/             # Application and launcher icon
├── lib/
│   ├── core/
│   │   ├── models/          # Messages and tag/detail models
│   │   ├── network/         # Nearby Connections and mesh routing
│   │   ├── services/        # Foreground, location, and notification services
│   │   ├── storage/         # SharedPreferences repositories
│   │   ├── ui/              # Theme and reusable UI components
│   │   └── utils/           # Display formatting helpers
│   ├── features/
│   │   ├── archive/         # Archived message management
│   │   ├── emergency/       # SOS broadcast interface
│   │   ├── identity/        # PIN and medical identity UI
│   │   ├── messages/        # Feed and message cards
│   │   └── settings/        # App settings and diagnostics controls
│   └── main.dart            # App entry point and mesh lifecycle coordination
├── test/                    # Router, storage, settings, and widget tests
├── pubspec.yaml             # Dependencies and Flutter assets
└── README.md
```

## Technology Stack

| Component | Package / Technology |
| --- | --- |
| UI | Flutter, Material UI |
| Mesh discovery | `nearby_connections` |
| Location | `geolocator` |
| Local persistence | `shared_preferences` |
| Runtime permissions | `permission_handler`, `device_info_plus` |
| Notifications | `flutter_local_notifications` |
| Background execution | `flutter_foreground_task` |

## Requirements

- Flutter SDK with Dart support matching `pubspec.yaml`
- Android SDK with API 37 compile support
- Java 17 for the Android Gradle build
- A physical Android device for mesh testing

Bluetooth, Wi-Fi, and GPS behavior cannot be verified reliably on most emulators.

## Getting Started

```bash
git clone https://github.com/aks242424/offline_sos.git
cd offline_sos
flutter pub get
flutter doctor
flutter run
```

Before the first broadcast:

1. Enable Bluetooth and Wi-Fi on the physical devices.
2. Grant location, nearby-device, and notification permissions.
3. Open **Identity** and optionally set a 4-digit PIN.
4. Open **Settings** to select notification and background preferences.
5. Keep two or more compatible devices nearby and start the mesh scan.

## Android Permissions

The application requests or declares permissions for:

- Bluetooth scanning, advertising, and connection
- Nearby Wi-Fi devices
- Fine and coarse location
- Local Wi-Fi state and mode changes
- Notifications and vibration
- Foreground connected-device service
- Battery optimization exemption

Permission behavior is managed in the app and also depends on Android version and device manufacturer settings.

## Building

### Debug APK

```bash
flutter build apk --debug
```

### Split release APKs

```bash
flutter build apk --release --split-per-abi
```

This creates architecture-specific APKs in `build/app/outputs/flutter-apk/`, named `Offline-SOS-v<version>-<abi>.apk` for supported ABIs.

For an obfuscated split release without native ELF debug-symbol warnings:

```bash
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/app/outputs/symbols --extra-gen-snapshot-options=--strip
```

### Single release APK

```bash
flutter build apk --release
```

The universal APK is generated at:

```text
build/app/outputs/flutter-apk/Offline-SOS-v1.1.0-universal.apk
```

### Android App Bundle

```bash
flutter build appbundle --release
```

The generated bundle is written to:

```text
build/app/outputs/bundle/release/app-release.aab
```

The current Android release build uses the debug signing configuration. Configure a private keystore before publishing a signed release.

## Testing

Run unit and widget tests:

```bash
flutter test
```

Run static analysis:

```bash
flutter analyze
```

For mesh validation, test with multiple physical Android devices under the same nearby environment. Verify discovery, direct delivery, relay forwarding, location attachment, archive deletion, and foreground behavior.

## Known Limitations

- Nearby Connections range depends on hardware, Android settings, terrain, and physical obstacles.
- Delivery is not guaranteed when no intermediate peer is available.
- Background behavior varies across Android versions and OEM battery-management policies.
- `SharedPreferences` is suitable for the current lightweight local state but is not designed for large-scale relational storage.
- Devices must run compatible versions of the app and peer protocol.

## License

Offline SOS is licensed under the MIT License. See [LICENSE](LICENSE).

## Repository

- GitHub: [aks242424/offline_sos](https://github.com/aks242424/offline_sos)
- Package name: `com.offlinesos.mesh`
