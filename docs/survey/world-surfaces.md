# World surfaces — capability survey

ขอบเขต: พื้นผิวโลกที่ client อ่านได้จาก explorer dump run `20261206_191506` (place `120105249098353`, Solara 3.0, props mode `core`, 72,221 nodes) และ script dump run `20261206_191439` (893 scripts). ทุก path ในเอกสารนี้มาจาก TSV/script จริง ไม่ได้เดา

## สรุป

- โลกทั้งหมดอยู่ใต้ `Workspace/Map` (Folder, 63 children) แยกเป็น 16 กลุ่มเกาะ, 198 monster spawn, 29 QuestNpc, 17 WorldNpc, 14 MapNpc, 25 จุดเกิดผลไม้, 17 จุด Set Spawn, 13 จุด SeaBeast, 6 SafeZone, 4 บอร์ด, 1 RaidAltar, 1 BossIsland
- **จุดเกิด/จุดสำคัญส่วนใหญ่เป็น Part ที่ไม่มีพิกัดในดัมป์** — props mode `core` เก็บ `Position` แค่ 2 แถว (ทั้งคู่เป็น `Frame`) และ `Size` แค่ของ UI แต่ **Model ทุกตัวมี `WorldPivot`** (4,744 แถว / 480 path ไม่ซ้ำ) จึงดึงพิกัดระดับ model ได้จากดัมป์ แต่พิกัดระดับ Part ต้องอ่านตอนรัน
- **เกาะถูกเลื่อนตำแหน่งตอนรัน**: attribute `IslandMoveOffset` 593 แถว มี 12 ค่าไม่ซ้ำ (`attributes.tsv:591`) และ `IslandTransform` 121 แถว (`attributes.tsv:3627`) → พิกัดเกาะจาก 3DMap/MapPoints เป็น "anchor โดยประมาณ" เท่านั้น ต้องอ่าน CFrame สด
- มีตารางพิกัดพร้อมใช้ 2 ชุดใน script: `Config.MapPoints` = **105 จุด / 11 หมวด** (`0066_MapPoints.luau:94-...`) และ `3DMap` = **19 เกาะพร้อมช่วงเลเวล** (`0442_3DMap.luau:419-515`) — ใช้ทำ teleport ได้ทันทีโดยไม่ต้องมี ESP
- มอนสเตอร์: 198 model แต่ **45 สายพันธุ์** (Roblox อนุญาตให้ instance พี่น้องชื่อซ้ำกันได้ ชื่อจึงซ้ำ) — `structure.tsv:31853`; 43 สายพันธุ์มี `Humanoid.MaxHealth`; HP ≈ Lv × 9–12 สำหรับมอนธรรมดา และ **Lv × 30–46 สำหรับ elite/boss** (Gorgon Rockheart 30.8, Slime King 32.6, Ancient Icebeast 35.7, Queen Wizard 39.0, Absolute Justice 40.0, Volcano Lord 42.3, Thunder God 45.8) → ตรวจจับ boss ด้วยอัตราส่วน HP/Lv ได้
- **ตัวจับเวลา event อ่านได้ตรง ๆ จากข้อความ BillboardGui**: `BossIsland/Obelisk/BossStatus` = "WORLD BOSS Next boss in 0:07" (`props/Workspace.p001.tsv:4732`), `RaidAltar/Orb/RaidStatus` = "Stone Raid | Ready in 2:00" (`props/Workspace.p004.tsv:33758`), `BossIsland/FruitAltar/Core/AltarStatus` = "FRUIT ALTAR Fruits 2 / 8 | Boss in 0:07 …" (`props/Workspace.p001.tsv:4592`), `DragonTimers` = "07:07" (`props/Workspace.p001.tsv:6530`)
- ผลไม้เกิดจริงเป็น `Tool` ใต้ `Workspace/Map/SpawnedFruits` (ดัมป์เจอ 1 ตัว: `Moko`) และมี `Highlight` + `PickupPrompt` ในตัว — ตัวเกมเองก็อ่าน folder นี้เพื่อทำ Fruit Radar (`0475_FruitRadarClient.luau:212-227`) จึงทำ ESP ผลไม้ได้ฟรีโดยไม่ต้องยิง remote
- NPC/มอนมี marker เป็น BillboardGui ที่ตั้งชื่อไว้ (`QuestMarker`, `SecretQuestMarker`, `CaptainMarker`, `FruitRadarMarker`, `LightGateSign`, `HintGui` …) — `0481_HideMarkersClient.luau:4-16`; พวกนี้คือ data source สำเร็จรูปสำหรับ intel
- อ่านอย่างเดียวทั้งหมด (read-only survey) — ไม่มีการเขียน repo, ไม่แตะ client code, ไม่ยิง remote

## สิ่งที่อ่าน

