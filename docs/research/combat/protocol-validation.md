# Protocol & validation — combat research

> ขอบเขต: งานอ่านอย่างเดียว (read-only) — ทุกข้อสรุปมาจากไฟล์ในดัมป์ `data/solara/run_20261206_191439/` (client-side, place เดียวกับ `data/explorer/run_20261206_191506/`)
> ข้อความนี้ตอบคำถามว่า "ถ้าจะสร้าง auto-attack ที่ยิง packet เอง server จะรับหรือไม่รับ" — ไม่ได้เขียนโค้ด exploit
> path เต็มของทุกไฟล์อยู่ในคอลัมน์แรกของตาราง "สิ่งที่อ่าน" — ชื่อย่อในเนื้อหา (เช่น `0297_Networks.luau:311-322`) หมายถึง `scripts/<service>/<ชื่อไฟล์นั้น>`
>
> **หมายเหตุสำคัญสุด**: ดัมป์เป็นฝั่ง client ทั้งหมด ไม่มี `ServerScriptService` แม้แต่แถวเดียว (ดู §5) — ตัว handler ฝั่ง server ของแต่ละ skill จึง **ไม่มีหลักฐาน (server scripts ไม่มีในดัมป์)** สิ่งที่เห็นได้คือ "ประตู" (gate) ที่ถูกคอมไพล์อยู่ในโมดูล shared `Networks`/`RemoteAsync` ซึ่งรันอยู่ทั้งสองฝั่ง

## สรุป

- **ช่องทางเดียวที่ใช้ส่งของจริง**: `ReplicatedStorage/RemoteAsync_Central` (RemoteEvent) + `ReplicatedStorage/RemoteAsync_Unreliable` (UnreliableRemoteEvent) เป็น transport เดียว — ไม่มี remote แยกต่อ skill (`data/explorer/run_20261206_191506/_REMOTES.tsv:6-7`) ชื่อช่อง (channel) ถูก hash เป็น `u16` ด้วย FNV-1a แล้วเสียบใน buffer
- **ทุก cast เป็น batch ไบนารีชุดเดียว**: client ต่อคิว `(channel, args)` ลง array แบน แล้ว flush ครั้งเดียวต่อ 1 frame ที่ `PreSimulation` → 1 FireServer = 1 "packet" ที่มีได้หลาย channel (`scripts/ReplicatedStorage/0434_RemoteAsync.luau:1102-1138`, `1155-1167`)
- **Type ที่ประกาศไว้ต่อช่องแคบมาก**: cast ทั้งสามช่อง (`SwordCast`/`FruitCast`/`MeleeCast`) เป็น `Type.Table` ตัวเดียว, `Combat`/`Skill` เป็น `Type.String` ตัวเดียว (`scripts/ReplicatedStorage/0298_NetworksTemplate.luau:59-67`, `19-24`, `41-43`)
- **มี validator ฝั่ง server จริง** แต่เป็นตาราง `t4` ที่ระดับ *ชื่อช่อง* ไม่ใช่ระดับ field: `FruitCast/SwordCast/MeleeCast/Combat/Sword/Yoru/Haki = true`, `Skill = function(s) return s ~= "e pika false" end` (`scripts/ReplicatedStorage/0297_Networks.luau:311-322`)
- **Gate ที่ทำให้ cast "เงียบหาย" ได้ 3 อย่าง**: อยู่บนเรือ (`isOnBoat`), ติด `YukiFlying`, และติด `InFairZone` — ทั้งสามเช็กที่ `Networks.Connect` ก่อนถึง handler และ `return` เฉย ๆ ไม่มี error กลับไปให้ client (`scripts/ReplicatedStorage/0297_Networks.luau:371-548`)
- **Rate limit = 100 packet / 1 วินาที / ผู้เล่น** นับเป็น *batch* ไม่ใช่จำนวน message และเมื่อเกินจะ `return` ทิ้งเงียบ ๆ ไม่มี kick/ไม่มีการแจ้ง client (`scripts/ReplicatedStorage/0434_RemoteAsync.luau:1076-1100`, `1227-1232`)
- **มี anti-replay ด้วย sequence number**: server เก็บ seq ล่าสุดต่อผู้เล่น; packet ที่ seq ≤ ล่าสุด (ห่างไม่เกิน 2e9) ถูกโยนทิ้งทั้ง packet (`scripts/ReplicatedStorage/0434_RemoteAsync.luau:924-935`) → **ห้ามยิง raw FireServer เอง** ต้องใช้ `Networks.Send` ของเกมเพื่อให้ seq เดินต่อเนื่อง
- **Payload ที่ผิด type ไม่ error** แต่ถูก coerce เงียบ ๆ: number ที่ไม่ใช่ตัวเลข → `0`, string/number ที่ไม่ใช่ table → `{}` (ตารางว่าง), boolean ที่ไม่ใช่ boolean → truthiness (`0` นับเป็น true), Instance ที่ไม่ใช่ descendant ของ `game` → `nil` (`scripts/ReplicatedStorage/0434_RemoteAsync.luau:834-896`)
- **อาการ rejection ที่ client เห็น**: ไม่มี VFX ของตัวเอง (VFX มาจาก server broadcast), ค่า `CD_<Tool>_<Skill>` ไม่ขยับ, HP เป้าไม่ลด, ไม่มี notice อะไรเลย — ต้อง instrument เอง (ดู §5)
- **ไม่มีหลักฐานฝั่ง server** ว่าเช็กระยะ/ดาเมจ/stat อย่างไร — สิ่งที่เห็นเป็นเพียง "เงา" ของกฎนั้นในโค้ด client (CD attribute, `SpeedCap`, `Stunned`, `RequiredStat`, `PvPLocked`, การ clamp ระยะ 26 studs ของ Soru)

