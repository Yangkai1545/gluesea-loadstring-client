# Player Scripts — capability survey

> ขอบเขต: LocalScript/ModuleScript ฝั่ง client ของเกม Gluesea (PlaceId `120105249098353`)
> แหล่งข้อมูล: `data/solara/run_20261206_191439/` (Solara 3.0, ดัมป์ 2026-12-06 19:14–19:24, decompiled 617/893)
> Fingerprint ของไฟล์ทั้งหมด: `-- https://lua.expert` บรรทัดแรก, มีคอมเมนต์ `-- line: N` และ `-- upvalues: ...` → ชื่อ local เป็นของ decompiler (`v1`, `t1`, `p1`) ไม่ใช่ชื่อจริงในเกม
> ข้อจำกัดสำคัญ: ดัมป์นี้มีแค่ฝั่ง client — **พิสูจน์ไม่ได้ว่า server validate อะไร** ทุกข้อความเชิงช่องโหว่จะติดป้าย `unverified` ตามกฎ `luau-decompile-reading`

## สรุป

client ของเกมนี้ "บางมาก" และทำงานแบบ **client-authoritative เกือบทั้งหมดในส่วนที่ผู้เล่นมองเห็น**: การเล็งถูกคำนวณใน client และส่งพิกัด `MouseHit` ขึ้น server (`scripts/Players/0470_FruitController.luau:111`, `scripts/Players/0525_SwordController.luau:107`), physics ของเรือและว่ายน้ำถูกขับด้วย BodyMover/Constraint ที่ client สร้างเอง (`scripts/Players/0448_BoatDriver.luau:238`, `scripts/Players/0524_Swim.luau:250`), และมินิเกมทุกตัวเป็น UI/logic ฝั่ง client ที่ส่ง "ผลลัพธ์" กลับไปเอง (`scripts/Players/0511_SeaBeastMinigameClient.luau:339`)

สิ่งที่ได้จากการสำรวจ (สรุปสั้น):

1. **มีระบบ ESP/radar ของเกมเองอยู่แล้ว** — `FruitRadarClient` สร้าง marker ให้ทุก fruit ใต้ `workspace.Map.SpawnedFruits` เมื่อ LocalPlayer มี attribute `FruitRadar` และแปลงระยะเป็นเมตรด้วย `studs / 3.5` (`scripts/Players/0475_FruitRadarClient.luau:206`, `:212`, `:224`, `:256`) → attribute เป็นของ local จึงเป็นช่องทางเปิด radar ฟรี (ทดสอบแล้วในระดับโค้ด, ยังไม่ทดสอบในเกม)
2. **ตารางพิกัดเกาะทั้งเกมอยู่ใน client** — `3DMap` มีรายชื่อเกาะ + ช่วงเลเวล + `Vector3` ของจุดเกิด 19 รายการ (`scripts/Players/0442_3DMap.luau:419-515`) ใช้ทำ waypoint/teleport ได้ทันทีโดยไม่ต้องดัมป์ world
3. **สถานะต่อสู้ของ "ผู้เล่นคนอื่น" อ่านได้** — `BusoLevel` (0–5) บน Player และ `HakiActive` บน Character ถูกอ่านให้ทุกคนในเกม (`scripts/Players/0480_HakiVisual.luau:98`, `:545-550`) ส่วน `KenDodges`/`KenRefillAt` ถูกอ่านบน character ตัวเอง (`scripts/Players/0492_KenDodgeUI.luau:153-154`) และ `HasConqueror`/`YukiFlying` อ่านบน LocalPlayer/Character (`scripts/Players/0488_Movement.luau:879`, `scripts/Players/0480_HakiVisual.luau:535`)
4. **คูลดาวน์เกมเป็น attribute ที่ replicate มาให้อ่าน** — `CD_<tool>_<key>` บน LocalPlayer (`scripts/Players/0670_SkillPanel.luau:1870-1874`) และ `CD_<key>`, `Req_<key>`, `Dmg_<key>`, `Name_<key>` บน Tool (`scripts/Players/0474_FruitPreviewClient.luau:1360-1363`)
5. **ช่องทางรับ-ส่งหลักคือ `Networks` (custom remote bus) ไม่ใช่ RemoteEvent ตรง ๆ** — PlayerScripts ส่ง 41 channel / รับ 51 channel (ตารางใน §สิ่งที่อ่าน) ส่วน remote ดิบมีเพียง `BoatExit`, `Load.Start`, `CmdrClient` (`scripts/Players/0448_BoatDriver.luau:365`, `scripts/Players/0487_Load.luau:581`)

สรุปความเสี่ยง: ทุกอย่างที่ client ทำได้ (aim, minigame result, boat physics, water-walk) อ้างอิงโค้ด client ได้ชัด แต่ **ระดับการป้องกันฝั่ง server ไม่ทราบ** — ต้องทดสอบสดก่อนสรุปเป็นช่องโหว่

## สิ่งที่อ่าน

### ขอบเขตและจำนวน

| รายการ | จำนวน | หมายเหตุ |
|---|---|---|
| `Players.BobbyTheTrave1er.PlayerScripts.*` | 91 LocalScript + 7 ModuleScript | มีไฟล์ decompile ครบใน `scripts/Players/` |
| `StarterPlayer.StarterPlayerScripts.*` | 91 LocalScript + 7 ModuleScript | เป็น mirror ของชุดบน, manifest ระบุ `file = -` (ไม่มีไฟล์แยก) |
| `StarterPlayer.StarterCharacterScripts.LocalScript` | 1 | 299 bytes, ไม่มีไฟล์ decompile |
| `Init.Modules` | 6 ModuleScript | `Cmdr`, `Load`, `Movement`, `Notify`, `Value`, `hp` |
| `RbxCharacterSounds.AtomicBinding` | 1 ModuleScript | module เสริมของ sound |

หมายเหตุ: ไฟล์ในโฟลเดอร์ `scripts/Players/` มีทั้ง PlayerScripts (442–539), PlayerGui (638–679) และ Backpack tool scripts (752–760) — รายงานนี้ enumerate เฉพาะ PlayerScripts เป็นหลัก และอ้าง PlayerGui/Backpack เฉพาะเมื่อเป็นบริบทของ feature (ระบุ "adjacent")

### ตารางสคริปต์ทั้งหมด (coverage — ครบทุกตัว)