| source | rows/lines | what |
| :--- | ---: | :--- |
| `data/explorer/run_20261206_191506/structure.tsv` | 72,221 nodes (5.92 MB) | path, name, class, depth, childCount, tags ของทุก instance |
| `…/attributes.tsv` | 25,233 | attribute ทั้งหมด (SafeZone, NoCombat, AISleep, IslandMoveOffset, IslandTransform, LastAttackerId …) |
| `…/values.tsv` | 2,135 | ValueBase (IntValue Bounty/MaxEnergy, StringValue IsBoss, BoolValue IsR15 …) |
| `…/props/Workspace.p001-p004.tsv` | 340,000 แถว (30 MB) | property ของ Workspace (Text, MaxHealth, Enabled, WorldPivot …) — สตรีมทีละไฟล์ |
| `…/props/Players.p001.tsv` | 46,762 | property ของ Player/PlayerGui/PlayerScripts |
| `…/INDEX.md`, `…/_SUMMARY.md`, `…/_REMOTES.tsv` | 389 / 267 / 56 | ภาพรวม run, tags summary, remote list |
| `data/solara/run_20261206_191439/_MANIFEST.tsv` | 893 scripts | index ของ script ที่ decompile ได้ |
| `scripts/ReplicatedStorage/0066_MapPoints.luau` | 105 จุด / 11 หมวด | ตารางพิกัดร้าน/เควส/boss/เรือ/spawn |
| `scripts/Players/0442_3DMap.luau` | 19 เกาะ | ชื่อเกาะ + ช่วงเลเวล + พิกัด anchor + กล้อง `MapCamera` |
| `scripts/Players/0475_FruitRadarClient.luau` | 267 | วิธีที่เกมทำ marker ผลไม้ (ต้นแบบ ESP ผลไม้) |
| `scripts/Players/0481_HideMarkersClient.luau` | 153 | ชื่อ marker BillboardGui ทั้งหมด + setting ที่ซ่อนมัน |
| `scripts/ReplicatedStorage/0037_Questname.luau`, `0048_Weather.luau` | 13 / 40 บรรทัด | รายชื่อ quest และ weather ที่เกมรองรับ |

## Capabilities

| สิ่งที่ทำได้ | path/API | หลักฐาน (file:line หรือ TSV path) | read/write | ความเสี่ยง |
| :--- | :--- | :--- | :--- | :--- |
| ลิสต์เกาะทั้ง 16 กลุ่ม + จำนวน object ต่อเกาะ | `Workspace/Map/Islands/<Group>` | `structure.tsv:3071` (Folder cc=16); descendant counts จาก structure (PortIsland 5,604 / Colosseum 4,380 / Zombies island 3,788 / Prison 3,086) | read | ต่ำ — static |
| พิกัดเกาะ 19 จุดพร้อมช่วงเลเวล | ตาราง `t9` ใน `3DMap` | `0442_3DMap.luau:419-515` (Starter 5,10,200 … Full Haki Island -484,360,-1480) | read | กลาง — เกาะเลื่อน/หมุนตอนรัน (`IslandMoveOffset`) |
| ช่วงเลเวลต่อเกาะ (label บนแผนที่โลก) | `Workspace/Map/MapView/Count/info_Tag` + `count_Tag` | `structure.tsv:29098`; ข้อความ "Lv621 - Lv880" / "Marine Island" (`props/Workspace.p00x.tsv` path นี้) | read | ต่ำ |
| พิกัดร้าน/เควส/boss/เรือ/spawn 105 จุด | `Config.MapPoints.Points` | `0066_MapPoints.luau:94` เป็นต้นไป; World Boss `:438`, เรือ 10 จุด `:474-528` | read | ต่ำ — static config |
| พิกัด model (เกาะหลัก/BossIsland/มอน 1 ตัว/QuestNpc) | `Model.WorldPivot` | `props/Workspace.p001.tsv:4426` (BossIsland -250,20.8,2531); `props/Workspace.p003.tsv:75359` (Bandit -11.4,6.6,226.6); `props/Workspace.p004.tsv:31938` (Starter Quest 49.3,6.5,221.1 ตรงกับ MapPoints 49,6,221) | read | กลาง — 1 path ต่อชื่อ (ชื่อซ้ำยุบเหลือตัวแรก) |
| นับ/กรองมอนสเตอร์ตามเลเวลและ HP | `Workspace/Map/Monsters/<Name> [ Lv N ]` + `Humanoid.MaxHealth` | `structure.tsv:31853` (cc=198, 45 ชื่อ); HP ต่อสายพันธุ์จาก `props/Workspace.p00x.tsv` | read | ต่ำ |
| รู้ว่ามอนหลับ/ตื่น (AI dormant) | attribute `AISleep` บน model มอน | `attributes.tsv:13421` (124 แถว) | read | ต่ำ |
| รู้ว่ามอนถืออาวุธอะไร | attribute `IsSword` + child Tool | `attributes.tsv` (IsSword 60 แถว) เช่น `Monsters/King Kong [ Lv 20 ]/BananaSword` | read | ต่ำ |
| ตัวจับเวลา World Boss / Raid / Fruit Altar / Dragon | BillboardGui Text ใน Workspace | `props/Workspace.p001.tsv:4732`, `:4592`, `:6530`; `props/Workspace.p004.tsv:33758` | read | ต่ำ — server อัปเดตข้อความให้ |
| ตารางดรอป + ราคาซัมมอน + รีสปอว์น | `Workspace/Map/Boards/*DropBoard` (SurfaceGui/Gui Text) | `structure.tsv:795`; DragonDropBoard 15%/item, summon 350,000$; FullHakiDropBoard respawn 60s, BusoBook 25% / HakiBook 40% | read | ต่ำ |
| จุดเกิดผลไม้ 25 จุด + ผลไม้ที่เกิดจริง | `Workspace/Map/FruitSpawns/Part`, `Workspace/Map/SpawnedFruits/<Fruit>` | `structure.tsv:2558` (cc=25), `:46798` (Tool + Highlight + PickupPrompt) | read | ต่ำ |
| ทำ Fruit Radar เองโดยไม่ต้องซื้อ/เปิด attribute | อ่าน `SpawnedFruits.ChildAdded` แล้ววาด BillboardGui | `0475_FruitRadarClient.luau:212-227` (ต้นแบบ), `:63` (ชื่อ `FruitRadarMarker`), `:256` (ระยะ m = studs/3.5) | read (+ สร้าง GUI ฝั่ง client) | ต่ำ — เป็น replication ล้วน |
| ลิสต์ SafeZone และโซนห้ามคอมแบท | attribute `SafeZone` / `NoCombat` บน Part | `attributes.tsv:14650`, `:14653`; `structure.tsv:46667` (6 โซน) | read | ต่ำ |
| หาเรือผู้เล่น (BananaBoat / SeaDragon) | tag `BoatVehicle`, `BananaBoat`, `SeaDragonBoat` บน model ชื่อ `<player>_<type>` | `Workspace/dqwreui_y_Banana` (tag `BananaBoat,BoatVehicle`), `Workspace/XvnXcdX1_SeaDragon` (tag `BoatVehicle,SeaDragonBoat`) | read | ต่ำ |
| หา NPC ทั้งหมด (quest/world/shop) | `Map/QuestNpc`, `Map/WorldNpc`, `Map/MapNpc`, tag `NPC` | `structure.tsv:43615` (29), `:49494` (17), `:27767` (14), tag NPC 26 | read | ต่ำ |
| ใช้ marker ที่เกมสร้างอยู่แล้วเป็น data source | BillboardGui ชื่อ `QuestMarker/QuestMapIcon/QuestTrackMarker/SecretQuestMarker/CaptainMarker/HakiCraftMarker/FruitRadarMarker/AllyMarker/LightGateSign` | `0481_HideMarkersClient.luau:4-16` | read | ต่ำ |
| หา Set Spawn 17 จุด (พร้อม prompt "SetSpawnPoint") | `Workspace/Map/SpawnPoint/<1..17>` | `structure.tsv:46814`; ProximityPrompt.ActionText = `SetSpawnPoint`, HoldDuration 0.5, KeyCode F | read | ต่ำ |
| หา cave/doors/กล้อง cutscene | `Map/CaveEntrance` (ExitSpawn), `Map/Doors` (ProximityPrompt), `Map/Cutscene` (StartCam/ShotCam1-9), `Map/MapCamera` | `structure.tsv` path ตรง; `0442_3DMap.luau:2328` (`CurrentCamera.CFrame = workspace.Map:WaitForChild("MapCamera").CFrame`) | read | ต่ำ |
| ซ่อน FX ที่กินแรง (ภูเขาไฟ/เงา/Haki) | `VolcanoFallingRocks`, `Map/Vocalno`, `WorldBossFx`, `HakiFx`, `ConquerorFx`, `SoruFx`, `HieIce(Fx)`, `FloppaRescueFx`, `Visual` | `structure.tsv:52063`, `:47941`, `:52202`; `Map/Vocalno/idklol` มี ParticleEmitter rate 120/180/200 | write (client-only: Destroy/Transparency) | ต่ำ — ต้องคืนค่าตอนปิดฟีเจอร์ |

