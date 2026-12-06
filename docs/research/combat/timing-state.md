# Timing & state — combat research

> Task c02 (agent-2) · repo `C:/decay/gluesea-client` · read-only research
> แหล่งข้อมูล: `data/solara/run_20261206_191439/scripts/**` (decompile, เลขบรรทัด `:N` คือบรรทัดของไฟล์ `.luau` ที่ decompile แล้ว)
> และ `data/explorer/run_20261206_191506/attributes.tsv` (อ้างเป็น `attributes.tsv:L<บรรทัด>`)
> PlaceId `120105249098353` · dump 2026-12-06 19:15:06–19:17:52 (epoch 1796559306–1796559472)

## สรุป

1. **ตัวที่ทำให้ "รอ" ไม่ใช่ไคลเอนต์ แต่เป็นเซิร์ฟเวอร์** — โค้ดแคสต์ของเกมไม่เช็ค cooldown ก่อนส่งเลย: `cast()` เช็คแค่ `SpeedCap ~= 0`, Health, เรือ, tool ยังอยู่ใน Character แล้วยิงทันที (`scripts/Players/0670_SkillPanel.luau:585-613`) การเช็ค CD มีเฉพาะทาง aim/turn ใน `SkillAimClient.OnCast` (`scripts/ReplicatedStorage/0053_SkillAimClient.luau:116-118`) ซึ่งถ้า CD ยังไม่หมดมันจะข้ามการหัน/ส่ง AimUpdate แต่ **`Networks.Send` ยังถูกเรียกอยู่ดี**
2. **cooldown จริง = player attribute `CD_<entry>_<key>` เป็น "เวลาหมดอายุแบบ absolute" ไม่ใช่จำนวนวินาทีที่เหลือ** — หน่วยเป็นวินาที Unix epoch (ค่าจริง 1.7965e9) เทียบกับ `workspace:GetServerTimeNow()` และเผื่อ 0.15 วิ (`0670_SkillPanel.luau:753-756`, `:789-795`, `:1382-1388`, `:1864-1884`; `0053_SkillAimClient.luau:116-118`)
3. **`CD_<key>` ใน SkillInfo คือ "ระยะเวลา" (duration)** ใช้เป็นตัวหารของหลอด UI (`0670_SkillPanel.luau:1882-1884`) ไม่ใช่ countdown — เช่น `CD_Z = 15.5` ของ Ace (`attributes.tsv:L21120`)
4. **`Config.Sword/Fruit/Melee.Cooldown` เป็นของเก่าที่ไม่มีใครอ่าน** — ไม่มีโค้ดไคลเอนต์ที่ไหนอ่าน `.Cooldown` ของ Config เลย (grep เจอแต่ `Movement`/`Haki`/quest) และค่าขัดกับ SkillInfo หลายอาวุธ (Ace X 3.25 vs 4.2, Z 7.35 vs 15.5; Gura Z4/X10/C25/V33 vs 5/9/14/25; BlackLeg Z2/X7/C10/V5 vs 4.2/7.5/15.5/10) → **ห้ามใช้ Config เป็น timer**
5. **ไม่มี tool attribute `CD_*` ในดัมป์นี้เลย** (Tool-level CD rows = 0) — สิ่งที่มีคือ Player attribute 100 แถว และ Configuration ของ `*SkillInfo` 42 entry
6. **client-side guard 0.2 วิต่อ key มีซ้ำกัน 4 ชุดคนละตาราง**: `SkillPanel` (`:562-568`), `SwordController` (`scripts/Players/0525_SwordController.luau:99-102`), `FruitController` (`scripts/Players/0470_FruitController.luau:100-106`), tool LocalScript (`scripts/nil/0709_LocalScript.luau:105-108`) → **กด Z ครั้งเดียวกับ sword อาจยิง `SwordCast` 2 ครั้ง** (global controller + tool script) เพราะเป็นคนละตาราง guard
7. **M1 ไม่มี CD attribute สำหรับ sword/melee** — ล็อกใน LocalScript ของ tool ด้วย `task.wait(0.3–0.4)` (วัดได้ 0.30 Yoru/YoruV2, 0.32, 0.36 Shusui, 0.38 Enma, 0.40 ค่าปกติ) ส่วน **fruit M1 เขียน `CD_<fruit>_M1`** จริง (เจอ 1 แถว: `attributes.tsv:L18792`)
8. **ไม่มี "combat stance" ให้สลับ** — "stance" ในเกมนี้คือ tool ที่ถืออยู่ + attribute `IsSword` / `IsFruit`(+`RawFruit`) / `isCombat` (`0670_SkillPanel.luau:1604-1605`, `:1646`) ส่วน animation `ToolStance` เป็นแค่ idle loop ของ tool (`scripts/Workspace/0704_LocalScript.luau:37-45`, `scripts/Players/0521_StanceGuard.luau:25-31`)
9. **client แทบไม่ต้อง set state อะไรเอง** — ที่ client เขียนมีแค่ `GeppoLeft` (`scripts/Players/0488_Movement.luau:1729,1767`) กับ UI setting; attribute ที่ใช้ gate combat (`SpeedCap`,`Stun`,`Stunned`,`StunUntil`,`HakiActive`,`KenDodges`,`InCombat`,`Flight`) ไม่มี writer ฝั่ง client เลย → เป็นของ server ทั้งหมด
10. **สาเหตุ "derpy" ที่เจอจริง 5 ข้อ**: (a) รอ attribute update ทั้งที่คำนวณเองได้ (b) รอ state ที่จริงเป็น `nil` (เช่น `SpeedCap` ไม่มีค่า = ไม่ได้ถูกล็อก) (c) ยิงซ้ำเพราะมี 2-4 ทางยิง (d) โดน drop เงียบจาก `InFairZone`/`YukiFlying`/เรือ และ rate limit 100 ข้อความ/วิ (`scripts/ReplicatedStorage/0434_RemoteAsync.luau:1076-1100,1227-1232`) (e) ส่ง `AimUpdate` ถี่ 15/วิ ทั้งที่ส่งครั้งเดียวก่อนแคสต์ก็พอ

