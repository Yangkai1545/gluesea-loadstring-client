# Cast paths — combat research

ขอบเขต: อ่านจากดัมป์ `data/solara/run_20261206_191439/` (scripts + `_MANIFEST.tsv`) และ
`data/explorer/run_20261206_191506/` (structure/attributes/props) เท่านั้น ไม่มีการเดา path
ทุกข้อความที่มีตัวเลข `:LINE` คือไฟล์ใน `scripts/` ของ run ข้างต้น

## สรุป (max 8 bullets, Thai)

- มี 3 ช่อง cast หลัก: `SwordCast` / `FruitCast` / `MeleeCast` และ M1 แยกช่อง: `Sword` (ดาบ), `Combat` (melee), `FruitCast` + `Skill="M1"` (ผลไม้) — `scripts/Players/0525_SwordController.luau:111`, `scripts/Players/0470_FruitController.luau:115`, `scripts/nil/0748_LocalScript.luau:101`, `scripts/nil/0709_LocalScript.luau:162`, `scripts/Players/0752_LocalScript.luau:77`, `scripts/Workspace/0704_LocalScript.luau:134`
- ชื่อ field ใน payload **ไม่เหมือนกัน**: `SwordCast` ใช้ `Fruit` (ใส่ชื่อดาบ), `MeleeCast` ใช้ `Melee`, `FruitCast` ใช้ `Fruit` — สลับกันเมื่อไหร่ server อ่านไม่เจอ (`scripts/Players/0670_SkillPanel.luau:595-613`)
- gate ที่ path หลักของเกมใช้ร่วมกันคือ `not Networks.IsOnBoat(LocalPlayer)` + `Character:GetAttribute("SpeedCap") ~= 0` — `scripts/Players/0525_SwordController.luau:98`, `scripts/Players/0470_FruitController.luau:94`, `scripts/Players/0670_SkillPanel.luau:585-588`; แต่ LocalScript ของ tool ส่วนใหญ่เช็กแค่ boat (ยกเว้น BananaSword ที่เช็ก SpeedCap ด้วย) — `scripts/nil/0748_LocalScript.luau:93`, `scripts/Players/0759_LocalScript.luau:95`, `scripts/nil/0709_LocalScript.luau:95`+`:104`
- cooldown เป็นของ server: อ่าน `Player:GetAttribute("CD_<entryName>_<KEY>")` เทียบ `workspace:GetServerTimeNow()` (tolerance 0.15s) — `scripts/Players/0670_SkillPanel.luau:752-756`, `scripts/ReplicatedStorage/0053_SkillAimClient.luau:116-118`
- ไม่มี input queue ที่ไหนเลย: กดตอนล็อก (`SpeedCap == 0`) = คำสั่งนั้นถูกโยนทิ้ง ไม่ถูกจำไปยิงทีหลัง — ต้นเหตุหลักที่รู้สึกว่า "รออะไรบางอย่าง" (`scripts/Players/0525_SwordController.luau:98-113`, `scripts/Players/0470_FruitController.luau:94-116`)
- server ยัง drop cast เพิ่มเองที่ `Networks.Connect`: อยู่บนเรือ, อยู่ใน `InFairZone` (อ่านจาก control flow ที่ decompile — ความมั่นใจปานกลาง), หรือ `YukiFlying` (ยกเว้น `FruitCast` ที่ `Skill == "F"`) — `scripts/ReplicatedStorage/0297_Networks.luau:379-381`, `:383`, `:542-544`
- "stance" ไม่มี state ให้ตรวจ: `isCombat` เป็นแค่ attribute จำแนกชนิด tool (`scripts/Players/0670_SkillPanel.luau:1646`) และช่อง `Combat` คือ melee M1 ไม่ใช่ toggle stance (`scripts/nil/0748_LocalScript.luau:195`, `scripts/Players/0752_LocalScript.luau:77`)
- stock client **ส่งซ้ำ** Z/X ของดาบ: `SwordController` ยิงทุกปุ่ม และ LocalScript ของดาบเองก็ยิง Z/X อีกครั้ง — `scripts/Players/0525_SwordController.luau:84-112` + `scripts/nil/0709_LocalScript.luau:99-113`

## สิ่งที่อ่าน (table: path | lines | what)