## Feature candidates

| # | ฟีเจอร์ client | ต้องใช้ | หลักฐาน | ความมั่นใจ |
| ---: | :--- | :--- | :--- | :--- |
| 1 | **Teleport menu 105 จุด** (ร้าน/เควส/boss/เรือ/spawn) | ตาราง `Config.MapPoints` ฝังใน client + Teleport/CFrame | `0066_MapPoints.luau:94-720` | สูง — พิกัดครบและคงที่ |
| 2 | **Island teleport 19 เกาะ + ช่วงเลเวล** | ตาราง `3DMap` + อ่าน CFrame เกาะสดถ้าต้องการแม่น | `0442_3DMap.luau:419-515`; `IslandMoveOffset` (`attributes.tsv:591`) | สูง (anchor) / กลาง (แม่นยำ เพราะเกาะเลื่อน) |
| 3 | **Monster ESP + filter เลเวล/HP + boss highlight** | `Workspace/Map/Monsters` + `Humanoid.Health/MaxHealth` + ตรรกะ HP/Lv>25 | `structure.tsv:31853`; ตาราง HP/Lv ในภาคผนวก A2 | สูง |
| 4 | **Event timer HUD** (World Boss / Raid / Fruit Altar / Dragon) | อ่าน `Text` ของ 4 BillboardGui แล้ว parse เวลา | `props/Workspace.p001.tsv:4732`, `:4592`, `:6530`; `p004:33758` | สูง — ข้อความเป็นตัวเลขล้วน |
| 5 | **Fruit ESP/radar ฟรี** (แทน FruitRadar ที่ต้องเปิด attribute) | `SpawnedFruits.ChildAdded/ChildRemoved` + Highlight/Billboard | `0475_FruitRadarClient.luau:212-227` | สูง |
| 6 | **NPC/quest ESP + ปุ่ม teleport หา NPC** | `QuestNpc`/`WorldNpc`/`MapNpc` + marker ที่มีอยู่ | `structure.tsv:43615`, `:49494`, `:27767`; `0481_HideMarkersClient.luau:4-16` | สูง |
| 7 | **Drop-table viewer** (ดรอปอะไร เท่าไร จากบอสไหน) | parse Text ของ `DragonDropBoard` / `FullHakiDropBoard` | `structure.tsv:795` + Text rows | สูง — ข้อมูลอยู่ในบอร์ดแล้ว |
| 8 | **Boat/SeaBeast tracker** | tag `BoatVehicle` + `SeaBeastSpawn` 13 จุด + `SeaBeast` sound/minigame | `structure.tsv:46674`; tag list | กลาง — SeaBeast เกิดตอนรัน (folder ว่างในดัมป์) |
| 9 | **Safe-zone indicator / auto-leave PvP** | attribute `SafeZone`/`NoCombat` + Player attr `InSafeZone`/`InFairZone` | `attributes.tsv:14650`, `:14653` | สูง |
| 10 | **FX switcher (performance mode)** | ทำ Transparency/Destroy กับ FX folder ที่ระบุ | `structure.tsv:52063`, `:47941`, `:52202` | กลาง — ต้องวัด FPS gain จริงก่อนอ้าง |
| 11 | **Minimap จาก WorldPivot** (480 model) | ดัมป์ `Model.WorldPivot` + อัปเดตสด | `props/Workspace.p001.tsv:4426` | กลาง — 1 path ต่อชื่อ, ต้อง resolve ซ้ำตอนรัน |
| 12 | **Spawn-point quick travel (17 จุด)** | `SpawnPoint/1..17` + prompt เดิม | `structure.tsv:46814` | กลาง — พิกัด Part ไม่มีในดัมป์ ต้องอ่านสด |

