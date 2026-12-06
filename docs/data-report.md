# ข้อมูลเกมจากดัมป์ — gluesea-client

> ทุกบรรทัดมาจากดัมป์จริง ระบุที่มา+เวลาไว้ ยังไม่มีอะไรเดา
> Place: **120105249098353** (`meta.json` gameName = `Ugc`) — ผู้ใช้เรียกเกมนี้ว่า "Glue sea 4.9" (ยืนยันชื่ออีกครั้ง)

## ที่มา

| ชุดข้อมูล | เวลา | ที่อยู่ |
|---|---|---|
| explorer dump (core) 72,221 nodes / 425,403 prop rows / 56 remotes | 2026-12-06 19:15:06–19:17:52 | `data/explorer/run_20261206_191506/` (INDEX.md / ATTRIBUTES.md / VALUES.md จาก build_dataset.py) |
| remotespy script scan v1.4.2 (35 matches) | 2026-12-06 | `data/remotespy/script-scan_2026-12-06.md` |
| solara-dumper scripts (893 scripts) | 2026-12-06 19:14:39 → กำลังรัน | `<workspace>/solara_dump/run_20261206_191439/` |

## 1. ภาพรวมเกม

One Piece-style survival/RPG: เกาะหลายโซน, มอนสเตอร์มีเลเวล, ผลไม้ปีศาจ (Devil Fruit), ฮาคิ (Haki),
ดาบ/มีส, เรือ (Boat), ม้า, ภารกิจ NPC, raid, world boss, trade/crew, tournament

| ระบบ | หลักฐาน |
|---|---|
| Devil Fruit + Haki + Race + SwordSkill | `ReplicatedStorage/Config/{DevilFruit,Fruit,FruitGacha,Sword,Melee,HakiUpgrade,Races,RaceV2}.lua`, `ReplicatedStorage/{FruitSkillInfo,MeleeSkillInfo,SwordSkillInfo}` |
| UI เกม 37 จอ | `StarterGui` (Hud, Shop, Trade, FruitSpin, HakiCraft, ServerList, …) |
| แผนที่ 16 island group | `Workspace/Map/Islands/{Colosseum,Dessert Islands,...,Zombies island}`, `Workspace/Map/Starter Islands` (43) |

## 2. สิ่งที่ client เกาะได้ (path จริง)

| เป้าหมาย | path / วิธี | ที่มา |
|---|---|---|
| ผู้เล่น + เลเวล | `Players/<name>` + attribute `Level` (number, เช่น 4033) | attributes.tsv |
| ค่า Bounty | `Players/<name>/leaderstats/Bounty` (IntValue) | structure.tsv |
| ตัวละคร | `Workspace/<PlayerName>` (Model) → `Humanoid`, `Health`, `MaxEnergy`, `RaceCosmetic` | structure.tsv |
| ผลไม้ที่ถือ | attribute `IsFruit` บน part ของผลไม้ในตัวละคร (`Workspace/<name>/Goro`) | attributes.tsv |
| การต่อสู้ล่าสุด | attribute `LastAttackTime`, `LastAttackerId` บน `Humanoid` | attributes.tsv |
| มอนสเตอร์ | `Workspace/Map/Monsters/<Name> [ Lv N ]` (198 models) + `Workspace/Map/MonSpawn` (45 species) — `Humanoid.Health/MaxHealth` (Athena 69,300) | structure.tsv + props/Workspace.p00*.tsv |
| มอนหลับ/ตื่น | attribute `AISleep` (bool, 124) | attributes.tsv |
| ผลไม้เกิดบนแมพ | `Workspace/Map/SpawnedFruits` (child ชื่อ `<Fruit> Fruit`), `FruitSpawns` (25 จุด) | structure.tsv + `FruitRadarClient.luau` |
| เกาะ / จุดเกิด | `Workspace/Map/Islands/*`, `SpawnPoint` (17), `Config.MapPoints` | structure.tsv + Config |
| เรือ | tag `BoatVehicle` (2), `Workspace/Map/Boards/*`, `BoatExit` remote | structure.tsv + tags |
| NPC / quest / boss | `Map/QuestNpc` (29), `Map/WorldNpc` (17), `Map/BossIsland`, `WorldBoss` | structure.tsv |
| ระยะเมตรในเกม | `studs / 3.5` (สูตรเดียวกับ FruitRadarClient) | `FruitRadarClient.luau` |