## สิ่งที่อ่าน (table)

| ไฟล์ | อ่านอะไร | บรรทัดสำคัญ |
| :--- | :--- | :--- |
| `scripts/Players/0670_SkillPanel.luau` | UI สกิลทั้งเกม: cooldown bar, `CD_` lookup, 0.2s guard, ToolStance/aim, stun tint, `isCombat` gate | 99-106, 545-617, 746-760, 777-804, 1018, 1533-1559, 1604-1646, 1686-1739, 1861-1892 |
| `scripts/ReplicatedStorage/0053_SkillAimClient.luau` | aim/turn tracking, CD check 0.15, `SpeedCap`, flight client, SendRate | 83-92, 108-169, 318-340, 426-470 |
| `scripts/ReplicatedStorage/0072_SkillAim.luau` | `TurnSharpness=14`, `SendRate=15`, `MaxAimDistance=600`, Track/Hold/Face tables | 103-105, 107-112 |
| `scripts/Players/0525_SwordController.luau` | ทางยิง sword ซ้ำอีกทาง (global) + 0.2s guard | 78-115 |
| `scripts/Players/0470_FruitController.luau` | ทางยิง fruit (global) + 0.2s guard + `RawFruit` gate | 66-116, 118-127 |
| `scripts/nil/0704_LocalScript.luau` | tool LocalScript ของ fruit: `Activated` → `FruitCast{Skill="M1"}` + `task.wait(0.4)` | 120-136 |
| `scripts/nil/0709_LocalScript.luau` | tool LocalScript ของ sword: Z/X → `SwordCast` (0.2s) + M1 → channel `Sword` (0.4) | 93-117, 155-164 |
| `scripts/nil/0763_LocalScript.luau` | tool LocalScript ของ melee: M1 → channel `Combat` (0.4) | 180-189 |
| `scripts/Players/0488_Movement.luau` | Dash/Geppo/Soru/Haki timers, `SpeedCap`/`Stun`/`Stunned`, `InCombat` multipliers | 44-93, 128-174, 287-330, 1386-1394, 1740-1768, 1864-1930, 1974-2030, 2185-2222 |
| `scripts/Players/0520_SoruClient.luau` | Soru 2.5s + blocked() (Flight/YukiFlying/SpeedCap/StunUntil) | 76-91, 138-142 |
| `scripts/ReplicatedStorage/0052_PvPRules.luau` | `InCombat` 15s, `PvPLastFightAt`, safe zone, `PvP` gate | 6-9, 142-173, 175-242 |
| `scripts/ReplicatedStorage/0297_Networks.luau` | channel gating ฝั่ง server: boat / `InFairZone` / `YukiFlying` | 311-322, 371-549 |
| `scripts/ReplicatedStorage/0434_RemoteAsync.luau` | rate limit ขาเข้า 100/วิ + drop เงียบ, batch ต่อ frame | 1076-1100, 1155-1167, 1227-1232 |
| `scripts/ReplicatedStorage/0298_NetworksTemplate.luau` | ชนิด payload ของ `Combat`/`Sword`/`FruitCast`/`SwordCast`/`MeleeCast`/`AimUpdate` | 19-24, 59-67, 208-213 |
| `attributes.tsv` (explorer run 191506) | ค่า `CD_*`, `StunUntil`, `Flight`, `ServerFlightUntil`, `isCombat`, `Keys`, `CD_` ของ SkillInfo | L17, L16771, L16861, L17008, L17761, L18574, L18792, L18809, L21056, L21120 |