| path | lines | what |
|---|---|---|
| `scripts/Players/0525_SwordController.luau` | 1-115 | cast ดาบด้วยคีย์ Z X C V E F: ดึง tool, เช็ก `IsSword`, `SpeedCap`, boat, guard 0.2s, ส่ง `SwordCast` |
| `scripts/Players/0470_FruitController.luau` | 1-146 | cast ผลไม้: `IsFruit`/`RawFruit`, `SkillAimClient.Start()`, guard 0.2s, `SetHeld`, F = flight release |
| `scripts/Players/0670_SkillPanel.luau` | 1-1900 (อ่าน 155-206, 394-617, 696-805, 1023-1034, 1297-1478, 1530-1798, 1861-1892) | UI สกิล: `resolveFruit/Sword/Melee`, `Keys`, `Name_/Req_/CD_`, `cast()` 3 ช่อง, aim delay 0.22s, tint STUNNED จาก `SpeedCap` |
| `scripts/ReplicatedStorage/0053_SkillAimClient.luau` | 1-522 | aim/turn/flight: `OnCast`, `SetHeld`, `Start`, `AimUpdate` rate 15/s, track time, SpeedCap gate |
| `scripts/ReplicatedStorage/0072_SkillAim.luau` | 1-133 | ตาราง `Track` / `Face` / `Hold` / `NoAim` ต่อ fruit+ปุ่ม, `TurnSharpness=14`, `SendRate=15` |
| `scripts/ReplicatedStorage/0297_Networks.luau` | 1-577 | `Send` = `RemoteAsync.Send`, ช่องที่ถือเป็น cast (`t4`), gate server: boat / fair zone / YukiFlying, `IsOnBoat` |
| `scripts/ReplicatedStorage/0298_NetworksTemplate.luau` | 1-436 | ชนิด payload ต่อช่อง (`Combat`/`Sword` = String, `*Cast`/`AimUpdate` = Table, `SwordHandle` = Table) |
| `scripts/ReplicatedStorage/0434_RemoteAsync.luau` | 1-1304 (อ่าน 818-900, 1049-1300) | batching, type coercion, rate limit 100 pkt/s, `Send` แค่เข้า queue, flush ที่ PreSimulation, `task.spawn` ต่อ message |
| `scripts/ReplicatedStorage/0051_HitboxModule.luau` | 1-293 | hitbox ฝั่ง server/host: `PvPRules.CanFight`, `RaceClone`, `TakeDamage`, knockback |
| `scripts/ReplicatedStorage/0052_PvPRules.luau` | 1-249 | เงื่อนไขตี-player: `PvP` สองฝ่าย, safe zone, ally/crew, tournament, `InCombat` 15s |
| `scripts/ReplicatedStorage/0068_Melee.luau` | 1-129 | config melee: ชื่อสกิล/`RequiredStat`/`Cooldown` ต่อปุ่ม |
| `scripts/ReplicatedStorage/0073_Sword.luau` | 1-219 | config ดาบ: ชื่อสกิล/`RequiredStat`/`Cooldown` ต่อปุ่ม (ทุกเล่มมี Z/X, Muramasa มี C) |
| `scripts/ReplicatedStorage/0001_BoatNav.luau` | 216-244 | `IsOnBoat` = นั่ง `SeatPart` ที่อยู่ในโมเดล tag `BoatVehicle` |
| `scripts/Players/0488_Movement.luau` | 287-330, 1279-1285, 1420-1426 | ตีความ `SpeedCap==0` เป็น stunned: ห้าม dash/jump/air-hang, cap WalkSpeed |
| `scripts/Players/0520_SoruClient.luau` | 75-91 | ตัวอย่าง gate state รวม: `InFairZone`, `Flight`, `YukiFlying`, `SpeedCap==0`, `StunUntil` |
| `scripts/Players/0485_Init.luau` | 38-59 | `Networks.Connect("Loaded")` → เริ่ม `Movement.Start()` (จุดที่เกมยอมให้เริ่มเล่น) |
| `scripts/Players/0487_Load.luau` | 560-636 | loading screen: `Start:FireServer("Loaded")`, ปลด freeze, เปิด GUI, ตั้ง `AbilityButtonsReady` |
| `scripts/nil/0709_LocalScript.luau` (M1 ยิง `"BananaSword"`) | 1-165 | LocalScript ของดาบ: InputBegan Z/X (เช็ก SpeedCap ด้วย), `SwordCast`, `Activated` → `Sword` + lock 0.4s |
| `scripts/nil/0746_LocalScript.luau` (M1 ยิง `"IceSword"`) | 94-115 | เหมือนกัน: Z/X → `SwordCast` ไม่มี guard 0.2s |
| `scripts/Players/0759_LocalScript.luau` (manifest = Muramasa) | 93-126 | ดาบ 3 ปุ่ม: Z/X/C → `SwordCast`, Z/C เรียก `SkillAimClient.OnCast` ด้วย |
| `scripts/nil/0787_LocalScript.luau` (manifest = Scissors) | 178-262 | ดาบที่มี `SwordHandle` (Equipped/Unequipped) + M1 `Sword` lock 0.32s + combo animation checks |
| `scripts/Players/0760_LocalScript.luau` (manifest = Nitoryu) | 92-194 | เหมือน 0787: `SwordHandle` + M1 0.4s |
| `scripts/nil/0748_LocalScript.luau` (manifest = BlackLeg) | 1-198 | LocalScript melee: Z/X/C/V → `MeleeCast` (เช็กแค่ boat), `Activated` → `Combat` + lock 0.4s |
| `scripts/Players/0758_LocalScript.luau` (manifest = HalloweenFist) | 91-119 | melee Z/X/C → `MeleeCast` ไม่มี guard 0.2s |
| `scripts/nil/0756_LocalScript.luau` (Thunder) | 180-190 | melee M1 → `Combat` + ชื่อ tool, lock 0.4s |
| `scripts/Players/0752_LocalScript.luau` (Combat tool) | 70-80 | M1 ของ tool "Combat" → `Combat` + `"Combat"`, lock 0.3s |
| `scripts/Workspace/0704_LocalScript.luau` (GomuG4) | 99-137 | LocalScript ของ fruit tool: `Activated` → `FruitCast` `Skill="M1"`, lock 0.4s |
| `scripts/nil/0699_LocalScript.luau` / `0751_LocalScript.luau` | 15-27 / 32-44 | tool ผลไม้ดิบ: `Activated` → `ManageFruit "Eat"` (ไม่ใช่ combat) |
| `scripts/Players/0521_StanceGuard.luau` | 11-63 | "stance" มีแค่ animation ชื่อ `ToolStance` ที่ต้องหยุดเมื่อไม่ตรง tool — ไม่มี state ต่อสู้ |
| `data/explorer/run_20261206_191506/attributes.tsv` | – | `Keys/Name_/Req_/CD_/Dmg_` บน `FruitSkillInfo|SwordSkillInfo|MeleeSkillInfo`, `CD_<name>_<key>` บน Player, `IsSword/IsFruit/RawFruit/isCombat` บน Tool |

