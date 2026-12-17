<div align="center">

<img src="file_0000000018808206854acdbedad3f86b.png" alt="Mika" width="100" />

# TikTok Save

A Flutter application for saving TikTok videos. The project keeps its Android app and adds a browser-based Web build.

## Platforms

- Android: uses the native file downloader and saves videos in the public Downloads/TiktokSave folder.
- Web: uses the browser download flow. Download behavior depends on the browser and the TikTok media host.
- History: stored locally in the browser or on the device.

## Deploy to Vercel

1. Import this GitHub repository into Vercel.
2. Keep the project root as the repository root.
3. Vercel reads `vercel.json`, installs Flutter through `scripts/vercel-build.sh`, and publishes `build/web`.
4. Deploy. Future pushes to the connected branch trigger new deployments.

The Web app sends metadata requests to the same-origin `/api/tiktok` serverless function. That function forwards valid TikTok URLs to Tikwm, avoiding browser CORS restrictions on the metadata request.

## Build locally

```bash
flutter pub get
flutter build apk --release
flutter build web --release
```

## Notes

TikTok and Tikwm can change their endpoints or access rules. The website requires the upstream metadata service to remain available. Download links are served by the upstream provider and may open in a new browser tab if the provider does not permit cross-origin downloads.


Vercel project linked: `tiktok-save-demo`. The Web implementation is currently developed on `feat/flutter-web-vercel`; production remains on `main` until the changes are reviewed and merged.

The CI workflow uses Flutter 3.19.6 to stay compatible with the original FlexColorScheme 7 theme setup.
