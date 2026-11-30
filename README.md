# ReGlam — Hybrid AI Makeup Try-On & Personalized Glam Coach

Built for **#BuildHybridAI 2026** using **Firebase AI Logic** (hybrid on-device + cloud inference), **Firebase App Check**, **Firebase Auth**, and **Cloud Firestore**.

## Why Hybrid AI?

Makeup personalization naturally splits into two workloads:
1. **Cloud Inference (Firebase AI Logic → Gemini Vision & Image Generation):**
   - `SelfieScanService` & `ScanLookService`: multimodal facial/undertone/look analysis.
   - `TryOnService`: photorealistic, identity-locked virtual try-on generation.
2. **On-Device First with Cloud Fallback (`InferenceMode.PREFER_ON_DEVICE` via Firebase AI Logic):**
   - `HybridAiService` (`lib/services/hybrid_ai_service.dart` + `web/index.html` Firebase JS SDK `firebase/ai` bridge): breaks down the calibrated try-on prompt into a beginner-friendly 5–6 step **Glam Routine** (`GlamRoutineGeneratorService`).
   - Runs **on-device via Gemini Nano** in Chrome when available (`⚡ On-Device · Gemini Nano`), and **automatically falls back to cloud Gemini** (`☁️ Cloud Fallback · Gemini`) when local inference is unavailable.

## Key Features

- **Scan Look → Try-On → Glam Routine:** Upload any inspiration look, scan it, preview it on your own selfie, and generate a personalized step-by-step beginner guide.
- **Explore Looks (7-Step Guided MediaPipe Animations):** Curated looks (starting with *Toasted Copper & Caramel Glam*) with Try-On preview followed by progressive face-mesh reveal and animated brush-placement guides.
- **Multi-Platform Flutter Codebase:** Targets Web (Chrome), Android, and iOS from a single codebase.

## Running Locally (Chrome Web Demo)

1. Ensure Flutter (`>= 3.12.0` Dart SDK) is installed.
2. Fetch dependencies:
   ```bash
   flutter pub get
   ```
3. Run tests:
   ```bash
   flutter test
   ```
4. Launch in Chrome:
   ```bash
   flutter run -d chrome
   ```
   *(To test on-device Gemini Nano in Chrome Desktop, enable `#optimization-guide-on-device-model` and `#prompt-api-for-gemini-nano` in `chrome://flags`.)*

## License

Apache License 2.0 — see [LICENSE](LICENSE).