## Unknowns

- **พิกัดระดับ Part ไม่มีในดัมป์**: `Position` ปรากฏแค่ 2 แถว (ทั้งคู่ `Frame`), `Size` ของ Part ไม่ถูกเก็บ — จึงต้องอ่าน `part.Position` ตอนรันสำหรับ `FruitSpawns`, `SeaBeastSpawn`, `SpawnPoint`, `SafeZones`
- **ชื่อซ้ำทำให้พิกัดยุบ**: `Workspace/Map/Monsters/<Name>` มีชื่อซ้ำ 2–10 ตัว แต่ WorldPivot เก็บได้แค่ path ละค่า → ได้พิกัดแค่ตัวแรกของแต่ละชื่อ (45/198)
- **เกาะเคลื่อนที่**: 12 ค่า `IslandMoveOffset` ไม่ทราบว่าใครเป็นคนเลื่อน (ไม่พบ script ฝั่ง client ที่เขียนค่านี้) — คาดว่าเป็น server แต่ยืนยันจากดัมป์นี้ไม่ได้; ค่า offset สูงสุด (-2727,0,1175) ห่างจาก anchor มาก
- **`Workspace/WorldBoss`, `RaidMobs`, `QuestEntities`, `SafeZoneWalls`, `VolcanoFallingRocks` ว่างในดัมป์** (cc=0) → เป็น container ที่ server เติมตอนรัน ชื่อ child/jobbing ไม่รู้
- **`Map/Islands/Prison`, `PortIsland`, `NewIslands`, `Dessert Islands` เป็น Folder** → ไม่มี WorldPivot; ได้พิกัดจาก 3DMap/MapPoints เท่านั้น
- **ไม่รู้ว่าผลไม้ที่เกิดชื่อมี suffix " Fruit" จริงไหม**: ดัมป์เจอ `SpawnedFruits/Moko` (ไม่มี suffix) แต่ client ตัด suffix `" Fruit$"` (`0475_FruitRadarClient.luau:21`) → ชื่อจริงตอนรันอาจเป็น "Moko Fruit"; ต้องเช็กสด
- **ไม่รู้ตำแหน่ง/เส้นทางของ Dragon Spawn**: `Map/DragonSpawn` ว่าง, มีแต่ `DragonTimers` + `DragonDropBoard` (summon 350,000$) + `ReplicatedStorage/Effect/Monster/BossDragon`
- **ไม่รู้ว่า `MapView/Count` ทั้ง 11 ตัวอยู่ตำแหน่งไหนในโลก** (Part ไม่มีพิกัด) และ `Enabled=false` ทั้งหมดในดัมป์ — น่าจะเปิดเฉพาะตอนเปิดแผนที่
- **ไม่รู้ว่า `SeaBeastSpawn` 13 จุดใช้กี่จุดต่อรอบ** และผูกกับ Cmdr `seabeast` (`0013_seabeast.luau`) อย่างไร
- **ไม่รู้ว่า `Map/Props/RequireLv` (29 child) คืออะไร** — ชื่อชี้ว่าเป็น prop ที่ต้องเลเวล แต่ไม่มี attribute ยืนยัน
- **`Assistant:<uuid>` tag 6 อัน** เป็น artifact ของ Studio ไม่ใช่ของเกม — ต้องกรองออกถ้าใช้ tag เป็น filter

---

## ภาคผนวก A — Catalog ละเอียด

### A1 Islands

`Workspace/Map/Islands` — Folder, direct children 16 (`structure.tsv:3071`):

| กลุ่ม | class | direct | descendants | หมายเหตุ |
| :--- | :--- | ---: | ---: | :--- |
| PortIsland | Folder | 592 | 5,604 | เกาะหลักฝั่ง Port (Lv1501-1900) |
| Prison | Folder | 392 | 3,086 | คุก (Lv1201-1500) |
| VocalnoIsland | Model | 174 | 802 | ภูเขาไฟ |
| SkypieaIslands | Model | 88 | 908 | WorldPivot (1887,127,389) |
| NewIslands | Folder | 46 | 144 | mesh ส่วนใหญ่ |
| Snow Islands | Folder | 40 | 583 | Lv301-450 |
| Colosseum | Model | 30 | 4,380 | PvP/quest Lv2951+ |
| MarineFord Islands | Folder | 24 | 1,161 | Lv621-880 |
| Zombies island | Model | 19 | 3,788 | WorldPivot (596,82,1490) |
| Vocalno Isalnds | Folder | 14 | 126 | เกาะไฟเล็ก |
| Holloween Islands | Folder | 12 | 945 | Lv451-620 |
| Dessert Islands | Folder | 7 | 519 | Sand (Pyramid/CowboyTown) |
| Jungle Islands | Folder | 7 | 811 | Lv3551+ (Tree Island) |
| Ice&Fire Islands | Folder | 4 | 942 | Factory/Rework |
| Stone Islands | Folder | 4 | 541 | Lv91-180 + StoneCave |
| Slime Islands | Folder | 1 | 212 | Lv181-300 |

`Workspace/Map/Starter Islands` — Folder, 43 direct (`structure.tsv:46962`): `Sea` (130), `SeaFloorFar` (112), `Tree` (15), `EventBoxes` (11), `Shop`, `Npc`, `Prop`, `Rock`, `Grass`, `Bush`, `Bridge`, `Basepart`, `Katana` (tag `Fifth guide`), `Camera`, `Part`

