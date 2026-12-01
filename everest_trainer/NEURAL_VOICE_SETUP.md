# Neural voice for Everest

The app can use the Russian ElevenLabs voice **Alisa — Warm & Calm Storyteller**.
The voice ID is configured in the Cloudflare Worker, not embedded as an API secret in the APK.

## 1. Deploy the proxy
1. Create a Cloudflare Worker and paste `worker/elevenlabs_tts.js`.
2. In Worker → Settings → Variables and Secrets, add secret `ELEVENLABS_API_KEY` with the API key from ElevenLabs.
3. Deploy the Worker. Its endpoint will be `https://YOUR-WORKER.workers.dev/api/tts`.

## 2. Build the Android app with the endpoint
Pass the Worker URL as a build-time define:
```bash
flutter build apk --release --dart-define=ELEVENLABS_TTS_ENDPOINT=https://YOUR-WORKER.workers.dev/api/tts
``

If the endpoint is not supplied, the app gracefully falls back to Android's Russian system TTS. Neural playback uses internet and consumes the ElevenLabs account's usage credits. Do not put the ElevenLabs API key in Flutter/Dart code or GitHub source.

## Request / response
POST JSON `{"text":"..."}`; response is MP3 audio bytes.
