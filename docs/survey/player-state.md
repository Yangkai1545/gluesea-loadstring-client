# Player / state surfaces — capability survey

ขอบเขต: สถานะผู้เล่นและ character ที่ client อ่านได้จาก explorer dump `run_20261206_191506` (13 ผู้เล่นในเซิร์ฟเวอร์) + script dump `run_20261206_191439` ครอบ `Players/`, `Workspace/<player>`, `ReplicaClient/Server`, `Cmdr`, `ServerListClient` — read-only ทั้งหมด

## สรุป

- ดัมป์จับผู้เล่น 13 คน; Player attributes มี 168 ชื่อไม่ซ้ำ และ **75 ตัวมีครบทั้ง 13 คน** → เป็นค่าที่ server replicate มา (อ่านได้ทุกคน) ที่เหลือ 46 ตัวมีคนเดียว = ค่าชั่วคราว/เฉพาะคน (`attributes.tsv` path `Players/<name>`)
- สถานะผู้เล่นที่อ่านได้ทุกคนแบบตรงไปตรงมา: `Level`, `Rebirth`, `Race`, `Bounty`, `THB` (เงินเติม), `Candy`/`CandyToken`, `PoliceToken`, `SandToken`, `SnowToken`, `PityFruit`/`PityHaki`/`PityRace`+`PityTier*`, `LG_Level`/`LG_Dragon`/`LG_SeaBeast`/`LG_FullHaki`, `BusoLevel`/`KenLevel`/`ConquerorMastery`, `HasConqueror`, `InCombat`/`InSafeZone`/`PvP`/`PvPLocked`, `QuestGiverPos` (Vector3), และ `Setting_*` 20 กว่าตัว; `InFairZone` มีเฉพาะคนที่อยู่ในโซนfair (ในดัมป์ 1/13)
- **`THB` คือเงินเติม (พรีเมียม) ของผู้เล่นอื่นก็อ่านได้** เช่น dqwreui_y 7,585 / sasuw444 8,221 / 3REFVV 2,323 (`attributes.tsv:17098`)
- `leaderstats` มีแค่ `Bounty` (IntValue) 1 ตัวต่อคน (13/13) และซ้ำกับ Player attribute `Bounty` ค่าเดียวกันทุกคน (`values.tsv:2087`)
- Character model (`Workspace/<player>`) เก็บ attribute ฝั่งต่อสู้ที่ replicate ไว้เยอะ: `Defense`, `Strength`, `StrengthDamage`, `Sword`, `SwordDamage`, `FruitDamage`, `DevilFruit`, `BusoDefense`/`BusoHealthBonus`/`BusoMultiplier`, `HakiActive`/`HakiColor`, `KenActive`/`KenDodges`/`KenMaxDodges`, `FlightId`/`ServerFlightUntil`/`Geppo`, `StunUntil`/`StunImmuneUntil`/`KnockbackUntil`, `Race`, `InSeaWater` (รวม 36 ชื่อ attribute จาก 14 model ใต้ Workspace = character ผู้เล่น + `cxbzy_devth` + เรือ 2; `attributes.tsv:6-17`)
- Character values: `Humanoid.Health/MaxHealth` (เช่น dqwreui_y 57,657.6), `MaxEnergy` IntValue = เพดาน dash/stamina (`values.tsv:24`; `0488_Movement.luau:1189`)
- **Backpack ของผู้เล่นทุกคน replicate** — 594 attribute rows ใต้ `Players/*/Backpack/*` พร้อม `IsFruit`, `FruitName`, `RawFruit`, `IsSword`, `StorageCategory` (`Combat`/`Sword`), `StorageItemName`, `StarterItem` → รู้ว่าศัตรูถือผลไม้อะไร/ดาบอะไร
- Attribute ชั่วคราวที่ client ใช้ตัดสินพฤติกรรม (อาจเป็น nil): `SpeedCap` (0 = ล็อกการเคลื่อนที่), `YukiFlying` (บินผลไม้ Yuki), `Stunned`/`Stun`, `InCanShoot`, `MobilityMult`, `FruitRadar` (สิทธิ์ radar), `IsFruit`/`RawFruit` บน Tool ที่ถือ (`0470_FruitController.luau:73,89,94`; `0297_Networks.luau:83-84,542`; `0488_Movement.luau:287-329`)
- Replica store: token เดียวที่ client ใช้คือ **`PlayerData`** = `{ UserID, Lv, Exp, RequireExp, Cash }` (`0490_Value.luau:172-221,252`) — เงินสด `Cash` จึงอ่านได้ (อย่างน้อยของผู้เล่นตัวเอง) ผ่าน `ReplicaClient.OnNew("PlayerData")` + `RequestData()`
- Cmdr: 11 command (`cargo, clear, event, give, givefruit, reset, seaambush, seabeast, set, spectate, tournament`); ทุกตัว `Group = "DefaultAdmin"` ยกเว้น `clear` (`DefaultUtil`) และ **รันฝั่ง server เท่านั้น** ผ่าน `CmdrFunction:InvokeServer` (`0381_Dispatcher.luau:105`) → client เรียกเองไม่ผ่าน permission ไม่ได้
- ServerList: `GetServers:InvokeServer()` คืน `{ Servers = { [jobId] = {JobId, Players, MaxPlayers, Region, Uptime, Current} }, Radar, RadarPassId }`; `JoinServer:InvokeServer(jobId)` คืน `ok, message`; มี `JoinFailed` event + refresh ทุก 15 วิ (`0663_ServerListClient.luau:9-11,653,839,945,1104-1125,1298,1312`) → **server hop ทำได้จริงด้วย remote ของเกมเอง**
- อ่านอย่างเดียว ไม่มีการเขียน repo/ยิง remote

