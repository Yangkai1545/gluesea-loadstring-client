# Config & Skill Data — capability survey

> อ้างอิงทุกบรรทัดเป็นเลขบรรทัดของ **ไฟล์ดัมป์ Solara** (`scripts/ReplicatedStorage/<file>.luau:LINE`) ไม่ใช่ `-- line: N` ของต้นฉบับ
> แหล่งข้อมูล: `C:/decay/gluesea-client/data/solara/run_20261206_191439/` (PlaceId 120105249098353)

## สรุป

- `ReplicatedStorage.Config` มี **22 ModuleScript** ครบตามที่ระบุ (0054–0075) และ client `require` ได้จริงเพราะอยู่ใน ReplicatedStorage — มีหลักฐานการใช้ฝั่ง client ตรง ๆ เช่น `Config.Fruit` / `Config.Sword` ใน `SkillPanel` (`scripts/Players/0670_SkillPanel.luau:5`, `:7`), `Config.MapPoints` ใน 3D Map (`scripts/Players/0442_3DMap.luau:679`), `Config.Races`+`RaceV2` ใน Movement (`scripts/Players/0488_Movement.luau:94-95`)
- ตัวเลขจริงจากดัมป์: **Devil Fruit 18 ตัว / 62 skill**, **Sword 14 เล่ม / 29 skill**, **Melee 7 สาย / 18 skill**, **FruitSkillRange 17 ชุด**, **MapPoints 105 จุด**, **Titles 112 รายการ**, **Achievements 26 รายการ**, **Haki Colors 18 สี**, **Race 6 เผ่า (Human/Whale/Mink/Beluga/Dragon/Floppa)**
- **ไม่มี `FruitSkillInfo/`, `MeleeSkillInfo/`, `SwordSkillInfo/` ในดัมป์สคริปต์** (`_MANIFEST.tsv` grep = 0) — ทั้งสามเป็น **Instance folder** ที่ถูกสร้างตอนรันไทม์ ไม่ใช่ ModuleScript ดัมป์จึงไม่เก็บ แต่ client อ่านได้ผ่าน `ReplicatedStorage:FindFirstChild("FruitSkillInfo")` (`scripts/Players/0670_SkillPanel.luau:396-415`, `scripts/Players/0474_FruitPreviewClient.luau:416-420`)
- SkillInfo folder พก **attribute ต่อสกิล**: `Name_<key>`, `CD_<key>`, `Req_<key>`, **`Dmg_<key>`** และ `Alias_<ชื่อ>` — นี่คือที่เดียวที่ดัมป์เผย **เลข damage ต่อสกิล** (`scripts/Players/0474_FruitPreviewClient.luau:1338`, `:1360-1363`) บวก stat ผู้เล่น `FruitDamage` (`:1344`)
- Config skill tables (`Fruit/Sword/Melee`) มีแค่ `Name`, `RequiredStat`, `Cooldown` — **ไม่มี damage,ไม่มี hitbox size** (grep `Damage` = 0 ทุกไฟล์) ส่วน hitbox จริงอยู่ที่ `Combat.HitboxModule` ซึ่ง **require ไม่ได้ฝั่ง client** เพราะพ่วง `ServerScriptService` (`scripts/ReplicatedStorage/0052_PvPRules.luau:6`)
- Cooldown ใน Config เป็นค่าที่ UI ใช้โชว์/คำนวณหลอดเท่านั้น ของจริง server เก็บและ replicate กลับมาเป็น attribute `CD_<item>_<key>` บน `LocalPlayer` (เทียบ `workspace:GetServerTimeNow()`) — หลักฐาน `scripts/Players/0670_SkillPanel.luau:753-760`, `:1870-1874` และตัวเช็กก่อนหันหน้าของ aim client `scripts/ReplicatedStorage/0053_SkillAimClient.luau:115-118`
- Attack จริงของ client ส่งผ่าน remote 3 ตัว: `FruitCast` (`scripts/Players/0470_FruitController.luau:108-115`), `SwordCast` (`scripts/Players/0525_SwordController.luau:106-112`), `MeleeCast` (`scripts/Players/0758_LocalScript.luau:91-118`) — client เช็กแค่ spam 0.2 วิ ไม่เช็ก cooldown/damage เอง → **cooldown/damage เป็น server-authoritative**

## สิ่งที่อ่าน (table: path | lines | exported shape)

