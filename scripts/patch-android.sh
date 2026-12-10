#!/usr/bin/env bash
set -euo pipefail

echo "=== Patching Capacitor Android project for Monster Mayhem 3D ==="

# ------------------------------------------------------------------------------
# A. Google Play SDK Requirements & Versioning (minSdk 24, compile/targetSdk 36)
# ------------------------------------------------------------------------------
VARS_FILE="android/variables.gradle"
if [ -f "$VARS_FILE" ]; then
  sed -i -E 's/minSdkVersion\s*=\s*[0-9]+/minSdkVersion = 24/' "$VARS_FILE"
  sed -i -E 's/compileSdkVersion\s*=\s*[0-9]+/compileSdkVersion = 36/' "$VARS_FILE"
  sed -i -E 's/targetSdkVersion\s*=\s*[0-9]+/targetSdkVersion = 36/' "$VARS_FILE"
  echo "[A] Updated android/variables.gradle (minSdk=24, compileSdk=36, targetSdk=36)"
fi

GRADLE_PROPS="android/gradle.properties"
if [ -f "$GRADLE_PROPS" ]; then
  if ! grep -q "android.suppressUnsupportedCompileSdk=36" "$GRADLE_PROPS"; then
    printf "\nandroid.suppressUnsupportedCompileSdk=36\n" >> "$GRADLE_PROPS"
    echo "[A] Added android.suppressUnsupportedCompileSdk=36 to android/gradle.properties"
  fi
fi

APP_GRADLE="android/app/build.gradle"
if [ -f "$APP_GRADLE" ]; then
  sed -i -E 's/versionCode\s+[0-9]+/versionCode 2/' "$APP_GRADLE"
  sed -i -E 's/versionName\s+"[^"]+"/versionName "2.0.0"/' "$APP_GRADLE"
  echo "[A] Set versionCode 2, versionName 2.0.0 in android/app/build.gradle"
fi

# ------------------------------------------------------------------------------
# B & C. MainActivity.java: Edge-to-Edge WindowInsetsCompat + Audio Unlock + AndroidTTS
# ------------------------------------------------------------------------------
MAIN_ACTIVITY=$(find android/app/src/main/java -name "MainActivity.java" | head -n 1)
if [ -n "$MAIN_ACTIVITY" ]; then
  PKG_LINE=$(grep -m 1 '^package ' "$MAIN_ACTIVITY")
  cat > "$MAIN_ACTIVITY" <<EOF
${PKG_LINE}

import android.graphics.Color;
import android.os.Bundle;
import android.speech.tts.TextToSpeech;
import android.view.View;
import android.view.Window;
import android.webkit.JavascriptInterface;
import android.webkit.WebSettings;
import android.webkit.WebView;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.core.view.WindowInsetsControllerCompat;
import com.getcapacitor.BridgeActivity;
import java.util.Locale;

public class MainActivity extends BridgeActivity {
    private TextToSpeech tts;
    private boolean ttsReady = false;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        // Android 15/16 Edge-to-Edge System Bar Styling & Insets Padding
        Window window = getWindow();
        if (window != null) {
            int bgColor = Color.parseColor("#080416");
            window.setStatusBarColor(bgColor);
            window.setNavigationBarColor(bgColor);
            WindowInsetsControllerCompat controller =
                WindowCompat.getInsetsController(window, window.getDecorView());
            if (controller != null) {
                controller.setAppearanceLightStatusBars(false);
                controller.setAppearanceLightNavigationBars(false);
            }
        }

        View content = findViewById(android.R.id.content);
        if (content != null) {
            content.setBackgroundColor(Color.parseColor("#080416"));
            ViewCompat.setOnApplyWindowInsetsListener(content, (v, windowInsets) -> {
                Insets bars = windowInsets.getInsets(
                    WindowInsetsCompat.Type.systemBars() | WindowInsetsCompat.Type.displayCutout()
                );
                v.setPadding(bars.left, bars.top, bars.right, bars.bottom);
                return WindowInsetsCompat.CONSUMED;
            });
            ViewCompat.requestApplyInsets(content);
        }

        // Native Text-to-Speech bridge (window.AndroidTTS)
        tts = new TextToSpeech(this, status -> {
            if (status == TextToSpeech.SUCCESS) {
                tts.setLanguage(Locale.US);
                ttsReady = true;
            }
        });

