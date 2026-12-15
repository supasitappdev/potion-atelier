# Potion Atelier: Technical Design Document

เอกสารนี้อธิบายโค้ดใน repo ตามที่สร้างจริง อ้างอิง GDD v1.0 (Potion_Atelier_GDD.docx)

## 1. ภาพรวม

| หัวข้อ | ที่เลือก |
|---|---|
| Engine | Flutter 3.50.3 (Dart 3.14) วาดด้วย `CustomPainter` ล้วน ไม่ใช้ Flame |
| UI library | `material_ui` (Material ที่แยกออกจาก Flutter core แล้วใน 3.50) |
| Android | `minSdk 24`, `targetSdk`/`compileSdk` ตาม Flutter (ดูหมายเหตุ 1.1) |
| Application ID | `com.pocketlark.potionatelier` (iOS bundle id เดียวกัน) |
| แนวตั้ง | ล็อก portrait ทั้งใน Manifest และ `SystemChrome` |
| โค้ดเดิม | เขียนใหม่ทั้งหมด ไม่ได้ใช้โค้ดจาก Bond Buddies |
| Packages | `google_mobile_ads` 9.3 (AdMob + UMP consent), `in_app_purchase` 3.3, `path_provider` |

### 1.1 ทำไม minSdk เป็น 24 ไม่ใช่ 23

ตกลงกันไว้ที่ API 23 แต่ตอนลงมือพบว่า Google Mobile Ads SDK ตัวปัจจุบัน (`play-services-ads` 25.x ที่ `google_mobile_ads` 8.x/9.x ใช้) บังคับ minSdk 24 และ Flutter 3.50 เองก็ตั้งค่าเริ่มต้นเป็น 24 แล้ว การจะลงไป 23 ต้องใช้ Flutter และ ads plugin รุ่นเก่า ซึ่งเสียมากกว่าได้ (Android 6 มีผู้ใช้ต่ำกว่า 1%) จึงตั้งเป็น 24 ใน `android/app/build.gradle.kts`

## 2. โครงสร้างโค้ด

```
lib/
  core/            Pure Dart ไม่ import Flutter (เทสต์และ tool รันบน Dart VM ได้)
    board.dart         Board, Move, กติกาการเท, Mystery, canonical key
    solver.dart        Weighted best-first (A*) + BFS shortest, งบ node
    level.dart         LevelDef / LevelPack / Chapter (schema ตาม GDD 03)
    level_generator.dart  สร้างด่านจาก seed + วัดความยาก
    game_session.dart  1 attempt: tap/undo/restart/extra bottle/hint/win
    economy.dart       Gold, รางวัล, Daily + streak, Grimoire, ซื้อ skin/theme
    ad_pacing.dart     กติกา interstitial
    purchase_grants.dart  ให้ของจาก IAP แบบ idempotent
    save_data.dart     Save schema + migration
    catalog.dart       Skin, theme, potion 20 สูตร, SKU
    daily.dart         เลือก Daily จาก UTC date + rulesVersion
    rng.dart           mulberry32 + FNV-1a (deterministic ทุกแพลตฟอร์ม)
  services/        ระบบภายนอก ผ่าน interface ทั้งหมด (มี Fake สำหรับเทสต์)
    save_repository.dart   ไฟล์ JSON atomic + backup + recovery
    ads_service.dart       AdMob + UMP / FakeAdsService
    billing_service.dart   Play Billing ผ่าน in_app_purchase / FakeBillingService
    analytics_service.dart Interface + DebugAnalyticsService
  app/app_controller.dart  รวม state ทั้งแอป (ChangeNotifier) เชื่อม core กับ services
  ui/              หน้าจอ, painter, widget
tool/generate_levels.dart  สร้าง assets/levels/levels_v1.json
test/              unit + widget tests (81 เทสต์)
```

State management ใช้ `ChangeNotifier` + `InheritedNotifier` (`AppScope`) ไม่มี package เพิ่ม

## 3. กติกาเกม (core/board.dart, core/game_session.dart)