| path | lines | exported shape |
|---|---|---|
| `scripts/ReplicatedStorage/0054_Accessories.luau` | 164 | table: `Currency`, `List{Id,Name,Model,Price,Attach,Slot,Buff{...}}`, `Upgrade{MaxLevel,Levels[]}`, `ById` |
| `scripts/ReplicatedStorage/0055_Achievements.luau` | 425 | table: `Branches`, `TrackedMonsters`, `Reward{Options[]}`, `List{Id,Name,Branch,Type,Key,Goal}` |
| `scripts/ReplicatedStorage/0056_CrewUpgrades.luau` | 96 | table: `List{Id,Per,Max,Costs[]}`, `ById`, ฟังก์ชัน `Level/Value` |
| `scripts/ReplicatedStorage/0057_DailyLogin.luau` | 104 | table: `Multiplier=2`, `DayOffsetHours=7`, `BoostInfo`, `Days[7]{Boosts{}}`, fn `DayNumber/FormatDuration` |
| `scripts/ReplicatedStorage/0058_DevilFruit.luau` | 23 | frozen enum table 17 ค่า (`None,Goro,Yami,...,Gomu`) |
| `scripts/ReplicatedStorage/0059_FloppaRescue.luau` | 125 | table: `Cooldown=600`, `Quests[5]`, `Room{Center,Radius,Ceiling}`, `Lights{}`, fn `InRoom/InLight/LightPositions` |
| `scripts/ReplicatedStorage/0060_Fruit.luau` | 404 | `{[FruitKey]={DisplayName, Skills{[Key]={Name,RequiredStat,Cooldown}}}}` 18 ตัว |
| `scripts/ReplicatedStorage/0061_FruitGacha.luau` | 111 | table: `RollCost=15000`, `Rarities[]`, `FruitsByRarity`, `BoxSellPrice`, `FruitSellPrice`, `SellBonus`, fn `FruitChance` |
| `scripts/ReplicatedStorage/0062_FruitSkillRange.luau` | 296 | `{[FruitKey]={[Key]={Shape,Range,Radius}}}` 17 ชุด + helper `r()` |
| `scripts/ReplicatedStorage/0063_GeppoStat.luau` | 34 | table: `MaxStat=7900`, `PointsPerCharge=3500`, `MaxExtraCharges=2`, `HardCap=9`, fn `Extra/RechargeMult/MaxAir` |
| `scripts/ReplicatedStorage/0064_HakiColors.luau` | 211 | table: `RollCost=15000`, `List[18]{Name,Rarity,Weight,Color,Cycle}`, `RarityColor`, fn `Get/ColorAt` |
| `scripts/ReplicatedStorage/0065_HakiUpgrade.luau` | 215 | table: `MaxLevel=5`, `Buso{Stats[0..5],Costs[5]}`, `Ken{Stats[0..5],Costs[5]}`, fn `GetStats` |
| `scripts/ReplicatedStorage/0066_MapPoints.luau` | 727 | table: `Categories{11}`, `Points[105]{Category,Name,Detail,Pos=Vector3}` |
| `scripts/ReplicatedStorage/0067_MaterialIcons.luau` | 10 | map ชื่อ item → `rbxassetid://` 6 รายการ |
| `scripts/ReplicatedStorage/0068_Melee.luau` | 129 | `{[StyleKey]={DisplayName, Skills{[Z/X/C/V]={Name,RequiredStat,Cooldown}}}}` 7 สาย |
| `scripts/ReplicatedStorage/0069_PlayTime.luau` | 146 | table: `DayOffsetHours=7`, `Rewards[8]{Minutes,Kind,...}`, `KindColors`, fn `Describe/FormatTime` |
| `scripts/ReplicatedStorage/0070_RaceV2.luau` | 135 | table: `Data{[Race]={DamageMult{},...}}`, `Lines`, fn `Is/Cfg` |
| `scripts/ReplicatedStorage/0071_Races.luau` | 232 | table: `RerollCost=5000`, `Order[5]`, `Data{[Race]={Weight,Affinity,DamageMult,...}}`, fn `BaseChance/RewardMult/AffinityMult` |
| `scripts/ReplicatedStorage/0072_SkillAim.luau` | 133 | table: `Track`, `Face`, `Hold`, `NoAim`, `TurnSharpness=14`, `SendRate=15`, `MaxAimDistance=600` |
| `scripts/ReplicatedStorage/0073_Sword.luau` | 219 | `{[SwordKey]={DisplayName, Skills{[X/Z/C]={Name,RequiredStat,Cooldown}}}}` 14 เล่ม |
| `scripts/ReplicatedStorage/0074_Titles.luau` | 1074 | table: `AllFruits[16]`, `AllSwords[12]`, `AllPermFruits[4]`, `RarityOrder[13]`, `Rarities`, `List[112]` |
| `scripts/ReplicatedStorage/0075_WeaponTiers.luau` | 44 | table: `Fruit{[key]=mult}`, `Style{[key]=mult}`, fn `FruitMult/StyleMult` |
| `scripts/ReplicatedStorage/0076_ConquerorHakiConfig.luau` | 89 | table: `PassId`, `Price`, `Radius=45`, `StunTime=2`, `Cooldown=20`, `Mastery{}`, fn `MasteryLevel/EffectiveKey` |
| `scripts/ReplicatedStorage/0266_ExpBoostProducts.luau` | 45 | table: `Multiplier=2`, `GamePassId`, `Products[5]{Key,Seconds,Robux,ProductId}` |
| `scripts/ReplicatedStorage/0268_FruitRadarConfig.luau` | 7 | table: `PassId=2100319243`, `Price=56`, `Icon` |
| `scripts/ReplicatedStorage/0077_Effect.luau` | 104 | module fn `CreatFruitEffect/CreateSwordEffect/CreatMeleeEffect/CreatMonsterEffect` + `VisualFolder` |
| `scripts/ReplicatedStorage/0083_Fruit.luau` | 10 | dispatcher: `require(script[payload.types or "Fruit"])(payload)` |
| `scripts/ReplicatedStorage/0051_HitboxModule.luau` | 293 | server hitbox API: `Fire{Shape=Box|Sphere,Size,Radius,MaxTargets}`, `FireOverTime` |
| `scripts/ReplicatedStorage/0052_PvPRules.luau` | 249 | `CombatTagDuration=15`, `IsInSafeZone/CanFight` (require `ServerScriptService`) |
| `scripts/ReplicatedStorage/0053_SkillAimClient.luau` | 522 | aim/track/send `AimUpdate`, ใช้ `Config.SkillAim` + `CD_` attribute |
| `scripts/Players/0670_SkillPanel.luau` | 2381 | UI skill bar: resolve `*SkillInfo` folders, อ่าน `CD_/Req_/Name_`, วาดหลอด CD |
| `scripts/Players/0470_FruitController.luau` | 146 | ปุ่ม Z/X/C/V/E/F → `Networks.Send("FruitCast")` |
| `scripts/Players/0525_SwordController.luau` | 115 | ปุ่ม → `Networks.Send("SwordCast")` |
| `scripts/Players/0758_LocalScript.luau` | 190 | tool melee → `Networks.Send("MeleeCast")` ทุก X/Z/C |

## Capabilities (table: สิ่งที่ทำได้ | ข้อมูล/คีย์ที่ใช้ | หลักฐาน file:line | read/write | ความเสี่ยง)