## Cast lifecycle (table: kind | trigger | gate checks | channel | payload | evidence file:line)

| kind | trigger | gate checks | channel | payload | evidence |
|---|---|---|---|---|---|
| Sword skill (keyboard, global) | `UserInputService.InputBegan` ปุ่ม Z X C V E F | มี Tool ใน Character และ `IsSword==true`; `SpeedCap ~= 0`; `not IsOnBoat`; guard 0.2s ต่อปุ่ม (`t2[key]`) | `SwordCast` | `{ Fruit = Tool.Name, Skill = key, MouseHit = Vector3 }` | `scripts/Players/0525_SwordController.luau:84-113` |
| Sword skill (LocalScript ของดาบ) | `InputBegan` Z/X (Muramasa เพิ่ม C) — connect ตอน `Tool.Equipped` | `not gameProcessed`; `not IsOnBoat`; SpeedCap: BananaSword เช็ก (`:104`) แต่ 0746/0759/0760/0787 ไม่เช็ก; ไม่มี guard 0.2s | `SwordCast` | `{ Fruit = Parent.Name, Skill = key, MouseHit }` | `scripts/nil/0709_LocalScript.luau:93-117`, `:119-125`; `scripts/Players/0759_LocalScript.luau:93-126` |
| Sword skill (touch panel) | ปุ่ม `Activated` / `InputBegan` ของ SkillPanel | `t5` ถูก set; `isTouchMode()` หรือ gamepad flag `v36`; guard 0.2s; `SpeedCap ~= 0`; Humanoid ยังมีชีวิต; `not IsOnBoat`; `t5.tool.Parent == Character` | `SwordCast` | เหมือนข้างบน (บวก `SkillAimClient.OnCast`) | `scripts/Players/0670_SkillPanel.luau:545-617` |
| Sword M1 | `Tool.Activated` (คลิกซ้ายตอนถือ) | `not IsOnBoat`; flag `v1` กันซ้ำระหว่าง `task.wait` | `Sword` | `Tool.Name` (string) | `scripts/nil/0709_LocalScript.luau:155-165`; `scripts/nil/0787_LocalScript.luau:252-262` |
| Sword M1 (dual-handle) | `Tool.Activated` + `Tool.Equipped/Unequipped` | เหมือนกัน + ส่ง `SwordHandle {status,name}` ตอน equip/unequip | `Sword` / `SwordHandle` | string / `{ status = "Equipped"\|"Unequipped", name = Tool.Name }` | `scripts/Players/0760_LocalScript.luau:147-163`, `:184-194` |
| Fruit skill | `InputBegan` Z X C V E F | Tool มี `IsFruit==true` และ `RawFruit ~= true`; `SpeedCap ~= 0`; `not IsOnBoat`; guard 0.2s ต่อปุ่ม; เรียก `SetHeld(key,true)` ก่อน guard | `FruitCast` | `{ Fruit = Tool.Name, Skill = key, MouseHit }` | `scripts/Players/0470_FruitController.luau:66-116` |
| Fruit F (ปล่อย) | `InputEnded` | ถ้า `Flight` (Player) หรือ `YukiFlying` (Character) → ส่ง release แทนการ cast | `FlightControl` | `{ Action = "Release" }` | `scripts/Players/0470_FruitController.luau:118-127` |
| Fruit M1 | `Tool.Activated` | `not IsOnBoat`; flag `v1` 0.4s | `FruitCast` | `{ Skill = "M1", Fruit = Tool.Name, MouseHit }` | `scripts/Workspace/0704_LocalScript.luau:120-137` |
| Fruit skill (touch) | ปุ่ม SkillPanel | เหมือน sword panel; ถ้า `key=="F"` และกำลังบิน → release flight แล้ว return | `FruitCast` / `FlightControl` | `{ Fruit, Skill="F", MouseHit }` | `scripts/Players/0670_SkillPanel.luau:570-599` |
| Melee skill | `InputBegan` Z X C V — connect ตอน `Tool.Equipped` | `not gameProcessed`; `not IsOnBoat`; **ไม่เช็ก SpeedCap**, ไม่มี guard, ไม่มี CD check | `MeleeCast` | `{ Skill = key, Melee = Parent.Name, MouseHit }` | `scripts/nil/0748_LocalScript.luau:91-128`; `scripts/Players/0758_LocalScript.luau:91-119` |
| Melee M1 | `Tool.Activated` | `not IsOnBoat`; flag `v1` 0.3–0.4s | `Combat` | `Tool.Name` (string) | `scripts/nil/0748_LocalScript.luau:188-198`; `scripts/Players/0752_LocalScript.luau:70-80` |
| Melee skill (touch) | ปุ่ม SkillPanel | เหมือน sword panel | `MeleeCast` | `{ Melee = Tool.Name, Skill, MouseHit }` | `scripts/Players/0670_SkillPanel.luau:607-614` |
| RawFruit (ไม่ใช่ combat) | `Tool.Activated` | flag 0.5s | `ManageFruit` | `"Eat"` (string) | `scripts/nil/0699_LocalScript.luau:15-27`; `scripts/nil/0751_LocalScript.luau:32-44` |
| Aim update (เสริม) | `SkillAimClient.OnCast` / `updateTracking` ตอนถือปุ่ม | `SkillAim.ShouldFace`; CD เหลือ > 0.15 → ข้าม; `SpeedCap ~= 0`; ไม่ Sit/SeatPart; rate 15/s | `AimUpdate` | `{ P = Vector3 }` | `scripts/ReplicatedStorage/0053_SkillAimClient.luau:78-93`, `:108-169`, `:426-470` |

