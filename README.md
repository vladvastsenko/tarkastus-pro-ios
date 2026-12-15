# Tarkastus Pro for iOS

Native SwiftUI application for iPhone and iPad (iOS 16+), independent from Tarkastus Cloud and Android. Migration in progress; not a release.

## Source baselines

- Android Pro: `vladvastsenko/tarkastuspro`, main `73d5a69dc5582536b6e88c1e769c35d8fc39b1a4` and integration candidate `d99de20ef3b0016e6fd26278272f744d50d732fc`.
- Shared iOS implementation reference: `vladvastsenko/tarkastus-cloud-ios.`, `38761c69c7d384093c45fda82351de8922cbb4d8`.
- App identity: proposed `fi.vladi.tarkastuspro`; independent storage, subscription, OAuth client and advertising IDs.

## Migration order

1. Native document models, archive and editor shell.
2. Waterproofing inspection (Valvontapöytäkirja), firestop (Palokatkopöytäkirja), moisture measurement (Kosteusraportti), free-form and final report workflows. Port evidence checks and calculation logic from Android and verify against source fixtures before enabling technical conclusions or final PDF export.
3. Pro catalogues, photos, plans, signatures and PDF rendering, with independent interface and PDF languages.
4. 25 languages, Pro branding, device security, offline Premium and StoreKit 2, test AdMob and consent.
5. Shared PDF-only Google Drive exchange (`TarkastusPro_PDF`), private backups separate, no Tarkastus account registration or Firebase. No collaborative editing or transfer of editable report records.
6. CI, unsigned device IPA, real-device and Android interoperability testing.

The initial development build is deliberately not a replacement for Android Pro. No automated compliance judgement, paid purchases, advertising or cloud transfer is enabled until each corresponding feature has been implemented and verified.