## สิ่งที่อ่าน (table)

| ไฟล์ (ใต้ `data/solara/run_20261206_191439/`) | อ่านทำไม | บรรทัดที่อ้าง |
|---|---|---|
| `scripts/ReplicatedStorage/0298_NetworksTemplate.luau` | ตาราง channel → `types` / `unreliable` ทั้งเกม | 19-24, 41-43, 59-67, 89-98, 199-219, 235-237 |
| `scripts/ReplicatedStorage/0297_Networks.luau` | validator `t4`, gate ก่อน dispatch, `Broadcast` range, `InboundHook` | 29-44, 190-275, 311-322, 326-369, 371-570, 572-575 |
| `scripts/ReplicatedStorage/0434_RemoteAsync.luau` | transport, serialize/deserialize, type coercion, rate limit, sequence | 43-54, 117-121, 794-1037, 1049-1100, 1102-1284 |
| `scripts/ReplicatedStorage/0052_PvPRules.luau` | `CanFight`, safe zone, combat tag — และหลักฐานว่าเป็นโมดูลฝั่ง server | 6, 120-153, 157-242 |
| `scripts/ReplicatedStorage/0051_HitboxModule.luau` | hitbox + `isValidTarget` ที่เรียก `PvPRules.CanFight` | 10-34, 82-130, 219-230 |
| `scripts/ReplicatedStorage/0053_SkillAimClient.luau` | `AimUpdate` (15/s), `FlightControl`, การอ่าน `CD_` และ `SpeedCap` ฝั่ง client | 27-30, 79-93, 108-169, 318-340, 472-520 |
| `scripts/ReplicatedStorage/0072_SkillAim.luau` | `SendRate = 15`, `MaxAimDistance = 600`, ตาราง track/hold | 3-112 |
| `scripts/ReplicatedStorage/0001_BoatNav.luau` | `IsOnBoat` (นั่ง SeatPart ที่มี tag `BOAT_TAG`) | 216-244 |
| `scripts/ReplicatedStorage/0441_UiHide.luau` | `IsActive()` ที่ FairZoneClient ใช้ตัดสินใจ | 265-268 |
| `scripts/Players/0525_SwordController.luau` | ตัวส่ง `SwordCast` หลัก (Z/X/C/V/E/F) + gate ฝั่ง client | 12-19, 65-76, 78-115 |
| `scripts/Players/0470_FruitController.luau` | ตัวส่ง `FruitCast` + `FlightControl` Release | 81-116, 118-127 |
| `scripts/Players/0670_SkillPanel.luau` | ตัวส่งทั้งสามช่องจาก UI (payload ครบสุด) | 545-617 |
| `scripts/nil/0746_LocalScript.luau` | tool sword: `SwordCast` X/Z + `Sword` (basic attack) | 94-115, 175-185 |
| `scripts/nil/0748_LocalScript.luau` | tool melee: `MeleeCast` X/Z/C/V + `Combat` | 91-128, 188-198 |
| `scripts/nil/0763_LocalScript.luau` | tool melee อีกตัว: `MeleeCast` + `Combat` (`script.Parent.Name`) | 101-125, 187 |
| `scripts/Players/0488_Movement.luau` | `MovementAction` (Run/Dash/Geppo), `Haki`, gate `Stunned`/`SpeedCap` | 1757, 1771, 2135-2138, 2227-2230 |
| `scripts/Players/0454_ClientVfx.luau` | VFX ทั้งหมดมาจาก server broadcast | 106-129 |
| `scripts/Players/0649_LocalScript.luau` | handler ของ `Damage` (เฉพาะ boss) | 80-115 |
| `scripts/Players/0466_FairZoneClient.luau` | หลักฐานว่า `InFairZone` คือ safe/PvP-off zone | 31-89 |
| `scripts/Players/0664_LocalScript.luau` | `PvPToggle` ถูกบล็อกด้วย `PvPLocked`/`InCombat` | 1057-1071 |
| `scripts/Players/0520_SoruClient.luau` | `Soru` payload `{From, To}` + clamp 26 studs | 113-129, 177-180 |
| `data/explorer/run_20261206_191506/_REMOTES.tsv` | ชื่อ remote จริงที่มีในเกม | 6-7 |
| `data/explorer/run_20261206_191506/attributes.tsv` | `CD_<Tool>_<Skill>` ถูก replicate ให้ทุกคน, `InFairZone`, `PvPLocked` | 17016, 17041-17042, 17065 |
| `data/solara/run_20261206_191439/_MANIFEST.tsv` | ยืนยันว่าไม่มี `ServerScriptService` ในดัมป์ | ทั้งไฟล์ |

## Channel table (channel | types | reliable | validator | evidence)

`types` = รายการ `Type.*` ที่ `RegisterChannels` ผูกกับชื่อช่อง; `reliable` = เส้นทาง client→server เท่านั้น (ดูหัวข้อถัดไป)