## What causes the wait

1. **`SpeedCap == 0` คือ action lock ของ server และ path หลักของเกมเมินคำสั่งทิ้ง** — ไม่ใช่แค่ไม่ส่ง แต่ `if` ทั้งบล็อกถูกข้ามไปเลย ไม่มี buffer:
   `scripts/Players/0525_SwordController.luau:98` / `scripts/Players/0470_FruitController.luau:94` / `scripts/Players/0670_SkillPanel.luau:585` / `scripts/nil/0709_LocalScript.luau:104`
   (LocalScript ของ tool อื่น เช่น melee ไม่เช็ก SpeedCap — `scripts/nil/0748_LocalScript.luau:93` — จึงยิงผ่านตอนถูกล็อก แต่ server มีสิทธิ์ reject เอง)
   หลักฐานว่า `SpeedCap==0` = กำลังถูกล็อก (ไม่ใช่แค่ "ช้า"): SkillPanel เอาไปทาสี `STUNNED` ทับปุ่มสกิล (`scripts/Players/0670_SkillPanel.luau:1533-1557`) และ Movement ถือเป็น stunned ห้าม dash/jump (`scripts/Players/0488_Movement.luau:293-305`, `:1279-1285`, `:1420-1426`)
   *ข้อจำกัด:* ไม่มีสคริปต์ server ในดัมป์ จึงไม่มีหลักฐานตรงว่า server เป็นคน `SetAttribute("SpeedCap", 0)` — ทุกสคริปต์ client ที่สแกนมีแต่ `GetAttribute` (grep `SetAttribute("SpeedCap"` = 0 ผล)

2. **ไม่มีคิวคำสั่ง (input queue) ที่ใดเลยในไฟล์ cast หลักของเกม** — ถ้ากดระหว่าง `SpeedCap==0` หรือระหว่าง guard 0.2s คำสั่งหายไปเฉย ๆ ผู้เล่นต้องกดใหม่หลังล็อกคลาย = ความรู้สึก "รอแล้วค่อยยิง"
   `scripts/Players/0525_SwordController.luau:98-113` (ทั้งบล็อกอยู่ใน `if` เดียว), `scripts/Players/0470_FruitController.luau:94-116`

3. **ตัว client เราเอง tick ช้า 0.2s และยิงได้ทีละสกิล** — `attemptAttack` ถูกเรียกจาก Heartbeat เมื่อ `cooldownAccumulator >= 0.2` และในลูป `break` หลังส่งตัวแรก
   `C:/decay/gluesea-client/main.lua:1495-1499`, `:1110-1126` → ช้ากว่า event-driven ของเกมเองสูงสุด ~200ms ต่อการตัดสินใจหนึ่งครั้ง