## สิ่งที่อ่าน

| source | rows/lines | what |
| :--- | ---: | :--- |
| `data/explorer/run_20261206_191506/attributes.tsv` (filter `Players/`) | 13 players × 76–104 attrs = 1,165 แถว | Player attributes ทั้งหมด (เศรษฐกิจ, progression, haki, สถานะ, settings) |
| `…/attributes.tsv` (filter `Workspace/<player>`) | 14 models × 36 ชื่อ | character attributes (combat stats, haki, flight, CC) |
| `…/attributes.tsv` (filter `Players/*/Backpack/*`) | 594 | metadata ไอเทมในกระเป๋า (IsFruit/FruitName/IsSword/StorageCategory) |
| `…/values.tsv` | 13 + 11 | `leaderstats/Bounty` IntValue, `Workspace/<player>/MaxEnergy` IntValue |
| `…/props/Players.p001.tsv` | 46,762 | PlayerGui/PlayerScripts/Backpack properties, Humanoid Health/MaxHealth |
| `…/structure.tsv` | 10,933 nodes ใต้ Players | โครง Player → leaderstats/Backpack/PlayerGui |
| `scripts/ReplicatedStorage/0435_ReplicaClient.luau` | 888 | API ฝั่ง client ของ replica store |
| `scripts/ReplicatedStorage/0436_ReplicaServer.luau` | ~900 | ฝั่ง server: `New{Token,Tags,Data,WriteLib}`, snapshot handler, rate limit 120 |
| `scripts/Players/0490_Value.luau` | 263 | ผู้ใช้ replica `PlayerData` รายเดียว (HUD เงิน/เลเวล) |
| `scripts/ReplicatedStorage/0002_CmdrClient.luau`, `0381_Dispatcher.luau` | 118 / ~350 | Cmdr client: F2, remotes, ส่ง command ไป server |
| `scripts/ReplicatedStorage/00xx_*.luau` (Commands 11 + Types 28) | 39 modules | รายชื่อ command + enum ของ argument |
| `scripts/Players/0663_ServerListClient.luau` | 1,340 | GetServers/JoinServer payload + UI + refresh loop |

## Capabilities

