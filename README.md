# ✨ ReGlam — AI Glam Routine & Beauty Studio

<p align="center">
  <img src="assets/app_screen_designs/Your%20Beauty%20Studio%20Navigation%20Update.png" alt="ReGlam Banner" width="360" />
</p>

<p align="center">
  <strong>Hyper-personalized makeup routines, product recommendations, and look adaptations tailored to your unique facial geometry and skin undertones.</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Platform-iOS%20%7C%20Android-FF6F91" alt="Platform" />
  <img src="https://img.shields.io/badge/UI-Blush%20Pink%20Design%20System-E0537E" alt="UI Theme" />
  <img src="https://img.shields.io/badge/License-MIT-purple" alt="License" />
</p>

---

## 💡 The Core Proposition

> *"Every face has its own geometry, bone structure, and undertone. Generic tutorials shouldn't dictate your glam."*

Trending makeup tutorials on TikTok, Pinterest, and Instagram rarely look the same when tried at home. A winged eyeliner technique for almond eyes can overpower hooded eyelids; a viral contour placement for oval faces can flatten round or heart-shaped cheeks; and an "it-girl" nude lipstick can look completely washed out on olive or warm skin tones.

**ReGlam bridges this gap.** 

ReGlam transforms generic makeup inspiration into a **personalized Glam Blueprint**. By scanning your unique facial architecture and analyzing your undertones, ReGlam provides **custom makeup routines and specific product recommendations** that elevate your natural features instead of masking them.

---

## 🎯 Main Use Cases

### 1. 🔍 Get Your Personal Face Blueprint
* **The Problem**: You don’t know your exact eye shape, cheekbone angle, lip proportions, or seasonal undertone (warm, cool, olive, neutral), leading to mismatched shades and unflattering application.
* **The ReGlam Solution**: Open the in-app Face Scanner to capture a high-definition selfie. ReGlam maps facial symmetry and undertones to build your **custom glam routine**—from the exact contour angles that lift your cheekbones to the eyeliner thickness suited for your eyelid crease.

### 2. 📸 Scan a Look & Make It Yours
* **The Problem**: You find a makeup photo you adore on Pinterest or Instagram, but don't know how to recreate it for your face shape or which products actually work for your complexion.
* **The ReGlam Solution**: Upload or photograph any makeup inspiration. ReGlam deconstructs the look’s core elements (eyeshadow gradient, blush placement, lip finish) and **re-engineers the technique specifically for your facial contours**, telling you exactly what steps and shades to apply.

### 3. 💄 Intelligent Product Recommendations
* **The Problem**: Shelves and beauty stores are overwhelming. Buying viral makeup often ends in disappointment due to mismatched undertones or formula types.
* **The ReGlam Solution**: ReGlam pairs your look steps with **curated product recommendations** (foundations, blushes, contour sticks, lip shades, and highlighters) vetted to match your exact shade code and skin texture needs.

### 4. 🌸 Explore Trending Aesthetics
* **The Problem**: Beauty trends move fast—from *Clean Girl* to *Latte Makeup*, *Doll Beauty*, and *Soft Glam*.
* **The ReGlam Solution**: Browse an editorial catalog of curated beauty styles with instant breakdowns, suggested color stories, and step-by-step guides adapted to your personal facial canvas.

### 5. 🔖 Personal Glam Collection (Saved Looks)
* **The Problem**: Losing track of products and steps that worked well for a specific event or everyday look.
* **The ReGlam Solution**: Keep your tailored looks organized in your personal collection for quick recall before special events, date nights, or morning routines.

---

## 📱 App Experience & Architecture

```
lib/
├── main.dart                   # Navigation shell, custom slide transitions & route management
├── theme/
│   └── app_theme.dart          # Centralized palette: Blush Pink (#FFF6F8), Plum (#261120), Rose (#E0537E)
├── screens/
│   ├── home_screen.dart        # Beauty Studio dashboard (action cards, trending carousel)
│   ├── face_scanner_screen.dart# In-app live camera viewfinder with corner bracket vectors & scan actions
│   ├── scan_look_screen.dart   # Inspiration upload screen with dashed container & analysis flow
│   ├── explore_screen.dart     # Searchable makeup catalog with category filter pills
│   └── profile_screen.dart     # User profile, face metrics, and beauty preferences
└── widgets/
    ├── bottom_nav_bar.dart     # Floating pill navigation bar with active tab indicators
    └── dashed_border_box.dart  # Custom vector dashed-border container for photo uploads
```

---

## 🎨 Visual Design System

ReGlam is built around an editorial, soft-luxe aesthetic:

| Token | Color Code | Purpose |
|---|---|---|
| **Canvas Background** | `#FFF6F8` | Soft, radiant blush-white canvas |
| **Typography Primary** | `#261120` | Deep plum for high-contrast, elegant typography |
| **Typography Secondary** | `#8D7484` | Muted mauve for subtle guidance and hints |
| **Brand Accent Pink** | `#E0537E` | Vibrant matte rose for CTAs, indicators, and icons |
| **Card Fill** | `#FDE6F0` | Warm blush-pink for tactile feature cards |
| **Pill Background** | `#FBEFF2` | Soft tint for filter pills and input search fields |

### Micro-Interactions & Transitions
* **Tactile Press Feedback**: Top action cards respond with a gentle micro-compression (`scale: 0.97`) on touch down.
* **Synchronized Slide Navigation**: When opening sub-studios (like *Scan a Look* or *Saved Looks*), the incoming screen slides from the right (`300ms`, `Curves.easeOutCubic`) while the Home dashboard eases smoothly to the left (`-25%`), providing a seamless spatial hierarchy.
* **Vector Viewfinder**: Symmetrical vector corner brackets with clockwise arcs guide facial alignment.

---

## 🛠️ Technology Stack

* **Framework**: [Flutter](https://flutter.dev) (Dart 3.x)
* **Camera & Hardware**: `camera: ^0.12.2` with front-lens priority & `image_picker: ^1.2.4`
* **Typography**: Plus Jakarta Sans via `google_fonts: ^6.2.1`
* **Icons & Vectors**: `flutter_svg: ^2.3.2` & `lucide_icons_flutter: ^4.0.1`
* **Cloud & Auth**: Firebase Core, Auth, Firestore, Storage, and Functions

---

## 🚀 Getting Started

### Prerequisites
* Flutter SDK (`^3.13.5` or higher)
* Android Studio / Xcode for emulators or physical device deployment

### Installation

1. **Clone the repository**:
   ```bash
   git clone https://github.com/ashish111333/reglam.git
   cd reglam
   ```

2. **Install dependencies**:
   ```bash
   flutter pub get
   ```

3. **Run the test suite**:
   ```bash
   flutter test
   ```

4. **Launch on your device or emulator**:
   ```bash
   # Android emulator or connected device
   flutter run
   ```

---

## 🧪 Testing & Code Quality

The project maintains 0 static analysis warnings and comprehensive widget smoke tests:

```bash
# Static analysis check
flutter analyze

# Unit & widget integration test suite
flutter test
```

---

<p align="center">
  Crafted with care for beauty enthusiasts everywhere. ✨<br/>
  <strong>ReGlam</strong> — <em>Your Beauty Studio</em>
</p>