## Timing model (table: timer | owner (client/server) | unit/clock | evidence)

| timer | owner | unit / clock | evidence |
| :--- | :--- | :--- | :--- |
| `CD_<entry>_<key>` (player attr) — เวลาหมด CD | **server** (เขียน), client อ่าน | absolute seconds, Unix epoch → เทียบ `workspace:GetServerTimeNow()` | `0670_SkillPanel.luau:753-756`; ค่าจริง `attributes.tsv:L17008` = 1796558798.4666; `attributes.tsv:L17761`, `:L18792` |
| SkillInfo `CD_<key>` — ระยะเวลา cooldown | server-authored config (static) | seconds (duration) 1.2–25.5 | `0670_SkillPanel.luau:1870-1884`; `attributes.tsv:L21120` (Ace `CD_Z` 15.5) |
| `Config.{Sword,Fruit,Melee}.Skills[k].Cooldown` | client module (stale) | seconds แต่ **ไม่มีผู้อ่านฝั่ง client** | `scripts/ReplicatedStorage/0073_Sword.luau:7-17`; ไม่มี hit `.Cooldown` ในโค้ดสกิลฝั่ง client เลย |
| tool attr `CD_<key>` | **ไม่มีอยู่จริง** | — | `attributes.tsv` Tool-level CD rows = 0 |
| grace 0.15 วิ ก่อนถือว่า "พร้อม" | client (hardcode) | seconds เทียบ server clock | `0053_SkillAimClient.luau:118`, `0670_SkillPanel.luau:756` |
| guard 0.2 วิ ต่อ key (4 ชุดอิสระ) | client | `os.clock()` | `0670_SkillPanel.luau:562-568`, `0525_SwordController.luau:99-102`, `0470_FruitController.luau:100-106`, `0709_LocalScript.luau:105-108` |
| M1 lock 0.30–0.40 วิ (ต่อ tool) | client (LocalScript ของ tool) | `task.wait()` | `0704_LocalScript.luau:135`; `0763_LocalScript.luau:188`; `0788_LocalScript.luau:182` 0.3; `0787_LocalScript.luau:260` 0.32; `0764_LocalScript.luau:182` 0.36; `0761_LocalScript.luau:182` 0.38 |
| `AimUpdate` send rate 15/วิ + กันขยับ < 0.75 stud | client | `os.clock()` + `1/SendRate` | `0053_SkillAimClient.luau:81-92`, `0072_SkillAim.luau:104` |
| aim track window 1.1–4.6 วิ (ต่อ fruit/skill) | client | `os.clock() + GetTrackTime` | `0053_SkillAimClient.luau:146-162`, `0072_SkillAim.luau:3-38` |
| TurnSharpness 14 (yaw smoothing) | client | per-frame `1-exp(-14*dt)` | `0053_SkillAimClient.luau:452`, `0072_SkillAim.luau:103` |
| armed-aim window 6 วิ (select-then-aim) | client | `os.clock()` | `0670_SkillPanel.luau:1018`, `:1067`, `:1217` |
| hold-to-aim delay 0.22 วิ | client | `task.delay` | `0670_SkillPanel.luau:777` |
| `StunUntil` | **server** | absolute epoch → `GetServerTimeNow()` | `0520_SoruClient.luau:88-90`, `0670_SkillPanel.luau:1544-1547`; ค่าจริง `attributes.tsv:L16771` |
| `KenRefillAt` (Ken dodge refill) | server | absolute epoch | `scripts/Players/0492_KenDodgeUI.luau:154-155` |
| `PvPGraceUntil`, `PvPAutoAt`, `PvPAutoOffAt` | server | absolute epoch | `attributes.tsv`, `scripts/Players/0503_PvPAutoTimer.luau:208-219` |
| `ServerFlightUntil` | server | **คนละโดเมน** (uptime ~17k s ไม่ใช่ epoch) — ห้ามเอาไปเทียบ `GetServerTimeNow()` | `attributes.tsv:L17` = 17267.98 (เทียบ CD = 1.79e9) |
| `Flight` duration | server ส่ง `Duration` มา, client นับเอง + เผื่อ 0.15 | `os.clock()` | `0053_SkillAimClient.luau:249`, `:334-340` |
| `InCombat` 15 วิ | **server** (`PvPRules.TagCombat`) | `task.delay` + `GetServerTimeNow()` Stamp | `0052_PvPRules.luau:7-9`, `:157-172` |
| Dash CD 0.45 × raceMult ×1.25 (combat) | client | `os.clock()` | `0488_Movement.luau:48`, `:2186-2189` |
| Dash regen: delay +1 วิ, rate ×0.5 เมื่อ combat | client | `os.clock()` | `0488_Movement.luau:1386-1394` |
| Geppo CD 0.12, recharge 1 วิ ×2 เมื่อ combat, extra charge ปิดเมื่อ combat | client | `os.clock()` / Heartbeat dt | `0488_Movement.luau:56-66`, `:1720-1726`; `0063_GeppoStat.luau:25-31` |
| Soru 2.5 วิ | client | `os.clock()` | `0520_SoruClient.luau:140` |
| Buso 0.8 วิ / Ken 1.0 วิ | client | `os.clock()` | `0488_Movement.luau:77-78`, `:1873`, `:1983` |
| inbound rate limit 100 msg/วิ (ต่อผู้เล่น, drop เงียบ) | server (`RemoteAsync`) | `os.clock()` window 1 วิ | `0434_RemoteAsync.luau:1076-1100`, `:1227-1232` |
| client→server batching ต่อ frame | client (`PreSimulation`) | frame | `0434_RemoteAsync.luau:1152`, `:1155-1167` |