| channel | types | reliable (C→S) | validator ใน `t4` | evidence |
|---|---|---|---|---|
| `SwordCast` | `{ Type.Table }` | reliable (เสมอ) | `true` → gate เรือ/`InFairZone`/flying | `0298_NetworksTemplate.luau:62-64`, `0297_Networks.luau:313` |
| `FruitCast` | `{ Type.Table }` | reliable | `true` (แต่มี special-case `Skill == "F"`) | `0298_NetworksTemplate.luau:59-61`, `0297_Networks.luau:312`, `363-369`, `499-536` |
| `MeleeCast` | `{ Type.Table }` | reliable | `true` | `0298_NetworksTemplate.luau:65-67`, `0297_Networks.luau:314` |
| `Combat` | `{ Type.String }` | reliable | `true` | `0298_NetworksTemplate.luau:19-21`, `0297_Networks.luau:315` |
| `Skill` | `{ Type.String }` | reliable | `function(s) return s ~= "e pika false" end` | `0298_NetworksTemplate.luau:41-43`, `0297_Networks.luau:319-321` |
| `Sword` | `{ Type.String }` | reliable | `true` | `0298_NetworksTemplate.luau:22-24`, `0297_Networks.luau:316` |
| `Yoru` | `{ Type.String }` | reliable | `true` | `0298_NetworksTemplate.luau:89-91`, `0297_Networks.luau:317` |
| `Haki` | `{ Type.String }` | reliable | `true` | `0298_NetworksTemplate.luau:96-98`, `0297_Networks.luau:318` |
| `Damage` | `{ Type.Table }` | — (ไม่มี client sender ในดัมป์; เป็น S→C) | ไม่มี (ไม่อยู่ใน `t4`) | `0298_NetworksTemplate.luau:199-201`, `0649_LocalScript.luau:80` |
| `AimUpdate` | `{ Type.Table }` | reliable | ไม่มี (ไม่อยู่ใน `t4` → ไม่โดน gate เรือ/fairzone) | `0298_NetworksTemplate.luau:208-210`, `0053_SkillAimClient.luau:89-92` |
| `FlightControl` | `{ Type.Table }` | reliable | ไม่มี | `0298_NetworksTemplate.luau:211-213`, `0053_SkillAimClient.luau:27-30` |
| `MovementAction` | `{ Type.Table }` | reliable | ไม่มี | `0298_NetworksTemplate.luau:217-219`, `0488_Movement.luau:2135-2138` |
| `SwimCore` | `{ Type.String }` | reliable | ไม่มี | `0298_NetworksTemplate.luau:214-216`, `0524_Swim.luau:85` |
| `UseFruitTool` | `{ Type.ObjectValue }` | reliable | ไม่มี | `0298_NetworksTemplate.luau:235-237` |
| `Swim` | `{ Type.Table }` | **unreliable (S→C)** | ไม่มี | `0298_NetworksTemplate.luau:34-37` |
| `Shake` | `{ Type.Table }` | **unreliable (S→C)** | ไม่มี | `0298_NetworksTemplate.luau:92-95` |
| `MonsterFx` | `{ Type.Table }` | **unreliable (S→C)** | ไม่มี | `0298_NetworksTemplate.luau:192-195` |
| `PlaySwordVFX` / `PlayFruitVFX` / `PlayMeleeVFX` | `{ Type.Table }` | — (S→C broadcast) | ไม่มี | `0298_NetworksTemplate.luau:74-85`, `0297_Networks.luau:35-38` |

### Validators — `t4` (quote ตรงจากไฟล์)

```lua
local t4 = {
    FruitCast = true,
    SwordCast = true,
    MeleeCast = true,
    Combat = true,
    Sword = true,
    Yoru = true,
    Haki = true,
    Skill = function(p16) -- Skill | line: 257
        return p16 ~= "e pika false"
    end
}
```

(`scripts/ReplicatedStorage/0297_Networks.luau:311-322`)

- `true` = "ช่องนี้ต้องผ่าน gate" ไม่ใช่ "ผ่านตลอด"
- `Skill` เป็นช่องเดียวที่ validator เป็นฟังก์ชัน และถูกเรียกด้วย **argument ตัวแรกของ payload** (`v36(p25)`) ไม่ใช่ทั้งก้อน (`0297_Networks.luau:379`, `409`)
- สตริง `"e pika false"` ดูเหมือน literal ที่เพี้ยนจาก decompile (ทั้งดัมป์มีคำนี้ที่เดียว) — **ตีความไม่ได้ 100%**; ถ้าจะเล่นช่อง `Skill` ต้องลองด้วยค่าจริงและดูว่าโดนทิ้งหรือไม่
- ช่องที่ไม่อยู่ใน `t4` (`AimUpdate`, `FlightControl`, `MovementAction`, `Damage`, `SwimCore`, …) **ไม่ผ่าน gate เรือ/fairzone เลย** — วิ่งตรงเข้า handler (ถ้ามี)

### Gate ก่อนถึง handler (`Networks.Connect` ฝั่ง server)

```lua
if v34 and v36 then
    v37 = function(p24, p25, ...)
        if isOnBoat(p24) and (v36 == true or type(v36) == "function" and v36(p25)) then
            return
        end
        ...  -- (fairzone / YukiFlying logic, ~165 บรรทัด)
        if v43 or v44 then
            if typeof(p24) == "Instance" and p24:IsA("Player") then
                local Character = p24.Character
                if Character ~= nil and Character:GetAttribute("YukiFlying") == true and (p22 ~= "FruitCast" or type(p25) ~= "table" or p25.Skill ~= "F") then
                    return
                end
            end
            return p23(p24, p25, ...)
        end
    end
```