4. **`CD_` attribute เป็นของ server และมาช้ากว่าที่คิด** — ต้องรอ attribute replicate กลับมาก่อน client ถึงจะรู้ว่า "ติด CD" ระหว่างนั้น stock client ยังส่งซ้ำได้ (cast() ไม่เช็ก CD เลย)
   `scripts/Players/0670_SkillPanel.luau:545-617` (ไม่มี CD check ใน `cast`), CD ถูกอ่านแค่เพื่อวาดหลอด `:1861-1892` และเพื่อกันการ aim `:752-756`
   tolerance ในการตัดสิน "พร้อม" คือ 0.15s (`:756`, `scripts/ReplicatedStorage/0053_SkillAimClient.luau:118`)

5. **ผลไม้: F ไม่ใช่สกิลถ้ากำลังบิน** — `Flight` (Player) หรือ `YukiFlying` (Character) จะเปลี่ยน F ให้เป็นการ release flight และ `return` ทันที
   `scripts/Players/0470_FruitController.luau:122-126`, `scripts/Players/0670_SkillPanel.luau:570-581`

6. **อยู่บนเรือ = หยุดทุก cast (ทั้ง client และ server)** — client เช็ก `Networks.IsOnBoat` ทุก path (`scripts/ReplicatedStorage/0297_Networks.luau:572-575`, นิยามที่ `scripts/ReplicatedStorage/0001_BoatNav.luau:216-244` = นั่ง SeatPart ในโมเดล tag `BoatVehicle`) และ server drop ซ้ำที่ wrapper
   `scripts/ReplicatedStorage/0297_Networks.luau:379-381`
   ผลข้างเคียง: นั่งเก้าอี้/เรืออื่นที่ไม่ใช่ boat ก็โดน `Humanoid.Sit` ตัด aim (`scripts/ReplicatedStorage/0053_SkillAimClient.luau:127-132`)

7. **server drop เพิ่มเมื่ออยู่ใน `InFairZone`** — wrapper ของ `Networks.Connect` ตรวจ `InFairZone` และเส้นทาง boolean ที่ decompile ออกมานำไปสู่การไม่เรียก handler สำหรับช่อง cast (`scripts/ReplicatedStorage/0297_Networks.luau:355-361`, `:383-548` โดยบรรทัดตัดสินใจอยู่ที่ `:538-548`)
   *ความมั่นใจ:* ปานกลาง — โค้ดส่วนนี้ถูก decompile เป็น state machine ของ boolean (`v38`–`v46`) ไม่ใช่ `if` ตรง ๆ แต่ปลายทางคือ "ไม่เรียก handler" เหมือนกัน
   FairZone ยังซ่อน backpack และบล็อก movement (`scripts/Players/0466_FairZoneClient.luau:29-58`, `scripts/Players/0488_Movement.luau:1746`)

8. **server drop เมื่อ `YukiFlying` ยกเว้น `FruitCast` ที่ `Skill=="F"`**
   `scripts/ReplicatedStorage/0297_Networks.luau:542-544`; client ก็กันไว้ที่ `scripts/ReplicatedStorage/0053_SkillAimClient.luau:328`

9. **เฟรมแรกหลัง equip: LocalScript ของ tool ยังไม่ connect** — ปุ่มสกิลของ melee/ดาบบางเล่มผูกกับ `Tool.Equipped` ของสคริปต์ใน tool เอง ถ้า equip แล้วกดทันที (หรือส่งผ่านสคริปต์นั้น) จะไม่มีอะไรเกิดขึ้นจนกว่า `Equipped` จะฟایر
   `scripts/nil/0748_LocalScript.luau:130-166` (connect `InputBegan` ใน `Equipped`), `scripts/nil/0709_LocalScript.luau:119-125`
   ตัว SkillPanel ยังต้อง `task.defer(refreshFromCharacter)` อีกเฟรมหลัง tool เข้า/ออก Character (`scripts/Players/0670_SkillPanel.luau:1779-1798`)

10. **`t5.tool.Parent == Character` (panel) / `Character:FindFirstChildOfClass("Tool")` (controller)** — tool ที่ยังอยู่ใน Backpack ไม่ถูกนับเป็น equipped
    `scripts/Players/0670_SkillPanel.luau:588`, `scripts/Players/0525_SwordController.luau:73-75`, `scripts/Players/0470_FruitController.luau:71-73`

11. **`MouseHit` ต้องเป็น Vector3 จริง และ raycast มีต้นทุน 6 รอบต่อการ cast** — ถ้าใส่ nil/ค่า NaN ทั้ง payload จะเพี้ยน (serializer เขียน float) และถ้า aim ออกไปไกล 1000 studs เอฟเฟกต์/ทิศจะผิด
    `scripts/Players/0470_FruitController.luau:25-64` (raycast loop), `scripts/ReplicatedStorage/0434_RemoteAsync.luau:318-348` (เขียน Vector3 เป็น float32 x3)

