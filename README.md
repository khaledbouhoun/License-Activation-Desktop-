# 🛡️ Softel Control: License Activation Desktop

[![Flutter](https://img.shields.io/badge/Flutter-v3.12+-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![GetX](https://img.shields.io/badge/State%20Management-GetX-purple)](https://pub.dev/packages/get)
[![Platform](https://img.shields.io/badge/Platform-Windows-blue?logo=windows)](https://flutter.dev/desktop)

**Softel Control** is a premium, high-performance desktop admin dashboard built with Flutter. It provides a sophisticated interface for managing software licenses, client subscriptions, and device activations with a focus on modern aesthetics (Glassmorphism) and smooth user experience.

---

## ✨ Key Features

- **📊 Dynamic Dashboard**: Real-time stats with animated progress tracking and recent activity logs.
- **📋 License Management**: Comprehensive system to generate, edit, and Remove license keys.
- **👥 Client Management**: Built-in views for managing client details and their associated subscriptions.
- **🎨 Premium UI/UX**: 
  - Sleek Dark Mode interface.
  - Glassmorphic design elements.
  - Hover effects and micro-animations using `flutter_animate`.
  - Responsive sidebar and top navigation rail.
- **🔍 Advanced Filtering**: Sort and filter subscriptions by status (Active, Expiring, Expired) and date.
- **⚡ Performance First**: Efficient state management using **GetX** and lazy-loaded bindings.

---

## 🔑 Logging in

The app is for internal use by Softel staff. The login screen asks for one
shared password (default `softel@2026`). The backend admin key
(`DESKTOP_APP_KEY`) is compiled into the app at build time, so nobody has to
type it. After the password is accepted the app checks the key with the
server (`GET /api/admin/ping`).

### Building

1. Copy `config/local.example.json` to `config/local.json` (git-ignored,
   never commit it) and put the current admin key in `ADMIN_KEY`. Add
   `SMTP_USERNAME` / `SMTP_PASSWORD` there too if the build should send email.
2. Build:

```
flutter build windows --release --dart-define-from-file=config/local.json
```

To change the login password without touching the code, add
`LOGIN_PASSWORD_HASH` to `config/local.json`: the SHA-256 hex of
`softel-control:<new password>`.

If the admin key is rotated on the server, update `config/local.json` and
rebuild; old builds will show "The server rejected the admin key".

⚠️ The admin key can be extracted from the .exe by anyone who has it. Keep
the build on the staff PCs only and never share it outside the company.

## 🖥️ Remote support (AnyDesk)

**Remote support** in the sidebar (Ctrl+6), or **Connect with AnyDesk** in a
client's menu:

1. Type the AnyDesk ID shown on the client PC and press **Connect via AnyDesk**.
2. The first time, the app finds AnyDesk.exe (this app's folder, Downloads,
   Desktop, Program Files, or the path you chose) and registers the
   `anydesk://` link for your Windows user only (HKCU, no administrator
   rights). It reads the registration back before opening AnyDesk.
3. The status shows **Waiting for user authorization**: AnyDesk is open, and
   the session starts only when the person at the client PC accepts it.

**Configure AnyDesk** lets you choose AnyDesk.exe (Browse or Detect), register
the link and run **Test integration**. An existing registration that points to
another AnyDesk that still exists is only replaced after you confirm. The
chosen path and recent IDs are saved between launches.

## ☁️ Cloudflare tunnels

The **Cloudflare Tunnels** section (cloud icon in the sidebar, or the cloud
button on a client) gives a client PC a public address without opening router
ports:

1. **New tunnel**: choose the client and a name.
2. **Add hostname**: subdomain + domain, and the local service on the client
   PC (e.g. `http://localhost:8080`). A tunnel can have many hostnames.
3. **Get install command**: copy it, run it on the client PC in an
   administrator Command Prompt. The status turns Healthy (it refreshes every
   10 seconds while the tunnel is open).

The Cloudflare API token stays on the server. See the backend's
`docs/cloudflare.md` for the setup.

---

## 🏗️ Architecture & Tech Stack

This project follows a clean, modular architecture:

- **Framework**: [Flutter](https://flutter.dev) (Windows Desktop)
- **State Management**: [GetX](https://pub.dev/packages/get)
- **Styling & UI**:
  - Custom Dark Theme with Linear Gradients.
  - Google Fonts (Inter, Roboto).
  - Material Design 3 icons.
- **Animations**: [flutter_animate](https://pub.dev/packages/flutter_animate)
- **Structure**:
  - `/lib/view`: UI Components and Screens.
  - `/lib/controller`: Business logic and state handling.
  - `/lib/data`: Models and API integration layers.
  - `/lib/core`: Constants, themes, and route definitions.

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK (v3.12.0 or higher)
- Windows OS (for desktop development)
- Visual Studio (with Desktop development with C++)

### Installation

1. **Clone the repository**:
   ```bash
   git clone https://github.com/khaledbouhoun/License-Activation-Desktop-.git
   cd License-Activation-Desktop-
   ```

2. **Install dependencies**:
   ```bash
   flutter pub get
   ```

3. **Run the application**:
   ```bash
   flutter run -d windows
   ```

---

## 📖 Component Documentation

For detailed information on project structure and components, please refer to:
- [ARCHITECTURE.md](./ARCHITECTURE.md) - Technical deep dive into widget hierarchy.
- [QUICK_START.md](./QUICK_START.md) - Fast-track guide for new developers.

---

## 🔒 Security

This project includes a pre-configured `.gitignore` to protect sensitive data. 
**Avoid committing**:
- `.env` files
- Key stores (`*.jks`)
- API credentials
- Private certificates

---

## 👤 Author

**Khaled Bouhoun**
- GitHub: [@khaledbouhoun](https://github.com/khaledbouhoun)

---

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 📦 Installers

Inno Setup 6 script: `installer/softel_control.iss`. After the release
builds, from the project folder (PowerShell):

```
& "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" installer\softel_control.iss
& "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" /DFlavor=old "/DSourceDir=..\..\softel_control_win-old\build\windows\x64\runner\Release" installer\softel_control.iss
```

Both land in `..\installers\` (`SoftelControl-Setup-<version>.exe` and
`...-old-pc.exe` for the Flutter 3.44.2 build). They bundle the whole Release
folder plus the Visual C++ runtime DLLs, and share one app id, so installing
one replaces the other.