`†` = อ่านเฉพาะ header/โครงสร้าง ยังไม่อ่านละเอียด, `—` = ไม่มี

| path | lines | purpose | channels used | attributes used |
|---|---:|---|---|---|
| `scripts/Players/0442_3DMap.luau` | 2396 | แผนที่ 3D + ตารางเกาะ/เลเวล/พิกัด + เปิดกล้อง map | recv `ViewMap` | `UpdateLogsClosed` |
| `scripts/Players/0443_AdminPanelClient.luau` † | 2297 | admin panel UI | send/recv `AdminPanel` | `IsAdmin` |
| `scripts/Players/0444_AssetPreloader.luau` † | 65 | preload asset ก่อนเข้าเกม | — | — |
| `scripts/Players/0445_AutoCanvasFit.luau` † | 94 | ปรับ scrolling frame ให้พอดี | — | — |
| `scripts/Players/0446_AutoTranslate.luau` † | 226 | แปลข้อความ UI อัตโนมัติ | — | `SourceText`, `NoTranslate` |
| `scripts/Players/0447_BalloonShootClient.luau` † | 1404 | มินิเกมยิงลูกโป่ง | send `BalloonShootFire/BuyAmmo/Quit`, recv `BalloonShootStart/State/End` | `THB`, `InCanShoot` |
| `scripts/Players/0448_BoatDriver.luau` | 374 | ขับเรือด้วย constraint ฝั่ง client + ออกจากเรือเมื่อกระโดด | `BoatExit` (FireServer) | `BoatSpeed`, `BoatTurnSpeed`, `BoatFloatY`, `RescueId` |
| `scripts/Players/0449_BoatWakeFx.luau` † | 266 | vfx คลื่นท้ายเรือ | — | `Setting_Vfx` |
| `scripts/Players/0450_BurnFx.luau` † | 68 | vfx ติดไฟบน model ที่ถูก tag | — | `Setting_Vfx` |
| `scripts/Players/0451_CanShootClient.luau` † | 1404 | มินิเกมยิงกระป๋อง (โครงเดียวกับ Balloon) | send/recv `CanShoot*` | `THB`, `InCanShoot` |
| `scripts/Players/0452_CaptainMarkerClient.luau` | 224 | ป้าย "Sea Beast is out at sea!" | — | — (อ่าน `workspace["Sea Beast"]`) |
| `scripts/Players/0453_ChatVerifiedTag.luau` † | 52 | ใส่ tag verified ในแชท | — | `ChatVerified` |
| `scripts/Players/0454_ClientVfx.luau` | 2223 | relay VFX ทั้งเกม (sword/fruit/melee/monster/projectile/damage number) | recv `PlaySwordVFX`, `PlayFruitVFX`, `PlayMeleeVFX`, `PlayMonsterVFX`, `VfxSpawn`, `VfxMove`, `VfxRemove`, `VfxRelay` | `Setting_Vfx`, `Setting_HideOthersVfx` |
| `scripts/Players/0455_ConquerorHakiClient.luau` | 776 | VFX การระเบิดของ Conqueror Haki | recv `ConquerorBurst` | `Setting_Vfx`, `Setting_HideOthersVfx`, `LowSpec` |
| `scripts/Players/0456_CrewClient.luau` | 4160 | UI crew (สร้าง/join/invite/kick) | send/recv `Crew` | — |
| `scripts/Players/0457_CustomizeButtons.luau` | 1342 | ลาก/ย่อ-ขยายปุ่ม HUD และบันทึกตำแหน่ง | send `SaveButtonPositions` | `CustomPlaced`, `CustomSize`, `CustomDefaultPos/Size`, `HudScaleMul`, `IsCustomDragging`, `CapturingShiftKey` |
| `scripts/Players/0458_Cutscene.luau` | 515 | กล้อง cutscene + บัง CoreGui | recv `Cutscene` | — |
| `scripts/Players/0459_DartThrowClient.luau` † | 1549 | มินิเกมปาเป้า | send `DartThrow/Buy/Quit`, recv `DartStart/State/End` | — |
| `scripts/Players/0460_DashWallGuard.luau` | 197 | กัน dash ทะลุกำแพง (client-side velocity stop) | — | — |
| `scripts/Players/0461_DevilSwordExchangeClient.luau` † | 544 | UI แลก Devil Sword | send/recv `DevilSwordExchange` | — |
| `scripts/Players/0462_DragonBeamVfx.luau` † | 508 | vfx ลำแสงมังกร | — | `DragonBeamState`, `DragonBeamAim` |
| `scripts/Players/0463_DragonRaceClient.luau` † | 358 | UI แข่งมังกร | send/recv `DragonRace` | — |
| `scripts/Players/0464_DunkShootClient.luau` † | 1404 | มินิเกม dunk shoot | send/recv `DunkShoot*` | — |
| `scripts/Players/0465_EggScoopClient.luau` † | 433 | มินิเกมตักไข่ | send/recv `EggScoop` | `Centre`, `PathRadius`, `Omega`, `BaseAngle`, `Phase` |
| `scripts/Players/0466_FairZoneClient.luau` | 89 | ซ่อน backpack ใน fair zone | — | `InFairZone` |
| `scripts/Players/0467_FerrisWheelClient.luau` † | 93 | หมุน ferris wheel ฝั่ง client | — | `Center`, `MovingParts` |
| `scripts/Players/0468_FlightVfxClient.luau` † | 332 | vfx ตอนบิน | — | `Setting_Vfx`, `FlightVfxStyle` |
| `scripts/Players/0469_FlyingMonsterVfx.luau` | 439 | ปีก monster + eye laser | — | `FlyStyle`, `EyeLaserState`, `EyeLaserAim`, `Setting_Vfx`, `LowSpec` |
| `scripts/Players/0470_FruitController.luau` | 146 | cast fruit skill Z X C V E F | send `FruitCast`, `FlightControl` | `IsFruit`, `RawFruit`, `SpeedCap`, `Flight` |
| `scripts/Players/0471_FruitDisplayNames.luau` | 176 | เปลี่ยนคำว่า Pika → Light ในทุกข้อความ | — | — |
| `scripts/Players/0472_FruitEatPromptClient.luau` | 242 | prompt กิน/เก็บ fruit | recv `FruitEatPrompt`, send `ManageFruit` | — |
| `scripts/Players/0473_FruitHighlightPulse.luau` | 27 | tween Highlight ชื่อ FruitHighlight | — | — |
| `scripts/Players/0474_FruitPreviewClient.luau` | 1660 | ดูตัวอย่างสกิล fruit + กล้อง orbit | — | `CD_`, `Req_`, `Dmg_`, `Name_`, `Keys`, `DisplayName`, `FruitDamage` |
| `scripts/Players/0475_FruitRadarClient.luau` | 267 | radar fruit (marker + ระยะเมตร) | — | `FruitRadar` |
| `scripts/Players/0477_GamepadControls.luau` † | 403 | ปุ่ม gamepad เสริม | send `DropTool` | — |
| `scripts/Players/0476_GamePass.luau` | 16 | เปิด prompt ซื้อ gamepass | recv `PromptGamepass` | — |
| `scripts/Players/0478_Gojo.luau` | 201 | VFX NPC Gojo (Blue/Red/Purple/Domain) | recv `GojoVfx` | — |
| `scripts/Players/0479_HakiLookClient.luau` † | 608 | แต่งหน้าตา Haki | send `HakiLook` | `HakiLook*`, `HakiColor*` |
| `scripts/Players/0480_HakiVisual.luau` | 967 | aura/highlight ของ Buso/Ken ให้ทุกตัวละคร | — | `BusoLevel`, `HakiActive`, `KenActive`, `HakiLook*`, `HakiColor`, `HakiCycle`, `YukiFlying`, `FlightVfxStyle`, `LowSpec` |
| `scripts/Players/0481_HideMarkersClient.luau` | 153 | ซ่อน marker ตาม setting | — | `Setting_HideMarkers`, `Setting_HideNpcNames` |
| `scripts/Players/0482_HieIceClient.luau` | 410 | vfx พื้นน้ำแข็ง HieIce | — | `Setting_Vfx` |
| `scripts/Players/0483_HieWaterWalkClient.luau` | 55 | สร้างพื้นล่องหนให้น้ำเดินได้ | — | `HieWaterWalk` |
| `scripts/Players/0484_HorseWrapClient.luau` | 91 | ฉากโอนย้าย (teleport GUI) | `HorseWrapEvent.OnClientEvent` | — |
| `scripts/Players/0485_Init.luau` | 88 | loader ของ Init.Modules + เปิด touch controls | recv `Loaded` | — |
| `scripts/Players/0486_Cmdr.luau` (module) | 28 | เปิด Cmdr admin console | `CmdrClient` | — |
| `scripts/Players/0487_Load.luau` (module) | 682 | หน้าโหลด + handshake `Loaded` | `Start:FireServer("Loaded")` | `UpdateLogsClosed`, `AbilityButtonsReady`, `InMenu` |
| `scripts/Players/0488_Movement.luau` (module) | 2726 | dash/run/geppo/Buso/Ken/Conqueror | send `MovementAction`, `Haki`, `ConquerorHaki` | `SpeedCap`, `Stun`, `Stunned`, `Flight`, `InCombat`, `InFairZone`, `HasConqueror`, `GeppoStat`, `MobilityMult`, `Setting_BusoKey`, `Setting_KenKey`, `Setting_ConquerorKey`, `CapturingShiftKey`, `GeppoLeft` |
| `scripts/Players/0489_Notify.luau` (module) | 794 | toast notification | — | — |
| `scripts/Players/0490_Value.luau` (module) | 263 | ฟอร์แมตตัวเลข | — | — |
| `scripts/Players/0491_hp.luau` (module) | 405 | แอนิเมชันหลอดเลือด | — | — |
| `scripts/Players/0492_KenDodgeUI.luau` | 278 | ตัวเลข dodge ของ Ken + cooldown | — | `KenUnlocked`, `KenActive`, `KenDodges`, `KenRefillAt`, `KenLevel` |
| `scripts/Players/0493_KrathongClient.luau` † | 568 | ร้านกระทง | send/recv `Krathong` | `THB` |
| `scripts/Players/0494_LightGateClient.luau` † | 456 | ด่าน Light Gate | — | `LightGateUnlocked`, `LG_Level`, `LG_Dragon`, `LG_SeaBeast`, `LG_FullHaki` |
| `scripts/Players/0495_MonsterFxClient.luau` | 327 | damage number + flash + smooth HP bar | recv `MonsterFx` | — |
| `scripts/Players/0496_Notify.luau` | 15 | bridge channel Notify → module | recv `Notify` | — |
| `scripts/Players/0497_NpcFaceClient.luau` † | 174 | ใบหน้า NPC | — | — |
| `scripts/Players/0498_PenguinbyClient.luau` † | 1236 | pet penguin + accessory | send/recv `Accessory` | — |
| `scripts/Players/0499_PerformanceMode.luau` | 74 | ลด particle อัตโนมัติเมื่อ fps ต่ำ | — | `LowSpec` |
| `scripts/Players/0500_PersonalBoostHud.luau` † | 111 | HUD boost ส่วนตัว | — | `MyBoosts` |
| `scripts/Players/0501_PoliceBoardClient.luau` | 80 | กระดาน rank ตำรวจ | recv `PoliceRank` | `PoliceToken` |
| `scripts/Players/0502_ProfileClient.luau` | 1412 | โปรไฟล์ผู้เล่น | send/recv `Profile` | — |
| `scripts/Players/0503_PvPAutoTimer.luau` | 231 | นับถอยหลัง PvP auto on/off | — | `PvP`, `PvPAutoAt`, `PvPAutoOffAt` |
| `scripts/Players/0504_Pyramid.luau` † | 716 | มินิเกมปิรามิด | recv `Pyramid`, send `PyramidStatus` | — |
| `scripts/Players/0505_QuestNpcClient.luau` | 840 | marker NPC quest + เมนูรับเควส | send/recv `IslandQuestMenu` | `IslandQuestNpc`, `QuestMinLevel`, `QuestBossLevel`, `Setting_HideMarkers` |
| `scripts/Players/0506_RbxCharacterSounds.luau` † | 660 | เสียงตัวละคร | — | — |
| `scripts/Players/0507_AtomicBinding.luau` (module) | 290 | ผูก property กับ attribute | — | — |
| `scripts/Players/0508_SafeZoneWalls.luau` | 90 | สร้างกำแพง SafeZone (ในบิลด์นี้ไม่ถูก parent) | — | `PvP` |
| `scripts/Players/0509_SeaAnimClient.luau` † | 47 | แอนิเมชันทะเล | — | — |
| `scripts/Players/0510_SeaBeastCutscene.luau` † | 293 | cutscene Sea Beast | recv `SeaBeastEvent` | `Setting_SeaBeastCutscene` |
| `scripts/Players/0511_SeaBeastMinigameClient.luau` | 2442 | มินิเกม QTE 16 แบบบน Sea Beast | recv `SeaBeastMinigame`, send `SeaBeastMinigame` | — (อ่าน `workspace["Sea Beast"]`) |
| `scripts/Players/0512_SeaBoxingClient.luau` | 525 | มินิเกมต่อยมวยบนเรือ | send/recv `SeaBoxing` | `Centre`, `CameraPosition` |
| `scripts/Players/0513_SecretQuestMarkerClient.luau` | 243 | marker quest ลับ 7 จุด | — | `PinnedQuest` |
| `scripts/Players/0514_ServerAnnouncer.luau` † | 99 | ประกาศในแชท | — | — |
| `scripts/Players/0515_Shake.luau` | 55 | สั่นกล้องตามช่อง Shake | recv `Shake` | `Setting_CameraShake` |
| `scripts/Players/0516_SideQuestsClient.luau` | 308 | UI side quest + claim | send/recv `SideQuests` | — |
| `scripts/Players/0517_SkyRotation.luau` † | 134 | หมุน skybox | — | — |
| `scripts/Players/0518_SkySpoutClient.luau` † | 83 | vfx water spout | — | — |
| `scripts/Players/0519_Snow.luau` † | 252 | vfx quest หิมะ | recv `SnowQuest_Visual` | — |
| `scripts/Players/0520_SoruClient.luau` | 646 | Soru dash (ปุ่ม G) + afterimage | send `Soru`, recv `SoruFx` | `SpeedCap`, `Flight`, `YukiFlying`, `StunUntil`, `InFairZone`, `IsCustomDragging`, `Setting_Vfx`, `Setting_HideOthersVfx` |
| `scripts/Players/0521_StanceGuard.luau` | 70 | หยุด animation stance ค้าง | — | — (อ่าน `Animation:GetAttribute("Tool")`) |
| `scripts/Players/0522_StoneQuest.luau` | 286 | มินิเกมเลือกหิน E/R/T | send/recv `StoneQuest` | — |
| `scripts/Players/0523_StoneRaidClient.luau` † | 540 | UI Stone Raid | send/recv `StoneRaid` | — |
| `scripts/Players/0524_Swim.luau` | 441 | ว่ายน้ำ (BodyPosition/BodyVelocity ฝั่ง client) | send `SwimCore`, `Swim`; recv `Swim` | `HieWaterWalk` |
| `scripts/Players/0525_SwordController.luau` | 115 | cast sword skill Z X C V E F | send `SwordCast` | `IsSword`, `SpeedCap` |
| `scripts/Players/0526_ThbHudClient.luau` | 221 | HUD เงิน THB ใน fair zone | — | `InFairZone`, `THB` |
| `scripts/Players/0527_TitleShine.luau` † | 58 | เอฟเฟกต์เงา title | — | `TitleId` |
| `scripts/Players/0528_TournamentClient.luau` | 289 | ป้าย tournament + join | send/recv `Tournament` | — |
| `scripts/Players/0529_UiExclusive.luau` | 370 | ปิด UI อื่นเมื่อเปิดเมนู | — | — |
| `scripts/Players/0530_UiGuard.luau` | 479 | จัดการ UI ทับซ้อน + ซ่อน backpack | — | `UiGuardOpen`, `InFairZone`, `UpdateLogsClosed` |
| `scripts/Players/0531_Underwater.luau` | 77 | blur/color correction ใต้น้ำ | — | — |
| `scripts/Players/0532_VolcanoEnvironment.luau` † | 664 | ไฟ/หมอก volcano | — | `VolcanoLightingActive`, `VolcanoVeil` |
| `scripts/Players/0533_WeatherEnvironment.luau` † | 384 | แสงตามอากาศ | — | `CurrentWeather`, `ActiveWeatherInstance` |
| `scripts/Players/0534_WeatherFx.luau` † | 630 | ฝน/ฟ้าแลบ | — | `CurrentWeather` |
| `scripts/Players/0535_WorldBossClient.luau` | 329 | telegraph/meteor ของ World Boss | recv `WorldBossFx` | — (อ่าน `workspace.WorldBoss`) |
| `scripts/Players/0536_XmasUiTheme.luau` † | 461 | ธีม UI คริสต์มาส | — | `XmasWindow`, `BaseRot` |
| `scripts/Players/0537_ZombieEnvironment.luau` † | 718 | แสง/หมอก zombie town | — | `VolcanoLightingActive`, `ZombieVeil` |
| `scripts/Players/0538_ZombieSounds.luau` † | 442 | เสียง zombie | — | — |
| `scripts/Players/0539_footsteps.luau` | 166 | เสียงฝีเท้า | — | — |