12. **`Networks.Send` ไม่มี error เมื่อช่องผิด/ชนิดผิด — เงียบ** — `RemoteAsync.Send` แค่ push ลง queue ถ้าไม่รู้จักช่องก็ `if v148 then` ไม่ผ่าน = ทิ้ง (`scripts/ReplicatedStorage/0434_RemoteAsync.luau:1155-1167`); ถ้า type ไม่ตรงจะถูก coerce ไม่ throw: ช่อง Table รับค่าที่ไม่ใช่ table → เขียน length 0 (`:874-881`), ช่อง String รับ table → `tostring(table)` เป็น `"table: 0x…"` (`:862-873`)
    ดังนั้น `SwordCast`/`MeleeCast`/`FruitCast` ต้องเป็น table และ `Sword`/`Combat` ต้องเป็น string เท่านั้น (`scripts/ReplicatedStorage/0298_NetworksTemplate.luau:19-24`, `:59-67`)

13. **การ batch ทำให้ "ส่งแล้ว" ไม่เท่ากับ "ถึงแล้ว"** — client flush queue ที่ `PreSimulation` ครั้งละ packet (`scripts/ReplicatedStorage/0434_RemoteAsync.luau:1152`, `:1102-1138`) ดังนั้น cast ที่ส่งในเฟรมเดียวกันไปรวมกัน 1 packet; ฝั่ง server แยก `task.spawn` ต่อ message (`:1241`) → ลำดับการประมวลผลไม่รับประกัน และถ้าเซิร์ฟเวอร์ติด rate limit 100 pkt/s ต่อผู้เล่นจะถูกทิ้งทั้ง packet (`:1076-1099`)

14. **`Req_<KEY>` (RequiredStat) ไม่ถูกตรวจฝั่ง client เลย** — ใช้แค่แสดงผลใน panel (`scripts/Players/0670_SkillPanel.luau:1639`, `:1694`, `:1737`) การ reject เพราะ stat ไม่พอจึงเกิดฝั่ง server เท่านั้น
    *ไม่มีหลักฐาน* ของโค้ด server ที่ตรวจ `Req_` (ดัมป์มีแต่ client)

15. **โหลดเกม/lobby ยังบล็อกอยู่** — loading screen รอ `Start:FireServer("Loaded")` แล้วรอ character ไม่เกิน 5s ก่อนปลด freeze และเปิด GUI (`scripts/Players/0487_Load.luau:581-636`); Movement จะเริ่มทำงานหลังได้ `Loaded` กลับมา (`scripts/Players/0485_Init.luau:38-59`)

16. **touch mode มี "รอ" โดยออกแบบ**: แตะครั้งแรก = arm (delay 0.22s ก่อนขึ้นเส้นเล็ง) แตะอีกครั้ง/ปล่อยนิ้ว = cast จริง (`scripts/Players/0670_SkillPanel.luau:762-805`, `:721-744`) และมี window arm 6s (`:1016-1019`) — บน PC คีย์บอร์ดไม่เกี่ยวกับเส้นทางนี้เพราะ `cast()` ถูก gate ด้วย `isTouchMode()`/gamepad (`:547`)

17. **สกิลที่ต้องถือ (Hold) ต้องมี `SetHeld` ก่อน ไม่งั้นฝั่ง client จะไม่ track aim ต่อ** — `SkillAimClient.SetHeld` เก็บสถานะรายปุ่มและใช้ปล่อย flight (`scripts/ReplicatedStorage/0053_SkillAimClient.luau:472-485`); stock เรียกก่อน guard 0.2s ด้วยซ้ำ (`scripts/Players/0470_FruitController.luau:98`)

## Recommended sequence for the client (pseudocode + evidence)

หลักการ: เลิกใช้รอบ tick 0.2s → ใช้ "เหตุการณ์" (attribute change / cooldown end / target change) เป็นตัวสั่งยิง
และยิงทันทีที่ gate ว่าง เพราะเกมเองไม่มี queue ให้เราใช้