| สิ่งที่ทำได้ | ข้อมูล/คีย์ที่ใช้ | หลักฐาน file:line | read/write | ความเสี่ยง |
|---|---|---|---|---|
| ดึงรายชื่อ fruit ทั้งหมด + ชื่อไทย/อังกฤษที่เกมโชว์ | `Config.Fruit[fruit].DisplayName` | `scripts/ReplicatedStorage/0060_Fruit.luau:4-23` | read | ต่ำ (ข้อมูลนิ่ง) |
| ดึงสกิล fruit ต่อตัว (คีย์ C/X/Z/V/F/M1 + ชื่อ + req + cd) | `Skills[key].Name/.RequiredStat/.Cooldown` | `scripts/ReplicatedStorage/0060_Fruit.luau:7-21` (Goro), `:84-112` (Yuki 5 สกิล) | read | ต่ำ — แต่ cd เป็นค่า UI ไม่ใช่ตัวบังคับ |
| ดึงสกิล sword ต่อเล่ม | `Config.Sword[key].Skills` | `scripts/ReplicatedStorage/0073_Sword.luau:4-18` | read | ต่ำ |
| ดึงสกิล melee ต่อสาย | `Config.Melee[key].Skills` | `scripts/ReplicatedStorage/0068_Melee.luau:14-38` | read | ต่ำ |
| อ่าน **damage ต่อสกิล** (เลขจริงที่เกมโชว์) | `FruitSkillInfo:FindFirstChild(name):GetAttribute("Dmg_"..key)` + `Character:GetAttribute("FruitDamage")` | `scripts/Players/0474_FruitPreviewClient.luau:1336-1349`, `:1360-1363` | read | กลาง — folder มาหลัง join (`scripts/Players/0670_SkillPanel.luau:1815-1820`) |
| อ่านชื่อ/CD/req จาก SkillInfo folder (source of truth ของ UI) | attr `Name_`, `CD_`, `Req_` บน child ของ `FruitSkillInfo`/`SwordSkillInfo`/`MeleeSkillInfo` | `scripts/Players/0670_SkillPanel.luau:396-473`, `:1638-1639` | read | กลาง — ต้อง resolve alias (`Alias_<name>`) |
| ติดตาม cooldown จริงแบบวินาที | `LocalPlayer:GetAttribute("CD_<item>_<key>") - workspace:GetServerTimeNow()` | `scripts/Players/0670_SkillPanel.luau:753-760`, `:1870-1874`; `scripts/ReplicatedStorage/0053_SkillAimClient.luau:115-118` | read | ต่ำ — server replicate ให้อยู่แล้ว |
| รู้ว่า skill ไหนยังไม่ปลด (stat ไม่ถึง) | `Tool:GetAttribute("Req_"..key)` fallback `Skills[key].RequiredStat` | `scripts/Players/0670_SkillPanel.luau:1639`; `scripts/Players/0474_FruitPreviewClient.luau:1362` | read | ต่ำ |
| วาด range/hitbox ของแต่ละสกิล | `FruitSkillRange[fruit][key].Shape/Range/Radius` (`Front/Target/Self/Projectile/Beam/Buff`) | `scripts/ReplicatedStorage/0062_FruitSkillRange.luau:3-9`, `:12-28`; ผู้ใช้จริง `scripts/Players/0474_FruitPreviewClient.luau:45-58` | read | ต่ำ — range เป็นค่าออกแบบ ไม่ใช่ hitbox จริง |
| จัดอันดับ damage ตาม tier | `WeaponTiers.FruitMult/StyleMult` (0.9–2.0) | `scripts/ReplicatedStorage/0075_WeaponTiers.luau:4-31`, `:34-42` | read | ต่ำ — เป็น multiplier ไม่ใช่ damage ดิบ |
| รู้จังหวะ aim/track/หันหน้าของสกิล | `SkillAim.Track/Face/Hold/NoAim`, `TurnSharpness`, `SendRate`, `MaxAimDistance` | `scripts/ReplicatedStorage/0072_SkillAim.luau:3-87`, `:103-105`; ใช้ `scripts/ReplicatedStorage/0053_SkillAimClient.luau:83-92`, `:146-151` | read | ต่ำ |
| รู้ payload/remote ที่ต้องยิงเพื่อ cast | `FruitCast{Fruit,Skill,MouseHit}`, `SwordCast{Fruit,Skill,MouseHit}`, `MeleeCast{Melee,Skill,MouseHit}` | `scripts/Players/0470_FruitController.luau:108-115`; `scripts/Players/0525_SwordController.luau:106-112`; `scripts/Players/0758_LocalScript.luau:95-118` | write (remote) | **สูง** — server ตรวจ cooldown/stat; สแปมได้แค่ 0.2 วิฝั่ง client (`0470:100-106`) |
| Teleport/waypoint ไป 105 จุดบนแผนที่ | `MapPoints.Points[].Pos` (Vector3) + `Categories` สี/ไอคอน | `scripts/ReplicatedStorage/0066_MapPoints.luau:4-82`, `:94-727`; ใช้จริง `scripts/Players/0442_3DMap.luau:1309`, `:1437` | read → write (CFrame) | กลาง — ปลายทางอาจมี collision/safe zone; พิกัดอาจเก่า |
| คำนวณ buff/ตัวคูณของแต่ละ race | `Races.Data[race].DamageMult/Affinity/HealthMult`, `RaceV2.Data[race]` | `scripts/ReplicatedStorage/0071_Races.luau:7-135`, `:209-225`; `scripts/ReplicatedStorage/0070_RaceV2.luau:4-89` | read | ต่ำ |
| วางแผนอัป Haki (ราคา/ของ/stat ต่อเลเวล) | `HakiUpgrade.Buso/Ken.Stats[0..5]` + `Costs` | `scripts/ReplicatedStorage/0065_HakiUpgrade.luau:6-37`, `:102-136`, `:38-199` | read | ต่ำ |
| รู้สเปก Conqueror Haki (radius/stun/cd/mastery) | `Radius=45`, `StunTime=2`, `Cooldown=20`, `Mastery.Xp[10]` | `scripts/ReplicatedStorage/0076_ConquerorHakiConfig.luau:4-35`; ใช้จริง `scripts/Players/0498_PenguinbyClient.luau:424-427` | read | ต่ำ |
| คำนวณ EV/ราคาขาย fruit gacha | `RollCost`, `Rarities.Weight`, `FruitsByRarity`, `FruitSellPrice`, `SellBonus` | `scripts/ReplicatedStorage/0061_FruitGacha.luau:4-49`, `:68-100` | read | ต่ำ |
| รู้ buff ของ accessory แต่ละชิ้น + ราคาอัป | `List[].Buff{DevilFruit,Strength,Sword,Defense}`, `Upgrade.Levels[].Chance` | `scripts/ReplicatedStorage/0054_Accessories.luau:10-53`, `:60-131` | read | ต่ำ |
| คำนวณจำนวน Geppo/air jump สูงสุด | `MaxStat=7900`, `PointsPerCharge=3500`, `HardCap=9` | `scripts/ReplicatedStorage/0063_GeppoStat.luau:4-8`, `:10-30` | read | ต่ำ |
| Auto minigame Floppa Rescue (จุดยืน/ไฟส่อง/กรง) | `Room.Center=(1486,16.1,-786)`, `Room.Radius=44`, `Lights`, `KeyCells/LockCells/ChainCells` | `scripts/ReplicatedStorage/0059_FloppaRescue.luau:52-70`, `:88-104` | read | กลาง — ต้องมี state ของ quest จาก server |
| เช็กลิสต์ Title/Achievement ที่ยังไม่ปลด | `Titles.List[112]`, `Achievements.List[26]` | `scripts/ReplicatedStorage/0074_Titles.luau:127-136`; `scripts/ReplicatedStorage/0055_Achievements.luau:58-70` | read | ต่ำ |
| รู้ตารางรางวัล Daily/PlayTime | `DailyLogin.Days[7].Boosts`, `PlayTime.Rewards[8]` | `scripts/ReplicatedStorage/0057_DailyLogin.luau:4-79`; `scripts/ReplicatedStorage/0069_PlayTime.luau:4-56` | read | ต่ำ |
| รู้ product/pass id ของ EXP boost และ Fruit Radar | `ExpBoostProducts.Products[].ProductId`, `GamePassId`; `FruitRadarConfig.PassId` | `scripts/ReplicatedStorage/0266_ExpBoostProducts.luau:4-45`; `scripts/ReplicatedStorage/0268_FruitRadarConfig.luau:3-6` | read | ต่ำ |
| map ชื่อ item → asset id (สำหรับ ESP icon) | `MaterialIcons["Haki book"]` ฯลฯ | `scripts/ReplicatedStorage/0067_MaterialIcons.luau:3-10` | read | ต่ำ |
| รู้ว่า VFX ไหนเป็นของสกิลไหน (cosmetic) | `Effect.Fruit[fruit][key]`, `Vfx/<Fruit|Sword>/<name>/<key>` | `scripts/ReplicatedStorage/0077_Effect.luau:76-102`; `scripts/ReplicatedStorage/0083_Fruit.luau:3-9`; ตัวอย่าง `scripts/ReplicatedStorage/0085_C.luau:7` | read | ต่ำ |
| อ่านสเปก hitbox ฝั่ง server (เพื่อเลียนแบบ) | `Shape=Box|Sphere`, `Size`, `Radius`, `MaxTargets`, `Interval=0.05` | `scripts/ReplicatedStorage/0051_HitboxModule.luau:82-130`, `:149-209` | read-only | **require ไม่ได้ฝั่ง client** เพราะ `PvPRules` พ่วง `ServerScriptService` (`0052:6`) |
| รู้ว่า safe zone/PvP อยู่ตรงไหน (ฝั่ง server) | `PvPRules.IsInSafeZone/CanFight`, `Workspace.Map.SafeZones` | `scripts/ReplicatedStorage/0052_PvPRules.luau:69-118` | read | กลาง — โค้ดรันได้เฉพาะ server |