### ช่องทาง (channels) — เฉพาะ PlayerScripts

ส่ง (41): `Accessory`, `AdminPanel`, `BalloonShootBuyAmmo`, `BalloonShootFire`, `BalloonShootQuit`, `CanShootBuyAmmo`, `CanShootFire`, `CanShootQuit`, `ConquerorHaki`, `Crew`, `DartBuy`, `DartQuit`, `DartThrow`, `DevilSwordExchange`, `DragonRace`, `DropTool`, `DunkShootBuyAmmo`, `DunkShootFire`, `DunkShootQuit`, `EggScoop`, `FlightControl`, `FruitCast`, `Haki`, `HakiLook`, `IslandQuestMenu`, `Krathong`, `ManageFruit`, `MovementAction`, `Profile`, `PyramidStatus`, `SaveButtonPositions`, `SeaBeastMinigame`, `SeaBoxing`, `SideQuests`, `Soru`, `StoneQuest`, `StoneRaid`, `Swim`, `SwimCore`, `SwordCast`, `Tournament`

รับ (51): `Accessory`, `AdminPanel`, `BalloonShootEnd`, `BalloonShootStart`, `BalloonShootState`, `CanShootEnd`, `CanShootStart`, `CanShootState`, `ConquerorBurst`, `Crew`, `Cutscene`, `DartEnd`, `DartStart`, `DartState`, `DevilSwordExchange`, `DragonRace`, `DunkShootEnd`, `DunkShootStart`, `DunkShootState`, `EggScoop`, `FruitEatPrompt`, `GojoVfx`, `IslandQuestMenu`, `Krathong`, `Loaded`, `MonsterFx`, `Notify`, `PlayFruitVFX`, `PlayMeleeVFX`, `PlayMonsterVFX`, `PlaySwordVFX`, `PoliceRank`, `Profile`, `PromptGamepass`, `Pyramid`, `SeaBeastEvent`, `SeaBeastMinigame`, `SeaBoxing`, `SideQuests`, `SnowQuest_Visual`, `SoruFx`, `StoneQuest`, `StoneRaid`, `Swim`, `Tournament`, `VfxMove`, `VfxRelay`, `VfxRemove`, `VfxSpawn`, `ViewMap`, `WorldBossFx`

