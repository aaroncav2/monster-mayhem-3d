# Monster Mayhem 3D — Google Play Listing & Release Checklist

## Store Listing Copy

- **App Name:** `Monster Mayhem 3D`
- **Package ID (`applicationId`):** `com.aaroncavanaugh.monstermayhem3d`
- **Category:** `Game` → `Action` (or `Arcade`)
- **Suggested Tags (up to 5):** `Arcade`, `Action`, `Shooter`, `Horror`, `Offline`
- **Developer Email:** `aaroncavanaugh2@outlook.com`
- **Developer Website:** `https://aaroncav2.github.io/monster-mayhem-3d/`
- **Privacy Policy URL:** `https://aaroncav2.github.io/monster-mayhem-3d/privacy-policy.html`

### Short Description (79 / 80 characters)
`360° 3D horror arcade shooter! 20 monster worlds, 9 rides & giant bosses.`

### Full Description
Step into **Monster Mayhem 3D**, a fast-paced 360° 3D horror arcade shooter packed with 20 haunted worlds, wild rides, high-powered blasters, and towering boss battles — playable offline in both portrait and landscape!

**20 HAUNTED 3D WORLDS**
Blast your way through 20 distinct monster arenas including Graveyard Haunt, Vampire Crypt, Haunted Carnival, Ghost Galleon, Cursed Forest, Mad Lab, Witch's Hollow, and more — each with illustrated 360° sky domes, sculpted 3D landmarks, and unique enemy waves.

**9 VEHICLES & MOVEMENT MODES**
Every world mixes up the action across 9 distinct play styles:
- On-foot haunted walks & 360° defense turrets
- Safari jeeps, swamp boats & ghost galleons
- Haunted roller coasters, hovercrafts, sky gliders & jetpacks

**GIANT WALKING BOSS SHOWDOWNS**
Survive to the final two minutes to trigger each world's giant walking horror boss — or shatter the 6 spinning Boss-Summon Medallions to call the boss early! Beat bosses back with sustained fire and watch your energy meter to survive until the clock hits zero.

**ARSENAL, SPREAD BLASTERS & TACTICAL NUKES**
- Switch between blasters with real reserve ammo, including upgraded multi-shot spread/spray weapons
- Unleash 2 guaranteed Tactical Nuke cores per level to clear overwhelming swarms
- Choose **Easy** (default) or **Hard** difficulty, plus optional **AI Partner** or **AI Rival** modes

**BUILT FOR MOBILE PLAY**
- Smooth dual-thumb controls: left virtual joystick for aiming & 4-way steering, right FIRE trigger
- Crisp HD live 3D Rear-View Camera — tap it anytime for an instant 180° quick-turn
- 360° Flight-Sim Radar — tap anywhere on the radar to move and turn toward threats
- Works offline with full Portrait and Landscape support

### Release Notes (v1.0.0)
```text
Initial release of Monster Mayhem 3D!
- 20 illustrated 360° 3D horror worlds with giant walking bosses
- 9 vehicle and movement modes plus Easy & Hard difficulty
- Spread/spray blasters, tactical nukes, 360° radar, and HD rear-view mirror with 180° quick-turn
- Full offline play in portrait and landscape
```

---

## Step-by-Step Publishing Checklist

### 1. Push Repo to GitHub
1. Create a **Public** GitHub repository named `monster-mayhem-3d` under `aaroncav2`.
2. Unzip `monster-mayhem-3d-google-play.zip` directly into the **root** of the repository (so `.github/`, `package.json`, `www/`, `scripts/`, `store/`, `docs/` are at top level).
3. Push to `main`. GitHub Actions will automatically build `app-debug-apk` on the first push.

### 2. Enable GitHub Pages
1. Go to **Settings → Pages**.
2. Set **Source:** `Deploy from a branch` → **Branch:** `main` → **Folder:** `/docs` → **Save**.
3. Verify live URLs:
   - `https://aaroncav2.github.io/monster-mayhem-3d/`
   - `https://aaroncav2.github.io/monster-mayhem-3d/privacy-policy.html`

### 3. Verify Root `app-ads.txt`
Confirm `https://aaroncav2.github.io/app-ads.txt` contains:
```text
google.com, pub-3803404376404349, DIRECT, f08c47fec0942fa0
```

### 4. Swap Live AdMob IDs (Single-File Edit)
`www/admob.config.json` starts with Google's official Android test IDs (`isTesting: true`) so you can verify test interstitials on a Debug APK first. Before building your Play Store Release `.aab`:
1. In Google AdMob, add **Monster Mayhem 3D** (Android) and create one **Interstitial** ad unit (no banner ad unit needed).
2. Edit `www/admob.config.json`:
   - Set `"environment": "production"` and `"isTesting": false`
   - Keep `"bannerEnabled": false`
   - Paste your production `appId` (`ca-app-pub-3803404376404349~...`) and `interstitialId` (`ca-app-pub-3803404376404349/...`).

### 5. Add Signing Keystore Secrets for Signed `.aab`
Generate a keystore outside the repo (`keytool -genkeypair -v -keystore monster-mayhem-3d-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias releasekey`) and add these 4 GitHub Actions Repository Secrets:
1. `ANDROID_KEYSTORE_BASE64`
2. `ANDROID_KEYSTORE_PASSWORD`
3. `ANDROID_KEY_ALIAS`
4. `ANDROID_KEY_PASSWORD`

Push to `main` (or trigger **Actions → Build Android APK & AAB → Run workflow**) and download the `app-release-aab` artifact.

### 6. Google Play Console Exact Settings
- **App access:** All functionality available without restrictions
- **Ads:** Yes, my app contains ads
- **Target audience:** **13–15**, **16–17**, **18 and over** (Unintentionally appeal to children? **No**)
- **News / Government / Financial / Health:** **No**
- **Advertising ID:** **Yes** → Advertising or marketing, Analytics, Fraud prevention/security/compliance
- **Content Rating (IARC):** Email `aaroncavanaugh2@outlook.com`, Category `Game`, Violence: **Yes** → Violence against anything other than humans → Fantastical, Pixelated/childlike: **No**, Reactions: **Unrealistic**, Presented: **Referred to + Often depicted from a distant perspective**, Blood/gore: **None**, Behave like humans: **No**; all other categories **No**.
- **Data Safety (5 AdMob Items):** Collect/share **Yes**, Encrypted **Yes**, No account creation, Deletion request **No**. Check ONLY:
  1. Location → `Approximate location`
  2. App activity → `App interactions`
  3. App info and performance → `Crash logs`
  4. App info and performance → `Diagnostics`
  5. Device or other IDs → `Device or other IDs`
  *(For all 5: Collected + Shared, Ephemeral: No, Required, Purposes: Advertising or marketing, Analytics, Fraud prevention/security/compliance.)*
- **Store Graphics (in `store/`):**
  - App icon: `store/play_icon_512x512.png` (512×512)
  - Feature graphic: `store/feature_graphic_1024x500.png` (1024×500)
  - Phone screenshots: `store/screenshot_1_title.png` through `store/screenshot_4_gameplay.png` (1080×1920)