| สิ่งที่ทำได้ | path/API | หลักฐาน (file:line หรือ TSV path) | read/write | ความเสี่ยง |
| :--- | :--- | :--- | :--- | :--- |
| อ่านเลเวล/rebirth/race ของทุกคน | `player:GetAttribute("Level"/"Rebirth"/"Race")` | `attributes.tsv:17051` (Level 4033), `:17068` (Rebirth), `:17067` (Race) | read | ต่ำ |
| อ่านเงินเติม/token ของทุกคน | `THB`, `Candy`, `CandyToken`, `PoliceToken`, `SandToken`, `SnowToken` | `attributes.tsv:17098` (THB 2323); ตาราง B1 | read | กลาง — ข้อมูลการเงินผู้อื่น (ไม่ควรเอาไปโชว์/public) |
| อ่าน Bounty ทั้งสองทาง | Player attr `Bounty` + `leaderstats.Bounty` (IntValue) | `values.tsv:2087`; ค่าตรงกันทั้ง 13 คน | read | ต่ำ |
| อ่านสถานะ PvP/โซนของทุกคน | `InCombat`, `InSafeZone`, `InFairZone`, `PvP`, `PvPLocked`, `PvPGraceUntil` | `attributes.tsv:17043`; setter `0052_PvPRules.luau:160-161,169` | read | ต่ำ |
| รู้ว่าใครถือผลไม้อะไร (จากกระเป๋า) | `Players/<name>/Backpack/<Tool>:GetAttribute("FruitName"/"IsFruit"/"RawFruit")` | `attributes.tsv:17109` (Yami IsFruit); ตาราง B1 | read | ต่ำ |
| รู้ว่าใครถือดาบ/สไตล์อะไร | `IsSword`, `StorageCategory`, `StorageItemName`, `SwordAddedAt` | `attributes.tsv:17602-17604` (Enma) | read | ต่ำ |
| อ่านสถิติต่อสู้ของทุกคน | character attrs `Defense`, `Strength`, `Sword`, `FruitDamage`, `BusoMultiplier` | `attributes.tsv:6-17` | read | ต่ำ |
| รู้สถานะ Haki สด | `HakiActive`, `HakiColor`, `KenActive`, `KenDodges`, `KenMaxDodges` | `attributes.tsv:11` (HakiActive true) | read | ต่ำ |
| รู้ว่ากำลังบิน/โดน stun | `FlightId`, `ServerFlightUntil`, `StunUntil`, `KnockbackUntil`, `InSeaWater` | `attributes.tsv:8,17` | read | ต่ำ |
| อ่าน HP ทุกคน (ทำ HP bar) | `Humanoid.Health` / `MaxHealth` | `props/Players.p001.tsv` (dqwreui_y 57,657.6) | read | ต่ำ |
| อ่าน dash/stamina สูงสุด | `Character.MaxEnergy` (IntValue) | `values.tsv:24` (39600); `0488_Movement.luau:1189` | read | ต่ำ |
| รู้ว่าเรา/เขาใช้สกิลได้ไหม | `Character:GetAttribute("SpeedCap")`, `"YukiFlying"`, `"Stunned"`, `"Stun"` | `0488_Movement.luau:287-300,329`; `0297_Networks.luau:83-84,542` | read | ต่ำ |
| รู้ว่าเราเข้า fair zone (ปิด backpack) | `InFairZone` (Player attr) | `0466_FairZoneClient.luau:28,52` | read | ต่ำ |
| อ่าน cooldown สกิลของตัวเอง | `LocalPlayer:GetAttribute("CD_<Fruit>_<Skill>")` (absolute time) | `0670_SkillPanel.luau:1870-1874`; `0053_SkillAimClient.luau:116` | read | ต่ำ — ของคนอื่นมีเฉพาะที่ server replicate มา |
| อ่านค่าตั้งของผู้เล่นอื่น | `Setting_*` (20+ ตัว) | `attributes.tsv` path `Players/<name>/Setting_*`; `0481_HideMarkersClient.luau:42` | read | ต่ำ |
| อ่านเงินสดของผู้เล่น (ตัวเอง) | `ReplicaClient.OnNew("PlayerData")` → `Data.Cash` | `0490_Value.luau:252`; `0435_ReplicaClient.luau:130-143` | read (+ `RequestData` เป็นการ "ขอ") | กลาง — เป็นการเรียก remote ของเกม |
| เดินดู replica ทั้งหมดที่มีในเครื่อง | `ReplicaClient.Test()` → `{TokenReplicas, Replicas, BindReplicas, BindInstances}` | `0435_ReplicaClient.luau:189-197` | read | ต่ำ (ฝั่ง client ล้วน) |
| ดูรายชื่อ Cmdr command + ค่า enum | โมดูลใต้ `ReplicatedStorage/CmdrClient/Commands` และ `/Types` | `0009_give.luau`, `0028_Currency.luau`, `0048_Weather.luau` | read | ต่ำ |
| เปิด Cmdr window (F2) | `CmdrClient` ActivationKeys = F2 | `0002_CmdrClient.luau:22-24` | write (เฉพาะ UI local) | ต่ำ |
| ดูรายชื่อเซิร์ฟเวอร์ + จำนวนคน + region | `GetServers:InvokeServer()` | `0663_ServerListClient.luau:1097,1122-1125,945` | read (remote call) | กลาง — เรียก RemoteFunction ถี่อาจโดน rate limit/ตรวจจับ |
| ย้ายเซิร์ฟเวอร์ (server hop) | `JoinServer:InvokeServer(jobId)` | `0663_ServerListClient.luau:653` | write (ย้ายตัวเอง) | สูง — ผิดกฎเกมถ้าใช้หนี combat/บอส |
| ใช้ AdminPanel channel | `Networks.Send("AdminPanel", {Action=...})` | `0443_AdminPanelClient.luau:709`; actions ที่ `:996,1002,1051,1105,1199` | write | **สูงมาก — ห้ามแตะ** ถ้าไม่ใช่แอดมิน |
| อ่าน PlayerGui ของตัวเอง (ทุก pane) | `Players.LocalPlayer.PlayerGui` | `structure.tsv` ใต้ `Players/BobbyTheTrave1er/PlayerGui` (69 ScreenGui) | read | ต่ำ |