```lua
-- ==== 1) classify tool (ครั้งเดียวต่อการ equip) ====
-- ลำดับการตรวจต้องเหมือน SkillPanel: fruit ก่อน, แล้ว sword, แล้ว melee
local function kindOf(tool)                                    -- 0670:1604-1646
    if tool:GetAttribute("IsFruit") == true
       and tool:GetAttribute("RawFruit") ~= true then          -- 0470:73, 0670:1604
        return "Fruit"
    end
    if tool:GetAttribute("IsSword") == true then return "Sword" end   -- 0525:75, 0670:1605
    if tool:GetAttribute("isCombat") == true then return "Melee" end  -- 0670:1646
    return nil                                                  -- raw fruit / item ธรรมดา
end

local INFO = { Fruit = "FruitSkillInfo", Sword = "SwordSkillInfo", Melee = "MeleeSkillInfo" }

-- resolve แบบเดียวกับ resolveFruit/Sword/Melee: attribute ก่อน, แล้วชื่อ tool, แล้ว Alias_
local function resolveInfo(kind, tool)                          -- 0670:399-484
    local folder = ReplicatedStorage:FindFirstChild(INFO[kind])
    if not folder then return nil end
    local cands = {
        tool:GetAttribute("FruitName"),                         -- fruit เท่านั้น (attributes.tsv)
        tool.Name,
        (string.gsub(tool.Name, " Fruit$", "")),
    }
    for _, name in ipairs(cands) do
        if type(name) == "string" then
            local e = folder:FindFirstChild(name)
            if not e then
                local alias = folder:GetAttribute("Alias_" .. name)   -- เช่น Smoke -> Moko
                if type(alias) == "string" then e = folder:FindFirstChild(alias) end
            end
            if e then return e end
        end
    end
    return nil
end

-- ==== 2) cooldown: ใช้ attribute ของ server เป็นความจริงเดียว ====
local CD_TOL = 0.15                                             -- 0670:756, 0053:118
local function cdLeft(entryName, key)
    local v = LocalPlayer:GetAttribute("CD_" .. entryName .. "_" .. key)   -- 0670:753, 1870-1874
    if type(v) ~= "number" then return 0 end
    return v - workspace:GetServerTimeNow()                     -- 0670:756
end
```

```lua
-- ==== 3) cast หนึ่งครั้ง: ใส่ field ให้ตรงช่อง ====
local function castKey(kind, tool, info, key, aim)
    if not string.find(info:GetAttribute("Keys") or "", key, 1, true) then  -- 0670:1631, 1727
        return false, "key not in Keys"
    end
    if cdLeft(info.Name, key) > CD_TOL then return false, "cd" end          -- 0670:756
    if kind == "Fruit" then
        -- 0470:108-115 / 0670:594-599 : field ชื่อ Fruit
        Networks.Send("FruitCast", { Fruit = tool.Name, Skill = key, MouseHit = aim })
    elseif kind == "Sword" then
        -- 0525:104-111 / 0670:601-606 : SwordCast ก็ใช้ field ชื่อ Fruit (!)
        Networks.Send("SwordCast", { Fruit = tool.Name, Skill = key, MouseHit = aim })
    else
        -- 0748:95-125 / 0670:608-613 : MeleeCast ใช้ field ชื่อ Melee
        Networks.Send("MeleeCast", { Melee = tool.Name, Skill = key, MouseHit = aim })
    end
    return true
end

-- M1 แยกช่อง (ไม่ใช่ *Cast)
local function castM1(kind, tool, aim)                          -- 0709:162, 0748:195, 0704:134
    if kind == "Sword" then          Networks.Send("Sword", tool.Name)
    elseif kind == "Melee" then      Networks.Send("Combat", tool.Name)
    else                             Networks.Send("FruitCast", { Skill = "M1", Fruit = tool.Name, MouseHit = aim })
    end
end
```

```lua
-- ==== 4) pre-set ครั้งเดียวตอน equip (ทำแค่นี้ ไม่ต้องทำทุก cast) ====
-- 4.1 รอ tool อยู่ใน Character จริง (ไม่ใช่ Backpack)         -- 0670:588
-- 4.2 cache info + ตารางสกิล พร้อม Dmg_/CD_ เพื่อจัดลำดับ
--     info:GetAttribute("Dmg_"..k) / ("CD_"..k)               -- attributes.tsv (FruitSkillInfo/GomuG4 ฯลฯ)
-- 4.3 เปิด aim/turn/flight loop ครั้งเดียว (idempotent: flag v4)  -- 0053:492-520
pcall(SkillAimClient.Start)
-- 4.4 ตั้ง event ที่ทำให้ "ไม่ต้องรอ tick":
--     Character:GetAttributeChangedSignal("SpeedCap")     -- หลุดล็อกแล้วยิงทันที (0488:300, 0670:1533)
--     Character:GetAttributeChangedSignal("StunUntil")
--     Player:GetAttributeChangedSignal("CD_"..info.Name.."_"..k)
-- 4.5 ถ้าใช้โหมดเลือกเป้า (select-then-aim): เรียก OnCast เพื่อ snap facing เฉพาะสกิลที่มี Track/Face
--     SkillAimClient.OnCast(tool.Name, key, getAimPosition)   -- 0053:108-169, 0072:3-87
```