## Gating states (table: attribute | who sets | what it blocks | evidence)

| attribute | who sets | what it blocks | evidence |
| :--- | :--- | :--- | :--- |
| `isCombat` (บน Tool) | server (ตอนสร้าง tool) | ไม่มีค่านี้ = SkillPanel ไม่ขึ้นแถบ melee เลย (สกิล melee ใช้ไม่ได้) | `0670_SkillPanel.luau:1646`; `attributes.tsv:L16861` (`Workspace/vsso26/SandFist`) |
| `IsSword` (Tool) | server | เลือกทาง `SwordCast`; SkillPanel ต้องมีถึงจะโชว์สกิล | `0670_SkillPanel.luau:1605`; `0525_SwordController.luau:93`; `0709_LocalScript.luau:104` |
| `IsFruit` + `RawFruit` (Tool) | server | `RawFruit == true` = ยังไม่กิน → ไม่มีสกิล fruit | `0670_SkillPanel.luau:1604`; `0470_FruitController.luau:73,89` |
| `SpeedCap` (Character) | **server only** (client ไม่มี writer) | `0` = รากติด (WalkSpeed 0) และบล็อกทุกการแคสต์/aim/dash/geppo/soru/flight | `0670_SkillPanel.luau:585`; `0488_Movement.luau:287-330`; `0053_SkillAimClient.luau:100,328` |
| `Stun` (Character) | server | บล็อก dash/geppo/run + ขึ้น tint "STUNNED" | `0488_Movement.luau:304,1426,1757`; `0670_SkillPanel.luau:1533` |
| `Stunned` (Character) | server | เหมือน `Stun` (เช็คคู่กันทุกที่) | `0488_Movement.luau:300,1285,1330` |
| `StunUntil` (Character) | server | บล็อก soru จนถึงเวลา, ใช้โชว์นับถอยหลัง | `0520_SoruClient.luau:88-90`; `0670_SkillPanel.luau:1544`; `attributes.tsv:L16771` |
| `JumpLocked` (Character) | server | บล็อก geppo | `0488_Movement.luau:1757` |
| `Flight` (Player) | server | บล็อกสกิล (ยกเว้น F release), geppo, dash, soru; SkillPanel ซ่อน | `0670_SkillPanel.luau:536,573`; `0488_Movement.luau:1749,2206`; `0520_SoruClient.luau:82`; `attributes.tsv:L18809` |
| `YukiFlying` (Character) | server | บล็อก cast ทุกช่องทางใน `Networks.Connect` (ยกเว้น `FruitCast` + `Skill=="F"`) | `0297_Networks.luau:538-547`; `0470_FruitController.luau:83` |
| `ServerFlightUntil` / `FlightId` (Character) | server | เพดานเวลา flight ฝั่ง server (client ใช้ `Duration` แทน) | `attributes.tsv:L17`; `0053_SkillAimClient.luau:249,336` |
| `HakiActive` (Character) | server | ไม่บล็อกสกิล — ใช้เรนเดอร์ Buso + `IsBusoActive` | `scripts/Players/0480_HakiVisual.luau:550`; `0488_Movement.luau:1190` |
| `KenActive` (Character) | server | ไม่บล็อกสกิล — ใช้ visual/สถานะ Ken | `0492_KenDodgeUI.luau:152`; `0488_Movement.luau:1938` |
| `KenDodges` (Character) | server | เปิด Ken ไม่ได้ถ้าเป็น 0 | `0488_Movement.luau:1988` |
| `KenRefillAt` (Character) | server | โชว์ "Ken ready in X" (ไม่บล็อกการกด) | `0492_KenDodgeUI.luau:154-155` |
| `InCombat` (Player) | **server** (`PvPRules`) | ไม่บล็อกสกิล; ทำให้ dash CD ×1.25, regen ช้าลง, geppo recharge ×2, extra geppo ปิด | `0052_PvPRules.luau:157-172`; `0488_Movement.luau:128-132,1722,2189,1390-1394`; `attributes.tsv:L18574` |
| `PvP` / `PvPLocked` (Player) | server | `PvP` false = ตีผู้เล่นไม่ได้ (`CanFight` false); `PvPLocked`/`InCombat` = toggle PvP ไม่ได้ | `0052_PvPRules.luau:202`; `scripts/Players/0664_LocalScript.luau:1059` |
| `InSafeZone` / `InFairZone` (Player) | server | `InFairZone` ถูกเช็คใน `Networks.Connect` ฝั่ง server (cast ถูกทิ้งเงียบ) + บล็อก dash/geppo/soru ฝั่ง client | `0297_Networks.luau:383`; `0488_Movement.luau:1746,2185`; `0520_SoruClient.luau:81`; `attributes.tsv` |
| `InTournament` (Player) | server | เปลี่ยนกติกา `CanFight` (ตีคนนอกทัวร์นาเมนต์) | `0052_PvPRules.luau:193-196` |
| `IsOnBoat` (ไม่ใช่ attribute — fn) | client fn + server | บล็อก cast/dash ทุกช่อง | `0053_SkillAimClient.luau` (require BoatNav), `0470_FruitController.luau:94`; `0297_Networks.luau:326-343` |
| `GeppoLeft` (Character) | **client** (writer เดียวที่ client ตั้งเอง) | ใช้โชว์จำนวน geppo ที่เหลือ | `0488_Movement.luau:1729,1767` |
| `IsCustomDragging` (Player) | client (UI) | บล็อก dash/geppo/haki ขณะจัดปุ่ม | `0488_Movement.luau:1742,1866,1976`; `scripts/Players/0457_CustomizeButtons.luau:1084,1094` |

