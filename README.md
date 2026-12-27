# Al-Asbahani (الأصبهاني)

An offline Quran reading application built with **Flutter**, designed for a focused reading experience with three mushaf styles, ayah bookmarks and fast navigation.

<p align="center">
  <img src="assets/asbahani-logo.png" alt="Al-Asbahani Logo" width="150" />
</p>

## ✨ Features

- **Complete Quran Display**: All 604 pages rendered in a smooth, swipeable page view
- **Three Mushaf Styles**:
  - 🕌 **Mushaf King Fahd Complex** — Warsh via Al-Azraq, rendered from compiled `.svg.vec` pages
  - 📖 **Al-Asbahani** — Prepared by Ali Saleh (default), rendered from page images
  - 🕌 **Mushaf King Fahd Complex (Qaloon)** — Qaloon, rendered from compiled `.svg.vec` pages
- **Ayah Bookmarks**: Long-press a verse on a Warsh or Qaloon vector page to save it, with a highlight when you return; search and bookmark lists also offer save, copy and share actions
- **Bookmark Backup**: Export page and ayah bookmarks to one JSON file and merge them back on import
- **RTL Navigation**: Right-to-left page swiping matching Arabic reading direction
- **Focus Mode**: Swipe up from the bottom edge to hide the page chrome; swipe down from the top to exit
- **Last Page Memory**: Automatically resumes where you left off
- **Quick Navigation**: Surah, juz and hizb lists share one searchable menu; tap the page number to jump to a page
- **Search Functionality**: Debounced, diacritic-insensitive ayah search with result count, clear action and a context card on image pages
- **Hizb & Juz Indicators**: Visual hizb quarter markers in the page header
- **Screen Wake Lock**: Keeps the screen on while reading; can be turned off in settings
- **Responsive Design**: Adapts to both portrait and landscape orientations
- **Web Support**: Run in any Chromium-based browser (Chrome, Brave, Edge, etc.)
- **Arabic Typography**: Custom Amiri and Avenir Arabic fonts for authentic rendering

## 📱 Screenshots

<!-- Add screenshots here -->
<!-- | Portrait | Landscape |
|----------|-----------|
| <img src="screenshots/portrait.png" width="250"> | <img src="screenshots/landscape.png" width="250"> | -->

## 🚀 Getting Started

### Prerequisites

- Flutter SDK (3.44.1 is used by CI)
- Dart SDK
- Android Studio / VS Code with Flutter extensions

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/atefBB/asbahani-quran-app.git
   cd asbahani-quran-app
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Run the app**
   ```bash
   flutter run
   ```

### Running on Web (Chromium)

Build a release bundle and serve it over HTTP:

```bash
flutter build web --release
python3 -m http.server 8080 --directory build/web
# Then open http://localhost:8080
```

The debug `flutter run -d web-server` target is not usable here: it serves
`web_entrypoint.dart.js` with the wrong MIME type.

### Building for Production

**Android APK:**
```bash
flutter build apk --release                  # universal
flutter build apk --release --split-per-abi  # one per ABI
```

Pushing a `v*.*.*` tag runs `.github/workflows/flutter-build-apk.yml`, which
signs with the upload key and publishes the universal and three split APKs to
the matching GitHub release. Release signing needs the `KEYSTORE_BASE64`,
`KEYSTORE_PASSWORD`, `KEY_ALIAS` and `KEY_PASSWORD` repository secrets.

**Android App Bundle:**
```bash
flutter build appbundle --release
```

**iOS:**
```bash
flutter build ios --release
```

**Web:**
```bash
flutter build web --release
```

## 📂 Project Structure

```
lib/
├── main.dart                  # Entry point; initializes splash screen and app
├── data/
│   ├── app_preferences.dart    # Wake-lock preference
│   ├── ayah_geometry.dart      # Ayah hit polygons and highlight painter
│   ├── ayah_search.dart        # Diacritic-insensitive ayah search index
│   ├── bookmark_transfer.dart  # Bookmark JSON export/import and merge
│   ├── page_data.dart          # Page metadata (surah numbers, hizb quarters)
│   ├── page_prefetch.dart      # Neighbouring-page prefetch controller
│   ├── quran_assets.dart       # JSON asset loaders and ayah-to-page lookup
│   ├── quran_navigation.dart   # Surah/juz/hizb menu index
│   └── reader_preferences.dart # Stored reader state (page, tab, bookmarks)
├── models/
│   └── chapter.dart            # Chapter model
├── screens/
│   ├── quran_menu_tab.dart     # Combined surah/juz/hizb menu
│   ├── quran_page.dart         # Reader screen: page view, gestures and sheet
│   ├── quran_screen.dart       # MaterialApp with Arabic theming and fonts
│   └── quran_tabs.dart         # Search, bookmarks and settings tabs
└── widgets/
    ├── quran_page_image.dart   # WebP/vector page rendering and ayah overlay
    └── reader_chrome.dart      # Header, footer and focus-mode chrome

assets/
├── quran_pages/          # Asbahani page images (604 lossless WebPs)
├── azrak/                # Warsh via Al-Azraq pages (604 full-page .svg.vec files)
├── quran.json            # Complete Quran text with metadata
├── chapters.json         # 114 surahs with names, verse counts, page numbers
├── quran-pages-index.json # Ayah ranges for each page
├── fonts/                # Amiri and Avenir Arabic fonts
└── *.png                 # App logos and splash screen assets
```

