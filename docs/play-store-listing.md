# Ditchy — Google Play Console Submission Kit

Ready-to-paste copy, permissions declaration, Data Safety answers, and required store graphics for **Ditchy** (`com.ditchy.ditchy`).

---

## 1. Main Store Listing Copy

### App Name (`26 / 30` chars)
```text
Ditchy: Screenshot Cleaner
```

### Short Description (`76 / 80` chars)
```text
Offline screenshot organizer with smart expiry, OCR search & swipe-to-clean.
```

### Full Description (`1,148 / 4,000` chars)
```text
Your screenshot folder is a cemetery of old OTPs, expired flyers, random links, and forgotten tracking numbers. Ditchy clears it out in 60 seconds—100% offline.

Unlike generic gallery cleaners, Ditchy reads your Screenshots album directly on your device, extracts useful actions, and gives temporary clutter a shelf life so you always know what's safe to ditch.

KEY FEATURES
• 100% Offline & Private — Zero accounts, zero cloud uploads, zero ads, and zero analytics. Nothing ever leaves your phone.
• Screenshots-Only Focus — Scans only your Screenshots album, never your camera photos.
• Smart Lifespans & High-Stakes Safety Net — Temporary codes, links, and past events surface for review automatically. Sensitive items like IDs, receipts, invoices, and boarding passes default to Protected.
• Fast Swipe Deck — Swipe left to queue for trash, right to keep, or up to pin forever—then confirm deletion in one single batch.
• Instant OCR Search Vault — Search any word inside any screenshot in milliseconds.
• One-Tap Extracted Actions — Open detected links, copy OTP/tracking codes, or save event dates directly to your calendar.
```

### Contact & Legal Details
- **Developer Email:** `santos.jushouaoswald22@gmail.com`
- **Privacy Policy HTML:** `docs/index.html` (host on GitHub Pages, e.g. `https://<your-github-username>.github.io/ditchy-privacy/`)
- **Category:** Tools (or Productivity)
- **Tags:** Screenshot manager, Photo cleaner, Offline utility, Storage cleaner

---

## 2. Photo & Video Permissions Declaration (`READ_MEDIA_IMAGES`)

Use the following text in **App content → Photo and video permissions** alongside a 30-second unlisted YouTube screen recording showing: (1) granting Screenshots access & on-device scan, (2) searching text in the Vault, and (3) swiping in Sweep Deck + confirming batch delete via the Android OS dialog.

### Core Purpose
```text
Ditchy is a dedicated offline screenshot manager and storage-cleanup utility. Persistent access to the Screenshots album is required to index screenshot text locally (on-device OCR), assign expiration lifespans, provide full-text search across past screenshots, and let users review and batch-delete expired screenshots. Ditchy gracefully supports Android 14+ Selected Photos Access (READ_MEDIA_VISUAL_USER_SELECTED), never reads camera albums, and has no INTERNET permission in release builds.
```

### Why the Android Photo Picker Isn't Sufficient
```text
The one-time system Photo Picker requires manually selecting individual images each session and does not allow persistent delta-syncing, automated on-device OCR indexing, expiration tracking, or full-text search across the user's Screenshots album.
```

---

## 3. Data Safety Form Answers (Google Play Console)
- **Does your app collect or share any of the required user data types?** → **No**
- **Is all of the user data collected by your app encrypted in transit?** → *(N/A — no data collected or transmitted; `INTERNET` & `ACCESS_NETWORK_STATE` permissions are stripped in release builds)*
- **Independent security review / Account deletion:** *(N/A — no user accounts)*
- **Ads:** **No, my app does not contain ads**

---

## 4. Required Store Graphics & Review Video (Generated & Ready)
- **App Icon (`512×512` PNG):** `docs/store-assets/play_store_icon_512.png`
- **Feature Graphic (`1024×500` PNG):** `docs/store-assets/play_store_feature_graphic_1024x500.png`
- **Phone Screenshots (`1080×1920`, exact 9:16 PNG, Google Play compliant):**
  1. `docs/store-assets/screenshots/01_play_dashboard.png`
  2. `docs/store-assets/screenshots/02_play_sweep_deck.png`
  3. `docs/store-assets/screenshots/03_play_vault.png`
  4. `docs/store-assets/screenshots/04_play_protected_actions.png`
  5. `docs/store-assets/screenshots/05_play_offline_privacy.png`
- **Play Console Photo-Permissions Review Demo Video (`34s`, `1080×2400` H.264 MP4, 4.5 MB):**
  - `docs/store-assets/ditchy_play_review_demo.mp4` — upload to YouTube as **Unlisted** and paste the URL into Play Console's `READ_MEDIA_IMAGES` declaration.