        // WebView Audio Unlock + AndroidTTS JS Interface
        if (getBridge() != null && getBridge().getWebView() != null) {
            WebView webView = getBridge().getWebView();
            WebSettings settings = webView.getSettings();
            settings.setMediaPlaybackRequiresUserGesture(false);
            webView.addJavascriptInterface(new AndroidTTSBridge(), "AndroidTTS");
        }
    }

    @Override
    public void onDestroy() {
        if (tts != null) {
            tts.stop();
            tts.shutdown();
        }
        super.onDestroy();
    }

    public class AndroidTTSBridge {
        @JavascriptInterface
        public void speak(String text, float rate, float pitch, boolean flush) {
            if (!ttsReady || tts == null || text == null || text.trim().isEmpty()) return;
            tts.setSpeechRate(Math.max(0.5f, Math.min(2.0f, rate)));
            tts.setPitch(Math.max(0.5f, Math.min(2.0f, pitch)));
            int mode = flush ? TextToSpeech.QUEUE_FLUSH : TextToSpeech.QUEUE_ADD;
            tts.speak(text, mode, null, "mm3d_tts");
        }

        @JavascriptInterface
        public void stop() {
            if (tts != null) tts.stop();
        }

        @JavascriptInterface
        public boolean isSpeaking() {
            return tts != null && tts.isSpeaking();
        }
    }
}
EOF
  echo "[B/C] Patched $MAIN_ACTIVITY with Edge-to-Edge Insets, Audio Unlock, and AndroidTTS"
fi

# ------------------------------------------------------------------------------
# D. AndroidManifest.xml: Permissions, AdMob App ID from admob.config.json, TTS queries, Orientation
# ------------------------------------------------------------------------------
MANIFEST="android/app/src/main/AndroidManifest.xml"
ADMOB_APP_ID=$(node -e "const c=require('./www/admob.config.json'); console.log(c.android && c.android.appId ? c.android.appId : 'ca-app-pub-3940256099942544~3347511713');")
echo "[D] Using AdMob App ID from www/admob.config.json: $ADMOB_APP_ID"

node - "$MANIFEST" "$ADMOB_APP_ID" <<'NODE'
const fs = require('fs');
const manifestPath = process.argv[2];
const admobAppId = process.argv[3];
let xml = fs.readFileSync(manifestPath, 'utf8');

const permissions = [
  'android.permission.INTERNET',
  'android.permission.ACCESS_NETWORK_STATE',
  'com.google.android.gms.permission.AD_ID'
];

for (const perm of permissions) {
  if (!xml.includes(perm)) {
    xml = xml.replace(
      '<application',
      `    <uses-permission android:name="${perm}" />\n\n    <application`
    );
  }
}

if (!xml.includes('android.intent.action.TTS_SERVICE')) {
  xml = xml.replace(
    '<application',
    `    <queries>\n        <intent>\n            <action android:name="android.intent.action.TTS_SERVICE" />\n        </intent>\n    </queries>\n\n    <application`
  );
}

// Support both Portrait & Landscape smoothly
if (xml.includes('android:screenOrientation=')) {
  xml = xml.replace(/android:screenOrientation="[^"]*"/g, 'android:screenOrientation="fullSensor"');
} else {
  xml = xml.replace(
    /<activity([^>]*android:name="[^"]*MainActivity")/,
    '<activity$1\n            android:screenOrientation="fullSensor"'
  );
}

// Inject or replace AdMob APPLICATION_ID meta-data
const metaTag = `        <meta-data\n            android:name="com.google.android.gms.ads.APPLICATION_ID"\n            android:value="${admobAppId}" />`;
if (xml.includes('com.google.android.gms.ads.APPLICATION_ID')) {
  xml = xml.replace(
    /<meta-data[^>]*com\.google\.android\.gms\.ads\.APPLICATION_ID[^>]*\/>/s,
    metaTag
  );
} else {
  xml = xml.replace('</application>', `${metaTag}\n    </application>`);
}

fs.writeFileSync(manifestPath, xml, 'utf8');
NODE
echo "[D] Patched $MANIFEST"

# ------------------------------------------------------------------------------
# E. Launcher Icons (mipmap-* + adaptive icon XML + background color)
# ------------------------------------------------------------------------------
RES_DIR="android/app/src/main/res"
for density in mdpi hdpi xhdpi xxhdpi xxxhdpi; do
  SRC_DIR="android_icons/mipmap-${density}"
  DST_DIR="${RES_DIR}/mipmap-${density}"
  if [ -d "$SRC_DIR" ]; then
    mkdir -p "$DST_DIR"
    cp -f "$SRC_DIR"/*.png "$DST_DIR/"
  fi
done

mkdir -p "${RES_DIR}/mipmap-anydpi-v26" "${RES_DIR}/values"

cat > "${RES_DIR}/values/ic_launcher_background.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#080416</color>
</resources>
EOF

cat > "${RES_DIR}/mipmap-anydpi-v26/ic_launcher.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
EOF

cat > "${RES_DIR}/mipmap-anydpi-v26/ic_launcher_round.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
EOF

echo "[E] Installed launcher icons and adaptive icon XML"
echo "=== Android patching complete ==="