## Recommended client model (how to decide "ready now" without waiting)

**หลักคิดเดียว: "ready" = `attr_readyAt - GetServerTimeNow() <= 0.15` และถ้าไม่มี attr / attr เป็นอดีต = พร้อมทันที — ไม่มีการรอ attribute เปลี่ยน**

1. **อ่านค่าตรงจาก player attribute ทุกครั้งก่อนยิง** (ไม่แคช ไม่รอ event)
   ```lua
   local now = workspace:GetServerTimeNow()          -- โดเมนเดียวกับ CD_
   local readyAt = player:GetAttribute("CD_"..entry.."_"..key)
   local ready = type(readyAt) ~= "number" or (readyAt - now) <= 0.15
   ```
   เหตุผล: ค่าเก่าค้างอยู่ใน attribute ตลอด (ดู `attributes.tsv:L17008` ซึ่งหมดไปแล้ว ~8.5 นาทีก่อนดัมป์) การรอ attribute "หายไป" จะรอตลอดกาล — ต้องเทียบเวลาเท่านั้น (`0670_SkillPanel.luau:753-756`)

2. **ทำนายเวลาเองหลังแคสต์สำเร็จ** เพื่อไม่ต้องรอ replication รอบถัดไป
   `predict_readyAt = cast_sent_time + SkillInfo.CD_<key>` (duration จาก `*SkillInfo`, ไม่ใช่ Config)
   แล้วใช้ `max(attr_readyAt, predict_readyAt)` เป็นตัวตัดสิน — กันทั้งกรณี attribute มาช้า และกรณี fetch พลาด