## Feature candidates

| # | ฟีเจอร์ client | ต้องใช้ | หลักฐาน | ความมั่นใจ |
| ---: | :--- | :--- | :--- | :--- |
| 1 | **Player ESP + stat card** (Lv, Rebirth, Race, Bounty, HP, Haki) | Player attrs + Humanoid + character attrs | `attributes.tsv:17051,17067,17068,11`; `props/Players.p001.tsv` | สูง |
| 2 | **"ใครถือผลไม้อะไร" scanner** | `Backpack/<Tool>` + `FruitName`/`IsFruit` | `attributes.tsv:17109` | สูง |
| 3 | **Threat score จาก stats** (Defense/Strength/FruitDamage/BusoMultiplier) | character attrs | `attributes.tsv:6-17` | สูง |
| 4 | **Haki/Ken indicator** (ใครเปิด Buso/Ken อยู่) | `HakiActive`, `KenActive`, `KenDodges` | `attributes.tsv:11` | สูง |
| 5 | **Stun/flight tracker** | `StunUntil`, `KnockbackUntil`, `ServerFlightUntil`, `FlightId` | `attributes.tsv:8,17` | กลาง — บางค่ามีเฉพาะตอน active |
| 6 | **Safe-zone / combat-state HUD** | `InSafeZone`, `InFairZone`, `InCombat`, `PvP`, `PvPLocked` | `attributes.tsv:17043`; `0052_PvPRules.luau:142-172` | สูง |
| 7 | **Server browser + hop** | `GetServers` + `JoinServer` + `JoinFailed` | `0663_ServerListClient.luau:653,1097,1298` | สูง (แต่ความเสี่ยงสูง) |
| 8 | **Player wallet viewer** (เงิน/token ของตัวเอง, และถ้าต้องการของคนอื่นจาก attr) | replica `Cash` + `THB`/token attrs | `0490_Value.luau:252`; `attributes.tsv:17098` | กลาง — `Cash` ผู้อื่นยังไม่ยืนยัน |
| 9 | **Cooldown tracker ของตัวเอง** (สกิลพร้อมใช้เมื่อไร) | `CD_<Fruit>_<Skill>` | `0670_SkillPanel.luau:1870-1874` | สูง |
| 10 | **Cmdr helper / command palette** (แสดงคำสั่งที่เกมรองรับ + enum) | โมดูล Commands/Types | `0009_give.luau`, `0028_Currency.luau` | สูง — แต่ execute ไม่ได้ถ้าไม่ใช่แอดมิน |
| 11 | **Inventory value estimator** | Backpack tools + `StorageCategory` + Config ราคา | `attributes.tsv:17602-17604` | กลาง — ต้องมีตารางราคาจาก agent-2 (Config) |

## Unknowns