(`scripts/ReplicatedStorage/0297_Networks.luau:376-381`, `538-547`)

อ่านแบบตรงไปตรงมาได้ 3 ข้อ (ข้อ 1-2 confidence สูง, ข้อ 3 กลาง):

1. **อยู่บนเรือ → ทิ้งทุกช่องใน `t4`** ไม่ว่าจะ payload อะไร (`0297_Networks.luau:379-381`) — ตรงกับที่ client เองก็ไม่ส่ง (`0525_SwordController.luau:98`, `0470_FruitController.luau:94`)
2. **`Character:GetAttribute("YukiFlying") == true` → ทิ้งทุกอย่างยกเว้น `FruitCast` + `Skill == "F"`** (`0297_Networks.luau:540-545`)
3. **`InFairZone == true` → เส้นทางส่วนใหญ่จบด้วย `return` เงียบ ๆ**; เส้นเดียวที่รอดคือ `FruitCast` ที่ payload เป็น table และ `Skill == "F"` (`0297_Networks.luau:383`, `466`, `499-536`)

ข้อ 3 เป็นการอ่าน control flow ที่ decompile มาซ้อนกันหนัก (ตัวแปร `v39`-`v46` ถูก reuse) — **ให้ถือเป็นสมมติฐานที่ต้องยืนยันด้วยการทดลอง** (ยิง `FruitCast {Skill="Z"}` ตอน `InFairZone = true` แล้วดูว่ามี VFX/CD กลับมาหรือไม่) แต่ผลลัพธ์ที่สังเกตได้จริงสอดคล้อง: ดัมป์จับ `Players/3REFVV` ตอน `InFairZone = true` (`attributes.tsv:17042`) และโค้ด client ก็ปิด backpack + บล็อก Run/Dash ใน fair zone (`0466_FairZoneClient.luau:31-54`, `0488_Movement.luau:2185`) โดย **ไม่บล็อกการส่ง cast** — แปลว่า client ยังส่ง แต่ server ทิ้ง

### ทำไม "unreliable" ไม่เกี่ยวกับ cast

`unreliable = true` มีผลเฉพาะทิศ server→client: ใน `processOutgoingQueue` ฝั่ง server จะเลือก `RemoteAsync_Unreliable` ก็ต่อเมื่อ payload ≤ 500 bytes และ instance ref ≤ 4 ตัว (`scripts/ReplicatedStorage/0434_RemoteAsync.luau:1117-1127`) ส่วน `t1.Send` ฝั่ง client ต่อคิวลง `v3` แล้วยิงทาง `RemoteAsync_Central:FireServer` เสมอ (`0434_RemoteAsync.luau:1132-1136`, `1155-1167`)

## Payload requirements (per cast channel: required fields, types, examples from game code)

### สัญญาณว่า field ไหน "ต้องมี" — ดูจากผู้ส่งของเกมเอง

| ช่อง | field ที่เกมส่งทุกครั้ง | ตัวอย่างจริง |
|---|---|---|
| `SwordCast` | `Fruit` (string = ชื่อ Tool), `Skill` (string 1 ตัวอักษร), `MouseHit` (Vector3) | `0525_SwordController.luau:104-111`, `0670_SkillPanel.luau:602-606`, `0746_LocalScript.luau:98-112` |
| `FruitCast` | `Fruit`, `Skill`, `MouseHit` | `0470_FruitController.luau:108-115`, `0670_SkillPanel.luau:595-599` |
| `MeleeCast` | `Melee` (ไม่ใช่ `Fruit`), `Skill`, `MouseHit` | `0670_SkillPanel.luau:609-613`, `0748_LocalScript.luau:95-125` |
| `Combat` | string ตัวเดียว = ชื่อ tool/style | `0748_LocalScript.luau:195` (`"BlackLeg"`), `0763_LocalScript.luau:187` (`script.Parent.Name`), `scripts/Players/0752_LocalScript.luau:77` (`"Combat"`) |
| `Sword` / `Yoru` / `Haki` | string ตัวเดียว = ชื่ออาวุธ / ชื่อ haki | `0746_LocalScript.luau:182` (`"IceSword"`), `0488_Movement.luau:1903` (`"Buso"`), `2020` (`"Ken"`) |
| `Skill` | string ตัวเดียว (validator เทียบตรง ๆ) | ไม่มี client sender ในดัมป์ — `0297_Networks.luau:319-321` |
| `AimUpdate` | `P` = Vector3 | `0053_SkillAimClient.luau:89-92`, `160-162` |
| `MovementAction` | `action` (lowercase!) + field ตาม action: `state` (bool) / `duration` (number) | `0488_Movement.luau:2135-2138`, `2150-2153`, `2227-2230` |
| `FlightControl` (C→S) | `Action = "Release"` | `0053_SkillAimClient.luau:27-30`, `0470_FruitController.luau:123-125` |
| `FlightControl` (S→C) | `Action = "Start"` หรือ `"Stop"`, `Id`, `Duration`, `Speed`, `Key` | `0053_SkillAimClient.luau:504-513` |
| `Damage` (S→C) | `Boss = true`, `damage` (number) | `0649_LocalScript.luau:80-83` |