`Workspace/Map/MapView` (`structure.tsv:29098`) — 11 marker แต่ละตัวมี `info_Tag` (ชื่อเกาะ) + `count_Tag` (ช่วงเลเวล): Lv621-880 Marine, Lv301-450 Snow, Lv26-90 Sand, Lv91-180 Stone, Lv881-1040 Lava, Lv181-300 Slime Sword, Lv451-620 Halloween, Raid Island, Lv1-8 Starter, Lv9-25 Monkey Sword, Lv1041-1200 Skypiea

`Config.MapPoints.Categories` (`0066_MapPoints.luau:4-82`): Swords, Fighting, Fruits, Haki, Race, Quests, Secret, Bosses, Activities, Boats, Spawns (11 หมวด) — ไม่มีหมวด "Islands"

### A2 Monsters

- `Workspace/Map/Monsters` — Folder cc=198 (`structure.tsv:31853`); 45 ชื่อไม่ซ้ำ; multiplicity: 5×27 สายพันธุ์, 10×2, 7×2, 6×1, 4×2, 3×2, 1×9
- 191/198 model มี `Humanoid`; ทุกสายพันธุ์ที่ตรวจ (Bandit, Navy, Ghost, Athena, Girl Explorer) มี `WalkSpeed=16`, `JumpPower=50` (props `…/Humanoid`)
- attribute ต่อ model: `AISleep` (124 แถว), `FootOffset` (198 แถว, ~3), `LastAttackTime`/`LastAttackerId` อยู่บน Humanoid (110 แถว)
- `Workspace/Map/MonSpawn` — Folder 45 child, 1 folder ต่อสายพันธุ์ (`structure.tsv:31608`); จำนวน child ใน MonSpawn = จำนวน spawn ของสายพันธุ์นั้น
- ตาราง HP ต่อ level band (จาก `Humanoid.MaxHealth`, 43 สายพันธุ์):

| band | species | minHP | maxHP | HP/Lv เฉลี่ย |
| :--- | ---: | ---: | ---: | ---: |
| 1-8 | 1 | 24 | 24 | 24.0 |
| 9-25 | 2 | 82 | 192 | 8.9 |
| 26-90 | 2 | 269 | 489 | 10.1 |
| 91-180 | 2 | 819 | 4,620 | 19.9 |
| 181-300 | 2 | 1,804 | 8,470 | 21.3 |
| 301-450 | 3 | 3,245 | 15,180 | 19.2 |
| 451-620 | 3 | 5,192 | 23,375 | 20.7 |
| 621-880 | 4 | 7,700 | 34,430 | 19.6 |
| 881-1040 | 3 | 12,100 | 44,000 | 23.3 |
| 1041-1200 | 3 | 13,750 | 55,000 | 24.2 |
| 1201-1500 | 2 | 18,700 | 22,000 | 15.8 |
| 1501-1900 | 4 | 24,750 | 35,200 | 17.8 |
| 1901-2950 | 5 | 38,500 | 55,000 | 19.2 |
| 2951-3550 | 4 | 58,300 | 69,300 | 20.3 |
| 3551-4150 | 3 | 73,700 | 81,400 | 21.2 |

- ตัวอย่าง monster→HP→HP/Lv: Bandit Lv1 24 (24.0), Monkey Lv10 82 (8.2), Navy Lv621 7,700 (12.4), Prison Guard Lv1250 18,700 (15.0), Athena Lv3350 69,300 (20.7), Girl Explorer Lv3751 81,400 (21.7)
- elite/boss (HP/Lv สูงผิดปกติ): Gorgon Rockheart Lv150 4,620 (30.8), Slime King Lv260 8,470 (32.6), The Ancient Icebeast Lv425 15,180 (35.7), Queen Wizard Lv600 23,375 (39.0), Absolute Justice Lv860 34,430 (40.0), Volcano Lord Lv1040 44,000 (42.3), Thunder God Lv1200 55,000 (45.8)
- อาวุธของมอน (attribute `IsSword`): `Katana` (Ash Bandit), `Ace` (Fleet Admiral Kaelen, Magma Knight), `MiniYoru` (Absolute Justice), `BananaSword` (King Kong, Monkey), `DevilSword` (DevilNpc), `HallowScythe`
- `Workspace/Map/Monster` (Folder cc=0) และ `Workspace/Slime` มีอยู่ในโลกแต่ไม่มีลูก — เป็น container ที่อาจถูกใช้ spawn ตอนรัน

### A3 Bosses / raids / world boss

