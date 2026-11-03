# 06. Giao diện cơ bản (wireframe)

> Wireframe mức thấp để **kiểm tra luồng và bố cục** trước khi code Flutter. Chưa phải thiết kế hình ảnh cuối (màu, ảnh, icon).
> App du khách: màn hình điện thoại (~360 px). Merchant/Admin Portal: Flutter Web, bố cục desktop.
> Ký hiệu: `[Nút]` · `( )` radio · `[x]` checkbox · `▼` dropdown · `▒▒` ảnh · `◀ ▶` điều hướng · `⚠` cảnh báo · `★` rating.

## Mục lục
**Du khách:** [Điều hướng chung](#0-điều-hướng-chung) · [F17 Đăng nhập & ngôn ngữ](#f17--đăng-nhập--chọn-ngôn-ngữ) · [F01 Nhập nhu cầu](#f01--nhập-nhu-cầu-chuyến-đi) · [F02 Sinh lịch](#f02--sinh-lịch-trình-ai) · [F03 Sửa lịch](#f03--chỉnh-sửa-lịch-trình) · [F04 Bản đồ](#f04--bản-đồ) · [F05 Ngân sách](#f05--ngân-sách) · [F06 Trợ lý AI](#f06--trợ-lý-ai--hướng-dẫn-viên-ảo) · [F07 Thích ứng](#f07--đề-xuất-thích-ứng-thời-tiết--sự-kiện) · [F08 Feed](#f08--bảng-tin-khám-phá) · [F14 Đặt vé](#f14--đặt-vé-online) · [F15 OCR](#f15--quét-hóa-đơn) · [F16 Gia đình](#f16--bộ-lọc-gia-đình--accessibility)
**Đối tác:** [F09 POI](#f09--quản-lý-địa-điểm-merchant) · [F10 Xác thực](#f10--xác-thực-đối-tác) · [F11 Dashboard](#f11--dashboard-đối-tác) · [F12 Voucher](#f12--voucher) · [F18 Quảng bá](#f18--quảng-bá-sponsored)
**Quản trị:** [F13 Admin](#f13--admin-portal)

---

## 0. Điều hướng chung
```
┌───────────────────────────┐
│ DanangTrip AI      🌐 EN ▼│   ← thanh trên: logo, chọn ngôn ngữ
├───────────────────────────┤
│                           │
│        (nội dung)         │
│                           │
├───────────────────────────┤
│ 🏠     🧭      🗓     💬   👤 │   ← thanh dưới (5 tab)
│Home   Feed   Trip   Chat  Me │
└───────────────────────────┘
```
Home = gợi ý + chuyến đang diễn ra · Feed = khám phá · Trip = lịch trình/bản đồ/ngân sách · Chat = trợ lý AI · Me = hồ sơ, đã lưu, cài đặt.

---

## F17 — Đăng nhập & chọn ngôn ngữ
```
┌───────────────────────────┐        ┌───────────────────────────┐
│        🌊 DanangTrip AI    │        │ ◀  Choose language        │
│   Plan Smart – Travel Better│       │ ( ) Tiếng Việt            │
│                           │        │ (•) English               │
│  🌐 English ▼             │        │ ( ) 한국어                 │
│                           │        │ ( ) 简体中文               │
│  [ Continue with Google ] │        │ ( ) 日本語                 │
│  [ Continue with Apple  ] │        │ ( ) Русский               │
│  ───────── or ─────────   │        │ ( ) Français              │
│  Email    [____________]  │        │ ( ) Deutsch               │
│  Password [____________]  │        │ ( ) Español               │
│  [        Log in       ]  │        │ ( ) ไทย                    │
│  New here? Sign up        │        │ [        Apply        ]   │
│  [ Try without account → ]│        └───────────────────────────┘
└───────────────────────────┘
```
Có nút **Try without account** (chế độ guest). Đăng ký có chọn vai trò: *Tourist / Merchant*.

---

## F01 — Nhập nhu cầu chuyến đi
Wizard 4 bước + chế độ nói/gõ tự do.
```
┌───────────────────────────┐   ┌───────────────────────────┐
│ ◀ New trip        1/4 ●○○○│   │ ◀ New trip        2/4 ●●○○│
│ Describe your trip        │   │ Who's travelling?         │
│ ┌───────────────────────┐ │   │ Adults      [−] 2 [+]     │
│ │ 2 adults + 1 toddler, │ │   │ Children    [−] 1 [+]     │
│ │ 3 days, 15M VND, love │ │   │  └ Age: [2 ▼]             │
│ │ seafood, avoid walking│ │   │ [x] Stroller              │
│ └───────────────────────┘ │   │ [ ] Seniors  [ ] Limited  │
│ 🎤                 [Parse]│   │     mobility              │
│ ── or fill the form ──    │   │ Dietary: [Halal][Veg][+]  │
│ [   Use step-by-step →  ] │   │         [   Next →   ]    │
└───────────────────────────┘   └───────────────────────────┘
┌───────────────────────────┐   ┌───────────────────────────┐
│ ◀ New trip        3/4 ●●●○│   │ ◀ Confirm         4/4 ●●●●│
│ When & budget             │   │ ✔ 3 days (5–8 Dec)        │
│ From [05/12/26] To [08/12]│   │ ✔ 2 adults, 1 child (2y)  │
│ Arrive [10:30]  Leave[18:00]│  │ ✔ Budget 15,000,000 ₫     │
│ Budget (•) Total          │   │ ✔ Food ★★★★★ Beach ★★★★  │
│        ( ) Per person/day │   │ ✔ Pace: relaxed · Taxi    │
│ [ 15,000,000 ] VND ▼      │   │ ⚠ Missing: hotel area     │
│ Interests (tap to rate)   │   │   Area [My Khe ▼]         │
│ [Food★5][Beach★4][Culture]│   │ [ Edit ]  [ ✨ Create plan ]│
│ Pace [Relaxed|Normal|Busy]│   └───────────────────────────┘
│         [   Next →   ]    │
└───────────────────────────┘
```
Agent hiển thị lại `TripRequest` để xác nhận; trường thiếu được hỏi lại (không tự đoán).

---

## F02 — Sinh lịch trình AI
**Đang sinh (SSE tiến độ)** và **kết quả**:
```
┌───────────────────────────┐   ┌───────────────────────────┐
│ ✨ Creating your trip…     │   │ ◀ Da Nang 3 days    ⋮     │
│                           │   │ 15.0M budget · est 13.8M ✔│
│ ✔ Understanding request   │   │ [Day1][Day2][Day3]  🗺 Map │
│ ✔ Finding places (86)     │   ├───────────────────────────┤
│ ▶ Optimizing route… 60%   │   │ DAY 1 · Sat 5 Dec         │
│ ○ Checking weather/events │   │ ☀ 29° rain 10% · 🔥Dragon  │
│ ○ Estimating cost         │   │   Bridge show tonight     │
│ ○ Writing your guide      │   │ 10:30 ✈ Arrive · Check-in │
│                           │   │ ┈ 🚕 14 min · 4.2 km ┈     │
│ [ Cancel ]                │   │ 12:00 🍽 Hải Sản Bé Mặn    │
└───────────────────────────┘   │  ▒▒ ★4.6 · ~600k          │
                                │  💡 Matches seafood; kid  │
                                │  chairs available         │
                                │ ┈ 🚕 8 min ┈               │
                                │ 15:30 🏖 My Khe Beach      │
                                │ 21:00 🔥 Dragon Bridge show │
                                │   [ Save ]  [ ✨ Ask AI ]  │
                                └───────────────────────────┘
```
Mỗi mục có dòng 💡 **lý do** gợi ý; có nhãn `Verified local` / `Sponsored` nếu có.

---

## F03 — Chỉnh sửa lịch trình
```
┌───────────────────────────┐   ┌───────────────────────────┐
│ ◀ Day 2 · Edit mode  [Done]│   │ ✨ Ask AI to edit          │
│ ≡ 08:00 ☕ Cafe Cộng   🔒 ⋮ │   │ ┌───────────────────────┐ │
│ ≡ 10:00 🏛 Cham Museum    ⋮│   │ │ Replace the seafood   │ │
│ ≡ 12:30 🍽 Seafood Bé Mặn ⋮│   │ │ place with a cheaper  │ │
│ ≡ 15:00 🛍 Han Market    ⋮ │   │ └───────────────────────┘ │
│        [ + Add place ]    │   │ Options                   │
│ ⚠ 15:00 overlaps closing  │   │ ┌─A Quán Bà Lan  ~350k ──┐│
│   time (14:30). [Fix]     │   │ │ −250k · +6 min · ★4.4  ││
│ Total: 13.8M  ⏱ 9h 40m    │   │ │ [Preview] [Accept]     ││
│ ≡ = drag handle  🔒 = lock │   │ ┌─B Hải Sản Mỹ Khê ~420k┐│
└───────────────────────────┘   │ └─C Quán Ông Tạ  ~300k ──┘│
 ⋮ menu: Move to day · Change  │ [ Reject all ]             │
 time · Lock · Note · Delete   └───────────────────────────┘
```
Hỗ trợ Undo/Redo trên thanh trên; `Versions` xem lịch sử phiên bản.

---

## F04 — Bản đồ
```
┌───────────────────────────┐
│ [Day 1][Day 2][Day 3] [All]│
│ ┌───────────────────────┐ │
│ │  ░░ ① ──────── ②      │ │   Layers: [x] Route  [ ] Events
│ │        ╲         ╲    │ │           [ ] Deals  [ ] WC/Parking
│ │          ③ ───── ④    │ │
│ │ 📍(you)         ⑤     │ │
│ └───────────────────────┘ │
│ ┌ ② Seafood Bé Mặn ─────┐ │   ← bottom sheet khi chạm marker
│ │ ★4.6 · 🟢 Open until 22│ │
│ │ 4.2 km · 14 min by taxi│ │
│ │ [Navigate] [Change] [ℹ]│ │
│ └────────────────────────┘ │
│ 🔎 Nearby    Total 18 km   │
└───────────────────────────┘
```
`Navigate` mở Google Maps/Apple Maps/Grab. `Nearby` = gợi ý quanh vị trí (opt-in).

---

## F05 — Ngân sách
```
┌───────────────────────────┐   ┌───────────────────────────┐
│ ◀ Budget                  │   │ ◀ Add expense             │
│ 15.0M  ▓▓▓▓▓▓▓▓░░ 78%     │   │ Amount [ 450,000 ] VND ▼  │
│ Spent 11.7M · Left 3.3M   │   │ Category [Food ▼]         │
│ ⚠ Day 2 is 25% over plan  │   │ Linked to [12:30 Seafood ▼]│
│ ─────────────────────     │   │ Note [______________]     │
│ 🍽 Food     ▓▓▓▓▓░ 5.0M   │   │ [ 📷 Scan receipt ]       │
│ 🚕 Transport▓▓░░░░ 1.8M   │   │ [      Save      ]        │
│ 🏨 Lodging  ▓▓▓▓░░ 3.5M   │   └───────────────────────────┘
│ 🎟 Tickets  ▓▓░░░░ 1.4M   │
│ ┌ Plan vs Actual (by day)┐│
│ │ D1 ▒▒▒▒ ▓▓▓  D2 ▒▒▒ ▓▓▓▓││
│ └────────────────────────┘│
│ [ ✨ Rebalance with AI ]   │   → mở danh sách đề xuất (Accept/Reject)
│ [ + Add expense ]         │
└───────────────────────────┘
```

---

## F06 — Trợ lý AI & hướng dẫn viên ảo
```
┌───────────────────────────┐   ┌───────────────────────────┐
│ 💬 Local guide "Thổ Địa"  │   │ ◀ Linh Ung Pagoda    🔊 ▶ │
│                           │   │ ▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒    │
│        What should I wear │   │ Story │ Tips │ Try │ Audio │
│        to Linh Ung? ──┐   │   │ ─────────────────────     │
│ ┌ Cover shoulders & knees│   │ "The 67 m Lady Buddha faces│
│ │ …Shoes off inside the  │   │  the sea to protect        │
│ │ main hall. 📚 Source:  │   │  fishermen…"              │
│ │ Culture guide #12      │   │ 💡 Tips: modest clothes,   │
│ │ [+ Add to my trip]     │   │   no pointing feet at      │
│ └────────────────────────┘   │   Buddha statues           │
│ Suggestions:              │   │ 🍜 Nearby: Mì Quảng Bà Mua │
│ [Why Dragon Bridge fire?] │   │ ▶ ━━━━━●───── 02:10 / 4:30 │
│ [Mì Quảng vs Phở?]        │   └───────────────────────────┘
│ [ Type a message…  ] 🎤 ➤ │
└───────────────────────────┘
```
Trả lời luôn kèm **nguồn**; câu ngoài phạm vi sẽ từ chối nhẹ nhàng.

---

## F07 — Đề xuất thích ứng (thời tiết & sự kiện)
```
┌───────────────────────────┐   ┌───────────────────────────┐
│ 🔔 Notifications          │   │ ◀ Plan change suggested   │
│ ● Rain forecast Day 2     │   │ ⛈ Day 2 · 14:00 rain 80%   │
│   Tap to review changes   │   │ Source: OpenWeather       │
│ ● Dragon Bridge show      │   │ ─────────────────────     │
│   tonight 21:00 🔥        │   │ ✖ 14:00 Ba Na Hills       │
└───────────────────────────┘   │ ✔ 14:00 Da Nang Museum    │
                                │   (indoor · 2 km · −150k) │
                                │ ✖ 16:30 My Khe Beach      │
                                │ ✔ 16:30 Cooking class     │
                                │ Locked items are never    │
                                │ changed.                  │
                                │ [ Keep original ] [Accept]│
                                └───────────────────────────┘
```
Trong lịch trình hiển thị **banner** thời tiết/sự kiện theo ngày. Không tự đổi nếu chưa bấm Accept.

---

## F08 — Bảng tin khám phá
```
┌───────────────────────────┐   ┌───────────────────────────┐
│ 🧭 Explore                │   │ ❤ Saved                   │
│ [All][Food][Culture][Beach]│   │ [All ▼] [Wishlist][+ New] │
│ [Events][Deals] 📍Open now │   │ ▒▒ Hải Sản Bé Mặn   ➕    │
│ ┌───────────────────────┐ │   │ ▒▒ Non Nuoc Village ➕    │
│ │ ▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒ │ │   │ ▒▒ Dragon Bridge   ➕    │
│ │ Non Nuoc Stone Village│ │   │ ➕ → choose day → AI picks │
│ │ 🏅Trusted Local ·2.1km │ │   │   the best time slot      │
│ │ "Stone carving, 400   │ │   └───────────────────────────┘
│ │  years of craft"      │ │
│ │ ❤ Save  ➕ Add to trip ↗│ │
│ └───────────────────────┘ │
│ ┌ [Sponsored] ──────────┐ │   ← luôn có nhãn
│ │ ▒▒▒ Cafe Cộng  …      │ │
└───────────────────────────┘
```

---

## F14 — Đặt vé online
```
┌───────────────────────────┐   ┌───────────────────────────┐
│ ◀ Ba Na Hills             │   │ ◀ Payment  ⏱ 09:42        │
│ Date [Sat 5 Dec ▼]        │   │ Adult ×2 ........ 1,700k  │
│ Time [09:00 ▼]  🟢 32 left│   │ Child ×1 ........   850k  │
│ Adult  1.0M  [−] 2 [+]    │   │ Total        2,550,000 ₫  │
│ Child  0.7M  [−] 1 [+]    │   │ (•) Card  ( ) MoMo  ( ) VNPay│
│ Refund: free until 24h    │   │ [ Pay 2,550,000 ₫ ]       │
│ [   Continue →   ]        │   └───────────────────────────┘
└───────────────────────────┘   ┌───────────────────────────┐
                                │ ✔ Booked                  │
                                │ ▓▓▓▓▓ QR ▓▓▓▓▓            │
                                │ Added to Day 1 · 09:00    │
                                │ [Save to wallet] [Cancel] │
                                └───────────────────────────┘
```
AI chỉ **chuẩn bị** đơn; người dùng luôn tự bấm thanh toán.

---

## F15 — Quét hóa đơn
```
┌───────────────────────────┐
│ ◀ Scan receipt            │
│ ┌───────────────────────┐ │
│ │   [  camera view  ]   │ │
│ └───────────────────────┘ │
│        ( ◉ capture )      │
├───────────────────────────┤
│ Detected (confidence 92%) │
│ Store  [Hải Sản Bé Mặn]   │
│ Date   [05/12/26 12:48]   │
│ Total  [ 612,000 ] VND    │
│ Category [Food ▼]         │
│ Link to [12:30 Seafood ▼] │
│ [ Retake ]     [ Confirm ]│
└───────────────────────────┘
```

---

## F16 — Bộ lọc gia đình & Accessibility
```
┌───────────────────────────┐   ┌───────────────────────────┐
│ ◀ Filters                 │   │ Seafood Bé Mặn            │
│ Family & access           │   │ 👨‍👩‍👧 Family 86  ♿ Access 72 │
│ [x] Stroller friendly     │   │ ✔ Kid chairs ✔ Elevator   │
│ [x] Baby-changing room    │   │ ✔ Parking   ✖ Steps at WC │
│ [ ] Wheelchair access     │   │ ℹ Not yet verified by us  │
│ Walking intensity ─●──    │   │ [ Report wrong info ]     │
│ Max walking: 500 m        │   └───────────────────────────┘
│ [ Reset ]     [  Apply  ] │
└───────────────────────────┘
```

---

# Merchant Portal (Flutter Web)

## F09 — Quản lý địa điểm (Merchant)
```
┌────────────────────────────────────────────────────────────────────────────┐
│ DanangTrip AI · Merchant                              Hải Sản Bé Mặn ▼  🌐 │
├────────────┬───────────────────────────────────────────────────────────────┤
│ 📊 Overview│ My places                                   [ + New place ]   │
│ 📍 Places  │ ┌──────────────┬──────────┬─────────────┬────────┬────────┐  │
│ 🎟 Tickets │ │ Name         │ Type     │ Status      │ Views  │        │  │
│ 🏷 Vouchers│ │ Bé Mặn Mỹ Khê│Restaurant│ 🟢 Approved │ 1,240  │ [Edit] │  │
│ 📢 Promote │ │ Bé Mặn 2     │Restaurant│ 🟡 In review│ –      │ [Edit] │  │
│ ✅ Verify  │ │ Villa Sơn Trà│ Hotel    │ ⚪ Draft    │ –      │ [Edit] │  │
│ ⚙ Settings│ └──────────────┴──────────┴─────────────┴────────┴────────┘  │
└────────────┴───────────────────────────────────────────────────────────────┘

Edit place (tabs):  [Basics][Hours][Menu/Prices][Photos][Amenities][Translations]
┌────────────────────────────────────────────────────────────────────────────┐
│ Name (VI) [____________]  Name (EN) [____________] (🤖 auto-translate)     │
│ Type [Restaurant ▼]  Tags [Seafood][Family][+]                             │
│ Address [__________]   Map pin: ┌──────────────┐                           │
│ Phone [_______] Web [_______]   │   📍 drag     │                           │
│ Description [_____________]     └──────────────┘                           │
│ Hours:  Mon–Sun [10:00]–[22:00]  [ ] Closed  + exception                   │
│ Amenities [x] Kid chair [x] A/C [x] Parking [ ] Wheelchair                 │
│ Completeness ▓▓▓▓▓▓░░ 75%  ⚠ Add ≥1 photo                                  │
│                      [ Save draft ]   [ Submit for review ]                │
└────────────────────────────────────────────────────────────────────────────┘
```
Có nút nhanh **“Closed today / Fully booked”** trên trang Overview.

## F10 — Xác thực đối tác
```
┌──────────────────────────────────────────────┐
│ Verification            Status: 🟡 Pending   │
│ 1 Business info ✔  2 Documents ▶  3 Review ○ │
│ Business license  [ Upload ▒ license.pdf ]   │
│ Storefront photo  [ Upload ]                 │
│ Representative ID [ Upload ] (optional)      │
│ Reason if rejected: —                        │
│ Badge: 🏅 "Trusted Local" unlocks when verified│
│                        [ Submit ]            │
└──────────────────────────────────────────────┘
```

## F11 — Dashboard đối tác
```
┌────────────────────────────────────────────────────────────────────────┐
│ Overview   Last 30 days ▼   Place [All ▼]                [Export CSV]  │
│ ┌────────┐┌────────┐┌────────┐┌──────────┐┌────────────┐              │
│ │Impress.││ Views  ││ Saves  ││Added to  ││ Redeemed/  │              │
│ │ 18.2k  ││ 3.4k   ││ 410    ││trips 186 ││ Booked 42  │              │
│ │ ▲ 12%  ││ ▲ 5%   ││ ▲ 18%  ││ ▲ 22%    ││ ▼ 3%       │              │
│ └────────┘└────────┘└────────┘└──────────┘└────────────┘              │
│ Funnel: Impr ▓▓▓▓▓▓▓▓ → View ▓▓▓▓ → Save ▓▓ → Add ▓ → Convert ▏         │
│ Trend ┌─────────────────────────┐   Audience: 🇰🇷 34% 🇨🇳 22% 🇺🇸 15%   │
│       │  ╱╲  ╱╲╱╲___╱╲         │   Groups: Family 48% · Couple 31%      │
│       └─────────────────────────┘                                        │
│ 💡 AI tips: Add food photos (+30% saves) · Add Sunday opening hours     │
└────────────────────────────────────────────────────────────────────────┘
```

## F12 — Voucher
```
┌────────────────────────────────────────────────────────────────────────┐
│ Vouchers                                              [ + New voucher ] │
│ Code      Offer          Valid               Used / Quota   Status     │
│ SEA15     −15% dinner    1–31 Dec 17:00–21:00   42 / 100    🟢 Active  │
│ KIDFREE   Kid eats free  Weekends               8 / 50      🟢 Active  │
│                                                                        │
│ New voucher: Type [% ▼] Value [15] Min spend [300k]                    │
│ Dates [__]–[__]  Time window [17:00]–[21:00]  Quota [100]              │
│ Audience [x] Families [ ] Intl tourists     [ Cancel ] [ Publish ]     │
│ Redeem: scan tourist QR  [ 📷 Scan ]  or code [______] [Redeem]         │
└────────────────────────────────────────────────────────────────────────┘
```
Phía du khách: thẻ voucher có nút **Claim** → hiện QR có hạn dùng.

## F18 — Quảng bá (Sponsored)
```
┌────────────────────────────────────────────────────────────────────────┐
│ Promote                                              [ + New campaign ] │
│ Plan: (•) Featured in Feed  ( ) Boost in Planner  ( ) Event highlight  │
│ Place [Bé Mặn Mỹ Khê ▼]   Target: [Food lovers][Families] Area [Mỹ Khê] │
│ Budget [ 2,000,000 ] VND  Dates [__]–[__]                              │
│ ℹ Sponsored results are always labelled and only shown when relevant.  │
│ Requirements: ✔ Verified  ✔ Profile ≥ 80%  ✖ Rating ≥ 4.0 (3.8)        │
│ Estimated reach ~ 12k–18k            [ Submit for approval ]           │
└────────────────────────────────────────────────────────────────────────┘
```

---

# Admin Portal (Flutter Web)

## F13 — Admin Portal
```
┌────────────────────────────────────────────────────────────────────────────┐
│ DanangTrip AI · Admin                          moderator@… ▼   🌐          │
├─────────────┬──────────────────────────────────────────────────────────────┤
│ 📊 Dashboard│ Review queue (12)   [POIs][Merchants][Reports][Campaigns]    │
│ 📍 Places   │ ┌────────────────────────────────────────────────────────┐  │
│ 🏪 Merchants│ │ Bé Mặn 2 · Restaurant · submitted 2h ago      ⏱ SLA 46h│  │
│ 👥 Users    │ │ ▒▒ photos   Hours ✔  Menu ✔  Pin ✔  ⚠ near duplicate?   │  │
│ 📅 Events   │ │ AI check: description short, photo blurry              │  │
│ 📚 Knowledge│ │ [ Approve ]  [ Reject… ]  [ Request changes ]          │  │
│ 🏷 Tags     │ └────────────────────────────────────────────────────────┘  │
│ 🤖 AI logs  │                                                              │
│ 🧾 Audit    │                                                              │
└─────────────┴──────────────────────────────────────────────────────────────┘

Events:  Title · Type · Location · Repeat (RRULE UI) · Impact
┌────────────────────────────────────────────────────────────────────────┐
│ Dragon Bridge fire & water show  | Repeat: Weekly [x]Sat [x]Sun         │
│ Time 21:00–21:15 | Location 📍 | Languages [VI][EN][+8]  [ Save ]       │
└────────────────────────────────────────────────────────────────────────┘

AI logs (giám sát agent):
┌────────────────────────────────────────────────────────────────────────┐
│ Job #4821 generate · 14.2s · 8,300 tok · ✔ valid · 👍                   │
│  ▸ Orchestrator → Planner                                              │
│     ├ S-search-poi 120ms (86) ├ S-route-optimize 2.1s ├ S-validate ✔   │
│ Filters: [errors only] [hallucination flags] [slow >20s]               │
│ DEMO TOOLS: [ ☔ Simulate rain on trip… ] [ 🔥 Add event ]               │
└────────────────────────────────────────────────────────────────────────┘
```
Admin Dashboard: số user, chuyến đã tạo, POI top, tỉ lệ duyệt, chi phí token/ngày.

---

## Ghi chú thiết kế chung
- **Nguyên tắc UX:** mọi thay đổi do AI đề xuất đều có *lý do + Accept/Reject*; nhãn rõ cho `Sponsored`, `Verified local`, `Auto-translated`.
- **Trạng thái cần có ở mọi màn:** loading (skeleton), rỗng, lỗi + thử lại, offline.
- **Đa ngôn ngữ:** chuỗi dài (de, ru) không được tràn; font hỗ trợ CJK/Cyrillic/Thai; không đặt chữ vào ảnh.
- **Accessibility:** cỡ chữ theo hệ thống, tương phản AA, nhãn đọc màn hình (Semantics).
- **Ưu tiên làm trước (30%):** 0, F17, F01, F02, F03, F04, F05, F07, F08, F06 (chat cơ bản), F09, F10, F13 (hàng chờ duyệt + sự kiện + AI logs/demo tools).
