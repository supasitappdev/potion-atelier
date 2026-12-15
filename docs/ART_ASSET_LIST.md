# Art & Audio Asset List (launch / P1)

ตอนนี้เกมวาดทุกอย่างด้วยโค้ด (placeholder) ตารางนี้คือของจริงที่ต้องผลิตเพื่อแทนที่ พร้อมจุดที่ใช้ในโค้ด
สไตล์: Premium stylized 2.5D, ห้องปรุงยาไม้, แสงเทียน, พืช, แสงจันทร์, ขวดโปร่งใสมีแสงสะท้อน น้ำสีอัญมณี ไม่เป็นภาพเด็กหรือสยองขวัญ
Palette หลัก: Forest `#192B29`, Mystic `#30243E`, Wood `#79563E`, Gold `#D8B36B`, Parchment `#F2E5CB`

## 1. ขวด (5 launch skins + 4 limited + 5 Celestial)

ทุก skin ต้องแยกเป็นเลเยอร์: glass overlay, liquid mask, highlight, cork, shadow (ตาม GDD) และ **ห้ามเปลี่ยนสัดส่วน hitbox** (กล่อง 1 : 2.9) เพราะ layout และการแตะอิงกล่องนี้

| ID | ชื่อ | ราคา | สถานะตอนนี้ | หมายเหตุ |
|---|---|---|---|---|
| classic | Classic Flask | ฟรี | vector placeholder | ขวดตั้งต้น ต้องอ่านสีง่ายที่สุด |
| crystal | Crystal Vial | 600 | placeholder | หลอดทดลองแก้วใส |
| lunar | Lunar Phial | 600 | placeholder | ขวดกลม โทนม่วงเงิน |
| rose | Rose Decanter | 1,500 | placeholder | decanter ชมพู |
| royal | Royal Carafe | 1,500 | placeholder | carafe ทอง |
| ember / frost / verdant / aurora | Limited (หมุนรายสัปดาห์) | 2,000-2,500 | placeholder | มี glow |
| celestial_sun/moon/star/comet/nebula | Celestial Set (IAP) | IAP | placeholder | ชุดเดียวกัน 5 ใบ |

ไฟล์: PNG @1x/2x/3x หรือ SVG ต่อเลเยอร์, ขนาดอ้างอิง 62 x 180 pt

## 2. น้ำยา 10 สี + สัญลักษณ์ (accessibility)

| id | ชื่อ | สี | สัญลักษณ์ |
|---|---|---|---|
| 0 | Ruby | #E5484D | วงกลม |
| 1 | Amber | #F2994A | สามเหลี่ยม |
| 2 | Sunbeam | #F5D547 | ดาว |
| 3 | Fern | #4CB963 | ข้าวหลามตัด |
| 4 | Lagoon | #2BC4C9 | สี่เหลี่ยม |
| 5 | Sapphire | #3A6FF7 | หยดน้ำ |
| 6 | Amethyst | #9B59D0 | จันทร์เสี้ยว |
| 7 | Rosewater | #F27BB6 | หัวใจ |
| 8 | Umber | #8B5A3C | บวก |
| 9 | Pearl | #E9ECF2 | วงแหวน |

ต้องทดสอบด้วย color-blind simulator (deuteranopia, protanopia, tritanopia) ว่าแยกออกได้เมื่อมีสัญลักษณ์ และ Mystery layer ("?") ต้องไม่ใกล้สีใดเลย

## 3. ฉาก (3)

| ID | ชื่อ | ราคา | ขนาด |
|---|---|---|---|
| atelier | Classic Atelier | ฟรี | 1170 x 2532 (safe area กลางจอว่างสำหรับขวด) |
| forest | Enchanted Forest | 3,000 | เท่ากัน |
| moonlit | Moonlit Garden | 3,000 | เท่ากัน |

แต่ละฉากควรมีเลเยอร์ที่ขยับได้เบา ๆ (เปลวเทียน, หิ่งห้อย, ดาว) ซึ่งต้องปิดได้เมื่อเปิด Reduce motion

## 4. ไอคอน UI

Gold, Hint, Extra Bottle, Undo, Restart, Settings, Shop, Grimoire, Daily (พระอาทิตย์), Adventure (แผนที่), Lock, Play video (rewarded), Restore purchases
ขนาด 24/48/96 px, สไตล์เส้นทองบนไม้ ตอนนี้ใช้ Material Icons แทน

## 5. Potion Grimoire (20 ภาพ)

| สูตร | Rarity | ปลดเมื่อ |
|---|---|---|
| Rose Whisper | Common | ผ่าน 1 ด่าน |
| Forest Dew | Common | 5 ด่าน |
| Ember Tea | Common | 10 ด่าน |
| Mint Mist | Common | 15 ด่าน |
| Honey Glow | Common | 20 ด่าน |
| Mossheart Draught | Common | 30 ด่าน |
| Willow Wish | Common | 45 ด่าน |
| Moonlight Elixir | Rare | 60 ด่าน |
| Night Bloom | Rare | 80 ด่าน |
| Phoenix Ember | Rare | 100 ด่าน |
| Tidecaller Brine | Rare | 120 ด่าน |
| Crystal Tonic | Rare | 150 ด่าน |
| Stardust Dream | Epic | 200 ด่าน |
| Aurora Veil | Epic | 250 ด่าน |
| Eternal Sun | Legendary | 300 ด่าน |
| Dawn Ritual | Common | Daily 1 ครั้ง |
| Seven Suns Cordial | Rare | Daily 7 ครั้ง |
| Lunar Cycle | Epic | Daily 30 ครั้ง |
| Glassblower's Gift | Rare | มี skin 3 แบบ |
| Gilded Reserve | Epic | มี skin 6 แบบ |

ภาพละ 512 x 512 พร้อม silhouette สำหรับสถานะ locked, กรอบสีตาม rarity

## 6. เสียง

| ไฟล์ | ใช้ตอน | หมายเหตุ |
|---|---|---|
| music_atelier_loop.ogg | Home + gameplay | loop 1-2 นาที, ผ่อนคลาย |
| sfx_tap.ogg | เลือกขวด | สั้นมาก |
| sfx_pour.ogg | เท (ยาวตาม animation 0.36 วินาที) | 2-3 แบบสุ่ม |
| sfx_glass.ogg | วางขวดกลับ / เทผิด | เบา |
| sfx_cork.ogg | ขวดเสร็จ | |
| sfx_sparkle.ogg | ขวดเสร็จ | |
| sfx_win.ogg | ชนะด่าน | |
| sfx_coin.ogg | ได้ Gold | |

ตอนนี้ยังไม่มีไฟล์เสียงในโปรเจกต์ (มีแค่ haptic) toggle Music/SFX ใน Settings บันทึกค่าไว้แล้ว เมื่อมีไฟล์ให้เพิ่ม audio package เช่น `audioplayers` หรือ `just_audio` แล้วเรียกจาก `BoardView` / `GameScreen`

## 7. Store assets

- App icon 512 x 512 (ทดสอบ 2 แบบตาม GDD: ขวดเดียว vs ขวดสองใบกำลังเท) และ adaptive icon foreground/background
- Feature graphic 1024 x 500
- Screenshots แนวตั้ง 1080 x 1920 อย่างน้อย 4 ภาพ: gameplay (Forest), Mystery level, Grimoire, Daily Ritual ต้องเป็นฟีเจอร์ที่มีจริง
- (ทางเลือก) Promo video 15-30 วินาที

## 8. Splash / loading

- Splash สี Forest + โลโก้ Potion Atelier (แก้ `android/app/src/main/res/drawable/launch_background.xml`)