- `Workspace/Map/BossIsland` — Model cc=50 (`structure.tsv:1037`; WorldPivot `-250,20.8,2531`): `Arena`, `Base`, `BossSpawn`, `Dock`, `FruitAltar` (10), `Obelisk` + `Obelisk/BossStatus`, `RuneRing`, `RuneInner`, Pillar1-8, Rock1-16
- `Workspace/Map/BossIsland/Obelisk/BossStatus/Text` = "WORLD BOSS Next boss in 0:07" (`props/Workspace.p001.tsv:4732`) → countdown ต่อรอบบอสโลก
- `Workspace/Map/BossIsland/FruitAltar/Core/AltarStatus/Text` = "FRUIT ALTAR Fruits 2 / 8 | Boss in 0:07 Rewards x1.20 | Rare Fruit" (`props/Workspace.p001.tsv:4592`) → จำนวนผลไม้ที่ถวาย, เวลาบอส, ตัวคูณรางวัล
- `Workspace/Map/RaidAltar` — Model cc=3 (`structure.tsv:46052`; WorldPivot `760,-47,614` ใกล้ Stone Island): `Base/OfferPrompt`, `Orb/CandyPrompt`, `Orb/RaidStatus` = "Stone Raid | Ready in 2:00" (`props/Workspace.p004.tsv:33758`), `Pillar/RaidPrompt`
- `Workspace/WorldBoss` + `Workspace/WorldBossFx` — Folder cc=0 (`structure.tsv:52201`, `:52202`) → บอสโลกถูก spawn ตอนรัน
- `Workspace/Map/DragonTimers` — Part + `count_Tag` = "07:07" (`props/Workspace.p001.tsv:6530`); `Workspace/Map/DragonSpawn` Folder cc=0
- `Workspace/Map/Boards/DragonDropBoard`: summon cost 350,000$; drop Dragon Book / Dragon Eye / Haki Dragon อย่างละ 15% (Rare); Exp 50,000-100,000, Cash 50,000-95,000, Snow Token 5-15; "1 item max per kill", "Deal 10% of the damage to get rewards"
- `Workspace/Map/Boards/FullHakiDropBoard`: respawn ทุก 60 วินาที; Haki Book 40% (Common), Buso Book 25% (Uncommon), Buso Dragon 10% (Rare); killer เต็ม rate, assist ครึ่ง
- `Workspace/LightGate` — Part cc=4 (`structure.tsv:544`) + `LightGatePrompt`; `Workspace/LightGateSeal` — Folder cc=55 (`structure.tsv:558`) Glyph/Link/LockBody/SealDisk/SealRing/Slab
- `ReplicatedStorage/Remotes/BossRewardReveal` — RemoteEvent (`_REMOTES.tsv`) ใช้แสดงรางวัลบอส
- `Workspace/Map/NeonFuryDev/Head/SetSpawn/Head` มี `Mark` = "[ Dragon Spawn ]" และ `NameLabel` = "Boss" → จุดเกิด Dragon
- Cmdr `event` (`0008_event.luau`) ระบุ daily event: `colosseum`, `seaambush`, `auto` → event รายวันหมุนเวียน

### A4 Fruits

- `Workspace/Map/SpawnedFruits` — Folder (`structure.tsv:46798`); ดัมป์จับได้ 1 ตัว: `Moko` (Tool) มี `Handle` (MeshPart + 7 Decal), `Cube.004/PickupPrompt`, `FruitHighlight`, `Highlight`, `LocalScript`
- `Workspace/Map/FruitSpawns` — Folder cc=25 (`structure.tsv:2558`) เป็น Part เปล่า 25 จุด; attribute `IslandMoveOffset` ติดกับเกาะที่มันอยู่ (`attributes.tsv:591`)
- `Workspace/Map/RandomFruit` — Folder cc=2 (`structure.tsv:46063`): `Man` (NPC tag, `Sixth guide`) + `OddsBoard`
- `Workspace/Map/Sell Fruit` — Folder cc=1 (`structure.tsv:46688`): `Dubai` (NPC ขายผลไม้)
- ตัวเกมอ่านผลไม้จาก `workspace.Map.SpawnedFruits` ตรง ๆ และวาด marker เอง (`0475_FruitRadarClient.luau:212`, `:213-222`) — `MaxDistance = 1e999` (`:67`), ระยะแสดงเป็น "m" = studs/3.5 (`:256`)
- ผลไม้ที่ผู้เล่นถือ/ใส่ร่างกายเป็น Tool ที่มี attribute `IsFruit=true` (`0470_FruitController.luau:73`) — ใช้ทำ ESP "ใครถือผลไม้อะไร"
- รายชื่อผลไม้ทั้งเกม: `ReplicatedStorage/Config/DevilFruit` (`_MANIFEST.tsv` index 58, 385 bytes) — ใช้ joined กับ `FruitName` ในกระเป๋าเพื่อทำ ESP ผลไม้
- หมวด Fruits ใน MapPoints (6 จุด): Fruit Shop (-65,9,173), Random Fruit (674,6,587), Sell Fruit (715,6,556), Gura Permanent (1388,33,1125), Gomu G4 Permanent (1302,52,1130), Remove Fruit (730,6,596)

### A5 NPC / quests / boards

| กลุ่ม | path | จำนวน | ตัวอย่าง |
| :--- | :--- | ---: | :--- |
| QuestNpc | `Workspace/Map/QuestNpc` (`structure.tsv:43615`) | 29 | `Starter Quest`, `Buggy1`, `Floppa`, `Zora`, `Marrine`, `Vocalno`, `Monkey Island`, `Sand Island`, `Stone Island` |
| WorldNpc | `Workspace/Map/WorldNpc` (`structure.tsv:49494`) | 17 | `RemoveFruit`, `Penguinby`, `odshop_252W4S`, `tream46`, `PedroUndertales2301`, `Wakung_ngai` |
| MapNpc | `Workspace/Map/MapNpc` (`structure.tsv:27767`) | 14 | ทั้ง 14 ชื่อ `bbgun45621` (tag `NPC`) — NPC ซ้ำชื่อ |
| Fake NPC | `Workspace/Map/Fake NPC` (`structure.tsv:1712`) | 10 | `456` (tag Aeiou), `xSaikiz` (First Slime), `drybones223`, `StarterCharacter`, `Table1` (PyramidTable), `Table2` (Stone) |
| Npc | `Workspace/Map/Npc` (`structure.tsv:42826`) | 3 | `John` (First guide), `Jeff` (Third guide), `Bob` |
| Exchange | `Workspace/Map/Exchange` (`structure.tsv:1462`) | 3 | `Jimmy` (Fourth guide), `Frostfang`, `SandNpc` |
| Guide อื่น | กระจาย | 6 | `Second guide`, `Fifth guide` (Starter Islands/Katana), `Sixth guide` (RandomFruit/Man) |
| Boards | `Workspace/Map/Boards` (`structure.tsv:795`) | 4 | `BountyBoard` (WANTED Top 10 + ค่า bounty), `DragonDropBoard`, `FullHakiDropBoard`, `HorseSandSign` |
| บอร์ดอื่น | `Map/PoliceTokenBoard`, `Map/RandomRace/RaceBoard`, `Map/RandomFruit/OddsBoard` | 3 | Police token, race reroll, อัตราออกผลไม้ |
| งานรายวัน/เควสชื่อ | `Cmdr Types/Questname` (`0037_Questname.luau`) | 7 | drybones223, tream46, PyramidTable, RedLightGreenLight, OddStoneQuest, SlimeIslandQuest, SnowIslandQuest |