- **ไม่ยืนยันว่า `PlayerData` ของผู้เล่นอื่นถูกส่งมาถึง client หรือไม่**: client กรองด้วย `p20.Data.UserID == LocalPlayer.UserId` (`0490_Value.luau:254`) ซึ่งบ่งชี้ว่าอาจมีมากกว่า 1 replica แต่ฝั่ง server ที่สร้าง replica (`t17.New`) อยู่ใน script ที่ไม่ถูก replicate จึงยืนยันไม่ได้ — ต้องทดสอบสดด้วย `ReplicaClient.Test().Replicas`
- **ไม่รู้ว่า `Cash` ของผู้เล่นอื่นอ่านได้หรือไม่** (เหตุผลเดียวกับข้างบน); `THB`/token อ่านได้แน่เพราะเป็น attribute ที่ replicate
- **ไม่รู้ว่า `CD_*` ถูกเซ็ตโดย server หรือ client**: ดัมป์เห็น `CD_*` บนผู้เล่นอื่น (3REFVV) ซึ่ง client ตั้งเองไม่ได้ → น่าจะ server-set; แต่มีเพียงคนเดียวในดัมป์ จึงสรุปเป็นกฎไม่ได้
- **ไม่รู้ว่าทำไม `InFairZone` มีคนเดียว**: น่าจะเซ็ตเฉพาะตอนอยู่ในโซน (transient) — ต้องอ่านด้วย `== true` และอย่าถือว่า nil = false เสมอ
- **`SpeedCap`, `YukiFlying`, `Stunned`, `Stun`, `InCanShoot`, `MobilityMult` ไม่ปรากฏในดัมป์เลย** (0 rows) → เป็น attribute ที่เกิดเฉพาะตอน active; ไม่รู้ช่วงเวลา/ค่าเริ่มต้น
- **ไม่รู้ว่า `CurrentSpawn` (string ว่าง) เก็บอะไร** — ว่างทั้ง 13 คน; `SavedButtonPositions` = "[]" ว่าง
- **ไม่รู้ว่า `FriendsBoard` (JSON string) ใช้ทำอะไร** — มี `[{"Name":..,"Candy":..,"UserId":..,"Rank":..}]`; น่าจะเป็น leaderboard เพื่อน
- **ไม่รู้ว่า quest progress อยู่ที่ไหน**: Player attrs ไม่มี quest log; `HasQuest` เป็น attribute บน GUI ของ client (`0651_IslandQuestClient.luau:37`) ไม่ใช่ตัว progress → progress น่าจะอยู่ใน PlayerData replica หรือ server-only
- **ไม่รู้ว่า Cmdr permission group ของผู้เล่นทั่วไปคืออะไร**: โมดูล command ระบุ `Group="DefaultAdmin"` แต่ mapping group→user อยู่ฝั่ง server (ไม่ในดัมป์)
- **ไม่รู้ payload ที่ server ยอมรับของ `AdminPanel`** — client ส่ง `{Action, Target, ...}` หลายแบบ; server validation ไม่ปรากฏในดัมป์
- **ไม่รู้ว่า `GetServers` มี rate limit ฝั่ง server เท่าไร** (client refresh ทุก 15 วิเมื่อเปิด UI — `0663_ServerListClient.luau:1312`)
- **ไม่รู้ว่า `RadarPassId` คือ pass อะไร** และ `Radar=true` หมายถึงเซิร์ฟเวอร์นั้นมีผลไม้หรือไม่ (`0663_ServerListClient.luau:1106-1108`)
- **PlayerGui/PlayerScripts ของผู้เล่นอื่นไม่ถูก replicate** — เห็นเฉพาะของ LocalPlayer (BobbyTheTrave1er) จึงใช้เป็น data source ของคนอื่นไม่ได้

---

## ภาคผนวก B — Catalog ละเอียด

### B1 Player attributes (13 คน, 168 ชื่อ)

กลุ่มเศรษฐกิจ/การเงิน:

| attribute | ตัวอย่าง | หมายเหตุ |
| :--- | :--- | :--- |
| `THB` | 3REFVV 2,323 / sasuw444 8,221 / dqwreui_y 7,585 | เงินเติม (พรีเมียม) — `attributes.tsv:17098` |
| `Candy` / `CandyToken` | 3REFVV 443,239 (เท่ากันทั้งคู่) | token ฮาโลวีน |
| `PoliceToken` | vsso26 32,788 | token คุก |
| `SandToken` | vsso26 11,723 | token ทะเลทราย |
| `SnowToken` | sasuw444 12,835 (บางคนไม่มีคีย์นี้) | token หิมะ |
| `Bounty` | 3REFVV 1,585,500 / XvnXcdX1 10,000,000 | ซ้ำกับ leaderstats |
| `RollCost` | 550,000 | ราคาหมุนผลไม้รอบถัดไป |

กลุ่ม progression:

| attribute | ตัวอย่าง | หมายเหตุ |
| :--- | :--- | :--- |
| `Level` | 4033 / 4150 (สูงสุดในเซิร์ฟ) | `attributes.tsv:17051` |
| `Rebirth` | 0–2 | `attributes.tsv:17068` |
| `Race` | Mink / Dragon / Floppa / Whale / Beluga / Human | `attributes.tsv:17067` |
| `BusoLevel` / `BusoUnlocked` | 0–5 / true | ระดับบุโซ |
| `KenLevel` / `KenUnlocked` | 0–5 / true | เคนบุงชิกิ |
| `ConquerorMastery` / `ConquerorMasteryXp` | 3 / 107 | ฮาคิราชัน |
| `HasConqueror` | true | มีฮาคิราชัน |
| `GeppoStat` | 1 | สถิติเกปโป |
| `HakiColorName` / `HakiColors` | Gold / "Crimson,Ocean,Jade,Ember,Violet,Sakura,Frost,Sun,Snow,Gold" | สีฮาคิที่ปลด |
| `HakiCraftReady` / `HakiUpgradeReady` | false / true | พร้อมคราฟ/อัปเกรด |
| `FruitSpecial`, `FruitRadar`, `HieWaterWalk`, `LightGateUnlocked` | bool | ธงปลดล็อก |