Remote ดิบ (ไม่ผ่าน Networks): `ReplicatedStorage.BoatExit` (`scripts/Players/0448_BoatDriver.luau:365`), `ReplicatedStorage.Load.Start` (`scripts/Players/0487_Load.luau:581`), `ReplicatedStorage.CmdrClient.CmdrEvent/CmdrFunction` (`scripts/Players/0486_Cmdr.luau:28`), `Remotes.HorseWrapEvent` (`scripts/Players/0484_HorseWrapClient.luau:72`)

บริบท adjacent (PlayerGui/Backpack, ไม่อยู่ใน scope t03): `GetStats`, `OpenFruitShop`, `SaveButtonPositions` (Hud 0650), `FruitCast`/`SwordCast`/`MeleeCast`/`FlightControl` (SkillPanel 0670), `SettingsUpdate`/`PvPToggle` (0664), `TradeEvent` (0677), `StorageRequest`/`StorageSync` (0674), `Sword`/`SwordHandle`/`Combat`/`MeleeCast` (tools 0752–0760)

### Attributes — อ่าน 128 / เขียน 21 (เฉพาะ PlayerScripts)

อ่าน (128): `ActiveWeatherInstance`, `Animated`, `BaseAngle`, `BaseRot`, `BoatFloatY`, `BoatSpeed`, `BoatTurnSpeed`, `BusoLevel`, `CameraPosition`, `CapturingShiftKey`, `CD_`, `Center`, `Centre`, `ChatVerified`, `ClientRainOverride`, `ConquerorActive`, `CurrentWeather`, `CustomDefaultPos`, `CustomDefaultSize`, `CustomPlaced`, `CustomSize`, `DisplayName`, `Dmg_`, `DragonBeamAim`, `DragonBeamState`, `EmitCount`, `ExitDirection`, `EyeLaserAim`, `EyeLaserState`, `Flight`, `FlightVfxStyle`, `FlyStyle`, `FruitDamage`, `FruitRadar`, `FruitRarity`, `GeppoStat`, `HakiActive`, `HakiColor`, `HakiCycle`, `HakiLookCoverage`, `HakiLookFxOff`, `HakiLookNoCoat`, `HakiLookOutlineOff`, `HakiLookPlain`, `HakiLookStage`, `Hang`, `HasConqueror`, `HieWaterWalk`, `HudScaleMul`, `InCanShoot`, `InCombat`, `InFairZone`, `InMenu`, `IsAdmin`, `IsCustomDragging`, `IsFruit`, `IslandQuestNpc`, `IsSword`, `JumpLocked`, `KenActive`, `KenDodges`, `KenLevel`, `KenRefillAt`, `KenUnlocked`, `Keys`, `LG_Dragon`, `LG_FullHaki`, `LG_Level`, `LG_SeaBeast`, `LiftSpeed`, `LightGateUnlocked`, `LogsCloseBound`, `LowSpec`, `MenuOpen`, `MobilityMult`, `MovingParts`, `MyBoosts`, `Name_`, `NoTranslate`, `Omega`, `PathRadius`, `Period`, `Phase`, `PinnedQuest`, `PoliceToken`, `PulseMinFill`, `PulseMinOutline`, `PulseSpeed`, `PvP`, `PvPAutoAt`, `PvPAutoOffAt`, `QuestBossLevel`, `QuestMinLevel`, `Race`, `Radius`, `RawFruit`, `Req_`, `RescueId`, `SavedButtonPositions`, `SavedQualityLevel`, `Setting_`, `Setting_BoostFps`, `Setting_BusoKey`, `Setting_CameraShake`, `Setting_ConquerorKey`, `Setting_HideMarkers`, `Setting_HideOthersVfx`, `Setting_KenKey`, `Setting_KenVisual`, `Setting_SeaBeastCutscene`, `Setting_Vfx`, `SourceText`, `SpeedCap`, `SpeedMult`, `Stun`, `Stunned`, `StunUntil`, `THB`, `TitleId`, `Tool`, `TopY`, `UiGuardOpen`, `UpdateLogsClosed`, `VolcanoLightingActive`, `VolcanoVeil`, `XmasWindow`, `YukiFlying`, `ZombieVeil`