- ขวดจุ 4 หน่วย เก็บสีจากล่างขึ้นบน สีเป็น int 0..9
- เทได้เมื่อ ต้นทาง ≠ ปลายทาง, ต้นทางไม่ว่าง, ปลายทางไม่เต็ม และ (ปลายทางว่าง หรือ สีบนสุดตรงกัน)
- เทกลุ่มสีบนสุดที่ติดกันเท่าที่ที่ว่างรับได้ นับ 1 move ต่อการเทสำเร็จ
- เทผิดกติกา: board และ move count ไม่เปลี่ยน, UI สั่นขวดเบา ๆ + haptic, ยกเลิกการเลือก
- ขวดเต็มสีเดียวแสดงจุก + ประกาย แต่ยังเทออกได้ตามกติกา (solver ตัด move นี้ทิ้งเพราะไม่มีประโยชน์ ไม่ได้ห้ามในเกม)
- ชนะเมื่อทุกขวดว่างหรือเต็มสีเดียว `GameSession` ยิง win ครั้งเดียวแล้วล็อก input
- **Mystery**: `hidden[i][k]` ชั้นที่ซ่อนจะเปิดเมื่อขึ้นเป็นชั้นบนสุด กลุ่มสีบนสุด (run) หยุดที่ชั้นที่ซ่อนแม้สีเดียวกัน solver ใช้ state จริงรวม hidden flag
- **Commit ครั้งเดียว**: การเทถูก commit ใน `GameSession` ทันทีที่ยอมรับ แล้ว UI ค่อยเล่น animation จาก `before` ไป `after` โดยล็อก input ระหว่างนั้น ถ้าพักแอปกลางการเท state ถูกบันทึกแล้ว น้ำจึงไม่หายหรือเพิ่ม
- Undo ฟรีไม่จำกัด ปิดหลังชนะ (กันฟาร์มรางวัล)
- Restart คืนกระดานเริ่มต้น แต่ Extra Bottle ที่ใช้ไปแล้วยังอยู่ (ไม่คืนไอเทม)
- Extra Bottle จำกัด 1 ใบต่อ attempt; เพิ่มขวดเข้าไปใน snapshot ของ undo ทุกอันด้วย undo จึงเอาขวดออกไม่ได้

## 4. Solver และ Level pipeline

### Solver (core/solver.dart)
- `solve()`: weighted best-first, f = g + 2·h โดย h = จำนวน segment สีเกิน (ยิ่งน้อยยิ่งใกล้ชนะ), visited set ด้วย `canonicalKey()` ที่เรียง string ของขวด (ขวดที่เหมือนกันถือว่าเทียบเท่า)
- `shortest()`: BFS หาจำนวนก้าวขั้นต่ำ บันทึก `minMoves` เฉพาะเมื่อ BFS จบในงบ ไม่งั้นเป็น `null`
- ตัด move ที่ไม่มีประโยชน์: เทออกจากขวดที่เสร็จแล้ว, เทขวดสีเดียวลงขวดว่าง, เทลงขวดว่างหลายใบ (ลองแค่ใบแรก)
- เกินงบ node = `timeout` ไม่ถือว่าแก้ไม่ได้ (ตาม GDD) generator ทิ้งด่านนั้น
- Hint ในเกมรันใน isolate แยก (`compute`) งบ 80,000 node ถ้าไม่มีทางแก้จะไม่หัก Gold และเสนอ Undo/Restart

### Generator (core/level_generator.dart + tool/generate_levels.dart)
1. สุ่มสีจาก seed (`mulberry32`, ไม่ใช้ `dart:math Random` เพราะลำดับอาจเปลี่ยนข้ามเวอร์ชัน)
2. ตรวจกติกา: ทุกสีครบ 4, ไม่มีขวดที่เสร็จแล้วหรือเกือบเสร็จ (3/4 สีเดียว)
3. Solver พิสูจน์ว่าชนะได้โดยไม่ใช้ booster (2 ขวดว่าง)
4. วัดความยาก: จำนวนสี, ขวดว่าง, จำนวนชั้นสลับสี, จำนวนก้าว (min ถ้ารู้), อัตรา dead end จาก random playout 24 รอบ, จำนวนชั้น Mystery รวมเป็นคะแนน 1-10
5. แต่ละด่านลอง 3 candidate เลือกตัวที่ใกล้ difficulty เป้าหมาย (ด่าน hard เลือกตัวที่ยากสุด)
6. ตัดด่านซ้ำด้วย canonical key
7. Export `assets/levels/levels_v1.json` พร้อม `packVersion`, `rulesVersion`

รันใหม่: `dart compile exe tool/generate_levels.dart -o /tmp/gen && /tmp/gen` (ประมาณ 5 นาที) ได้ไฟล์เดิมทุกครั้งถ้า version เดิม

### Level pack v1
| บท | ด่าน | สี | Mystery | Difficulty เฉลี่ย |
|---|---|---|---|---|
| Awakening | 1-20 | 3-4 | - | 1.5 |
| Enchanted Forest | 21-60 | 5-6 | - | 2.8-3.8 |
| Moonlit Garden | 61-120 | 6-8 | ทุก 3 ด่านจาก 66 | 4.1-6.0 |
| Crystal Cavern | 121-200 | 8-10 | ทุก 3 ด่าน (ซ่อน 2 ชั้น) | 6.3-7.9 |
| Celestial Tower | 201-300 | 10 | ทุก 2 ด่าน (ซ่อน 2-3 ชั้น) | 8.0-8.4 |

