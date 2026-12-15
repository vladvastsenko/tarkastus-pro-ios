# StoreKit and advertising readiness

Product ID: fi.vladi.tarkastuspro.premium.monthly. Create one auto-renewable monthly product in App Store Connect, choose the intended Finnish price of EUR 2.99 and a one-week introductory free trial for eligible customers. The UI displays StoreKit's actual localized price and checks introductory eligibility; it does not invent an offer. No purchase server or Firebase account is used. Debug test Premium defaults on and is not compiled into Release.

Free requires a satisfied network path; the gate retains the existing navigation tree and open draft. NWPathMonitor does not guarantee public internet reachability. Premium allows local offline work and local backup export. Drive is Debug-only, gated by Premium and dedicated OAuth configuration. Production purchases remain disabled pending release configuration.

The AdMob SDK is configured with Google's test application and unit IDs only. Debug Free uses consent (UMP), a test banner, privacy options, and the persisted twenty-export interstitial counter implementation. Do not count PDF previews. Hook the interstitial into successful final PDF exports when that workflow is enabled. Release ads stay disabled pending real iOS ad IDs and privacy review.

Device authentication supports Face ID / Touch ID and system passcode fallback; the protection setting itself requires authentication. Real device, backgrounding and modal-screen tests are required before release.