เขียน (21): `AbilityButtonsReady`, `ActiveWeatherInstance`, `BaseRot`, `CustomDefaultPos`, `CustomDefaultSize`, `CustomizeError`, `CustomPlaced`, `CustomSize`, `FlightVfx`, `GeppoLeft`, `HudScaleMul`, `IsCustomDragging`, `LogsCloseBound`, `LowSpec`, `SourceText`, `UiGuardOpen`, `UpdateLogsClosed`, `VolcanoLightingActive`, `VolcanoVeil`, `XmasWindow`, `ZombieVeil`

## Capabilities

| สิ่งที่ทำได้ | API/path/channel | หลักฐาน file:line | read/write | ความเสี่ยง |
|---|---|---|---|---|
| อ่านสถานะ Buso ของทุกตัวละคร (0–5) | `Player:GetAttribute("BusoLevel")` | `scripts/Players/0480_HakiVisual.luau:98`, `:104` | read | ต่ำ — ข้อมูลที่เกม replicate ให้อยู่แล้ว |
| อ่านว่าใครเปิด Buso/Haki อยู่ (ทุกคน) | `Character:GetAttribute("HakiActive")` | `scripts/Players/0480_HakiVisual.luau:545-550` | read | ต่ำ — อ่านในลูป `Players:GetPlayers()` |
| อ่านว่า Ken เปิดอยู่หรือไม่ (ตัวเอง) | `KenActive`, `KenUnlocked` | `scripts/Players/0492_KenDodgeUI.luau:151-152` | read | ต่ำ |
| อ่านจำนวน dodge ที่เหลือของ Ken (ตัวเอง) | `Character:GetAttribute("KenDodges")` + `KenRefillAt` | `scripts/Players/0492_KenDodgeUI.luau:153-155` | read | ต่ำ — ยืนยันบน character ตัวเอง; ของผู้เล่นอื่นยังไม่ยืนยัน |
| อ่านคูลดาวน์สกิล fruit/sword ต่อปุ่ม | `LocalPlayer:GetAttribute("CD_<tool>_<key>")`, `Tool:GetAttribute("CD_<key>")` | `scripts/Players/0670_SkillPanel.luau:1870-1874`, `scripts/Players/0474_FruitPreviewClient.luau:1361` | read | ต่ำ |
| อ่านดาเมจ/req/ชื่อสกิลของ fruit จาก tool | `Dmg_`, `Req_`, `Name_`, `Keys`, `DisplayName` | `scripts/Players/0474_FruitPreviewClient.luau:1338`, `:1360-1363`, `:1464` | read | ต่ำ |
| ยิงสกิล fruit พร้อมพิกัดเล็งจาก client | `Networks.Send("FruitCast",{Fruit,Skill,MouseHit})` | `scripts/Players/0470_FruitController.luau:108-115` | write | กลาง — `MouseHit` มาจาก client (`:111`), cooldown 0.2s อยู่ฝั่ง client (`:102`) |
| ยิงสกิล sword พร้อมพิกัดเล็ง | `Networks.Send("SwordCast",{Fruit,Skill,MouseHit})` | `scripts/Players/0525_SwordController.luau:104-111` | write | กลาง — เช่นเดียวกับ fruit; gate `SpeedCap`, `IsOnBoat` (`:98`) |
| ปล่อย Flight (F) | `Networks.Send("FlightControl",{Action="Release"})` | `scripts/Players/0470_FruitController.luau:122-125` | write | ต่ำ |
| Soru dash 26 studs + teleport HRP ฝั่ง client | `Networks.Send("Soru",{From,To})` + `HumanoidRootPart.CFrame` | `scripts/Players/0520_SoruClient.luau:169-180`, `:264` | write | กลาง/สูง (unverified server) — ระยะถูก clamp ฝั่ง client เท่านั้น (`:113`) |
| Dash / Run / Geppo | `MovementAction` (`action="Dash"/"Run"`, `"Geppo"`) | `scripts/Players/0488_Movement.luau:2227`, `:2135`, `:1771` | write | กลาง |
| เปิด/ปิด Buso, Ken, Conqueror | `Haki` (`"Buso"`/`"Ken"`), `ConquerorHaki` (`Action="Activate"`) | `scripts/Players/0488_Movement.luau:1903`, `:2020`, `:883` | write | กลาง — gate ด้วย `HasConqueror` (`:879`) |
| ควบคุมการว่ายน้ำ + splash | `SwimCore` (bool), `Swim` (`cmd="Splash"`) | `scripts/Players/0524_Swim.luau:85`, `:134`, `:150` | write | กลาง — BodyMover สร้างฝั่ง client (`:250-264`) |
| เดินบนน้ำ (พื้นล่องหน local) | Part `HieLocalFloor` + attribute `HieWaterWalk` | `scripts/Players/0483_HieWaterWalkClient.luau:9-18`, `:23`, `:40` | write (local) | กลาง — collision อยู่ฝั่ง client |
| ขับเรือด้วย LinearVelocity/AlignOrientation | `VehicleSeat.ThrottleFloat/SteerFloat` → constraint | `scripts/Players/0448_BoatDriver.luau:238-243` | write | กลาง/สูง (unverified) — physics เรือ client-driven |
| ออกจากเรือ | `BoatExit:FireServer()` (กันสแปม 0.4s) | `scripts/Players/0448_BoatDriver.luau:355-365` | write | ต่ำ |
| อ่าน spec เรือ | `BoatSpeed`, `BoatTurnSpeed`, `BoatFloatY`, `RescueId` | `scripts/Players/0448_BoatDriver.luau:89-91`, `:32` | read | ต่ำ |
| Fruit radar (marker + เมตร) | `workspace.Map.SpawnedFruits` + `FruitRadar` | `scripts/Players/0475_FruitRadarClient.luau:206`, `:212-224`, `:256` | read | ต่ำ — เป็นฟีเจอร์เกมเอง |
| ยืนยันกิน/เก็บ fruit | `ManageFruit` (`"EatConfirm"`/`"Storage"`) | `scripts/Players/0472_FruitEatPromptClient.luau:206`, `:221` | write | ต่ำ |
| พิกัดเกาะทั้งเกม (19 จุด) | ตาราง `t9` ใน 3DMap | `scripts/Players/0442_3DMap.luau:419-515` | read | ต่ำ — ข้อมูลอยู่ใน client |
| เปิดแผนที่ภาพรวม (กล้อง Scriptable) | recv `ViewMap` | `scripts/Players/0442_3DMap.luau:2338`, `:2326-2328` | read | ต่ำ |
| Marker NPC quest + เลเวลที่ต้องการ | Billboard `QuestMarker` | `scripts/Players/0505_QuestNpcClient.luau:126-131`, `:165` | read | ต่ำ |
| รายชื่อ quest ลับ 7 จุด + NPC เป้าหมาย | ตาราง `t1` (drybones223, tream46, Table1, 456, Table2, xSaikiz, Snow) | `scripts/Players/0513_SecretQuestMarkerClient.luau:10-54` | read | ต่ำ |
| Claim side quest | `SideQuests` (`Claim`/`ClaimNpc`) | `scripts/Players/0516_SideQuestsClient.luau:238`, `:282` | write | ต่ำ |
| เลือกหินในมินิเกม | `StoneQuest` (`ChosenIndex`) | `scripts/Players/0522_StoneQuest.luau:238` | write | กลาง — ผลเลือกอยู่ฝั่ง client |
| ส่งผลมินิเกม Sea Beast | `SeaBeastMinigame` (`Action="Result", Id, Success`) | `scripts/Players/0511_SeaBeastMinigameClient.luau:339-351` | write | กลาง/สูง — `Success` เป็น boolean ที่ client ใส่เอง |
| ต่อยมวย Sea Boxing | `SeaBoxing` (`Hit`/`Block`/`Leave`) | `scripts/Players/0512_SeaBoxingClient.luau:274`, `:293`, `:390` | write | กลาง — cooldown 0.9s/1.5s อยู่ client (`:272`, `:291`) |
| อ่าน telegraph World Boss (ตำแหน่ง/รัศมี/เวลา) | `WorldBossFx` (`Telegraph/Boom/Fist`, `Pos`, `Radius`, `Time`) | `scripts/Players/0535_WorldBossClient.luau:304-327` | read | ต่ำ — ใช้ทำ dodge helper |
| Join tournament | `Tournament` (`Action="Join"/"Get"`) | `scripts/Players/0528_TournamentClient.luau:247`, `:286` | write | ต่ำ |
| ดู/กระทำ crew | `Crew` | `scripts/Players/0456_CrewClient.luau:4073`, `:4159` | write | ต่ำ |
| เปิดโปรไฟล์ผู้เล่นคนอื่น | `Profile` (`UserId`) | `scripts/Players/0502_ProfileClient.luau:1236`, `:1282` | write | ต่ำ |
| DPS/damage overlay | `MonsterFx` (`Kind="Damage"`, `Amount`) | `scripts/Players/0495_MonsterFxClient.luau:250-270` | read | ต่ำ |
| รู้ว่า PvP จะเปิด/ปิดเมื่อไร | `PvP`, `PvPAutoAt`, `PvPAutoOffAt` | `scripts/Players/0503_PvPAutoTimer.luau:208-224` | read | ต่ำ |
| ซ่อน/แสดง marker ตาม setting | `Setting_HideMarkers`, `Setting_HideNpcNames` | `scripts/Players/0481_HideMarkersClient.luau:42`, `:150-151` | read | ต่ำ |
| บังคับ LowSpec (ลด particle ครึ่ง) | `LocalPlayer:SetAttribute("LowSpec", true)` | `scripts/Players/0499_PerformanceMode.luau:29`, `:70-71` | write (local) | ต่ำ |
| เปลี่ยนชื่อเรียก fruit Pika→Light | gsub ทุก TextLabel/ProximityPrompt | `scripts/Players/0471_FruitDisplayNames.luau:17-33` | write (local) | ต่ำ (cosmetic) |
| หยุด animation stance ค้าง | อ่าน `Animation:GetAttribute("Tool")` | `scripts/Players/0521_StanceGuard.luau:25-30` | read | ต่ำ (cosmetic) |
| กัน dash ทะลุกำแพง | Spherecast 6 ครั้ง + zero velocity | `scripts/Players/0460_DashWallGuard.luau:22`, `:81`, `:93`, `:144` | write (local) | ต่ำ |