กลุ่ม pity / LightGate:

| attribute | ตัวอย่าง |
| :--- | :--- |
| `PityFruit` / `PityMaxFruit` | 44 / 100 |
| `PityHaki` / `PityMaxHaki` | 21 / 100 |
| `PityRace` / `PityMaxRace` | 9 / 50 |
| `PityTierFruit` / `PityTierHaki` / `PityTierRace` | Mythical / Prismatic / Floppa |
| `LG_Level` / `LG_Dragon` / `LG_SeaBeast` / `LG_FullHaki` | 4033 / true / true / false |

กลุ่มสถานะ:

| attribute | ตัวอย่าง | ที่มาของการเปลี่ยนแปลง |
| :--- | :--- | :--- |
| `InCombat` / `PvPLastFightAt` | false / (set คู่กัน) | `0052_PvPRules.luau:160-161` (TagCombat), `:169` (reset) |
| `InSafeZone` | true/false | `attributes.tsv:17043`; ใช้ใน `0052_PvPRules.luau:142-152` |
| `InFairZone` | true (เฉพาะคนในโซน) | `0466_FairZoneClient.luau:28,52` |
| `PvP` / `PvPLocked` / `PvPGraceUntil` | false / false / 1796558895.43 | ตั้งค่า PvP |
| `LastAction` | "default" | last action tag |
| `QuestGiverPos` | Vector3 (-1644.36, 12.60, 1159.78) | ตำแหน่ง NPC เควสที่ติดตาม |
| `CurrentSpawn` | "" | ชื่อ spawn ที่บันทึก |
| `SettingsLoaded` / `SpawnLoaded` | true | ธงโหลด |
| `AchievementsOpen` / `AutoSpin` / `FastSpin` / `FreeSpins` | false/false/false/0 | สถานะ UI spin |
| `Flight` | false | กำลังบิน (ผลไม้) |

กลุ่ม settings (replicate ทุกคน — 20+ ตัว): `Setting_AllyRequest`, `Setting_AutoHaki`, `Setting_AutoRepeatQuest`, `Setting_BoostFps`, `Setting_BusoKey`="J", `Setting_CameraShake`, `Setting_ConquerorKey`="H", `Setting_GeppoText`, `Setting_HideAccessory`, `Setting_HideMarkers`, `Setting_HideNpcNames`, `Setting_HideOthersVfx`, `Setting_KenKey`="K", `Setting_KenVisual`, `Setting_Music`=50, `Setting_SeaBeastCutscene`, `Setting_SeaBeastMinigame`, `Setting_SelectAim`, `Setting_Sfx`=100, `Setting_ShiftLockKey`="LeftShift", `Setting_TradeRequest`, `Setting_Translate`, `Setting_Vfx`

กลุ่ม cooldown (พบเฉพาะผู้เล่นที่เพิ่งใช้สกิล): `CD_<Fruit>_<Skill>` เช่น `CD_Goro_X`, `CD_Yami_F`, `CD_BlackLeg_Z`, `CD_BananaSword_X` — ค่าเป็น absolute time (`attributes.tsv` path `Players/3REFVV`)

### B2 Character attributes + values (นับจาก 14 model ใต้ Workspace)

| attribute | จำนวนผู้เล่นที่มี | ตัวอย่าง | ความหมาย |
| :--- | ---: | :--- | :--- |
| `Defense` | 12 | 7,900 | ค่าป้องกัน |
| `Strength` / `StrengthDamage` | 12 | 7,900 / 9,385 | หมัด |
| `Sword` / `SwordDamage` | 12 | 2,823 / 3,408 | ดาบ |
| `DevilFruit` / `FruitDamage` | 12 | 7,900 / 18,201 | ผลไม้ (ชื่อ attr สื่อค่า stat) |
| `BusoDefense` / `BusoHealthBonus` / `BusoMultiplier` | 11 | 0.2 / 1.15 / 1.08 | โบนัสบุโซ |
| `ConquerorMasteryLv` | 11 | 3 | ระดับราชัน |
| `HakiActive` / `HakiColor` | 11 / 6 | true / (255,190,30) | Buso เปิดอยู่ + สี |
| `KenActive` / `KenDodges` / `KenMaxDodges` / `LastKenDodgeTime` | 11 | false / 7 / 7 | เคน |
| `FlightId` / `ServerFlightUntil` / `Geppo` / `GeppoLeft` | 7 / 11 / 11 / 1 | 2 / 17267.98 / 1 | บิน/เกปโป |
| `StunUntil` / `StunImmuneUntil` / `KnockbackUntil` | 2 / 1 / 2 | 1796558401.59 | CC state |
| `Race` | 11 | Mink | race บน character (คู่กับ Player.Race) |
| `InSeaWater` | 6 | false | อยู่ในน้ำทะเล |
| `MuramasaSpecial`, `HakiCycle`, `RescueId`, `EclipseTrackId`, `BoatSpeed`/`BoatTurnSpeed`/`BoatFloatY` | 1–2 | | ธงเฉพาะกิจกรรม/เรือ |