3. **รู้ว่า "แคสต์ติด" จาก 2 สัญญาณ** (ไม่มี ACK ตรง ๆ ในโปรโตคอล — `NetworksTemplate` ไม่มีช่องตอบกลับการแคสต์ `0298`):
   - `CD_<entry>_<key>` เปลี่ยนเป็นค่าใหม่ (ชัดสุด)
   - broadcast `PlaySwordVFX` / `PlayFruitVFX` / `PlayMeleeVFX` ที่ owner เป็นตัวเรา (`0454_ClientVfx.luau:106-129`; server ส่งถึง caster เสมอ `0297_Networks.luau:245-246`)
   ถ้าไม่เห็นทั้งสองภายใน ~250 ms → ถือว่าโดน reject แล้ว retry 1 ครั้งด้วย aim ใหม่ (อย่า retry รัว)

4. **เช็ค gate ฝั่ง client ก่อนส่งทุกครั้ง** (เพื่อไม่ให้เสียข้อความและไม่ให้ดูเหมือน "ค้าง"):
   ```
   tool อยู่ใน Character และ IsSword / (IsFruit and not RawFruit) / isCombat
   Humanoid.Health > 0 และไม่ Sit/SeatPart
   SpeedCap ~= 0 และ Stun ~= true และ Stunned ~= true
   not Flight และ not YukiFlying (ยกเว้น key F = release)
   not IsOnBoat และ not InFairZone
   ```
   (`0670_SkillPanel.luau:585-588`; `0488_Movement.luau:1757`; `0470_FruitController.luau:94`; `0520_SoruClient.luau:81-84`)

5. **แยกโดเมนนาฬิกาให้ชัด**
   - `workspace:GetServerTimeNow()` → ทุกอย่างที่ server เขียน (`CD_*`, `StunUntil`, `KenRefillAt`, `PvPGraceUntil`)
   - `os.clock()` → guard local เท่านั้น (0.2s ต่อ key, aim 15/วิ, track window)
   - **ห้าม** เอา `ServerFlightUntil` (uptime ~17k) มาเทียบกับ epoch — จะได้ค่าติดลบมหาศาลแล้ว "พร้อม" ตลอด (`attributes.tsv:L17` vs `L17008`)

6. **ยิงทันทีที่ขอบ CD + jitter 20–35 ms** ไม่ต้องรอ tick ถัดไป: server ตัดสินจาก `CD_` ของตัวเอง ถ้าเราส่งก่อนหมดจะโดน reject เงียบ; ส่งหลังหมด 20 ms ปลอดภัยกว่าเพราะ clock sync คลาดระดับ ms–สิบ ms และเกมเองเผื่อ 0.15 วิ (`0053_SkillAimClient.luau:118`)

7. **เลือก key ถัดไปแบบ pipeline ไม่ใช่รอทีละตัว**: cooldown แยกต่อ key (`CD_<tool>_X` กับ `CD_<tool>_Z` คนละค่า — `attributes.tsv:L17008` กับ L17009) และแยกต่อ tool ด้วย → ใน 1 วินาทีสามารถยิงหลาย key/หลาย tool สลับกันได้ ตราบใดที่แต่ละ key พร้อม