### ตารางข้อมูลดิบ: Devil Fruits (18 ตัว / 62 skill)

รูปแบบ `key:ชื่อ cd/req` — ทุกค่ามาจาก `scripts/ReplicatedStorage/0060_Fruit.luau`

| Fruit | DisplayName | สกิล (key:name cd/req) | line |
|---|---|---|---|
| Goro | Goro Fruit | C:Lightning Ball 16/75 · X:Flash Impact 8/35 · Z:Thunder Storm 4/1 | `0060_Fruit.luau:4` |
| Yami | Yami Fruit | C:Ball Of Darkness 18/80 · X:Darkness Consumes 9/40 · Z:Darkness Embrace 6/1 | `0060_Fruit.luau:24` |
| Suna | Suna Fruit | C:Deadly Sand 14/65 · X:Sand Spike 7/30 · Z:Sand Tornado 4/1 | `0060_Fruit.luau:44` |
| Bari | Bari Fruit | C:Kurohisuke 13/60 · X:Barrier Crash 6/25 · Z:Barrier Wall 5/1 | `0060_Fruit.luau:64` |
| Yuki | Yuki Fruit | C:Kurohisuke 13/60 · X:Snow Tornado 6/25 · F:Snow fly 5/1 · V:Blizzard Domain 5/1 · Z:Snow ball 0.2/1 | `0060_Fruit.luau:84` |
| Pika | Light Fruit | C:Bullet Light 11/75 · X:Light Beam 7/35 · Z:Light Spear 4/1 | `0060_Fruit.luau:114` |
| Bomu | Bomu Fruit | C:Mega Bomb 15/70 · X:Explosive Barrage 8/35 · Z:Bomb Shot 4/1 | `0060_Fruit.luau:134` |
| Gomu | Gomu Fruit | C:Gatling 8/55 · X:Cannon Shot 5.5/25 · Z:Cannon Smash 3.5/1 · V:Tranform 10.5/70 | `0060_Fruit.luau:154` |
| GomuG4 | Gomu Fruit | C:Gatling 8/55 · X:Cannon Bazooka 5.5/25 · Z:Cannon Shot 3.5/1 · V:Tranform 10.5/70 · M1:Cannon Shot 1.5/1 · F:Flight G4 1.5/1 | `0060_Fruit.luau:179` |
| GomuG5 | Gomu Fruit | C:Gatling 8/55 · X:Cannon Bazooka/Lightning Strike 5.5/25 · Z:Cannon Shot/Lightning Shot 3.5/1 · V:Tranform 10.5/70 · M1 1.5/1 · F:Flight G5 1.5/1 | `0060_Fruit.luau:214` |
| Hie | Hie Fruit | C:Frozen Domain 9.5/75 · X:Ice Spike 5.5/35 · Z:Ice Bird 3.5/1 | `0060_Fruit.luau:249` |
| Maku | Maku Fruit | C:Magma Rain 12.5/80 · X:Magma Bomb 7.5/35 · Z:Magma Fist 4.2/1 | `0060_Fruit.luau:269` |
| Mera | Mera Fruit | C:Flame Emperor 16/75 · X:Fire Fist 8/35 · Z:Fire_Ball 4/1 | `0060_Fruit.luau:289` |
| Mero | Mero Fruit | C:Big Love 12/70 · X:Love Gatling 7/30 · Z:Love Freeze 4.5/1 | `0060_Fruit.luau:309` |
| Moko | Moko Fruit | C:Smoke Prison 15/70 · X:Smoke Cannon 7/30 · Z:Smoke Blast 4/1 | `0060_Fruit.luau:329` |
| Suke | Suke Fruit | Z:Vanishing 4/1 | `0060_Fruit.luau:349` |
| Gura | Gura Fruit | Z:Quake Punch 4/1 · X:Ground Quake 10/12 · C:Great Quake 25/31 · V:Seaquake Tsunami 33/55 | `0060_Fruit.luau:359` |
| Ope | Ope Fruit | Z:Room Slash 6/1 · X:Shambles 8/35 · C:Gamma Knife 14/75 | `0060_Fruit.luau:384` |

> หมายเหตุ: cooldown ยาวสุดคือ Gura V = 33 วิ (`0060_Fruit.luau:377-381`) และ Yuki Z = 0.2 วิ (`:107-111`) — ใช้จัดลำดับสกิล spam ได้

### ตารางข้อมูลดิบ: Sword (14 เล่ม / 29 skill)