Values:

| value | path | ตัวอย่าง | ความหมาย |
| :--- | :--- | :--- | :--- |
| `Humanoid.MaxHealth` / `Health` | `Workspace/<player>/Humanoid` | dqwreui_y 57,657.6 | HP จริง (สเกลตามเลเวล/rebirth) |
| `MaxEnergy` (IntValue) | `Workspace/<player>/MaxEnergy` | 3REFVV 39,600 / mopitdg 340 / ShineWanaHtay8 105 | เพดาน dash (`values.tsv:24`) |
| `Humanoid.DisplayName` | `Workspace/dqwreui_y/Humanoid` | "wod" | ชื่อแสดง |
| `IsBoss` (StringValue) | `Workspace/Map/Full Haki user/HumanoidRootPart` | "" | ใช้กับ NPC บอส ไม่ใช่ผู้เล่น |
| `RaceCosmetic` (Model) | `Workspace/3REFVV/RaceCosmetic` | BunnyEar / BunnyEarInner | ของประดับ race (Mink) |

### B3 Replica store

**Token ที่ client รู้จัก**: `PlayerData` (ตัวเดียวที่มีผู้ใช้ — `0490_Value.luau:252`)

`PlayerData.Data` = `{ UserID, Lv, Exp, RequireExp, Cash }` (`0490_Value.luau:172-181,187,190-220`)

**API ฝั่ง client** (`0435_ReplicaClient.luau`):

| method | line | ใช้ทำอะไร |
| :--- | ---: | :--- |
| `RequestData()` | 130 | ขอ snapshot ทั้งหมด (ยิง `ReplicaRequestData` ซ้ำทุก 2 วิจนได้) |
| `IsReady` / `OnLocalReady` | 94-97 | สถานะพร้อม |
| `OnNew(token, fn)` | 145 | subscribe replica ใหม่ (คืน connection) |
| `FromId(id)` | 184 | หา replica จาก id |
| `GetChild(token)` | 228 | หา child replica |
| `OnSet(path, fn)` / `OnWrite(name, fn)` / `OnChange(fn)` | 199 / 212 / 224 | ฟังการเปลี่ยนค่า |
| `FireServer(...)` / `UFireServer(...)` | 242 / 247 | ยิง signal กลับ (server คุมสิทธิ์) |
| `Identify()` | 252 | debug string `[Id;Token;Tags]` |
| `Test()` | 189 | คืนตาราง `TokenReplicas/Replicas/BindReplicas/BindInstances` (เห็นทุก replica ในเครื่อง) |

**ฝั่ง server** (`0436_ReplicaServer.luau`): `New{Token, Tags, Data, WriteLib}` (line 182), id เพิ่มทีละ 1, `Tags.Bind` สงวน; `ReplicaRequestData.OnServerEvent` (line 841) ส่ง `ReplicaCreate` ก้อนเดียวที่มีทุก replica ใน `t6` (replication ALL) ให้ผู้ขอ; `RemoteSignalHandle` (line 862) จำกัด 120 ครั้ง/วิ (`RateLimit.New(120)` line 13)

**สรุปสถานะที่ client รู้จาก replica**: เงินสด (`Cash`), เลเวล (`Lv`), exp (`Exp`/`RequireExp`), `UserID` — และ **ไม่รู้** ว่า replica เก็บ fruit/haki/quest ไว้ด้วยหรือไม่ เพราะ client ไม่มีโค้ดอ่าน (ถ้ามี token อื่น มันจะโผล่ใน `Test()` ตอนรัน)

### B4 Cmdr commands (11)

