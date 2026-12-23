# ہنر مند پاکستان — Hunar Mand Pakistan

Urdu-first Flutter prototype for Android, with deep green, warm gold and a light surface. Bundles the free, OFL-licensed **Noto Nastaliq Urdu** fonts for offline rendering. Flutter, local data storage and external phone/WhatsApp links do not require any paid service.

## GitHub سے APK بنائیں

1. GitHub پر ایک نئی repository بنائیں (مثلاً `hunar-mand-pakistan`)۔
2. ZIP کو extract کریں اور اس کے اندر کی فائلیں **اسی directory structure** کے ساتھ repository کی root میں اپلوڈ کریں۔ صرف ZIP اپلوڈ کرنے سے APK نہیں بنے گا۔
3. یقینی بنائیں کہ repository میں `pubspec.yaml` اور `.github/workflows/build-apk.yml` موجود ہیں۔ Hidden folder (.github) کو ضرور شامل کریں۔ اگر GitHub ویب اپلوڈر اس فولڈر کو چھوڑ دے، تو Add file → Create new file میں `.github/workflows/build-apk.yml` کا پورا نام لکھ کر ZIP سے اسی فائل کا متن paste کریں۔
4. Repository میں **Actions** کھولیں، **Build Hunar Mand Pakistan APK** منتخب کریں اور **Run workflow** دبائیں۔ (main یا master پر push کرنے سے بھی workflow چلتا ہے۔)
5. Workflow مکمل ہو اور سبز check نظر آئے تو run کھولیں۔ نیچے **Artifacts** میں **Hunar-Mand-Pakistan-APK** کو ڈاؤن لوڈ کریں۔
6. Artifact ZIP extract کریں؛ اندر `app-debug.apk` ہوگا۔ یہ ٹیسٹنگ کے لیے Android APK ہے، Play Store کی release build نہیں۔

If you have Git installed, the following is a simpler way to preserve all folders (replace the URL with your own empty repository URL):

```bash
cd hunar_mand_pakistan
git init
git add .
git commit -m "Initial Flutter prototype"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/YOUR_REPO.git
git push -u origin main
```

GitHub Actions usage is subject to the account's current runner limits. No paid APIs, credentials, secrets, SMS gateway, business API or payment system are required.

## Local development (optional)

Install Flutter stable and Android SDK, then run from the extracted project directory:

```bash
bash scripts/prepare_android.sh
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter run
# Or build an APK:
flutter build apk --debug
```

The preparation script generates Flutter's Android/Gradle platform files with the installed SDK, rather than hard-coding old Gradle versions. It preserves existing Android files and applies the local app name and launcher icon. GitHub Actions does this automatically before analysis and building.

## Prototype features

- Home: Urdu RTL search over names, city and skills (including English skill names); six skill filters and a clear empty state.
- Cards: skill, city, visit fee in PKR, rating and contact actions. The six demo profiles are fictional, clearly labeled, and will not dial or message a real number. Newly registered workers can open the dialer and ordinary WhatsApp chat through their entered numbers.
- Hire: modal with persistent required phone validation, optional notes, three time options and a confirmation SnackBar. Empty notes become "کال پر تفصیل".
- Worker registration: name, skill, city, phone, WhatsApp and visit fee, with input validation and no OTP.
- Orders: local list with Pending/Completed/Cancelled states, local state changes and local issue notes.
- Persistence: SharedPreferences with JSON records; workers and orders remain on the same phone after restarting.

## Admin and design updates

- The admin panel is opened from the shield icon in the top app bar; the initial local PIN is `2468` and can be changed in the panel.
- Admin can add, rename and remove skill categories, suspend/reactivate workers, edit registered worker details, and permanently delete registered workers.
- Suspended workers are hidden from public search. Demo profiles cannot be permanently deleted or edited.
- Urdu typography and spacing have been reduced and refined; the app now opens with a green-and-gold branded splash screen and more compact card styling.

## Important limitations

This is a single-device prototype, **not a live marketplace**. Registration does not verify workers. Bookings and complaints are not sent to a worker or support team. Rates are visit fees only. There is no payment or scheduling server, account login, cloud synchronization, or real review system. The demo ratings are fictional; registered workers initially have no rating. Call/WhatsApp actions require an appropriate app or browser and valid registered numbers, and may require internet for WhatsApp.

Phone numbers, bookings and notes are stored on that phone; SharedPreferences is not encrypted storage. Keep the app on a trusted device and use test data while demonstrating it. Clearing app data or uninstalling can erase these records; do not treat the app as secure production storage.

The GitHub workflow will run Dart analysis, the included tests and the actual Android build. No release signing key is required for this test APK.

## Files

- `lib/main.dart` — app initialization and theme
- `lib/palette.dart` — colors
- `lib/models.dart` — data models, phone normalization and local storage
- `lib/screens.dart` — all screens and bottom sheets
- `assets/fonts/` — offline fonts and license
- `scripts/prepare_android.sh` — generates Android project files and launcher
- `.github/workflows/build-apk.yml` — Android build automation
- `test/` — data and interaction tests