ด่าน hard (+50 Gold) คือทุกด่านที่หารด้วย 5 ลงตัวตั้งแต่ด่าน 25 (56 ด่าน) Daily pool มี 120 ด่าน (6-8 สี บางด่านมี Mystery)
`test/core/level_pack_test.dart` พิสูจน์ซ้ำทุกครั้งที่รันเทสต์ว่าทุกด่านชนะได้ ไม่ซ้ำกัน และสีตรงช่วงของบท

Schema ต่อด่าน: `levelId, number, seed, rulesVersion, capacity, bottles[][], hiddenMask[][], chapterId, difficulty, hard, solutionMoves, minMoves (nullable), verified`

Sealed Bottle และ Endless Zen เป็น P2 ตาม GDD ยังไม่ได้ทำ

## 5. Render และ Animation (ui/painters, ui/widgets/board_view.dart)

- `BoardPainter` วาดทุกขวดในผืนเดียว แยกชั้น: glow, liquid (clip ด้วยรูปขวด), symbol, glass overlay, rim, highlight, จุก, ประกาย
- Skin เปลี่ยนแค่รูปทรงและสี (`BottleStyle`) hitbox มาจาก `layoutBottles()` เท่ากันทุก skin
- Pour animation 720 ms: ยกขวดและเอียงไปเหนือปลายทาง (0-25%), เท (25-75%) ระดับน้ำต้นทาง/ปลายทางเปลี่ยนพร้อมกันและมีสายน้ำ, กลับที่ (75-100%)
- Reduce motion: ไม่ยก/ไม่เอียง/ไม่สั่น/ไม่มีประกาย เปลี่ยนระดับน้ำใน 180 ms
- Accessibility: ทุกสีมีสัญลักษณ์ของตัวเอง (วงกลม, สามเหลี่ยม, ดาว, ข้าวหลามตัด, สี่เหลี่ยม, หยดน้ำ, จันทร์เสี้ยว, หัวใจ, บวก, วงแหวน) เปิด/ปิดได้ใน Settings, ชั้นที่ซ่อนแสดง "?"
- ประกายของขวดที่เสร็จวิ่งเฉพาะตอนมีขวดเสร็จบนจอ จอว่างไม่กินเฟรม
- งานที่ควรขัดต่อเมื่อมี art จริง: ผิวน้ำให้ระนาบตามแรงโน้มถ่วงตอนขวดเอียง (ตอนนี้น้ำเอียงตามขวด), เสียง, ฉากพื้นหลังแบบภาพวาด

## 6. Save (core/save_data.dart, services/save_repository.dart)

- ไฟล์ `save.json` ใน application support directory
- เขียนลง `save.json.tmp` → flush → rename ทับ (atomic), เก็บไฟล์ดีอันก่อนเป็น `save.json.bak`
- โหลด: main เสีย → ใช้ backup, backup เสีย → เริ่มใหม่ ไม่ crash
- เขียนแบบเข้าคิว ไม่ทับกัน
- บันทึกหลังทุก action ที่สำเร็จ (เท, undo, restart, booster, ชนะ, ซื้อ)
- Fields ตาม GDD: `version, currentLevel, board (attempt + moveHistory + attemptId), completedLevels, gold, inventory, unlockedPotions, ownedSkins, selectedSkin, dailyDate, streak, claimedRewardIds, settings` และเพิ่ม `ownedThemes, selectedTheme, streakFreezes, brokenStreak, grantedPurchaseIds, entitlements, totalWins, winsSinceInterstitial, tutorialDone`
- Resume: replay `moveHistory` จาก board เริ่มต้น ถ้า move ไหน replay ไม่ได้ (ไฟล์เสียบางส่วน) จะตัดทิ้งจากจุดนั้น
- Migration: `SaveData.migrate()` ทีละขั้น (มีตัวอย่าง v1 → v2 และเทสต์)
- ไม่มี cloud save (ตาม GDD) ข้อมูลอยู่ในเครื่องเท่านั้น

## 7. Economy (core/economy.dart)

ค่าทั้งหมดอยู่ใน `EconomyConfig` และสรุปใน `docs/economy.csv`