| command | Group | args | หมายเหตุ |
| :--- | :--- | :--- | :--- |
| `cargo` (crewcargo) | DefaultAdmin | – | ส่งเรือ crew (ต้องมี ≥ $1M ในคลัง crew) |
| `clear` | DefaultUtil | – | **ClientRun** — ล้างจอ Cmdr ฝั่ง client เท่านั้น (`0007_clear.luau:9`) |
| `event` (dailyevent) | DefaultAdmin | event ∈ colosseum/seaambush/auto | ตั้ง event รายวันของเซิร์ฟ |
| `give` | DefaultAdmin | player, currency, amount | currency enum: Sword, Combat, SkillPoint, Gems, Exp, Cash, token, THB (`0028_Currency.luau`) |
| `givefruit` | DefaultAdmin | player, fruit | fruit enum จาก `Config.DevilFruit` (`0030_Fruit.luau`) |
| `reset` | DefaultAdmin | player | รีเซ็ตข้อมูลผู้เล่น |
| `seaambush` (ambush) | DefaultAdmin | kind ∈ seaking/ghostship | ให้ Sea King/Ghost Ship โจมตีเรือ |
| `seabeast` (spawnseabeast) | DefaultAdmin | where ∈ random/near | spawn บอส Sea Beast |
| `set` | DefaultAdmin | Set ∈ {Quest,Fruit,Weather}, player, weather, questname | `0039_Set.luau`, `0048_Weather.luau`, `0037_Questname.luau` |
| `spectate` (views) | DefaultAdmin | views ∈ true/false | โหมดดูผู้เล่น |
| `tournament` (colosseum) | DefaultAdmin | mode ∈ solo | เปิด Colosseum tournament |

Permission: client ส่ง command string ผ่าน `CmdrFunction:InvokeServer(cmd, {Data=args})` (`0381_Dispatcher.luau:105`) → server เป็นคน resolve/execute/ตรวจ group; client มีแค่ UI + type definition (F2 เปิด, `0002_CmdrClient.luau:22-24`)

### B5 ServerList payload + server hop

```lua
local ServerListRemotes = ReplicatedStorage.Remotes.ServerListRemotes
local GetServers  = ServerListRemotes.GetServers    -- RemoteFunction
local JoinServer  = ServerListRemotes.JoinServer    -- RemoteFunction
local JoinFailed  = ServerListRemotes.JoinFailed    -- RemoteEvent
```

- `GetServers:InvokeServer()` → `{ Servers = { [jobId] = { JobId, Players, MaxPlayers, Region, Uptime, Current } }, Radar = bool, RadarPassId = number|string }`
  - หลักฐาน: `0663_ServerListClient.luau:1097` (invoke), `:1104-1108` (`type=="table"`, `RadarPassId`, `Radar`), `:1122-1125` (วน `result2.Servers`), `:839` (`Uptime`), `:945` (`Region`), `:982` (`GameId == game.JobId` = เซิร์ฟปัจจุบัน)
- `JoinServer:InvokeServer(jobId)` → `ok, message`; ถ้า fail จะได้ข้อความทาง return หรือทาง `JoinFailed` (`:653` invoke, `:1298` JoinFailed handler)
- refresh อัตโนมัติทุก 15 วิเมื่อเปิด UI (`:1312`)
- หมายเหตุ: การย้ายเซิร์ฟจริงเกิดฝั่ง server (client ไม่ได้เรียก `TeleportService` เอง) — client แค่ขอ

### B6 อ่านได้ / อ่านไม่ได้

| ข้อมูล | อ่านได้? | หลักฐาน |
| :--- | :--- | :--- |
| Level/Rebirth/Race/Bounty/Token/THB ของทุกคน | ได้ | `attributes.tsv` path `Players/<name>` |
| สถานะ PvP/โซน/combat | ได้ | `attributes.tsv:17043`; `0052_PvPRules.luau:142-172` |
| สถิติต่อสู้ + Haki + CC ของทุกคน | ได้ | `attributes.tsv:6-17` |
| HP/MaxHealth/MaxEnergy | ได้ | `props/Players.p001.tsv`; `values.tsv:24` |
| ไอเทมในกระเป๋าของทุกคน | ได้ | `attributes.tsv:17109,17602-17604` |
| เงินสด (Cash) ของตัวเอง | ได้ | `0490_Value.luau:252` |
| เงินสดของคนอื่น | **ไม่ยืนยัน** | ต้องทดสอบ `ReplicaClient.Test()` สด |
| PlayerGui/PlayerScripts ของคนอื่น | ไม่ได้ | มีเฉพาะ `Players/BobbyTheTrave1er/PlayerGui` (LocalPlayer) |
| Script ฝั่ง server (`Workspace/<player>/Health` เป็น `Script`), ServerStorage, server module ที่สร้าง replica | ไม่ได้ | `structure.tsv` แสดง `Health` เป็น `Script` 0 child; ServerStorage ไม่มีในดัมป์ |
| Quest progress / crew treasury / ban list | ไม่พบในดัมป์ | ไม่มี attribute หรือ value ที่สื่อข้อมูลนี้ |
| Execute Cmdr command | ไม่ได้ถ้าไม่ใช่แอดมิน | `0381_Dispatcher.luau:105` + `Group="DefaultAdmin"` |