**ชื่อ field ต้องตรงตัวอักษรและ case**: `MovementAction` ใช้ `action`/`state`/`duration` ตัวเล็ก (`0488_Movement.luau:2136-2137`) แต่ `FlightControl` ใช้ `Action` ตัวใหญ่ (`0053_SkillAimClient.luau:28`) — เป็น legacy ที่ปนกันอยู่ในเกมเดียวกัน

**จุดที่ต้องระวังที่สุด**: `0488_Movement.luau:1771` ส่ง `Networks.Send("MovementAction", "Geppo")` เป็น **string** ทั้งที่ช่องประกาศ `Type.Table` → ฝั่ง serialize จะเขียนตารางว่าง (`0434_RemoteAsync.luau:874-881`) ทำให้ server ได้ `{}` ไม่ใช่ `"Geppo"` นี่คือหลักฐานว่า "type ผิด = ข้อมูลหายเงียบ" ไม่ใช่ error

### Coercion matrix (สิ่งที่เกิดเมื่อ type ไม่ตรง)

จาก `serializeBatch` ฝั่ง client (`scripts/ReplicatedStorage/0434_RemoteAsync.luau:834-903`):

| Type | โค้ดที่บังคับค่า | ผลเมื่อส่งค่าผิด |
|---|---|---|
| `UInt8` | `buffer.writeu8(..., tonumber(v88) or 0)` (`:839`) | string ที่เป็นตัวเลข → จำนวน; string ปกติ/table/nil → `0`; ไม่มี clamp ในโค้ด (buffer ตัด bit ตามความกว้าง) |
| `UInt16` | `tonumber(v88) or 0` (`:846`) | เหมือนข้างบน |
| `Float32` | `tonumber(v88) or 0` (`:853`) | เหมือนข้างบน; `NaN` ผ่านเพราะ `tonumber` คืน NaN (truthy) |
| `Boolean` | `v88 and 1 or 0` (`:860`) | **truthiness ของ Lua**: `0`, `""`, `{}` → `true` ทั้งหมด; เฉพาะ `nil`/`false` → `false` |
| `String` | `if v88 == nil then "" else tostring(v88)` (`:863`) | number → `"12"`, boolean → `"true"/"false"`, table → `"table: 0x..."`; **ไม่มี error** |
| `Table` | `typeof(v88) == "table"` ? write : write `0` count (`:874-881`) | ค่าที่ไม่ใช่ table → deserialize ได้ `{}` (ตารางว่าง) — เงียบสนิท |
| `ObjectValue` | ต้อง `typeof == "Instance"` และ `IsDescendantOf(game)` (`:885-894`) | ไม่ใช่ Instance หรือ Instance หลุด game → เขียน `0` → อีกฝั่งได้ `nil` |

ฝั่ง deserialize (`scripts/ReplicatedStorage/0434_RemoteAsync.luau:916-1037`) ไม่มี schema check ต่อ field: มันอ่านตาม `Types` ที่ประกาศแล้วใส่ `table.insert` — ถ้าไบต์ขาดจะ `break` ทั้ง packet (`:1024-1026`)

### Dynamic table (`Type.Table`) — serializeBatch / writeDynamicTable

กติกาที่ต้องรู้ก่อนส่ง payload ใด ๆ (`scripts/ReplicatedStorage/0434_RemoteAsync.luau:117-612`):

1. **key คงชนิดเดิมไว้ได้** — string → tag `1`, number → tag `2` (f32) หรือ tag `5` (f64 ถ้า f32 เก็บไม่พอดี), boolean → tag `3`, Instance → tag `4`; **เฉพาะ key ชนิดอื่น** (เช่น table) ที่ถูก `tostring(key)` แล้วเขียนเป็น tag `1` (`:126-240`) → `{[1]=x}` ยังเป็น key เลข `1` แต่ `{[{a=1}]=x}` จะกลายเป็น key string `"table: 0x..."`
2. **จำนวน key ถูกเขียนเป็น `u16` นำหน้า** (`:607-611`) จึงจำกัดที่ 65535 คู่
3. **ค่าที่เป็น number จะถูกย่อเป็น f32 ถ้า represent ได้พอดี** ไม่งั้นเก็บเป็น f64 (tag `23`) (`:148-153`, `429-436`) → เลขอย่าง `0.1` หรือ timestamp ใหญ่ ๆ จะกลายเป็น f64; ค่าที่เป็นจำนวนเต็มใหญ่เกิน 2^24 จะเพี้ยนถ้าไปเข้า f32
4. **ค่า Instance ต้องเป็น descendant ของ `game`** ไม่งั้นเขียน `0` = `nil` (`:214-224`)
5. **ซ้อนได้ลึกสุด 8 ชั้น** — `if p9 > 8 then return p7 end` (`:119-121`) และ **จุดนี้ไม่เขียน header ของตาราง** → packet ที่ซ้อนเกิน 8 ชั้นจะทำให้ไบต์ที่เหลือของ batch เพี้ยน (ช่องอื่นใน frame เดียวกันหายไปด้วย) **ห้ามซ้อนตารางเกิน 8 ชั้น**
6. รองรับ `Vector3/CFrame/Vector2/Color3/UDim2/UDim/BrickColor/NumberRange` (`:302-427`) — `MouseHit` จึงเดินทางเป็น Vector3 12 ไบต์ (f32 3 ตัว) ≤ ความละเอียด ~0.001 ที่พิกัดหลักหมื่น