- ทุกการให้รางวัลมี key ใน `claimedRewardIds` (`clear:adv_001`, `daily:2026-12-15`, `double:...`, `bonus:...`) ให้ได้ครั้งเดียว
- Gold ไม่ติดลบ: จ่ายไม่พอไม่หักอะไรเลย, ค่าติดลบในไฟล์ถูก clamp เป็น 0
- Daily: ปลดล็อกหลังผ่านด่าน 5, โจทย์เดียวกันทั้งโลกต่อ UTC date, +100 Gold ครั้งเดียว/วัน
- Streak: เพิ่มเมื่อชนะในวันใหม่เท่านั้น, ขาด 1 วันใช้ freeze ฟรีอัตโนมัติ (ได้ 1 อันทุก streak 7 วัน เก็บได้ 2), ขาดมากกว่านั้นเริ่มใหม่แต่กู้ได้ด้วย rewarded ad ภายในวันนั้น ไม่ลบของสะสม
- Grimoire 20 สูตร ปลดตาม milestone ตายตัว: 15 สูตรจากจำนวนด่านที่ผ่าน, 3 สูตรจาก Daily, 2 สูตรจากจำนวน skin
- Gold sink เพิ่มตามข้อเสนอ: limited skin หมุนทุกสัปดาห์ (UTC) 2,000-2,500 Gold

## 8. Ads (core/ad_pacing.dart, services/ads_service.dart)

- Consent: Google UMP (`ConsentInformation` + `ConsentForm.loadAndShowConsentFormIfRequired`) ก่อน `MobileAds.initialize`, มีปุ่ม "Privacy choices" ใน Settings เมื่อจำเป็น
- Rewarded: Hint, Extra Bottle, Double Gold, Daily bonus (+50), Streak recovery ทั้งหมด opt-in ให้รางวัลเฉพาะเมื่อ SDK เรียก `onUserEarnedReward`
- Interstitial: หลังชนะครั้งที่ 11 เป็นต้นไป ทุก 3/4/5 wins (หมุนเวียน), ห่างกันอย่างน้อย 120 วินาที, ไม่แสดงภายใน 90 วินาทีหลัง rewarded, แสดงเฉพาะตอนปิดหน้าผลลัพธ์ ไม่แสดงระหว่างเล่น, ไม่แสดงถ้ามี Remove Ads
- Offline/no fill: ปุ่มดูโฆษณาซ่อนหรือ disabled อัตโนมัติ (`rewardedAvailable`) เกมเล่นต่อได้ตามปกติ, โหลดใหม่แบบ backoff
- ไม่มี banner
- Ad unit ID ตอนนี้เป็น **test ID ของ Google** เปลี่ยนตอน build: `--dart-define=ADMOB_REWARDED_ANDROID=... --dart-define=ADMOB_INTERSTITIAL_ANDROID=...` และเปลี่ยน App ID ใน `AndroidManifest.xml`

## 9. IAP (services/billing_service.dart, core/purchase_grants.dart)

| SKU | ประเภท | เนื้อหา |
|---|---|---|
| starter_pack | non-consumable | 500 Gold + Hint 3 + Extra Bottle 3 (ซื้อได้ครั้งเดียว) |
| remove_ads | non-consumable | ปิด interstitial |
| no_ads_bundle | non-consumable | Remove Ads + 1,000 Gold + Hint 5 + Extra Bottle 5 (ข้อเสนอจากการรีวิว, ทดลอง $5.99) |
| gold_1500 | consumable | 1,500 Gold |
| celestial_set | non-consumable | 5 skins |
| atelier_theme, master_bundle | P2 | กำหนดไว้แต่ `enabled: false` |

- ราคาใน UI มาจาก `ProductDetails.price` ของ Store เสมอ ไม่ hardcode
- Flow: Store แจ้ง purchased/restored → `PurchaseGrants.grant()` (idempotent ด้วย purchaseId) → **save ก่อน** → `completePurchase` (acknowledge/consume) ถ้าแอปตายระหว่างนั้น Store จะส่งซ้ำ และ ledger กันให้ซ้ำ
- Consumable ใช้ `autoConsume: true`
- Restore คืนแค่ entitlement (Remove Ads, skin) ไม่จ่าย Gold/booster ในแพ็กซ้ำ
- pending / canceled / error แจ้งผ่าน `events` ไม่ให้ของ
- **Purchase verification**: ตอนนี้ตรวจฝั่ง client เท่านั้น ก่อน scale ควรมี server ตรวจ `verificationData` กับ Google Play Developer API (ดูหัวข้อ 12)

## 10. Analytics (services/analytics_service.dart)

Events ตาม GDD 07: `level_start`, `level_end` (result win/quit), `hint`, `extra_bottle` (source gold/ad/inventory), `ad_offer`, `ad_impression`, `ad_reward`, `purchase`, `restore`, `collection_unlock`, `daily_complete`, `tutorial_complete`, `session` ไม่ส่ง purchase token หรือ PII