## 3. เครือข่าย — จุดสำคัญที่สุด

**56 remote แต่เกมเพลย์ไม่ได้ยิงตรง** เกมใช้ packet bus ของตัวเอง:

```
ReplicatedStorage/Networks.lua          -- wrapper: Networks:Send(channel, ...) / Broadcast
ReplicatedStorage/NetworksTemplate.lua  -- รายการ channel ทั้งหมด (~120)
ReplicatedStorage/RemoteAsync.lua       -- binary serializer (buffer + XOR mask, channel id = FNV hash)
ReplicatedStorage/RemoteAsync_Central   -- RemoteEvent (packet รวม)
ReplicatedStorage/RemoteAsync_Unreliable-- UnreliableRemoteEvent (Swim/Shake/MonsterFx)
ReplicatedStorage/RemoteEvents/Replica* -- 12 remote = Replica state sync (ข้อมูลผู้เล่น/state)
```

- client → server: `Networks:Send("ChannelName", payload)` → `RemoteAsync_Central:FireServer(buffer, refs)`
- server → client: `Networks:Connect("ChannelName", fn)` (decode ให้แล้ว)
- rate limit ฝั่ง server: **100 packets / วินาที / ผู้เล่น** (`checkRateLimit`)
- channel ที่เกี่ยวกับเกมเพลย์ (จาก `NetworksTemplate.luau`):
  `Loaded, SwordCast, MeleeCast, FruitCast, Skill, Combat, Damage, Collect, UseFruitTool, PickFruit,
  ManageFruit, Upgrade, GetStats, LoadStats, Reset, Haki, HakiEquip, PvPToggle, SettingsUpdate,
  Boat, BoatSpawn, Swim/SwimCore, MovementAction, FlightControl, AimUpdate, TradeEvent, Ally,
  CanShoot*/Dart*/BalloonShoot*/DunkShoot*, VfxSpawn/VfxRelay/VfxRemove, LoadQuest, Pyramid, StoneQuest, DarkGate`

**การโจมตี (ตัวอย่างจริงจาก `SwordController.luau`)**

```lua
local Networks = require(ReplicatedStorage.Networks)
Networks.Send("SwordCast", { Fruit = Tool.Name, Skill = "Z"|"X"|"C"|"V"|"E"|"F", MouseHit = Vector3 })
```

- client cooldown 0.2 s, ถูกบล็อกเมื่อ `Networks.IsOnBoat(LocalPlayer)` หรือ `Character:GetAttribute("SpeedCap") == 0`
- ต้องถือ Tool ที่ `:GetAttribute("IsSword") == true`

> สรุป: **ไม่ต้อง reverse binary protocol** — เรียกผ่าน `Networks:Send` ของเกมเองได้เลย
> (server ยังตรวจของจริง: ระยะ, คูลดาวน์, สิทธิ์ — client ช่วยแค่ยิงถี่/เล็งแม่น)

## 4. Replica (state ของผู้เล่น)

`ReplicaClient.luau` = ระบบ replicate state (bind/create/set/write/table*) — ค่า player data (เงิน, ผลไม้, ฮาคิ ฯลฯ)
ไม่โผล่ใน DataModel ให้อ่านตรง ๆ ต้องอ่านผ่าน `ReplicaClient` (client-side store) ไม่ใช่ `Players/<name>`

## 5. ที่ยังขาด / ต้องยืนยัน

1. **ยืนยัน PlaceId 120105249098353 = เกม "Glue sea 4.9"** (`meta.json` เขียน gameName ว่า `Ugc`)
2. solara scripts ยังรันไม่จบ (650/893 ตอนเขียน) — ต้องได้ครบเพื่ออ่าน `Config.Sword/Melee/Fruit`, `SkillAimClient`, `ReplicaClient`, `Load.luau` (handshake)
3. attribute/prop ของ Replica store (ถ้าต้องการแสดงเงิน/ผลไม้ของผู้เล่นอื่น) ต้องอ่านจาก ReplicaClient runtime ไม่ใช่ดัมป์