| Sword | DisplayName | สกิล (key:name cd/req) | line |
|---|---|---|---|
| YoruV2 | Yoru V2 | Z:Night Rend 1.2/1 · X:Horizon Cleave 2.2/50 | `0073_Sword.luau:4` |
| Yoru | Yoru | X:WAVE 2.5/35 · Z:Continue Slash 1.5/1 | `0073_Sword.luau:19` |
| DevilSword | DevilSword | X:Devil Slash 5.5/35 · Z:Execute 3.5/1 | `0073_Sword.luau:34` |
| HallowScythe | HallowScythe | X:Shi 1/35 · Z:Hallow Slam 2/1 | `0073_Sword.luau:49` |
| DevScythe | DevScythe | X:Shi 0.25/35 · Z:Hallow Slam 0.35/1 | `0073_Sword.luau:64` |
| IceSword | IceSword | X:Ice Floor 1.25/35 · Z:Ice Freeze 3.35/1 | `0073_Sword.luau:79` |
| BananaSword | BananaSword | X:Shi 3.25/35 · Z:Hallow Slam 7.35/1 | `0073_Sword.luau:94` |
| MiniYoru | MiniYoru | X:Mini Slash 7.5/35 · Z:Hard Wave 4.2/1 | `0073_Sword.luau:109` |
| Ace | Ace | X:Kamusari 3.25/35 · Z:Conquerer Slash 7.35/1 | `0073_Sword.luau:124` |
| Enma | Enma | X:Komurasaki 5.5/35 · Z:Shimi Daikon 4/1 | `0073_Sword.luau:139` |
| Habakiri | Habakiri | X:Cross Slash 5.5/35 · Z:Heavenly Slash 4/1 | `0073_Sword.luau:154` |
| Shusui | Shusui | X:Hiryu Kaen 4.5/35 · Z:Conquerer Slash 3.5/1 | `0073_Sword.luau:169` |
| Muramasa | Muramasa | C:Jigoku 5/55 · X:Rengoku 4.5/35 · Z:Karyuzan 3.5/1 | `0073_Sword.luau:184` |
| CandySword | Candy Sword | Z:Candy Slash 3.5/1 · X:Candy Explosion 6/35 | `0073_Sword.luau:204` |

### ตารางข้อมูลดิบ: Melee (7 สาย / 18 skill)

| Style | DisplayName | สกิล (key:name cd/req) | line |
|---|---|---|---|
| Punch | Punch | Z:Slam 2/1 | `0068_Melee.luau:4` |
| BlackLeg | BlackLeg | Z:Slam 2/1 · X:Kick 7/11 · C:Spin 10/25 · V:Diable Jambe 5/50 | `0068_Melee.luau:14` |
| HalloweenFist | Halloween | Z:Pumpkin Blast 2/1 · X:Haunted Domain 2/11 · C:Pumpkin Rain 10/11 | `0068_Melee.luau:39` |
| Thunder | Thunder | Z:Thunder Slam 2/1 · X:Thunder Dragon 7/11 | `0068_Melee.luau:59` |
| IceFist | IceFist | Z:Glacier Lance 2/1 · X:Absolute Zero 7/11 · C:Glacial Rain 10/11 | `0068_Melee.luau:74` |
| SandFist | SandFist | Z:Giant Sand Fist 4/1 · X:Desert Tsunami 7/11 · C:Desert Storm 11/11 | `0068_Melee.luau:94` |
| ZombieFist | Zombie Fist | Z:Grave Call 8/1 · X:Rotten Meteor 7/11 | `0068_Melee.luau:114` |

### ตารางข้อมูลดิบ: Skill Range (17 ชุด, Shape/Range/Radius)

| Fruit | Z | X | C | V | line |
|---|---|---|---|---|---|
| Goro | Front 26/18 | Target 65/16 | Target 100/26 | — | `0062_FruitSkillRange.luau:12` |
| Maku | Projectile 110/13 | Target 15/17 | Target 100/24 | — | `:29` |
| Moko | Front 20/16 | Self 0/48 | Self 0/40 | — | `:46` |
| Yuki | Projectile 65/6.5 | Projectile 102/16 | Self 0/35 | Self 0/60 | `:63` |
| Yami | Front 36/18 | Self 0/48 | Target 90/38 | — | `:85` |
| Gomu | Projectile 110/10 | Projectile 95/12 | Front 32/14 | Buff | `:102` |
| Suna | Projectile 75/10 | Target 65/16 | Target 65/22 | — | `:124` |
| Pika | Projectile 110/7.5 | Beam 95/7 | Front 47/24 | — | `:141` |
| Bomu | Target 50/13 | Self 0/24 | Target 100/35 | — | `:158` |
| Mera | Projectile 95/8 | Target 65/18 | Self 0/30 | — | `:175` |
| Hie | Projectile **200**/9 | Projectile 100/16 | Self 0/36 | — | `:192` |
| Bari | Projectile 65/16 | Projectile 75/7 | Target 65/18 | — | `:209` |
| Ope | Self 0/35 | Target 70/11 | Target 85/32 | — | `:226` |
| Mero | Target 100/18 | Front 32/14 | Target 100/35 | — | `:243` |
| Gura | Target 85/35 | Self 0/30 | Target 33/26 | Self 0/120 | `:260` |
| Suke | Buff | — | — | — | `:282` |
| Invisible | Buff | — | — | — | `:289` |

### ตารางข้อมูลดิบ: WeaponTiers (damage multiplier)

- Fruit: Moko 1.3, Bomu 1.35, Bari 1.35, Hie 1.45, Yuki 1.45, Suna 1.45, Mera 1.6, Goro 1.6, Gomu 1.6, Maku 1.65, Mero 1.65, Ope 1.65, Pika 1.85, Yami 1.85, GomuG4 1.9, Gura 2.0 (`scripts/ReplicatedStorage/0075_WeaponTiers.luau:5-20`)
- Style: Combat 1.0, Punch 1.2, BlackLeg 1.4, SandFist 1.5, IceFist 1.65, ZombieFist 1.65, HalloweenFist 1.7, Thunder 1.8 (`scripts/ReplicatedStorage/0075_WeaponTiers.luau:23-30`)
- ฟังก์ชันคืนค่า default 1 เมื่อไม่มีคีย์: `FruitMult`/`StyleMult` (`:34-42`)

### ตารางข้อมูลดิบ: Races (6 เผ่า)

| Race | Weight | Buff หลัก | DamageMult (Str/Sword/DF) | line |
|---|---|---|---|---|
| Human | 40 | EXP/Cash ×1.25, clone ตอน HP<25%, +10% dmg ตอนเลือดต่ำ | 0.92/0.92/0.92 | `0071_Races.luau:7` |
| Whale | 20 | HP ×1.15, Devil Fruit dmg ×1.1, ลด dmg จาก fruit 15% | 0.9/0.85/1.1 | `:34` |
| Mink | 8 | Melee ×1.08, dash เร็วขึ้น, Geppo 7 ครั้ง | 1.08/1.05/1.0 | `:54` |
| Beluga | 30 | Life steal 3%, ลด dmg กลางอากาศ 10% | 0.9/0.9/0.9 | `:75` |
| Dragon | 0 (quest) | HP ×1.12, Melee/Sword ×1.12, ลด dmg 25% ที่ HP<30% | 1.12/1.12/0.9 | `:96` |
| Floppa | 2 | HP<30% regen ถึง 75%, +45% dmg ตอน regen | ไม่มี DamageMult (HealthMult 0.9) | `:117` |