### Payload ตัวอย่างจากเกม (คัดลอก shape ตรง ๆ)

```lua
-- SwordCast (scripts/Players/0525_SwordController.luau:104-111)
{ Fruit = Tool.Name, Skill = "Z", MouseHit = getAimPosition() }

-- FruitCast (scripts/Players/0470_FruitController.luau:108-115)
{ Fruit = Tool.Name, Skill = p1, MouseHit = getAimPosition() }

-- MeleeCast (scripts/Players/0670_SkillPanel.luau:609-613)
{ Melee = t5.tool.Name, Skill = p12, MouseHit = v37() }

-- Combat (scripts/nil/0748_LocalScript.luau:195)
"BlackLeg"
```

### สิ่งที่ client ต้องใส่เพื่อให้ "ดู legitimate" (สรุปเป็น checklist)

1. **`Fruit`/`Melee` = `Tool.Name` ของ tool ที่ถืออยู่จริง** — เกมใช้ชื่อนี้เป็น key ไปหา skill table ฝั่ง server (ทุก sender ส่ง `Tool.Name`/`Parent.Name` ไม่มีใคร hardcode ชื่อ) (`0525_SwordController.luau:105`, `0748_LocalScript.luau:97`)
2. **`Skill` = 1 ตัวอักษร `Z/X/C/V/E/F`** ตามที่ UI/tool ผูกไว้ (`0525_SwordController.luau:12-19`, `0470_FruitController.luau:12-19`)
3. **`MouseHit` = Vector3 ที่ผ่าน raycast จากกล้อง** (ไม่ใช่ตำแหน่งเป้าเฉย ๆ) — โค้ดเดิม raycast 6 ครั้งกรอง character/Visual/CanCollide (`0525_SwordController.luau:42-62`) ถ้าส่งจุดที่ทะลุกำแพงหรืออยู่ไกลผิดปกติ จะต่างจากที่เกมส่งทุกครั้ง
4. **ถือ tool นั้นจริงและ tool อยู่ใต้ Character** — `SkillPanel` เช็ก `t5.tool.Parent == Character` ก่อนส่ง (`0670_SkillPanel.luau:588`)
5. **`SpeedCap ~= 0` และ `not IsOnBoat`** — ทั้งสอง controller เช็กก่อนส่ง (`0525_SwordController.luau:98`, `0470_FruitController.luau:94`)
6. **CD ต้องหมดจริง** — client อ่าน `LocalPlayer:GetAttribute("CD_" .. Tool .. "_" .. Skill)` เทียบ `workspace:GetServerTimeNow()` (`0053_SkillAimClient.luau:116-118`); attribute นี้ถูก replicate จาก server (มี 218 แถว `CD_` ในดัมป์, `attributes.tsv:17016`)
7. **ถ้าเป็น hold/track skill ต้องส่ง `AimUpdate { P = Vector3 }` ต่อเนื่อง ~15/s** ไม่งั้นทิศทางที่ server ใช้จะไม่ตรง (`0072_SkillAim.luau:104`, `0053_SkillAimClient.luau:83`)
8. **`PvP` ต้องเปิดถึงจะตีผู้เล่นคนอื่นได้** — `PvPRules.CanFight` บังคับ `Player:GetAttribute("PvP") == true` ทั้งสองฝ่าย (`0052_PvPRules.luau:202`)

### หลักฐานฝั่ง server ที่สะท้อนมาทาง client (Q4)

| หลักฐานในโค้ด client | บอกอะไรเกี่ยวกับ server | อ้างอิง |
|---|---|---|
| `CD_<Tool>_<Skill>` เป็น attribute บน Player ที่ทุกคนเห็น (ค่าคือ Unix-time ของ "หมด CD") | server เป็นเจ้าของ CD และเขียนค่ากลับมา; client แค่อ่าน | `attributes.tsv:17016`, `0053_SkillAimClient.luau:116` |
| `PvPRules.CanFight` เรียก `Ally.AreAllies`, เช็ก `CrewId`, `InTournament`, `PvP`, safe zone, `InCombat` | ดาเมจผู้เล่นถูกตัดสินฝั่ง server ด้วยกฎเดียวกัน (โมดูลนี้ require `ServerScriptService`) | `0052_PvPRules.luau:6`, `175-242` |
| `HitboxModule.isValidTarget` → `PvPRules.CanFight` และ `Humanoid.Health > 0` | hitbox/การเลือกเป้าเป็นเรื่องฝั่ง server | `0051_HitboxModule.luau:10-34` |
| `SpeedCap == 0` = ถูก freeze, `Stunned`/`Stun` = ห้าม dash/geppo | server คุมสถานะด้วย attribute แล้ว client แค่ทำตาม | `0488_Movement.luau:1757`, `2220`, `0053_SkillAimClient.luau:100` |
| `PvPToggle` ถูกบล็อกเมื่อ `PvPLocked` หรือ `InCombat` | stance เป็นของ server (`PvP`, `PvPLocked`, `PvPForced`) | `0664_LocalScript.luau:1057-1071` |
| `Soru` ส่ง `{From, To}` โดย `To` ถูก clamp ≤ 26 studs และตัดด้วย raycast/spherecast | server น่าจะเช็กระยะกระโดด (ไม่มีหลักฐานตรง) | `0520_SoruClient.luau:113-129`, `169-180` |
| `RequiredStat` ใน config ของ Fruit/Melee/Sword + `Req_<id>` ใน UI | มี level/stat gate ต่ออาวุธ (client ใช้แค่โชว์) | `0060_Fruit.luau:9`, `0068_Melee.luau:9`, `0474_FruitPreviewClient.luau:1362` |
| `InFairZone` ปิด backpack/Run/Dash และ gate ใน `Networks` | fair zone = พื้นที่ห้ามต่อสู้ (server บังคับ) | `0466_FairZoneClient.luau:31-54`, `0297_Networks.luau:383` |