## Feature candidates

| # | ฟีเจอร์ client | ทำอะไรได้จริง | ต้องใช้ | หลักฐาน | ความมั่นใจ |
|---:|---|---|---|---|---|
| 1 | Fruit ESP จาก fruit ที่เกิดจริง | marker ทุก fruit ใต้ `Map.SpawnedFruits` + ระยะเมตร (studs/3.5) โดยไม่ต้องคำนวณเอง | อ่าน `workspace.Map.SpawnedFruits` และ/หรือเซ็ต `LocalPlayer:SetAttribute("FruitRadar", true)` | `scripts/Players/0475_FruitRadarClient.luau:206`, `:212`, `:224`, `:256` | สูง (โค้ดชัด) / ต้องทดสอบว่า attribute ที่ client เซ็ตเองเปิด script ได้จริง |
| 2 | Island waypoint + teleport list | ชื่อเกาะ 19 จุด + พิกัด spawn + ช่วงเลเวล | ตาราง `t9` (hardcode ใน client) | `scripts/Players/0442_3DMap.luau:419-515` | สูง |
| 3 | Auto-cast fruit/sword + aim assist | ส่ง `FruitCast`/`SwordCast` พร้อม `MouseHit` ที่คำนวณเอง (raycast 6 hop) | `Networks` + `getAimPosition` logic; คุม cooldown 0.2s | `scripts/Players/0470_FruitController.luau:25-64`, `:108-115`; `scripts/Players/0525_SwordController.luau:104-111` | สูง (client ส่งพิกัดเอง) — server validation ไม่ทราบ |
| 4 | Enemy state ESP (Buso/Ken) | รู้ว่าเป้าเปิด Buso ระดับไหน (0–5) และเปิด Haki/Ken อยู่หรือไม่ | อ่าน `BusoLevel` บน Player และ `HakiActive` บน Character ของเป้า | `scripts/Players/0480_HakiVisual.luau:98`, `:545-550` | สูง; จำนวน dodge ของเป้ายังไม่ยืนยัน |
| 5 | Skill cooldown tracker | อ่าน `CD_<tool>_<key>` ตรง ๆ ไม่ต้องเดา | อ่าน attribute บน LocalPlayer/Tool | `scripts/Players/0670_SkillPanel.luau:1870-1874`; `scripts/Players/0474_FruitPreviewClient.luau:1361` | สูง |
| 6 | DPS / damage number overlay | จับ `MonsterFx.Kind="Damage"` + `Amount` แล้วรวมยอด | ต่อ `Networks.Connect("MonsterFx")` | `scripts/Players/0495_MonsterFxClient.luau:250-270` | สูง |
| 7 | World Boss dodge helper | อ่าน `Telegraph` (Pos/Radius/Time) ล่วงหน้าแล้ววาดวงหลบ | ต่อ `Networks.Connect("WorldBossFx")` | `scripts/Players/0535_WorldBossClient.luau:304-327` | สูง |
| 8 | Minigame auto-solver (Sea Beast 16 แบบ) | รู้ชนิดเกมและคำตอบจาก payload ฝั่ง client; ส่ง `Result{Success=true}` เอง | ทำ logic แทน GUI; ส่ง `SeaBeastMinigame` Result | `scripts/Players/0511_SeaBeastMinigameClient.luau:22-39`, `:339-351` | กลาง-สูง — ต้องทดสอบว่า server ตรวจผล |
| 9 | Sea Boxing auto hit/block | ยิง `Hit` ทุก 0.9s / `Block` ทุก 1.5s ตาม snapshot | ส่ง `SeaBoxing`; อ่าน state จาก server | `scripts/Players/0512_SeaBoxingClient.luau:272-293`, `:395` | กลาง — server อาจตรวจ timing |
| 10 | Soru/Geppo/Dash cooldown HUD | 2.5s (Soru), `GeppoLeft`, dash energy | อ่าน state ภายใน Movement/Soru | `scripts/Players/0520_SoruClient.luau:140`; `scripts/Players/0488_Movement.luau:1767` | สูง |
| 11 | Boat autopilot / speed | เขียน `ThrottleFloat/SteerFloat` และปล่อยให้ constraint ทำงาน; อ่าน `BoatSpeed` | อ้าง `BoatLinearVelocity`, `BoatAlignOrientation` | `scripts/Players/0448_BoatDriver.luau:238-243`, `:261-264` | กลาง — ขึ้นกับ server ownership |
| 12 | Quest pathing (NPC + secret) | พิกัด NPC quest จาก `Map.QuestNpc` + รายชื่อ quest ลับ 7 จุด | `workspace.Map.QuestNpc`, `Map["Fake NPC"]` | `scripts/Players/0505_QuestNpcClient.luau:100-104`, `:165`; `scripts/Players/0513_SecretQuestMarkerClient.luau:10-54` | สูง |
| 13 | Water-walk / swim QoL | เปิด `HieWaterWalk` ให้พื้นล่องหนทำงาน + ใช้ `SwimCore` | attribute + Part local | `scripts/Players/0483_HieWaterWalkClient.luau:9-18`, `:23`; `scripts/Players/0524_Swim.luau:134`, `:150` | กลาง — เป็น collision ฝั่ง client |
| 14 | Fruit eat auto-confirm | ตอบ `EatConfirm`/`Storage` ทันทีเมื่อมี prompt | `ManageFruit` | `scripts/Players/0472_FruitEatPromptClient.luau:206`, `:221` | สูง |
| 15 | UI debug / unhide | เปิด marker ที่ถูกซ่อน, บังคับ `LowSpec`, เปิด/ปิด HUD ผ่าน attribute | `Setting_*`, `LowSpec`, `UiGuardOpen` | `scripts/Players/0481_HideMarkersClient.luau:42`; `scripts/Players/0499_PerformanceMode.luau:29`; `scripts/Players/0530_UiGuard.luau:234` | สูง (local only) |
| 16 | Scrape profile/crew | ดึงข้อมูลผู้เล่นผ่าน `Profile{UserId}` และ `Crew` | channel `Profile`, `Crew` | `scripts/Players/0502_ProfileClient.luau:1282`; `scripts/Players/0456_CrewClient.luau:4073` | กลาง |

