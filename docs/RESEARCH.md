# Research — The Multi Tool App (Phase 0)

Date: 2026-07-19. Decisions locked with owner: **Flutter · personal-device iOS distribution · single user · Open Food Facts for barcode lookup**.

## 1. Competitor / similar-app comparison

The concept spans two categories: grocery **list** apps and grocery **price-tracking** apps. No mainstream app combines a multi-tool container with a personal price ledger, which is this project's niche.

| App | Category | Barcode scan | Price history | Notes |
|---|---|---|---|---|
| **Price Book** (iOS) | Personal price tracker | ✅ | ✅ personal ledger | **Closest to our grocery sub-app**: scan barcode, save price, compare later |
| **Flipp** | Flyer/deal aggregator | ➖ | Store flyers, not personal | Compares *advertised* prices across chains; US/CA retail data |
| **Basket** | Price comparison | ✅ | Crowdsourced | Compares offers automatically from scans |
| **ShopSavvy** | Barcode price compare | ✅ | Watchlist + price-drop alerts | Retail-wide, not grocery-focused |
| **Bring!** | Grocery list | ➖ | ❌ | Polished lists, loyalty cards, template lists |
| **AnyList / Cozi** | List / family organizer | ➖ | ❌ | Strong list UX, recipe import; no pricing |
| **OurGroceries** | Grocery list | ✅ (+ AI photo add) | ❌ | Barcode/photo item entry is a good UX reference |
| **GroceryTrack** | Receipt analytics | Receipt OCR (Gemini AI) | ✅ from receipts | Receipt scanning is an emerging pattern — good Phase 3+ backlog idea |
| **Pantry Check** | Pantry inventory | ✅ | ❌ | Inventory/expiry angle, possible future sub-app |

**Takeaways for our design**
- Differentiator = *personal* price history per product per store (Price Book model), not crowdsourced/flyer prices.
- Barcode-first entry with photo/manual fallback is the expected UX (OurGroceries, Price Book).
- Receipt OCR is a compelling later feature, not MVP.
- None of these are "app within an app" containers — the multi-tool shell itself is the novel part.

## 2. Backend — Supabase free tier (verified July 2026)

| Limit | Free tier |
|---|---|
| Database | 500 MB Postgres, shared compute (500 MB RAM) |
| File storage | 1 GB |
| Egress | 5 GB/month |
| Auth | 50,000 MAU |
| Edge functions | 500k invocations/month |
| Active projects | 2 (paused projects don't count) |
| Backups | ❌ none on free tier |
| **Pause policy** | **Paused after 7 days with no API requests**; manual dashboard resume (~30 s) |

Fit: a single-user grocery tracker will use a tiny fraction of every limit. Two risks to manage:
- **7-day pause** — mitigate with a free GitHub Actions cron that pings the REST endpoint weekly (or accept the occasional manual resume).
- **No backups** — mitigate with a periodic `pg_dump` via GitHub Actions, or occasional manual CSV export. Documented as a Phase 3 task.

## 3. OTA updates — Shorebird

- Free **Hobby** tier exists (limited patch installs/month — irrelevant at single-user scale; confirm current number at [shorebird.dev/pricing](https://shorebird.dev/pricing)).
- Patches update **Dart code only** (app code, generated code, pure-Dart dependency bumps). **Not** patchable OTA: native code (Swift/Kotlin), assets (images/fonts), Flutter engine upgrades — those need a rebuild + reinstall.
- Updates are checked on launch and applied silently in the background.

## 4. iOS distribution — personal device, free Apple ID

- Free Apple ID signing: provisioning profile **expires every 7 days** → app must be re-signed/re-installed from Xcode (or via AltStore/Sideloadly which can auto-refresh). Max 3 sideloaded apps per free account.
- Shorebird OTA patches work while the profile is valid, so weekly re-sign + OTA for everything else is the workflow.
- Escape hatch if the 7-day cycle gets annoying: Apple Developer Program ($99/yr) → 1-year profiles + TestFlight. Decision deferred; not needed for Phase 1–2.

## 5. Barcode scanning + product lookup

- **[mobile_scanner](https://pub.dev/packages/mobile_scanner)** — de-facto standard Flutter scanner; Apple Vision/AVFoundation on iOS. Needs `NSCameraUsageDescription` in Info.plist. Best practice: targeting-box overlay + debounce/pause after first detection.
- **[openfoodfacts](https://pub.dev/packages/openfoodfacts)** (official Dart package) — free crowdsourced DB, ~3M+ products. `GET /api/v2/product/{barcode}`. Requirements/practices: send a descriptive `User-Agent`, request only needed fields, **cache results by barcode locally** (data changes slowly), and handle missing products gracefully (fallback to manual entry — coverage is good for packaged goods, nil for produce).

## Sources

- [Savings Grove — Best grocery price tracking apps 2026](https://savingsgrove.com/blogs/guides/best-grocery-price-tracking-apps)
- [NerdWallet — Best grocery list apps 2026](https://www.nerdwallet.com/finance/learn/best-grocery-list-apps)
- [GroceriesTracker — Best price comparison apps 2026](https://groceriestracker.com/blog/best-grocery-price-comparison-apps-2026)
- [Price Book on the App Store](https://apps.apple.com/us/app/price-book-track-grocery-price/id1431720584)
- [GroceryTrack blog](https://grocerytrack.food/blog/best-grocery-tracking-apps-2026)
- [Supabase free tier limits 2026 (aiagencyplus)](https://aiagencyplus.com/supabase-free-tier-limits/) · [UI Bakery Supabase pricing breakdown](https://uibakery.io/blog/supabase-pricing)
- [Shorebird pricing](https://shorebird.dev/pricing) · [Shorebird code push docs](https://docs.shorebird.dev/code-push/)
- [mobile_scanner on pub.dev](https://pub.dev/packages/mobile_scanner) · [LeanCode — QR scanning in Flutter best practices](https://leancode.co/glossary/qr-scanning-in-flutter)
- [Open Food Facts API tutorial](https://openfoodfacts.github.io/openfoodfacts-server/api/tutorial-off-api/) · [openfoodfacts Dart package](https://pub.dev/packages/openfoodfacts)