**แต่ทั้งหมดนี้เป็นเพียงเงา** — ไม่มีสคริปต์ server ในดัมป์ จึงยืนยันไม่ได้ว่า server เช็กอะไรอีก (ระยะ, line-of-sight, ความเร็ว, tool จริง) **ไม่มีหลักฐาน (server scripts ไม่มีในดัมป์)**

## Rejection modes & how to detect them

### Rate limit + sequence (Q3) — ตัวเลขจริง

```lua
local function checkRateLimit(p24) -- line: 1197
    local elapsed = os.clock()
    local v136 = t8[p24]
    if v136 then
        if elapsed - v136.lastReset >= 1 then
            v136.count = 1
            v136.lastReset = elapsed
            return true
        end
        v136.count += 1
        return not (v136.count > 100)
    end
    t8[p24] = { count = 1, lastReset = elapsed }
    return true
end
```

(`scripts/ReplicatedStorage/0434_RemoteAsync.luau:1076-1100`; ถูกเรียกที่ `:1230`)

- **หน้าต่าง 1 วินาที, เพดาน 100 ครั้ง, ต่อผู้เล่น 1 คน** (`t8` keyed ด้วย Player และถูกล้างตอน `PlayerRemoving` `:1144-1150`)
- **"1 ครั้ง" = 1 batch = 1 ครั้งที่ยิง `RemoteAsync_Central:FireServer`** ไม่ใช่จำนวน channel/message ข้างใน เพราะทั้ง batch ถูก deserialize ในลูปเดียว (`:1228-1252`)
- **เกินแล้วเกิดอะไร**: `checkRateLimit` คืน `false` → `if ... or not checkRateLimit(p32) then return end` → **ทิ้งทั้ง packet เงียบ ๆ** ไม่มี warn, ไม่มี kick, client ไม่รู้ตัว (`:1230-1232`)
- ระหว่างที่ยังไม่เกิน: ถ้า `elapsed - lastReset < 1` จะนับเพิ่ม; พอครบ 1 วินาทีจะ reset เป็น 1 (ไม่ใช่ 0) → ใช้งานได้จริง ~100 ครั้ง/window
- ทางปฏิบัติ: `Networks.Send` ถูก flush ที่ `PreSimulation` 1 ครั้ง/frame (`:1152-1153`) → ที่ 60 fps ใช้ได้สบาย; จะชนเพดานก็ต่อเมื่อมีคนสั่ง flush เองถี่กว่านั้น หรือ fps สูงมาก + ส่งทุกเฟรม

**Sequence / anti-replay** (`scripts/ReplicatedStorage/0434_RemoteAsync.luau:924-935`):

```lua
local v108 = buffer.readu32(p18, 0)
if v1 and p21 then
    local v109 = t9[p21] or 0
    if v108 <= v109 and v109 - v108 < 2E+09 then
        return false
    end
    t9[p21] = v108
    applyMask(p18, 4, v107 - 4, v108)
end
```

- เลข seq อยู่ 4 ไบต์แรก, ฝั่ง client เพิ่มเองทุก batch (`:800-809`)
- **seq ต้องมากกว่าค่าล่าสุดที่ server เห็นจากผู้เล่นคนนั้น** ไม่งั้นทั้ง packet ถูกทิ้ง (`return false` → ไม่มี warn ด้วยซ้ำ เพราะ `deserializeBatch` คืน false เฉย ๆ)
- seq ยังเป็น **กุญแจ XOR mask** ของไบต์ที่เหลือ (`:905-907`, `84-102`) → ถ้าเขียน buffer เองต้อง mask ให้ตรงกับ seq ที่เขียน
- สรุปเชิงปฏิบัติ: **ใช้ `Networks.Send` ของเกมเท่านั้น** (มันถือ `n1` ให้) การยิง `RemoteAsync_Central:FireServer` เองด้วย buffer ปลอมจะมีโอกาสตกเพราะ seq ถอยหลัง หรือ mask ผิด → server ทิ้งเงียบ

### อาการที่ client เห็นเมื่อ server ไม่รับ (Q6)