8. **ลดข้อความ: ส่ง `AimUpdate` ครั้งเดียวก่อนแคสต์** (แบบที่ `OnCast` ทำอยู่ `0053_SkillAimClient.luau:158-162`) แทนการสตรีม 15/วิ เพราะ (a) เปลือง (b) เสี่ยงชนเพดาน 100 msg/วิ ต่อผู้เล่น ซึ่ง server **drop เงียบ** (`0434_RemoteAsync.luau:1091,1230`) — อาการคือ "กดแล้วไม่เกิดอะไรเลย" ทั้งที่โค้ดเราคิดว่าส่งแล้ว

9. **dedupe การยิงซ้ำจากสคริปต์เกม**: เกมมีทางยิงซ้ำอย่างน้อย 2 ทางต่อ sword (global `SwordController` + tool LocalScript) และ 2 ทางต่อ fruit (`FruitController` + tool M1) ถ้าเราแทรกตัวยิงเองด้วย จะกลายเป็น 3 ทาง → ครั้งแรกกิน CD ครั้งที่สองโดน reject ทำให้ log เราเพี้ยน แนะนำ wrap `Networks.Send` แล้วทิ้ง payload ซ้ำ `(channel, tool, key)` ภายใน 150 ms

10. **M1 ต้องใช้ตารางเวลาของ tool เอง ไม่ใช่ CD attribute**: sword/melee M1 ไม่เขียน `CD_*` (ดูจาก LocalScript ที่ล็อกด้วย `task.wait`) → ตั้ง per-tool: Yoru/YoruV2 0.30, `0787` 0.32, Shusui 0.36, Enma 0.38, อื่น ๆ 0.40 (`0709_LocalScript.luau:163`, `0761_LocalScript.luau:182`, `0764_LocalScript.luau:182`, `0763_LocalScript.luau:188`) ส่วน fruit M1 ใช้ `CD_<fruit>_M1` ถ้ามี (`attributes.tsv:L18792`)

11. **`InCombat` ใช้ปรับจังหวะ movement ไม่ใช่สกิล**: dash CD ×1.25, regen delay +1 วิ, regen ×0.5, geppo recharge ×2 และ extra charge ปิด (`0488_Movement.luau:1390-1394,1722,2189`; `0063_GeppoStat.luau:27-31`) — auto-dodge/auto-dash ต้องอ่านค่านี้ ไม่งั้นจะกดแล้วไม่ติดในคอมแบท

12. **state ที่ "ไม่มีค่า" ไม่ใช่ state ลบ**: `SpeedCap` ไม่มี attribute ตอนดัมป์เลย (0 แถว) เพราะปกติไม่มีใครถูกล็อก; และ `Stun`/`Stunned` ก็ 0 แถว — โค้ดเราต้องถือ `nil = ปลดล็อก` ไม่ใช่ `nil = ไม่รู้` (`0488_Movement.luau:287-291` ทำแบบนี้)

13. **ถ้าจะ bypass ฝั่ง local**: การ `SetAttribute("SpeedCap", nil)` บน character ตัวเองจะปลดบล็อกเฉพาะสคริปต์ฝั่ง client (movement/dash/geppo/soru) แต่ **ไม่ทำให้ server รับแคสต์** เพราะ `CD_`, `Stun`, `InCombat` ถูกตัดสินฝั่ง server — ห้ามใช้เป็นตัวตัดสิน "พร้อมยิง" ให้ใช้เฉพาะเป็นตัวปลดล็อกการเคลื่อนที่ถ้าต้องการจริง

14. **log ที่ควรมีเพื่อ debug "รอ"**: `now`, `attr_readyAt`, `predict_readyAt`, `SpeedCap`, `Stun/Stunned/StunUntil`, `Flight/YukiFlying`, `InFairZone`, `IsOnBoat`, channel ที่ส่ง, และเวลาที่ได้รับ VFX ACK — จะแยกได้ทันทีว่าค้างเพราะ (a) CD จริง (b) gate ฝั่ง client (c) server drop เงียบ (d) ยิงซ้ำจน CD ถูกกิน

**สรุปสั้นสำหรับ implement**: อย่ารอ — *คำนวณ* `readyAt` จาก `CD_` (epoch) + `SkillInfo.CD_` (duration) เทียบ `GetServerTimeNow()` เผื่อ 0.15 วิ, เช็ค gate 6 ข้อ, ยิงทันทีที่มี key พร้อม (ยิงหลาย key สลับได้), ACK ด้วย VFX/CD attribute, และ dedupe ทางยิงซ้ำของเกม