- `BountyBoard` แสดง Top 10 ผู้เล่น (PlayerName/Rank/Value) — `props/Workspace.p00x.tsv` path `Map/Boards/BountyBoard/Board/SurfaceGui/Frame/List/Row1..10`
- NPC ทุกตัวมี `Head/SetSpawn` Attachment (35 จุด) — ใช้เป็นจุด teleport หา NPC ได้

### A6 Boats / vehicles / sea beast

- tag `BoatVehicle` 2 ตัว: `Workspace/dqwreui_y_Banana` (tag `BananaBoat,BoatVehicle`) และ `Workspace/XvnXcdX1_SeaDragon` (tag `BoatVehicle,SeaDragonBoat`) — ชื่อ model = `<ชื่อผู้เล่น>_<ชนิดเรือ>`
- โครงเรือ Banana: `VehicleSeat` + `BoatAlignOrientation` + `BoatLinearVelocity` + `BoatDriveAttachment` + WeldConstraint ×3 + `Seat` ×2 + `Union`
- โครง SeaDragon: 44 part (Boom/Deck/Eye/Fin/Head/Horn/Hull/Jaw/Keel) แต่ละชิ้นมี `BoatAutoWeld` WeldConstraint
- `Workspace/Map/SeaBeastSpawn` — Folder cc=13 (`structure.tsv:46674`) เป็น Part เปล่า 13 จุด (ชื่อ `Part` ทั้งหมด → ต้องอ้างจาก parent)
- SeaBeast ที่เกี่ยวข้อง: `SoundService/SeaBeastSpawn` (Sound), `StarterPlayer/StarterPlayerScripts/SeaBeastCutscene`, `SeaBeastMinigameClient`, `Players/*/PlayerGui/SeaBeastMinigame`, Cmdr `seabeast` (`0013_seabeast.luau`: spawn ที่ `random` หรือ `near`)
- `ReplicatedStorage/BoatNav` (ModuleScript) + `ReplicatedStorage/BoatExit` (RemoteEvent) → มีระบบ nav/ออกจากเรือฝั่ง client
- MapPoints หมวด Boats: 10 จุด "Boat" กระจายทั่วแผนที่ (`0066_MapPoints.luau:474-528`)

### A7 Safe zones + FX ที่ควรซ่อน

- `Workspace/Map/SafeZones` — Folder cc=6 (`structure.tsv:46667`): `FruitGacha`, `HakiColor`, `SeaBoxing`, `TokenBanana`, `TokenSnow`, `WatFair`
- attribute: `SafeZone=true` บน FruitGacha / HakiColor / TokenBanana / TokenSnow (`attributes.tsv:14650`); `NoCombat=true` บน SeaBoxing / WatFair (`attributes.tsv:14653`)
- `Workspace/SafeZoneWalls` — Folder cc=0 (`structure.tsv:51520`) → กำแพงถูกสร้างตอนรัน
- Player attribute คู่กัน: `InSafeZone` (server-set ทุกคน) และ `InFairZone` (server-set เฉพาะตอนอยู่ในโซน); เกมใช้ `InFairZone` ปิด CoreGui backpack (`0466_FairZoneClient.luau:28,52`) และใช้ `InSafeZone`/`InCombat` ตัดสินคอมแบท (`0052_PvPRules.luau:142-152`)
- FX/สภาพอากาศที่ client ควรซ่อนเมื่อทำ performance mode:
  - `Workspace/Map/Vocalno` (Folder cc=7, `structure.tsv:47941`) — `idklol` 5 Part + ParticleEmitter rate 120/180/200, `Splash` ×2 rate 210
  - `Workspace/VolcanoFallingRocks` (cc=0, `structure.tsv:52063`)
  - `Workspace/WorldBossFx` (cc=0, `structure.tsv:52202`), `Workspace/HakiFx` (2 model HakiShell ต่อผู้เล่น), `Workspace/ConquerorFx`, `Workspace/SoruFx`, `Workspace/HieIce`, `Workspace/HieIceFx`, `Workspace/FloppaRescueFx`, `Workspace/Visual`
  - tag `WindShake` 1,363 + `WindShakeController` 996 — ต้นไม้ที่แกว่ง (ตัวกิน CPU หลักของแผนที่)
  - tag `AuraInstance` 4 (ParticleEmitter ใต้ `ReplicatedStorage/Assets/hit`)
- Weather ที่เกมรองรับ (Cmdr type `weather`): `Rain`, `SunnyHeat`, `Blizzard`, `Sandstorm`, `DenseFog`, `Normal`, `Clear` (`0048_Weather.luau`)

### A8 Teleport anchors