## Unknowns

- **Server validation ของทุก channel ไม่ทราบ** — client dump ไม่มี server script; ข้อสรุปเชิง exploit ทั้งหมดเป็น `unverified` จนกว่าจะทดสอบสด (ยิง remote แล้วดูผล/ระยะที่ server ยอมรับ)
- `Networks` module (serialization, rate limit, การแปลงชื่อ channel เป็น remote จริง) อยู่นอก scope รายงานนี้ — ต้องอ่านจาก t01 (`ReplicatedStorage/Networks`)
- ไม่ทราบว่า `LocalPlayer:SetAttribute("FruitRadar", true)` ที่ client เซ็ตเองจะเปิด marker ได้จริงหรือไม่ — โค้ดอ่าน attribute เดียวกัน (`scripts/Players/0475_FruitRadarClient.luau:206`) แต่กลไก attribute ของ LocalPlayer อาจถูกเขียนทับจาก server ทุกเฟรม
- ไม่ทราบว่า server ตรวจ `MouseHit`/`From`/`To` ของ `FruitCast`/`SwordCast`/`Soru` หรือไม่ (reach/teleport hypothesis)
- ไม่ทราบว่า minigame result (`SeaBeastMinigame.Success`, `SeaBoxing Hit/Block`, `StoneQuest ChosenIndex`) ถูก validate ด้วยเวลา/สถานะจริงหรือเชื่อ client
- Path หลายตัวยังไม่ cross-check กับ explorer dump: `workspace.Map.WatMiniGame.SeaBoxing` (`scripts/Players/0512_SeaBoxingClient.luau:15`), `workspace["Sea Beast"]` (`scripts/Players/0511_SeaBeastMinigameClient.luau:2422`), `workspace.WorldBoss` (`scripts/Players/0535_WorldBossClient.luau:291`), `workspace.Map.QuestNpc` (`scripts/Players/0505_QuestNpcClient.luau:100-104`) — ต้องยืนยันกับ t05
- `StarterPlayerScripts` mirror ไม่มีไฟล์ decompile (`file = -`) — สมมติว่าเหมือน PlayerScripts แต่ยังพิสูจน์ไม่ได้
- `SafeZoneWalls` สร้าง Part แต่ไม่ parent ลง workspace ในเส้นทางที่อ่าน (`scripts/Players/0508_SafeZoneWalls.luau:33`, `:80-89`) — อาจเป็น dead code หรือ decompile ตกหล่น; ยังสรุปไม่ได้
- decompiler artifacts ที่พบ: body ซ้ำจาก inlining (เช่น afterimage block ใน `scripts/Players/0520_SoruClient.luau:204-237` กับ `:276-308`), ชื่อ `vN/tN/pN` ทั้งหมดเป็นชื่อสมมติ, และ service ที่ถูกเรียกแต่ไม่รับค่า (เช่น `game:GetService("Debris")` ใน `scripts/Players/0495_MonsterFxClient.luau:6`) — อย่าตีความเป็น logic ที่หายไป
- ยังไม่ได้อ่านละเอียด: `3DMap` (ส่วน UI), `AdminPanelClient`, `BalloonShoot/CanShoot/DunkShoot/DartThrow` (มินิเกมยิง 4 ตัว), `CrewClient` (4,160 บรรทัด), `PenguinbyClient`, `HakiLookClient`, `StoneRaidClient`, `Pyramid`, `KrathongClient`, `Weather/Volcano/Zombie` — ระบุในตารางว่า `†`
