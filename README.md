# LocalLink 🔗

> **Open-source AirDrop alternative** — secure, fast, zero-internet file sharing and messaging across your local Wi-Fi.

![Platform](https://img.shields.io/badge/platform-Android%20%7C%20Windows%20%7C%20Linux-brightgreen)
![Flutter](https://img.shields.io/badge/flutter-3.24-blue)
![License](https://img.shields.io/badge/license-MIT-green)

---

## ✨ Features

| Feature | Details |
|---|---|
| 🔍 **Auto-discovery** | Devices on the same Wi-Fi appear instantly — no pairing, no QR codes |
| 📁 **File transfer** | Send any file type; ~100 MB/s on a modern router |
| 💬 **LAN messaging** | Chat with nearby devices — no internet, no accounts |
| 🔒 **Private by design** | All traffic stays on your local network, never touches the internet |
| ⚡ **Fast** | Direct device-to-device HTTP streaming with chunked progress |
| 🌍 **Cross-platform** | Android, Windows, Linux (macOS/iOS ready) |

---

## 🏗 Architecture

```
locallink/
├── lib/
│   ├── main.dart                       # Entry point, permissions, splash
│   ├── home_shell.dart                 # Bottom nav shell
│   ├── core/
│   │   ├── constants.dart              # Ports, chunk sizes, protocol consts
│   │   ├── app_state.dart              # Central ChangeNotifier state
│   │   └── models/
│   │       ├── device.dart             # Device model + platform detection
│   │       └── transfer.dart           # TransferItem + ChatMessage models
│   ├── features/
│   │   ├── discovery/
│   │   │   ├── discovery_service.dart  # UDP broadcast peer discovery
│   │   │   └── devices_screen.dart     # Radar UI + device cards
│   │   ├── transfer/
│   │   │   ├── transfer_server.dart    # shelf HTTP receive server
│   │   │   ├── transfer_client.dart    # HttpClient send logic
│   │   │   └── transfers_screen.dart   # Active + completed transfers UI
│   │   └── messages/
│   │       ├── chat_screen.dart        # Per-device chat UI
│   │       └── messages_screen.dart    # Message history overview
│   └── shared/
│       └── theme/
│           └── app_theme.dart          # Dark theme, color palette
├── android/
│   └── app/src/main/
│       ├── AndroidManifest.xml         # Network + storage permissions
│       └── res/xml/
│           └── network_security_config.xml
├── windows/
│   └── CMakeLists.txt
└── .github/
    └── workflows/
        └── build.yml                   # Android + Windows + Linux CI/CD
```

---

## 🔧 How It Works

### Device Discovery (UDP Broadcast)
Every device broadcasts a small JSON beacon every **2 seconds** to `255.255.255.255:53318` containing its `id`, `name`, `port`, and `platform`. Devices that stop broadcasting are removed after **6 seconds**.

```
Device A ──UDP:53318──▶ 255.255.255.255
Device B ──UDP:53318──▶ 255.255.255.255
                ▼
        All peers see each other
```

### File Transfer (HTTP streaming)
Files are streamed directly over `HTTP` using Dart's `shelf` server on port `53317`. No third-party relay, no cloud storage.

```
Sender                           Receiver
  │── POST /transfer ──────────────▶ │
  │   Headers: filename, size, id    │
  │── [binary stream] ──────────────▶│
  │◀─── 200 OK ─────────────────────│
```

Files are saved to:
- **Android**: `/sdcard/Download/LocalLink/`
- **Windows/Linux**: `Documents/LocalLink Downloads/`

### LAN Messaging
Messages are `POST /message` requests with a JSON body. Instantaneous on LAN with zero latency.

---

## 🚀 Getting Started

### Prerequisites
- Flutter 3.16+ (`flutter --version`)
- Android SDK (for Android builds)
- Visual Studio 2022 Build Tools (for Windows builds)

### Run Locally

```bash
git clone https://github.com/yourname/locallink.git
cd locallink
flutter pub get

# Android
flutter run

# Windows
flutter config --enable-windows-desktop
flutter run -d windows

# Linux
flutter config --enable-linux-desktop
flutter run -d linux
```

### Build Release APK

```bash
flutter build apk --release --split-per-abi
# Output: build/app/outputs/flutter-apk/
```

### Build Windows Release

```bash
flutter build windows --release
# Output: build/windows/x64/runner/Release/
```

---

## 📦 Dependencies

| Package | Purpose |
|---|---|
| `shelf` + `shelf_router` | Embedded HTTP server |
| `udp` | UDP broadcast for peer discovery |
| `network_info_plus` | Get local IP address |
| `file_picker` | Native file picker on all platforms |
| `open_file` | Open received files with system app |
| `path_provider` | Platform download directories |
| `permission_handler` | Android runtime permissions |
| `device_info_plus` | Get device name |
| `provider` | State management |
| `uuid` | Unique device IDs |
| `mime` | File MIME type detection |

---

## 🔐 Security & Privacy

- **No internet required** — app works completely offline
- **No accounts** — zero sign-up, zero cloud
- **No telemetry** — nothing is logged or sent anywhere
- **LAN-only HTTP** — cleartext is safe inside your private network; Android's `network_security_config.xml` enforces this
- **Future**: TLS with self-signed certificates can be added for enterprise use

---

## 🗺 Roadmap

- [ ] TLS / self-signed cert support
- [ ] Transfer queue (multiple files, ordered)
- [ ] Clipboard sync between devices
- [ ] macOS & iOS support
- [ ] Dark/light theme toggle
- [ ] Transfer history persistence
- [ ] File preview before accepting
- [ ] Drag-and-drop on desktop

---

## 📄 License

MIT © 2025 LocalLink Contributors