| anchor | path | จำนวน | หลักฐาน |
| :--- | :--- | ---: | :--- |
| Set Spawn | `Workspace/Map/SpawnPoint/<1..17>` | 17 | `structure.tsv:46814`; ProximityPrompt `SetSpawnPoint` + BillboardGui "Set spawn" |
| Spawn points (พิกัด) | `Config.MapPoints` หมวด Spawns | 15 | `0066_MapPoints.luau` (`Spawns` 15 จุด) |
| Island anchors | `3DMap.t9` | 19 | `0442_3DMap.luau:419-515` |
| Map points (ร้าน/เควส/boss) | `Config.MapPoints` | 105 | `0066_MapPoints.luau:94-720` |
| Doors | `Workspace/Map/Doors` (Part + ProximityPrompt) | 1 | `structure.tsv` path |
| Cave | `Workspace/Map/CaveEntrance` (Hole, Rim ×9, `ExitSpawn`) | 12 | `structure.tsv` path |
| Cutscene cameras | `Workspace/Map/Cutscene` (StartCam, ShotCam1-9, EnterCam, StartWalk, CaveWalk, EndWalk) | 15 | `structure.tsv` path |
| Map camera | `Workspace/Map/MapCamera` (Part) | 1 | `0442_3DMap.luau:2328` ใช้ CFrame เป็นกล้องแผนที่ |
| LightGate | `Workspace/LightGate/LightGatePrompt` | 1 | `structure.tsv:544` |
| Boss arena | `Workspace/Map/BossIsland/BossSpawn` | 1 | `structure.tsv:1037` |
| Raid altar | `Workspace/Map/RaidAltar` (760,-47,614) | 1 | `props/Workspace.p004.tsv:33702` |
| Monster spawn (species) | `Workspace/Map/MonSpawn/<species>/…` | 45 folders | `structure.tsv:31608` |

หมายเหตุ: anchor ที่เป็น Part จะไม่มีพิกัดในดัมป์ (SpawnPoint, FruitSpawns, SeaBeastSpawn, SafeZones, Doors, LightGate) → ต้องอ่าน `Position` สด; ส่วน anchor ที่เป็น Model และมี `WorldPivot` (BossIsland, RaidAltar, QuestNpc, Islands แบบ Model) ใช้พิกัดจากดัมป์ได้

### A9 Tags inventory (52 distinct)

| tag | objects | ประโยชน์ |
| :--- | ---: | :--- |
| `WindShake` | 1,363 | performance — ปิด/ลดได้ถ้ารู้วิธี |
| `WindShakeController` | 996 | performance — คู่กับ WindShake |
| `MapMaterialLOD` | 294 | performance — LOD ของแผนที่ |
| `_BrushtoolBrushed` | 107 | ไม่มีประโยชน์ (ศิลปะ) |
| `Emitters` | 82 | FX |
| `NoFace` | 60 | ไม่มีประโยชน์ |
| `NPC` | 26 | **ESP NPC** (Exchange/Fake NPC/MapNpc/Npc/RandomFruit/Starter Islands Shop) |
| `RD_S` / `RD_W` | 8 / 4 | ไม่ทราบ (น่าจะ Right/Left?) |
| `RbxDefaultVoiceEmitter` | 7 | ไม่มีประโยชน์ |
| `First Bandit` / `First Slime` / `First Golem` / `First Monkey` / `Frostfang Stalker` / `Ancient Icebeast` / `Sec Slime` | 6/6/5/5/5/1/1 | **แท็กเฉพาะสายพันธุ์มอน** — ใช้แยกมอน "ตัวแรก" ของแต่ละแบบ |
| `BoatVehicle` | 2 | **ESP เรือ** |
| `BananaBoat` / `SeaDragonBoat` | 1 / 1 | แยกชนิดเรือ |
| `AuraInstance` | 4 | FX (ReplicatedStorage) |
| `First..Sixth guide` | 1 each | **หา NPC guide** (quest chain) |
| `PyramidTable` / `Stone` / `Katana` / `Buso` / `Ken` / `Aeiou` / `drybones223` / `tream46` | 1 each | ระบุ object เฉพาะเควส |
| `*Prompt` 10 ตัว (EggScoop, EggScoopHoop, SeaBoxing, SoiDao, Gura, DoubleKatana, Rebirth, HalloweenFist, GomuG4, FerrisWheelRide) | 1 each | ชี้ prompt พิเศษ (สกิล/รางวัล) |
| `Assistant:<uuid>` ×6 | 1 each | **ขยะจาก Studio — ต้องกรองออก** |

### A10 Values inventory

| class | rows | ตัวอย่าง / ความหมาย |
| :--- | ---: | :--- |
| Vector3Value | 967 | offset ของ Attachment (`OriginalPosition`, `OriginalSize`) — ไม่ใช่ข้อมูลเกม |
| StringValue | 622 | `AvatarPartScaleType`, animation id, UUID, `IsBoss` (บน `Full Haki user/HumanoidRootPart`) |
| ObjectValue | 214 | `ThumbnailCameraTarget`, `creator` (ชี้ `Players/<name>`) |
| CFrameValue | 205 | `ThumbnailCameraValue` (ใช้ทำ thumbnail) |
| NumberValue | 101 | `Weight` ของ animation, `ScaleDampeningPercent`, Body scale |
| IntValue | 24 | **`MaxEnergy`** 11 ตัว ( stamina cap ของตัวละคร) + **`Bounty`** 13 ตัว (leaderstats) |
| BoolValue | 2 | `IsR15=false` |

- `Workspace/<player>/MaxEnergy` (IntValue) — `values.tsv:24` ค่า 39600; ผู้เล่นอื่น 105 / 340 / 3070 → พลังงานสูงสุดต่างกันตามเลเวล/บัฟ
- `Players/<name>/leaderstats/Bounty` (IntValue) — `values.tsv:2087` (3REFVV 1,585,500; dqwreui_y 8,647,544; sasuw444 10,000,000)
- ไม่พบ ValueBase ประเภท "เงินสด/inventory" ใต้ Workspace หรือ Players — เงินอยู่ใน replica (ดู `player-state.md`)