- Race V2 buff แรงกว่าและมีกลไกใหม่ (Second Wind/Tidal Shield/Electro/Sonar/Dragon Fury/Regen Guard): `scripts/ReplicatedStorage/0070_RaceV2.luau:4-89`, บรรทัดสรุป `:91-98`
- การเปิดใช้ V2 ดูจาก attribute `RaceV2 == true` (`0070_RaceV2.luau:104`) และชื่อเผ่าจาก `Race` (`0071_Races.luau:175`)

### ตารางข้อมูลดิบ: MapPoints (105 จุด, 11 หมวด)

Categories + สี/ไอคอน: `scripts/ReplicatedStorage/0066_MapPoints.luau:4-82` (Swords/Fighting/Fruits/Haki/Race/Quests/Secret/Bosses/Activities/Boats/Spawns)

| หมวด | ชื่อ | Detail | Pos (x,y,z) | line |
|---|---|---|---|---|
| Swords | Sword Shop | 1K$ | 27, 8, 161 | `0066:97` |
| Swords | Katana | 2.5K$ | 717, 14, 733 | `:103` |
| Swords | Yoru | 12 Robux | -87, 9, 207 | `:109` |
| Swords | Devil Sword | 1.2M$ | -72, 10, 240 | `:115` |
| Swords | Ace Sword | 7K Candy Token + 1.3M$ | 800, 9, 724 | `:121` |
| Swords | Mini Yoru | 10K Candy Token + 4.5M$ | 804, 9, 714 | `:127` |
| Swords | Halloween Sword | 46K$ | -774, 15, -340 | `:133` |
| Swords | Banana Sword | 1.2K Banana Token | -106, 33, -719 | `:139` |
| Swords | Ice Sword | 3.5K Snow Token | -754, 25, 575 | `:145` |
| Swords | Shusui | 30K Police Token | 1540, 19, -878 | `:151` |
| Swords | Enma | 6K Police Token | 1539, 19, -920 | `:157` |
| Swords | Double Katana | 1.5K THB + Lv900 + fair game | 1375, 33, 1048 | `:337` |
| Swords | Yoru V2 | Yoru V1 + Rebirth2 + 2M$ | 659, 17, 1655 | `:343` |
| Swords | Habakiri | Zombie Island Exchange | 646, 17, 1298 | `:673` |
| Swords | Nitoryu | Jungle Island Legend Sword | -1379, 13, 1063 | `:679` |
| Swords | Muramasa | Jungle Island Legend Sword | -1446, 13, 971 | `:685` |
| Swords | Scissors | Jungle Island (Top Sword) | -1483, 91, 1139 | `:691` |
| Fighting | Combat | Free | -46, 6, 244 | `:163` |
| Fighting | Punch | 400$ | 13, 6, 256 | `:169` |
| Fighting | Black Leg | 4K$ | -90, 33, -707 | `:175` |
| Fighting | Sand Trader | Sand Fist & Thunder | 638, 4, -314 | `:181` |
| Fighting | Ice Fist | 58K Police Token | 1432, 18, -898 | `:187` |
| Fighting | Halloween Fist | 900 THB + fair game | 1249, 33, 967 | `:349` |
| Fighting | Zombie Fist | Zombie Island Style | 648, 17, 1414 | `:697` |
| Fruits | Fruit Shop | nil | -65, 9, 173 | `:193` |
| Fruits | Random Fruit | Spin | 674, 6, 587 | `:199` |
| Fruits | Sell Fruit | nil | 715, 6, 556 | `:205` |
| Fruits | Gura (Permanent) | 6K THB + Lv1900 | 1388, 33, 1125 | `:355` |
| Fruits | Gomu Gear 4 (Permanent) | 7K THB + 2 rebirth | 1302, 52, 1130 | `:361` |
| Fruits | Remove Fruit | Free fruit remover | 730, 6, 596 | `:703` |
| Haki | Haki Quest | Lv 25+ | 692, 6, -1289 | `:211` |
| Haki | Master Haki Quest | Lv 100+ | 511, 6, -1243 | `:217` |
| Haki | Haki Color | 15K$ | 744, 6, 577 | `:223` |
| Haki | Haki Master | Learn & Upgrade | -530, 107, -1424 | `:229` |
| Haki | Penguinby | Conqueror's Haki & Accessories | -1471, 13, 1196 | `:709` |
| Race | Random Race | nil | 763, 6, -1369 | `:235` |
| Race | Dragon Race | Dragon quest NPC | 601, 9, -1615 | `:367` |
| Race | Race V2 | Awaken Race V2 | -1478, 78, 1074 | `:715` |
| Quests | Starter Quest | Starter Island | 49, 6, 221 | `:241` |
| Quests | Monkey Quest | Monkey Island | 18, 11, -604 | `:247` |
| Quests | Sand Quest | Sand Island | 623, 7, -231 | `:253` |
| Quests | Stone Quest | Stone Island | 740, 9, 625 | `:259` |
| Quests | Slime Quest | Slime Island | -43, 12, 1018 | `:265` |
| Quests | Snow Quest | Snow Island | -756, 8, 728 | `:271` |
| Quests | Halloween Quest | Halloween Island | -727, 8, -192 | `:277` |
| Quests | Marine Quest | Marine Island | -1660, 29, -998 | `:283` |
| Quests | Lava Quest | Lava Island | -1430, 25, 242 | `:289` |
| Quests | Skypiea Quest | Skypiea Island | 2065, 87, 401 | `:295` |
| Quests | Floppa Quest | Prison Island | 1403, 19, -777 | `:301` |
| Quests | Doge Quest | Prison Island | 1575, 18, -775 | `:307` |
| Quests | Port Officer Quest | Port Island | 1196, 33, 1054 | `:313` |
| Quests | Crying Captain Quest | Port Island | 1428, 33, 1045 | `:319` |
| Quests | Port Admiral Quest | Port Island | 1298, 33, 1148 | `:325` |
| Quests | Bacon Warrior Quest | Colosseum Lv2951 | -809, 13, 1928 | `:613` |
| Quests | Ancient Explorer Quest | Colosseum Lv3051 | -770, 13, 1989 | `:619` |
| Quests | Greek Warrior Quest | Colosseum Lv3150 | -1104, 14, 1786 | `:625` |
| Quests | Athena Quest | Colosseum Lv3350 | -1177, 13, 1960 | `:631` |
| Quests | Vine Stalker Quest | Tree Island Lv3551 | -1322, 8, 1169 | `:643` |
| Quests | Lost Explorer Quest | Tree Island Lv3651 | -1278, 12, 975 | `:649` |
| Quests | Girl Explorer Quest | Tree Island Lv3751 | -1598, 8, 936 | `:655` |
| Quests | Survey Expert Quest | Tree Island Lv3851 | -1645, 12, 1159 | `:661` |
| Secret | Secret Quest 1 | nil | 73, 9, 224 | `:391` |
| Secret | Secret Quest 2 | nil | 25, 15, -775 | `:397` |
| Secret | Secret Quest 3 | nil | 633, 5, -299 | `:403` |
| Secret | Secret Quest 4 | nil | 671, 4, -328 | `:409` |
| Secret | Secret Quest 5 | nil | 837, 7, 726 | `:415` |
| Secret | Secret Quest 6 | nil | -81, 12, 1205 | `:421` |
| Secret | Secret Quest 7 | nil | -744, 45, 704 | `:427` |
| Bosses | Grand Admiral Kaito | Port boss Lv1850 | 1427, 34, 1178 | `:331` |
| Bosses | Sea Beast Summon | 400K$ | -825, 22, -258 | `:433` |
| Bosses | World Boss | Boss Island, ทุก 10 นาที | -250, 11, 2550 | `:439` |
| Activities | Rebirth | Lv1900→1500 (max 2) | 1388, 33, 1148 | `:373` |
| Activities | Temple Fair | Mini games + Loy Krathong | 1320, 16, 820 | `:379` |
| Activities | Ferris Wheel | 5 THB per ride | 1224, 16, 813 | `:385` |
| Activities | Horse Racing | nil | 718, 8, -302 | `:445` |
| Activities | Floppa Rescue | nil | 1512, 19, -768 | `:451` |
| Activities | 3D Map | nil | 666, 9, 641 | `:457` |
| Activities | Bounty Board | nil | 1551, 28, -692 | `:463` |
| Activities | Police Token Board | nil | 1489, 38, -938 | `:469` |
| Activities | Accessories Shop | Penguinby, Pirate Medal | -1471, 13, 1196 | `:721` |
| Boats (×10) | Boat | nil | (-1314,11,198) (1519,26,-536) (-580,8,718) (15,10,120) (-719,12,-123) (599,7,650) (-1582,38,-910) (722,7,-84) (47,9,966) (-37,12,-527) | `:475-531` |
| Spawns (×15) | Set Spawn | nil | (-4,10,164) (-14,11,-597) (741,8,-130) (666,10,666) (28,13,1015) (-638,9,693) (701,10,-1397) (712,10,-1533) (-715,9,-195) (-1521,33,-1050) (-1414,28,205) (2024,88,379) (1487,25,-535) (-935,14,1740) (-1283,9,1228) | `:535-609`, `:637`, `:667` |