```lua
-- ==== 5) ลำดับการยิง (first cast / subsequent) ====
-- first: หลัง equip เสร็จและ tool.Parent == Character
--   5.1 ถ้าระยะ <= melee range และ kind ~= "Fruit" -> castM1() ก่อน (ไม่มี CD attr, เกมล็อก 0.3-0.4s เอง)
--   5.2 ถ้าไม่ถึง -> ยิงสกิลที่ Dmg_/CD_ สูงสุดที่ cdLeft <= 0.15
-- subsequent: ทุกครั้งที่ event ใน 4.4 เกิด หรือ target เปลี่ยน
--   loop ปุ่มตามลำดับ Keys ของ config (stock panel เรียง Z X C V F E — 0670:99-106)
--   - ข้ามปุ่มที่ cdLeft > 0.15
--   - ข้าม F ถ้า Flight/YukiFlying (0470:122, 0670:570)
--   - หยุดทันทีเมื่อยิงได้ 1 ครั้ง (หรือยิง burst 2-3 ปุ่มในเฟรมเดียวได้ เพราะ batch รวม packet — 0434:1152)
--   - อย่า simulate ปุ่มคีย์บอร์ด: จะชนกับ SwordController/tool script ที่ยิง Z/X ซ้ำอยู่แล้ว (0525:84-112 + 0709:99-113)
```

ข้อควรระวังที่พบจากโค้ดจริง

- **ห้ามใช้ `Mouse.Hit` ตรง ๆ** ให้ raycast จากกลางจอ/ตำแหน่งเมาส์แบบ stock แล้ว clamp ระยะ (stock raycast 6 รอบ, คืนจุดชนหรือ 1000 studs) — `scripts/Players/0470_FruitController.luau:25-64`, `scripts/Players/0670_SkillPanel.luau:486-530`
- **`aimAt` ควรเผื่อ lead** (ตำแหน่ง + velocity*0.12 มีอยู่แล้วใน client เรา) แต่ payload ต้องเป็น Vector3 ที่ finite — `C:/decay/gluesea-client/main.lua:971-980`, `scripts/ReplicatedStorage/0434_RemoteAsync.luau:318-348`
- **CD key ใช้ชื่อ entry ไม่ใช่ชื่อ tool** — `CD_<info.Name>_<KEY>` (`scripts/Players/0670_SkillPanel.luau:1870-1874`) ส่วน payload ใช้ `tool.Name` (`scripts/Players/0470_FruitController.luau:109`) — สองอย่างนี้ต่างกันเมื่อมี alias (Smoke→Moko, Snow→Yuki) `scripts/ReplicatedStorage/0053_SkillAimClient.luau:11-15`
- **ปุ่ม E ไม่มีใน `Keys` ของ config ใดเลยในดัมป์นี้** (ทุก SwordSkillInfo/MeleeSkillInfo/FruitSkillInfo) — `attributes.tsv` คอลัมน์ `Keys`; SwordController ยังแมป E/F และส่งทั้งสองปุ่ม (`scripts/Players/0525_SwordController.luau:12-19`, `:84-112`) จึงเป็น cast ที่ไม่มีสกิลรองรับ (server จะ ignore หรือไม่ — *ไม่มีหลักฐาน*)
- **ตีผู้เล่นต้องมี `PvP == true` ทั้งสองฝ่าย และไม่อยู่ safe zone** ไม่งั้น cast ผ่านแต่ดาเมจไม่ลง — `scripts/ReplicatedStorage/0052_PvPRules.luau:202`, `:210-236`, `scripts/ReplicatedStorage/0051_HitboxModule.luau:22-33`
- **สกิลที่ตีไม่โดนเพราะ `RaceClone`** (hitbox ข้าม) — `scripts/ReplicatedStorage/0051_HitboxModule.luau:12`

สิ่งที่ยัง **ไม่มีหลักฐาน** (ต้องรันในเกมวัดเอง)

- การ set `SpeedCap = 0` / `CD_*` / `Stun` / `Flight` เกิดฝั่ง server ทั้งหมด — ไม่มีสคริปต์ server ในดัมป์ (grep `SetAttribute("SpeedCap"` ได้ 0)
- server ตรวจ `Req_` (stat), ตรวจว่า tool ที่ส่งชื่อมาตรงกับที่ถือจริง, และ dedupe `SwordCast` ที่ส่งซ้ำ Z/X หรือไม่ — ไม่มีโค้ด server
- cooldown ที่ server ใช้จริงคือ `CD_` บน SkillInfo หรือ `Config.Sword/Fruit/Melee` (ค่าต่างกัน เช่น BlackLeg Z: config 2s vs `CD_Z` 4.2s) — ใช้ `CD_` เป็นหลักเพราะ UI เกมใช้ค่านั้น (`scripts/Players/0670_SkillPanel.luau:1871`)
- M1 มี cooldown ฝั่ง server เท่าไร — client เกมล็อกเอง 0.30s (Combat), 0.32s (Scissors), 0.38s (Muramasa), 0.40s (ส่วนใหญ่) — `scripts/Players/0752_LocalScript.luau:78`, `scripts/nil/0787_LocalScript.luau:260`, `scripts/Players/0759_LocalScript.luau:195`, `scripts/nil/0748_LocalScript.luau:196`
