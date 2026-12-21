#!/usr/bin/env bash
set -euo pipefail

FLUTTER_VERSION="${FLUTTER_VERSION:-3.19.6}"
FLUTTER_DIR="$HOME/flutter"

if ! command -v flutter >/dev/null 2>&1; then
  git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$FLUTTER_DIR"
  export PATH="$FLUTTER_DIR/bin:$PATH"
fi

flutter --version
flutter create . --project-name downloader_app --platforms web

# Apply LoadTik SEO metadata, favicon, and Google Search Console verification.
mkdir -p web
cp assets/loadtik-favicon.svg web/favicon.svg
python3 - <<'PY'
from pathlib import Path
import re

index = Path("web/index.html")
html = index.read_text(encoding="utf-8")

description = '<meta name="description" content="Multipurpose Tool: bộ công cụ đa năng gồm tải nội dung, quản lý media, trợ lý AI và xử lý ảnh động." />'
verification = '<meta name="google-site-verification" content="d347D2T7A3X1c6sv9-gHZv7iTEezJskFj3nHtuVWaLQ" />'

html, description_count = re.subn(
    r'<meta\s+name="description"\s+content="[^"]*"\s*/?>',
    description + "\n  " + verification,
    html,
    count=1,
)
html, title_count = re.subn(
    r'<title>.*?</title>',
    '<title>Multipurpose Tool | Công cụ đa năng</title>',
    html,
    count=1,
    flags=re.DOTALL,
)

if description_count != 1 or title_count != 1:
    raise SystemExit("Could not safely apply LoadTik metadata to web/index.html")

html = html.replace('<meta charset="UTF-8">', '<meta charset="UTF-8" />', 1)
html = html.replace('<meta name="apple-mobile-web-app-title" content="downloader_app">', '<meta name="apple-mobile-web-app-title" content="Multipurpose Tool">', 1)
html = re.sub(r'\s*<!-- LoadTik identity start -->.*?<!-- LoadTik identity end -->\s*', '\n', html, flags=re.DOTALL)
identity = '''  <!-- LoadTik identity start -->
  <meta property="og:site_name" content="Multipurpose Tool" />
  <link rel="icon" type="image/svg+xml" href="favicon.svg" />
  <script type="application/ld+json">
  {
    "@context": "https://schema.org",
    "@type": "WebSite",
    "name": "Multipurpose Tool",
    "url": "https://loadtik.vercel.app/"
  }
  </script>
  <!-- LoadTik identity end -->
'''
html = html.replace("</head>", identity + "</head>", 1)
# Configure the generated Flutter web manifest and installable app icons.
import json, shutil
manifest = Path("web/manifest.json")
if manifest.exists():
    data = json.loads(manifest.read_text(encoding="utf-8"))
    data.update({
        "name": "Multipurpose Tool",
        "short_name": "MultiTool",
        "description": "Bộ công cụ đa năng: tải nội dung, quản lý media, AI và Live Photo.",
        "start_url": "/",
        "scope": "/",
        "display": "standalone",
        "orientation": "portrait-primary",
        "background_color": "#090A0F",
        "theme_color": "#FF365D",
        "prefer_related_applications": False,
        "icons": [
            {"src": "icons/loadtik-192.png", "sizes": "192x192", "type": "image/png", "purpose": "any maskable"},
            {"src": "icons/loadtik-512.png", "sizes": "512x512", "type": "image/png", "purpose": "any maskable"}
        ],
    })
    Path("web/icons").mkdir(parents=True, exist_ok=True)
    shutil.copy2("assets/icon.png", "web/icons/loadtik-192.png")
    shutil.copy2("assets/icon.png", "web/icons/loadtik-512.png")
    manifest.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

index.write_text(html, encoding="utf-8")
PY

flutter pub get
flutter build web --release