> 3D Map ฝั่ง client วน `MapPoints.Points` เพื่อปักหมุดและวาด label จริง: `scripts/Players/0442_3DMap.luau:1309-1316`, `:1437-1438`

## Feature candidates (table ranked: ฟีเจอร์ | ต้องใช้ข้อมูลอะไร | หลักฐาน | ความมั่นใจ)

| # | ฟีเจอร์ | ต้องใช้ข้อมูลอะไร | หลักฐาน | ความมั่นใจ |
|---|---|---|---|---|
| 1 | **Skill cooldown HUD / tracker** อ่าน CD จริงรายสกิลพร้อมนับถอยหลัง | attr `CD_<item>_<key>` + `GetServerTimeNow()` + ตาราง `Skills[key].Cooldown` เป็น fallback | `scripts/Players/0670_SkillPanel.luau:753-760`, `:1870-1874`; `scripts/ReplicatedStorage/0060_Fruit.luau:7-21` | สูง — มีโค้ดเกมทำอยู่แล้ว |
| 2 | **Damage calculator / จัดอันดับสกิลคุ้ม** | `Dmg_<key>` จาก SkillInfo + `FruitDamage` + `WeaponTiers` + Haki/Buso + accessory buff | `scripts/Players/0474_FruitPreviewClient.luau:1338-1349`; `scripts/ReplicatedStorage/0075_WeaponTiers.luau:5-20`; `scripts/ReplicatedStorage/0065_HakiUpgrade.luau:6-37` | สูง (ตัวเลข base มี) / กลาง (สูตรเต็มอยู่ server) |
| 3 | **Waypoint teleport menu** 105 จุด + หมวด/สี | `MapPoints.Points[].Pos`, `Categories` | `scripts/ReplicatedStorage/0066_MapPoints.luau:94-727`; `scripts/Players/0442_3DMap.luau:679` | สูง — พิกัดเป็น Vector3 ตรง ๆ |
| 4 | **Range/hitbox visualizer + aim assist** ต่อสกิล | `FruitSkillRange` (Shape/Range/Radius) + `SkillAim.Track/Face/Hold` | `scripts/ReplicatedStorage/0062_FruitSkillRange.luau:12-296`; `scripts/ReplicatedStorage/0072_SkillAim.luau:3-105` | สูง |
| 5 | **Fruit gacha EV / แนะนำขาย** | rarity weights, ราคาขาย, gem/free spin bonus | `scripts/ReplicatedStorage/0061_FruitGacha.luau:4-49` | สูง |
| 6 | **Race/build advisor** เปรียบเทียบ buff ต่อสาย | `Races.Data`, `RaceV2.Data` | `scripts/ReplicatedStorage/0071_Races.luau:7-135`; `scripts/ReplicatedStorage/0070_RaceV2.luau:4-89` | สูง |
| 7 | **Haki upgrade planner** (cash/item ต่อเลเวล + stat gain) | `HakiUpgrade.Buso/Ken.Stats` + `Costs` | `scripts/ReplicatedStorage/0065_HakiUpgrade.luau:38-199` | สูง |
| 8 | **Conqueror Haki burst timer** (radius/stun/cd ตาม mastery) | `Radius=45`, `StunTime=2`, `Cooldown=20`, `Mastery` | `scripts/ReplicatedStorage/0076_ConquerorHakiConfig.luau:4-35`; `scripts/Players/0498_PenguinbyClient.luau:424-427` | สูง |
| 9 | **Auto Floppa Rescue** (เดินเข้าห้อง/หลบไฟ/กรงที่ถูก) | `Room`, `Lights`, `KeyCells/LockCells/ChainCells`, `EscortCell` | `scripts/ReplicatedStorage/0059_FloppaRescue.luau:52-70`, `:88-104` | กลาง — ต้องอ่าน quest state เพิ่ม |
| 10 | **ESP material icon resolver** | `MaterialIcons` map + asset ids | `scripts/ReplicatedStorage/0067_MaterialIcons.luau:3-10` | สูง |
| 11 | **Daily/PlayTime reward tracker** | `Days[7]`, `Rewards[8]`, `DayOffsetHours=7` (reset 07:00) | `scripts/ReplicatedStorage/0057_DailyLogin.luau:4-79`; `scripts/ReplicatedStorage/0069_PlayTime.luau:4-56` | สูง |
| 12 | **Accessory buff optimizer** | `Buff{DevilFruit,Strength,Sword,Defense}`, ราคาอัป/โอกาสสำเร็จ | `scripts/ReplicatedStorage/0054_Accessories.luau:10-53`, `:60-131` | สูง |
| 13 | **Geppo/air-jump counter** | `MaxStat=7900`, `PointsPerCharge=3500`, `HardCap=9` | `scripts/ReplicatedStorage/0063_GeppoStat.luau:4-8` | กลาง — ต้องอ่าน stat ผู้เล่น |
| 14 | **Title/Achievement checklist** 112 + 26 รายการ | `Titles.List`, `Achievements.List` | `scripts/ReplicatedStorage/0074_Titles.luau:127-136`; `scripts/ReplicatedStorage/0055_Achievements.luau:58-70` | สูง |
| 15 | **Boss/event timer** (World Boss ทุก 10 นาที, Sea Beast 400K$) | `MapPoints` Bosses + detail | `scripts/ReplicatedStorage/0066_MapPoints.luau:433-441` | กลาง — เวลาจริงมาจาก server event |
| 16 | **EXP boost / pass reminder** | `Products[].ProductId`, `GamePassId`, `Multiplier=2` | `scripts/ReplicatedStorage/0266_ExpBoostProducts.luau:4-45` | สูง |