| อาการ | ทำไม | ตรวจอย่างไร |
|---|---|---|
| VFX/แอนิเมชันสกิลของตัวเองไม่เล่น | VFX ทุกช่องมาจาก server broadcast (`PlaySwordVFX`/`PlayFruitVFX`/`PlayMeleeVFX`) และ `Broadcast` ส่งให้ caster เองด้วย (`v22 == v10` → `SendTo`) | `0454_ClientVfx.luau:106-129`, `0297_Networks.luau:239-246` |
| `CD_<Tool>_<Skill>` ไม่ขยับ | server เป็นคนเขียน CD กลับมา; ถ้า cast ถูกทิ้งจะไม่มีค่าใหม่ | `0053_SkillAimClient.luau:116`, `attributes.tsv:17016` |
| HP เป้าไม่ลด | ดาเมจเป็นเรื่อง server (`HitboxModule` + `PvPRules` อยู่ฝั่ง server) | `0051_HitboxModule.luau:219-230`, `0052_PvPRules.luau:6` |
| ไม่มีข้อความ error/notice | ไม่มีช่อง feedback สำหรับ "cast ถูกปฏิเสธ" — ช่อง `Notify` ใช้เรื่องอื่น (`0496_Notify.luau:10`) | `0298_NetworksTemplate.luau:25-27` |
| เงียบทั้งที่ packet ออกไปแล้ว | gate `return` ก่อนถึง handler (`0297_Networks.luau:379-381`, `540-545`) หรือ rate limit/seq drop (`0434_RemoteAsync.luau:1230`, `929`) | — |
| `Damage` ขึ้นเฉพาะ boss | handler `Damage` เช็ก `p5.Boss == true` เท่านั้น; ดาเมจ player/NPC ไม่มีตัวเลขลอย | `0649_LocalScript.luau:80-83` |

**หลักการวินิจฉัย**: แยก 3 ชั้นให้ออกก่อนสรุปว่า "server ปฏิเสธ"

1. **ชั้น transport** — packet ออกไปหรือยัง? (นับ `Networks.Send`/flush, ดู seq, ดู rate)
2. **ชั้น gate** — ผู้เล่นอยู่บนเรือ? `YukiFlying`? `InFairZone`? (อ่าน attribute ตรง ๆ)
3. **ชั้น handler** — ถึง handler แล้วแต่เงื่อนไขเกมไม่ผ่าน (CD, stat, ระยะ, tool) → ไม่มีทางเห็นจาก client

### Instrumentation ที่แนะนำ (ไม่ต้องแตะ server)

1. **ห่อ `Networks.Send`** เพื่อ log `(channel, payload, os.clock())` และนับ packet/วินาที — ต้องห่อที่ตัวโมดูล ไม่ใช่ `Networks.Connect` (ดูข้อ 3)
2. **อ่าน `CD_` ก่อน/หลังยิง 0.3-0.5 วินาที**: `local a = LP:GetAttribute("CD_"..tool.."_"..skill)`; ถ้าเท่าเดิม = ไม่ถูกนับ (หรือสกิลนั้นไม่มี CD) — ใช้ `workspace:GetServerTimeNow()` เทียบค่า (ค่าในดัมป์เป็น Unix-time ~1.796e9, `attributes.tsv:17016`)
3. **ดักช่อง VFX แบบไม่ทำ handler เดิมพัง**: `Networks.Connect(name, fn)` เขียนทับ handler เดิมเพราะ `t5[p30] = p31` มีได้ตัวเดียวต่อชื่อ (`0297_Networks.luau:1222-1225`) → ถ้าจะดัก `PlaySwordVFX` ต้องเก็บ handler เดิมไว้เรียกต่อ หรือ hook ตัว `Networks.Connect` ไม่ใช่เรียกซ้ำ
4. **วัด HP เป้า** ด้วย `Humanoid.Health` ก่อน/หลัง (δ > 0 = server รับ) และแยกกรณี "โดนแต่ดาเมจ 0" ออกจาก "ไม่โดนเลย"
5. **ตรวจจับ fair zone/boat/flying ก่อนยิงทุกครั้ง**: `LP:GetAttribute("InFairZone")`, `LP.Character:GetAttribute("YukiFlying")`, `Networks.IsOnBoat(LP)` (`0297_Networks.luau:572-575`, `0001_BoatNav.luau:216-244`)
6. **ดู traffic จริง** ด้วย remotespy (outbound `RemoteAsync_Central` + `RemoteAsync_Unreliable`) เพื่อยืนยันว่า batch รวมกี่ channel และ seq เดินถูก
7. **ทดลองแบบ controlled**: ยิงช่องเดียวกัน 2 ครั้งห่าง 50 ms แล้วดูว่าครั้งที่สองต่างจากครั้งแรกอย่างไร (ถ้าต่าง = มี rate/CD ฝั่ง server; ถ้าเหมือน = ผ่าน gate หมดและปัญหาอยู่ที่ handler/damage)

### ข้อจำกัดของหลักฐานชุดนี้

- ไม่มี `ServerScriptService` ในดัมป์เลย (0 แถวใน `_MANIFEST.tsv`) → **handler ของ `SwordCast`/`FruitCast`/`MeleeCast`/`Combat`/`Skill` ไม่มีในมือ**; สิ่งที่รู้คือ gate + transport + รูปร่าง payload ที่ client ส่ง
- ตัวเลข rate limit/seq/mask เป็นของ `RemoteAsync` เวอร์ชันที่ดัมป์มา (2026-12-06) — ถ้าเกมอัปเดต ต้องดัมป์ใหม่ก่อนเชื่อ
- การอ่าน gate `InFairZone` เป็นการตีความ control flow ที่ decompile ซ้อน (ตัวแปร reuse) — confidence กลาง ต้องยืนยันด้วยการทดลองตาม §ข้างบน
- ไม่มีหลักฐานว่า server ตรวจ `MouseHit` (ระยะ/line-of-sight) หรือตรวจว่า tool ที่อ้างถึงมีจริง — **ไม่มีหลักฐาน (server scripts ไม่มีในดัมป์)** แต่ถ้าจะทำให้ "ดู legit" ควรทำให้ตรงกับที่เกมส่งทุกครั้งตาม checklist ใน §4
