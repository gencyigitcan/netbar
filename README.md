# NetBar 🌐

A native requested, lightweight, and fast macOS Menu Bar networking monitor.

NetBar displays your real-time **Download (D)**, **Upload (U)**, and **Ping (P)** speeds right in your macOS menu bar without taking up unnecessary screen space or draining your battery.

## Features ✨
- **Ultra Lightweight:** Uses native `Darwin` network APIs to measure byte flow directly from interfaces (en0, en1, etc). No heavy third-party SDKs.
- **Launch at Login:** Fully supports modern `SMAppService` targeting macOS 13.0+ for safe and background startup.
- **Visual Styles:** Three distinct indicator styles inside preferences (`Classic`, `Emoji ⬇️⬆️`, `Arrows ↓↑`).
- **Ping Monitoring:** Tracks your latency using ultra-fast background background processes.

## Requirements 💻
- macOS 13.0 (Ventura) or newer.
- Swift 5.7+

## Installation (DMG) 📦
You can download the pre-compiled `.dmg` package from the [Releases](https://github.com/yigitcangenc/NetBar/releases) tab. Simply drag and drop NetBar to your Applications folder.

---

## Building from Source 🛠

Clone the project and build using Swift Package Manager or Xcode:

```bash
git clone https://github.com/yigitcangenc/NetBar.git
cd NetBar

# Build the project
swift build -c release
```

### Creating your own `.dmg`
We use a simple script to bundle the Swift executable into a standard `.app` macOS bundle and then construct the DMG. 

```bash
./build_dmg.sh
```
*Note: If you have [create-dmg](https://github.com/create-dmg/create-dmg) installed (`brew install create-dmg`), the script will generate a stylized installer window. Otherwise, it falls back to standard `hdiutil`.*

## Open Source Contribution 🤝
NetBar is totally open-source and free! Feel free to fork it, create a new branch or sumbit a pull-request:
1. Fork the Project
2. Create your Feature Branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the Branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## License 📜
Distributed under the MIT License. See `LICENSE` for more information.