## Unknowns

- **ไม่มีไฟล์ `FruitSkillInfo/`, `MeleeSkillInfo/`, `SwordSkillInfo/` ในดัมป์** — grep `_MANIFEST.tsv` = 0 และ grep โค้ดทั้งชุดเจอแค่การอ้างถึงแบบ runtime (`scripts/Players/0670_SkillPanel.luau:396`, `:430`, `:459`; `scripts/Players/0474_FruitPreviewClient.luau:418`) แปลว่าทั้งสามมีจริงในเกมแต่เป็น Instance folder (ไม่ใช่ ModuleScript) ดัมป์สคริปต์จึงไม่เก็บ; ตัวเลข 18/7 ในโจทย์ตรงกับ `Config.Fruit` (18) และ `Config.Melee` (7) ส่วน 17 ตรงกับจำนวนโฟลเดอร์ย่อยของ `Effect.Sword` — ต้องยืนยันเนื้อ folders ด้วย explorer dump รอบหน้า
- **โครงสร้างภายใน SkillInfo folder ไม่ทราบ** — รู้แค่ attribute contract `Name_/CD_/Req_/Dmg_/Alias_` จากผู้เรียก (`SkillPanel:1638-1639`, `FruitPreviewClient:1338`, `:1360-1363`) แต่ไม่รู้ว่ามี child กี่ตัว ครอบ fruit ครบ 18 ไหม และ Sword/Melee มี `Dmg_` ด้วยหรือไม่ (ในดัมป์มีแค่ fruit preview ที่อ่าน `Dmg_`)
- **สูตร damage จริงอยู่ server** — Config ทั้งสามชุดไม่มีฟิลด์ `Damage` เลย (grep = 0) และ `HitboxModule` require ไม่ได้ฝั่ง client (`scripts/ReplicatedStorage/0052_PvPRules.luau:6`). สิ่งที่ client เห็นคือ `Dmg_` (base) + `FruitDamage` (stat ผู้เล่น) เท่านั้น (`0474_FruitPreviewClient.luau:1344`) — damage หลังคูณ Haki/race/accessory/buso ต้องวัดในเกม
- **Cooldown ใน Config เป็นค่า UI ไม่ใช่ตัวบังคับ** — client ส่ง `FruitCast`/`SwordCast`/`MeleeCast` โดยเช็กแค่ 0.2 วิ (`scripts/Players/0470_FruitController.luau:100-106`; `0525_SwordController.luau:106-112`; `0758_LocalScript.luau:91-118`) การกันจริงอยู่ server ซึ่งไม่ได้ในดัมป์นี้; ตัวเลขที่เชื่อได้คือ `CD_` attribute ที่ server replicate มา (`SkillPanel:753-760`)
- **`SkillAim.MaxAimDistance = 600` ไม่ถูกใช้ในสคริปต์ client ที่ดัมป์มา** — grep เจอแค่ declaration (`scripts/ReplicatedStorage/0072_SkillAim.luau:105`) ขณะที่ raycast ของ controller ยิงไกล 1000 studs (`0470_FruitController.luau:46`) — อาจเป็นค่าฝั่ง server หรือ legacy
- **Vfx/Sounds/Assets/ItemPreviews เป็น Instance ไม่ใช่ Script** — ดัมป์เก็บเฉพาะ ModuleScript/LocalScript จึงไม่มี tree ของ asset; รู้แค่ path ที่โค้ดอ้าง เช่น `ReplicatedStorage.Vfx.Fruit.<Fruit>.<Skill>` (`scripts/ReplicatedStorage/0085_C.luau:7`) และ `ItemPreviews.Fruit` (`scripts/Players/0474_FruitPreviewClient.luau:400`)
- **`Config.DevilFruit` (17 ค่า) ไม่ตรงกับ `Config.Fruit` (18 ตัว)** — enum มี `Rubber`/`Fire` เป็นชื่อเก่าและไม่มี `Maku/Mero/Gura/Ope/Hie/Suke/GomuG4/G5` (`scripts/ReplicatedStorage/0058_DevilFruit.luau:3-20`) ขณะที่ `Config.Fruit` มีครบ 18 (`0060_Fruit.luau:4-384`) — ต้องเช็กว่าเกมใช้ enum นี้จริงหรือ legacy
- **`WeaponTiers` ไม่ครบทุก fruit** — ไม่มี Suke, GomuG5 (และไม่มี Maku? มี) (`scripts/ReplicatedStorage/0075_WeaponTiers.luau:5-20`) ทำให้fruit บางตัวได้ multiplier default 1 (`:34-42`)
- **MapPoints อาจไม่ตรงโลกปัจจุบัน** — เป็นพิกัด hardcode ใน Config (`0066_MapPoints.luau:94-727`) ไม่ได้ผูกกับ Workspace; ต้องเทียบกับ explorer dump (task t05) ก่อนทำ teleport จริง
- **`Titles` นับ `Id =` ได้ 112 แต่ผลรวม `Kind` = 111** — อาจมี 1 entry ไม่มี `Kind` หรือมี Id ซ้ำ; ต้องรัน enumerate ตอนรันไทม์เพื่อยืนยัน (`scripts/ReplicatedStorage/0074_Titles.luau:127+`)
- **FruitSkillRange ไม่มี GomuG4/G5** — มีแค่ `Gomu` (`0062_FruitSkillRange.luau:102-123`) และมี pseudo-entry `Invisible` (`:289`) ที่ไม่ใช่ fruit ใน Config — สกิลของ G4/G5 อาจ fallback ไปใช้ `Gomu` หรือไม่มี range ให้ client