## 🛠️ Tech Stack

### Core
- **Flutter** — Cross-platform UI framework
- **Dart** — Programming language

### Key Dependencies

| Package | Purpose |
|---------|---------|
| `shared_preferences` | Local storage for bookmarks and reader preferences |
| `vector_graphics` | Renders the compiled Warsh `.svg.vec` pages |
| `dartarabic` | Arabic text processing (diacritic removal) |
| `wakelock_plus` | Keep screen on while reading |
| `share_plus` | Share exported bookmark files |
| `file_picker` | Choose a bookmark file to import |
| `flutter_native_splash` | Custom branded splash screen |
| `flutter_launcher_icons` / `icons_launcher` | App icon generation |
| `package_rename` | Sets the Android package name |

### Assets
- **Page Assets**: 604 lossless WebP pages (Asbahani) and 604 compiled full-page `.svg.vec` pages for Warsh via Al-Azraq. The WebPs are pixel-identical to the original PNGs and are regenerated with `tool/convert_asbahani_pages.py`.
- **Quran Text**: JSON with 6,236 ayahs in Uthmani and Emlaei scripts
- **Chapters**: Complete surah metadata in Arabic, English, and French

## 📖 Usage Guide

### Navigation
- **Swipe right/left** to move forward/backward through the mushaf (RTL order)
- **Tap the page** to open the bottom menu
- **Tap the surah or hizb label** in the header to open the matching menu section
- **Tap the page number** in the footer to jump directly to a page
- **Swipe up from the bottom edge** to enter focus mode, and down from the top edge to exit

### Bottom Menu Tabs

1. **القرآن (Navigation)**: One searchable list with سور / أجزاء / أحزاب filters; tap an entry to jump to it
2. **البحث (Search)**: Debounced Quran text search (works without diacritics) with a result count, clear action and save/copy/share on each result
3. **العلامات (Bookmarks)**: Saved pages and ayahs, plus copy/share/remove actions and JSON export/import
4. **المصاحف (Settings)**: Wake-lock switch and mushaf style selection

### Bookmarks
- On an Al-Azraq (vector) page, **long-press a verse** to save or remove it; saved verses are highlighted when you return
- Search results and bookmarked ayahs can be saved, copied or shared; remove an ayah from the bookmark tab after confirming
- On the Al-Asbahani image pages, jumping to an ayah opens a detail card with its text, surah:ayah and page
- Page bookmarks are preserved from earlier releases and remain available in the bookmark tab
- In the bookmark tab, tap **تصدير** to share one `.json` file containing both page and ayah bookmarks, or **استيراد** to pick a file back. Importing merges with your current bookmarks and skips duplicates.

## ⚙️ Configuration

### App Metadata
- **App Name**: الأصبهاني (Al-Asbahani)
- **Package Name**: `com.quran.alasbahani`
- **Version**: set in `pubspec.yaml`; tagged releases use `v*.*.*-beta` tags

### Customizing the Splash Screen

Edit the `flutter_native_splash` section in `pubspec.yaml`:

```yaml
flutter_native_splash:
  color: "#FFFFFF"
  image: assets/logo.png
  android_12:
    image: assets/asbahani-logo.png
    color: "#FFFFF9"
    icon_background_color: "#FFFFFF"
```

Then regenerate:
```bash
flutter pub run flutter_native_splash:create
```

## 🧪 Testing

Run the test suite:
```bash
flutter test
```

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 🤲 وقف لله

هذا العمل **وقف لله تعالى**، لا يُباع ولا يُشترى. من استفاد منه فليدعُ لمَن ساهم في إعداده.

This application is a **waqf (endowment) for the sake of Allah** — it is not to be sold or bought. May Allah accept it from all who contributed.

## 🙏 Acknowledgments

- Quran text and page images sourced from verified Islamic resources
- Amiri font for Arabic typography; Avenir Arabic Regular is vendored under its MIT licence
- The Flutter community for excellent packages and documentation

## 📞 Support

For questions, suggestions, or bug reports, please open an issue on [GitHub](https://github.com/atefBB/asbahani-quran-app/issues).

---

## 📋 Recent Updates

- **Split APKs** (`v1.14.0-beta`): tagged releases now publish a universal APK plus one APK per ABI. The ARM builds are roughly 32–36 MB smaller than the universal one.
- **Bookmark backup** (`v1.11.1-beta`): export page and ayah bookmarks to one shareable JSON file; importing merges them with existing bookmarks.
- **Smaller install** (`v1.10.0-beta`): removed the unused bundled database and package fonts, and dropped the release `INTERNET` permission.
- **Reader polish**: combined surah/juz/hizb navigation into one menu, added focus mode with edge swipes, and added ayah highlights for saved verses.

---

**May this app be a source of benefit and guidance. 📿**