ตอนนี้ log ลง debug console (`DebugAnalyticsService`) เมื่อพร้อมใช้ Firebase ให้สร้าง class ใหม่ที่ extends `AnalyticsService` แล้วส่งต่อไป `FirebaseAnalytics.logEvent` (ต้องใช้ `google-services.json` จาก Firebase console)

## 11. Tests

`flutter test` รัน 81 เทสต์ (~5 วินาที):

- `board_test` กติกาการเท, เทบางส่วน, ขวดเต็ม/ว่าง/สีไม่ตรง, ไม่มีน้ำหายจากการเทสุ่ม 200 ครั้ง, Mystery
- `game_session_test` แตะเลือก/ยกเลิก, แตะรัวระหว่าง animation, undo, undo หลังชนะ, ชนะครั้งเดียว, extra bottle 1 ใบ/attempt, restore จาก save, save เสีย
- `solver_generator_test` solver, BFS, unsolvable vs timeout, Mystery, generator deterministic
- `level_pack_test` ทุกด่านใน pack ชนะได้จริง, ไม่ซ้ำ, ช่วงสีตามบท, Daily เหมือนกันทั้งวัน
- `economy_test` รางวัลครั้งแรกเท่านั้น, double ครั้งเดียว, Gold ไม่ติดลบ, Daily/streak/freeze/recovery, skin limited
- `ads_purchases_test` pacing interstitial, purchase ซ้ำ, restore ไม่ให้ Gold ซ้ำ
- `save_test` round trip, migration, atomic write, ไฟล์เสียแล้ว recover
- `app_controller_test` flow เต็มกับ Fake services: ชนะ+เซฟ, resume หลังปิดแอป, hint ไม่มีทางแก้ไม่หัก Gold, rewarded ไม่ครบไม่ให้ของ, interstitial หลัง win 11, ซื้อ/restore
- `widget/app_smoke_test` เปิดแอป, เล่นด่านด้วยการแตะ, undo, เปิด Shop/Grimoire/Settings

CI: `.github/workflows/ci.yml` รัน analyze + test ทุก push/PR

## 12. สิ่งที่ต้องทำก่อนปล่อย (ต้องใช้บัญชีของทีม)

1. **AdMob**: สร้างแอปและ ad unit (rewarded, interstitial) ใส่ App ID ใน `AndroidManifest.xml` และ unit ID ผ่าน `--dart-define`, ตั้ง GDPR/US state message ใน AdMob Privacy & messaging
2. **Play Console**: สร้าง in-app products ตาม SKU ในข้อ 9 (id ต้องตรงกัน), เพิ่ม license tester
3. **Signing**: สร้าง upload keystore และตั้ง `signingConfigs.release` (ตอนนี้ release ยังใช้ debug key ตามค่าเริ่มต้นของ Flutter)
4. **Privacy policy**: โฮสต์ `docs/store/privacy_policy.md` แล้วแก้ `privacyPolicyUrl` ใน `lib/ui/screens/settings_screen.dart`
5. **Data safety / content rating**: ใช้คำตอบใน `docs/store/store_listing.md`
6. **Art & audio**: แทน placeholder ตาม `docs/ART_ASSET_LIST.md` (ตอนนี้ไม่มีไฟล์เสียง ปุ่ม Music/SFX บันทึกค่าไว้แล้วรอต่อ audio)
7. **Server-side purchase verification** (แนะนำ): Cloud Function รับ `purchaseToken` → Play Developer API → ตอบกลับก่อน grant
8. **Analytics backend**: ต่อ Firebase ตามข้อ 10
9. Closed testing ตามข้อกำหนดบัญชี Play (บัญชีส่วนบุคคลใหม่มีเงื่อนไขจำนวน tester และจำนวนวันก่อนขึ้น production ให้เช็กตัวเลขล่าสุดใน Play Console)

## 13. คำสั่งที่ใช้บ่อย

```bash
flutter pub get
flutter test                                    # เทสต์ทั้งหมด
flutter analyze
flutter run --dart-define=FAKE_SERVICES=true    # เล่นโดยไม่ต่อ AdMob/Play Billing
flutter build appbundle --release \
  --dart-define=ADMOB_REWARDED_ANDROID=ca-app-pub-xxx/yyy \
  --dart-define=ADMOB_INTERSTITIAL_ANDROID=ca-app-pub-xxx/zzz
dart compile exe tool/generate_levels.dart -o /tmp/gen && /tmp/gen   # สร้างคลังด่านใหม่
```
