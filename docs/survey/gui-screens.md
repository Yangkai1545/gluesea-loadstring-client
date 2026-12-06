# GUI Screens — capability survey

ขอบเขต: StarterGui ทั้ง 37 จอ (PlaceId 120105249098353) + LocalScript ใน PlayerGui ทุกตัว
แหล่งข้อมูล: `C:/decay/gluesea-client/data/solara/run_20261206_191439/` (scripts + `_MANIFEST.tsv`, dump 2026-12-06 19:14)
และ `C:/decay/gluesea-client/data/explorer/run_20261206_191506/structure.tsv` (hierarchy ของ `StarterGui/*`)
Fingerprint: ทุกไฟล์ขึ้นต้น `-- https://lua.expert` (lua.expert) → ชื่อ local เป็นของ decompiler, comment `-- line: N` คือบรรทัดต้นฉบับ
**เลขบรรทัดที่อ้างในรายงานนี้ = บรรทัดของไฟล์ decompiled** (ไม่ใช่ `-- line:` เดิม) ทุก citation ตรวจด้วย Select-String แล้ว

การเดินสาย: ทุกช่องทางเกือบทั้งหมดวิ่งผ่าน `ReplicatedStorage.Networks` → `RemoteAsync` → `RemoteAsync_Central:FireServer(...)`
(`scripts/ReplicatedStorage/0434_RemoteAsync.luau:1135`, ตัวรับ `OnClientEvent` ที่ `:1279`)
แปลว่า "ชื่อ channel" ในตารางคือ event name ใน RemoteAsync ก้อนเดียว ไม่ใช่ RemoteEvent แยก 37 ตัว
ข้อยกเว้นเดียว: `ServerList` ใช้ `Remotes.ServerListRemotes` (GetServers / JoinServer / JoinFailed) เป็นของตัวเอง (`scripts/Players/0663_ServerListClient.luau:8-11`)

## สรุป

- 37 จอ: **34 จอมี LocalScript** (42 ไฟล์), **3 จอไม่มี client script** = `Cmdr`, `Load`, `Notify` — ตรวจ structure.tsv แล้วไม่มี Script/LocalScript อยู่ใต้จอเลย; ตัวขับอยู่ข้างนอก (`ReplicatedStorage.CmdrClient` manifest #2, `Players/0487_Load.luau` = PlayerScripts.Init.Modules.Load, `Players/0489_Notify.luau` + `0496_Notify.luau` = PlayerScripts)
- แพตเทิร์นหลักของเกมคือ **request/response + server push**: client ส่ง action ไป (`Networks.Send`) แล้ว server ตอบกลับเป็น payload ที่มีข้อมูลครบ (ราคา, สต็อก, ไอเท็ม, ผลสปิน, สถานะเทรด) — client แทบไม่คำนวณรางวัลเอง
- **ไม่มีจอไหนที่ให้รางวัลจากฝั่ง client** ยกเว้นมินิเกมที่ client ส่ง "ผล" กลับ (`FloppaRescue` LockpickDone) ซึ่งยังไม่รู้ว่า server ตรวจหรือไม่
- จอที่ **ไม่มีการส่งแพ็กเก็ต (Send) จาก client เลย** — บางจอรับ push อย่างเดียว: Boss, BossReward (push), FruitSpin (push), GlobalBoost (push), Hit (push), SafeZoneIndicator, ShiftLockButton, UpdateLogs, XmasFx, RaceBadge, Load, Notify, Cmdr
- จอที่ **อ่าน state ที่ replicate มาให้ client ฟรี**: Settings (`Setting_*`), SkillPanel (`CD_<tool>_<skill>`), SpinMenu (`Pity*`), SafeZone (`InSafeZone`/`InCombat`/`PvP`), RaceBadge (`Race`/`RaceV2`), Quest (`IslandQuestPos`, `QuestGiverPos`)
- **จุดที่ให้ capability สูงสุด 3 อัน**: (1) `ServerList` = API server-hop + ข้อมูลเซิร์ฟจริง (JobId/Players/MaxPlayers/Region) พร้อมช่อง Join ID, (2) `Trade` = ข้อมูลของอีกฝ่ายถูก sync มาครบ (`OtherItems`), (3) `SpinMenu`/`RaceSpin` = action Spin/Auto/Stop พร้อมพารามิเตอร์ครบ (ผลลัพธ์ยังเป็นของ server)
- **จุดเสี่ยงที่ต้องพิสูจน์สด**: `SettingsUpdate` รับ `{Key, Value}` ดิบ (ไม่เห็น whitelist ฝั่ง client), `FloppaRescue` ส่ง `LockpickDone {Cell}`, `Spectate` ส่ง `BanUsers <ชื่อผู้เล่น>` — ทั้งสามข้อเป็น *สมมติฐาน* ไม่ใช่ข้อสรุป (ไม่มี server code ในดัมป์)

## สิ่งที่อ่าน

| screen | script file | lines | purpose | channels/remotes | attributes |
|---|---|---|---|---|---|
| Ally | `scripts/Players/0638_MainAlly.luau` | 577 | รายชื่อผู้เล่น/ส่งคำขอพันธมิตร/รับ-ปฏิเสธ/ถอน | `Ally {action=SendRequest\|AcceptRequest\|DeclineRequest\|RemoveAlly, targetUserId}` + push `RequestReceived` (`:126`,`:206`,`:281`,`:347`) | `leaderstats.Level` ของเป้าหมาย (`:135`) |
| Boat | `scripts/Players/0639_LocalScript.luau` | 437 | เลือกเรือ + spawn ที่จุดเกิด | `Boat {cmd="Open"\|"Close"}` (push `:235`), `BoatSpawn {cmd="Spawn", location, boatName}` (`:361`), `Sfx` (`:224`) | — |
| Boss | `scripts/Players/0640_LocalScript.luau` | 123 | HUD หลอดเลือดบอสที่ใกล้สุดใน 80 studs | ไม่มี (สแกน Workspace) `FindFirstChild("IsBoss")` (`:42`) | `Humanoid.Health` (`:46`,`:90`) |
| BossReward | `scripts/Players/0641_BossRewardClient.luau` | 804 | หน้าต่างเปิดของรางวัลบอส | `Remotes.BossRewardReveal:OnClientEvent` (`:434`) → `Items{Kind,Name,Amount}`, `Jackpot` | — |
| Cmdr | — (static / no client script) | — | แถบคอนโซลแอดมิน (UI เปล่า) | ตัวขับ = `ReplicatedStorage.CmdrClient` (manifest #2; ถูก require ที่ `0671_LocalScript.luau:14`) | — |
| DailyLogin | `scripts/Players/0642_DailyLoginClient.luau` | 1292 | ล็อกอิน 7 วัน + เลือกผลถาวรเมื่อครบ 7 วัน | `DailyLogin {Action=Open\|Claim\|PickFruit, Key}` (`:1042`,`:1188`), push `State{Day,Streak,ClaimedToday,StreakBroken,AutoOpen}` (`:454`) | — |
| FloppaRescue | `scripts/Players/0643_FloppaRescueClient.luau` | 1892 | มินิเกมช่วย Floppa / lockpick ตาม quest | `FloppaRescue {Action=Start\|Cancel\|LockpickDone, Key\|Cell}` (`:343`,`:989`), `{Action=Sync}` (`:1882`), push `Menu{Quests,Rescued,RewardMin/RewardMax}` | `Character.LockpickJumpLock` (client-side set) |
| FruitSpin | `scripts/Players/0644_FruitSpinClient.luau` | 1232 | แอนิเมชันผลสปิน (รับผลจาก server เท่านั้น) | push `FruitSpin {Stage=Box\|Fruit\|Haki\|Double, Results, Rarity}` (`:777`) — ไม่มี Send | — |
| GiftShop | `scripts/Players/0645_GiftClient.luau` | 462 | ส่งของขวัญให้ผู้เล่นคนอื่น (Robux) | `GiftShop {Action=Catalog}` (`:296`), `{Action=Gift, Kind, Key, Target}` (`:358`) | — |
| GlobalBoost | `scripts/Players/0646_MainGlobal.luau` | 207 | แถบ boost ทั้งเซิร์ฟ (Lucky/Cash/Exp) | push `Global {Boost, Action=Clear, EndTime, Amount, Scope}` (`:57`) — ไม่มี Send | — |
| HakiCollection | `scripts/Players/0647_HakiCollectionClient.luau` | 459 | เลือกสีฮาคิที่ปลดล็อก | `HakiEquip <ชื่อสี>` (`:363`) | `HakiColors`, `HakiColorName` (`:412-413`) |
| HakiCraft | `scripts/Players/0648_HakiCraftClient.luau` | 1657 | เรียน Buso/Ken + อัปเกรด + Conqueror mastery | `HakiCraft {Action=Learn\|Upgrade, Key}` (`:1099`,`:1367`), push `Open/Status{Recipes, Upgrade}` (`:870`) | `ConquerorMastery` (`:424`) |
| Hit | `scripts/Players/0649_LocalScript.luau` | 152 | ตัวเลขดาเมจลอย | push `Damage {damage, Boss}` (`:101`) — ไม่มี Send | — |
| Hud | `scripts/Players/0650_Hud.luau` + `0651_IslandQuestClient.luau` + `0652_QuestTrackClient.luau` + `0653_RaceBadgeClient.luau` | 1112 + 116 + 446 + 53 | ปุ่มเปิดหน้าต่างทั้งหมด + quest tracker + ระยะ quest + ป้าย race | `Hud`: `GetStats "Load"` (`:604`), `OpenFruitShop "close"` (`:516`); `IslandQuest {Action=Where\|Cancel}` (`0651:113`,`0652:304`); push `IslandQuest Start/Update` (`0651:115`) | `MenuOpen` (`0650:839`), `HasQuest` (`0651:37`), `IslandQuestPos`/`QuestGiverPos` (`0652:265`,`:282`), `Race`,`RaceV2` (`0653:13`,`:16`) |
| Load | — (static / no client script) | — | หน้าโหลด (Title/Type/PorcessText) | ตัวขับ = `Players/0487_Load.luau` (ModuleScript `PlayerScripts.Init.Modules.Load`) | — |
| MobileDrop | `scripts/Players/0654_MobileDropClient.luau` | 174 | ปุ่มทิ้งผลไม้บนมือถือ | `DropTool {}` (`:173`) | `Tool.RawFruit`, `Tool.FruitRarity`, `Tool.CanBeDropped` (`:31-34`) |
| Notify | — (static / no client script) | — | คิวข้อความแจ้งเตือน | ตัวขับ = `Players/0489_Notify.luau` (module) + `0496_Notify.luau` (PlayerScripts) | — |
| PermanentShop | `scripts/Players/0655_LocalScript.luau` | 547 | ร้านผลไม้เงินสด (สต็อก/ส่วนลด/รีสต็อก) | `OpenFruitShop {Action=BuyCash, FruitName}` (`:370`), `{Action=Close}` (`:436`), push `{Discount, Prices, Stock, NextRestock, Price, Limit}` (`:572`), Robux `PromptProductPurchase` (`:384`,`:443`) | ไม่ได้อ่าน attribute (ใช้ payload) |
| PlayTimeReward | `scripts/Players/0656_PlayTimeClient.luau` | 1316 | รางวัลเวลาเล่น รีเซ็ตเที่ยงคืนไทย | `PlayTime {Action=Open\|Claim, Id}` (`:1017`,`:1201`), push `State{Seconds, Level, Claimed}` (`:458`) | — |
| Quest | `scripts/Players/0657_AchievementTree.luau` (ModuleScript) + `0658_LocalScript.luau` | 1272 + 810 | เควส Guide/Daily/Side + achievement tree | `LoadQuest {Category}` (`:637`,`:676`,`:699`), `LoadAchievements "open"` (`:635`), `SideQuests {Action="Get"}` (`:631`), `ClaimQuestReward {Category, QuestKey}` (`:503`), `AchievementReward {Fruit}` (`0657:756`); push `ReceiveQuests` (`:863`), `AchievementData` (`:817`) | `AchievementsOpen` (`:818`,`:870`) |
| RaceSpin | `scripts/Players/0659_RaceSpinClient.luau` | 1836 | วงล้อสุ่ม race (1/5/10/auto) | `RaceSpin {Action=Spin, Count, StopAt}` (`:1646`,`:1672`,`:1698`), `{Action=Auto, StopAt\|AutoPassId}` (`:1727`), `{Action=Stop}` (`:878`); push `Menu`, `Done`, และผล `{Old, New}` (`:894`) | — |
| SafeZoneIndicator | `scripts/Players/0660_SafeZoneClient.luau` | 27 | ป้าย "Safe Zone / NOT safe while in combat" | ไม่มี | `InSafeZone`, `PvP`, `InCombat` (`:10-11`) |
| SandShop | `scripts/Players/0661_SandShopClient.luau` | 226 | ร้าน Sand Token | `SandShopBuy {Key}` (`:181`), push `SandShopOpen {Sand, Items, Open}` (`:192`) | — |
| SellFruit | `scripts/Players/0662_SellFruitClient.luau` | 1402 | ขายผล/กล่อง + QoL เปิดกล่อง/เก็บผลทั้งหมด | `SellFruitSell {Ids}` (`:1326`), `FruitQol {Action=OpenAllBoxes\|StoreAllFruits, FromSellNpc}` (`:1269`,`:1288`), push `SellFruitOpen {Items, Bonus{GemChance,FreeSpinChance}, Open}` (`:1346`) | — |
| ServerList | `scripts/Players/0663_ServerListClient.luau` | 1334 | เบราว์เซอร์เซิร์ฟ + Join ด้วย JobId/ID ที่พิมพ์เอง | `Remotes.ServerListRemotes.GetServers:InvokeServer()` (`:1097`), `JoinServer:InvokeServer(id)` (`:653`), `JoinFailed.OnClientEvent` (`:430`); `LocalPlayer:GetFriendsOnline(200)` (`:717`) | `FruitRadar` (gate UI เท่านั้น) (`:290`,`:303`) |
| Settings | `scripts/Players/0664_LocalScript.luau` | 1843 | หน้าตั้งค่า (เสียง, VFX, คีย์, PvP, auto) | `SettingsUpdate {Key, Value}` (`:136` และอีก 4 จุด `:202`,`:298`,`:354`,`:1332`), `PvPToggle "Toggle"` (`:1070`) | อ่าน `Setting_<Key>` ทุกตัว + `PvP` (`:68`,`:214`) |
| ShiftLockButton | `scripts/Players/0665_ShiftGUI.luau` + `0666_LocalScript.luau` | 597 + 256 | shift lock / ปุ่มล็อกเมาส์ | ไม่มี (ContextActionService + camera) | — |
| Shop | `scripts/Players/0668_LocalScript.luau` + `0669_ShopRework.luau` + `0667_CodeListClient.luau` | 121 + 1826 + 599 | gamepass, แลกโค้ด, ลิสต์โค้ด, แถบ boost | `Redeem <string>` (`0668:118`), `CodeList {Action="Request"}` (`0667:261`), `BoostList {}` (`0669:1762`); push `CodeList{Action="List",Codes}` (`0667:308`), `BoostList{List}` (`0669:1766`), `Gamepass_PurchasedSuccess` (`0668:87`) | `HasBoosts` บนปุ่ม (`0669:1772`) |
| Skill | `scripts/Players/0670_SkillPanel.luau` | 2381 | สกิลบาร์/คูลดาวน์/ปุ่มถือสกิล | `FruitCast {Fruit, Skill, MouseHit}` (`:595`), `SwordCast {Sword…}` (`:602`), `MeleeCast {Melee…}` (`:609`), `FlightControl {Action="Release"}` (`:575`) | `CD_<tool>_<skill>` (`:753`,`:789`,`:1870`), `AbilityButtonsReady`, `Flight`, `YukiFlying`, `SpeedCap`, `Setting_SelectAim` |
| Spectate | `scripts/Players/0671_LocalScript.luau` | 202 | โหมดผู้ชม + ปุ่มแบน | push `PlayerView "Show"` / `"Show:<UserId>"` / `"Hide"` (`:111`), `BanUsers <playerName>` (`:200`) | — |
| SpinMenu | `scripts/Players/0672_SpinMenuClient.luau` | 978 | เมนูสปินกลาง (fruit/box/haki) + QoL | `SpinMenu {Action=Spin, System, Count, StopAt}` (`:793`), `{Action=Auto, System, StopAt}` (`:827`), `{Action=Stop, System}` (`:874`), `FruitQol {Action=SetSettings/OpenAllBoxes/StoreAllFruits}` (`:393`,`:459`,`:469`); push `Menu{System, Cost, PityKey…}`, `Session` (`:551`) | `Pity<Key>`, `PityMax<Key>`, `PityTier<Key>`, `FastSpin` (`:318-326`,`:700`) |
| Stats | `scripts/Players/0673_Stats.luau` | 312 | อัป Strength/Defense/Sword/DevilFruit/Geppo | `GetStats "Load"` (`:312` — ยืนยันจาก `0650:604`), `Upgrade <stat>` (`:169`), `Reset "Reset"` (`:180`), push `LoadStats` (`:161`), `UpgradeFailed` (`:257`) | — |
| Storage | `scripts/Players/0674_MainStorage.luau` | 2042 | กระเป๋าไอเท็ม/ผลถาวร/accessory | `StorageRequest {action=GetStorage\|Move\|<slot action>, from, to, slot}` (`:1457`,`:1609`,`:2021`), `Accessory {Get\|Equip\|Unequip, Id}` (`:1050`,`:1106`), `PermFruitTab {List\|Take\|Return, Name}` (`:824`,`:914`,`:1114`); push `StorageSync{type="Full"}` (`:1959`), `AccessoryTab`, `PermFruitTab` | คีย์ `B` เปิด/ปิด (`:2028-2030`) |
| Titles | `scripts/Players/0675_TitlesClient.luau` | 1798 | ฉายา + ความคืบหน้า + สวม | `Titles {Action=Open}` (`:1577`), `{Action=Equip, Id}` (`:758`,`:1600`), push `List{Id,Name,Rarity,Have,Need,Owned,Equipped}` (`:567`) | — |
| TokenShop | `scripts/Players/0676_TokenShopClient.luau` | 730 | ร้าน Police Token (Prison Island) | `TokenShopBuy {Shop, Key}` (`:541`), push `TokenShopOpen {Shop, TokenLabel, Balance, Items, Open}` (`:409`) | — |
| Trade | `scripts/Players/0677_MainTrade.luau` | 2108 | เทรดผู้เล่นต่อผู้เล่น 6 ช่อง | `TradeEvent {Action=SendRequest\|AcceptRequest\|DeclineRequest\|SetItem\|GetItems\|SetConfirm\|Cancel\|SetFavorite}` (`:222`,`:276`,`:923`,`:1467`,`:2038`,`:1354`); push `Items`, `MyItems/OtherItems/MyConfirmed/OtherConfirmed/Countdown` (`:1558`,`:1969`,`:1985`,`:2008`) | — |
| UpdateLogs | `scripts/Players/0678_UpdateTabs.luau` + `0679_XmasFx.luau` | 84 + 168 | แท็บ changelog + snow/ระฆังคริสต์มาส | ไม่มี | — |

## Capabilities

แยกประเภท: **[C] = client-side ล้วน** (ไม่มีการส่งแพ็กเก็ต), **[N] = ส่งแพ็กเก็ตไป server** (ผลจริงขึ้นกับ server ที่ไม่เห็นในดัมป์)

| สิ่งที่ทำได้ | flow/API | หลักฐาน file:line | read/write | ความเสี่ยง |
|---|---|---|---|---|
| เปิด/ปิดหน้าต่าง UI เองทั้งหมด (Hud → Ally/Stats/Storage/Trade/Settings/Shop/Quest) | เข้าถึง `PlayerGui.<Gui>` ตรง ๆ ไม่ต้องกดปุ่ม | `scripts/Players/0650_Hud.luau:59-65`, `0670_SkillPanel.luau:61-75` | write (local) | [C] ต่ำ — ไม่มีผลกับ server |
| อ่านค่าตั้งค่าผู้เล่นทั้งหมด | `LocalPlayer:GetAttribute("Setting_" .. key)` | `0664_LocalScript.luau:68`, `:214` | read | [C] ต่ำ |
| เขียนค่าตั้งค่าใดก็ได้ที่ client ส่งไป | `SettingsUpdate {Key, Value}` | `0664_LocalScript.luau:136` | write | [N] **กลาง-สูง** — client ส่ง Key เป็น string อิสระ ไม่เห็น whitelist; ถ้า server เขียน attribute ตามชื่อดิบจะกลายเป็น attribute injection (ยังไม่ยืนยัน) |
| เปิด/ปิด PvP จากไคลเอนต์ | `PvPToggle "Toggle"` | `0664_LocalScript.luau:1070` | write | [N] กลาง — server ต้องเช็คโซน/คอมแบทเอง |
| อ่านกระเป๋าทั้งใบ (ชื่อ/จำนวน/หมวด) | push `StorageSync {type="Full", ...}` | `0674_MainStorage.luau:1959`, `0677_MainTrade.luau:1558` (Items) | read | [C] ต่ำ — ข้อมูลมาถึง client อยู่แล้ว |
| ย้าย/สลับช่องไอเท็มในกระเป๋า | `StorageRequest {action="Move", from, to}` | `0674_MainStorage.luau:1609` | write | [N] กลาง — ถ้า server ไม่ตรวจ slot จะจัดของข้ามช่องได้ |
| ฝาก/ถอนผลถาวร (PermFruit) | `PermFruitTab {Action="Take"/"Return", Name}` | `0674_MainStorage.luau:824`, `:1114` | write | [N] กลาง |
| สวม/ถอด accessory จากระยะไกล | `Accessory {Action="Equip"/"Unequip", Id}` | `0674_MainStorage.luau:1045-1052` | write | [N] กลาง |
| เทรด: ขอ/ใส่ของ/ยืนยัน/ยกเลิก | `TradeEvent {Action=…}` | `0677_MainTrade.luau:222`, `:923`, `:2038`, `:1354` | write | [N] กลาง — สแปมคำขอเทรดได้ถ้าไม่มี cooldown |
| **อ่านของที่อีกฝ่ายใส่ในเทรด** | push `OtherItems`, `OtherConfirmed`, `Countdown` | `0677_MainTrade.luau:1969`, `:1985`, `:2008` | read | [C] ต่ำ (แต่มีค่า) — ใช้ทำ scam-alert ได้ |
| ซื้อผลไม้เงินสด + เห็นราคา/สต็อก/ส่วนลด/limit | `OpenFruitShop {Action="BuyCash", FruitName}` | `0655_LocalScript.luau:370`, push `:572` | write | [N] กลาง — server จำกัดจำนวนต่อวันผ่าน `Limit` (client ใช้ค่า default 2) และมี restock timer |
| ซื้อด้วย Token / Sand | `TokenShopBuy {Shop, Key}`, `SandShopBuy {Key}` | `0676_TokenShopClient.luau:541`, `0661_SandShopClient.luau:181` | write | [N] กลาง |
| แลกโค้ด | `Redeem <string>` | `0668_LocalScript.luau:118` | write | [N] ต่ำ-กลาง — server ต้องกันใช้ซ้ำเอง |
| เปิดลิสต์โค้ดที่มีอยู่ | `CodeList {Action="Request"}` → push `{Codes}` | `0667_CodeListClient.luau:261`, `:308` | read | [C]/[N] ต่ำ — อ่านลิสต์โค้ดฟรี (อาจเป็นโค้ดที่ยังไม่หมดอายุ) |
| สปิน (fruit/box/haki) 1/5/10/auto/stop | `SpinMenu {Action="Spin", System, Count, StopAt}` | `0672_SpinMenuClient.luau:793`, `:827`, `:874` | write | [N] กลาง-สูง — สแปมสปินได้ถ้าไม่มี rate limit; ผลลัพธ์เป็นของ server (`0644:777`) |
| สปิน race (1/5/10/auto) | `RaceSpin {Action="Spin", Count, StopAt}` | `0659_RaceSpinClient.luau:1646`,`:1672`,`:1698`,`:1727` | write | [N] กลาง-สูง |
| อ่าน pity ทุกระบบ | `LocalPlayer:GetAttribute("Pity"..Key)` | `0672_SpinMenuClient.luau:318-326` | read | [C] ต่ำ |
| เดินเควส/รับรางวัลเควส | `LoadQuest`, `SideQuests`, `ClaimQuestReward` | `0658_LocalScript.luau:631`, `:503` | write | [N] กลาง — auto-claim วนได้ |
| รับ daily / playtime | `DailyLogin {Action="Claim"}`, `PlayTime {Action="Claim", Id}` | `0642_DailyLoginClient.luau:1188`, `0656_PlayTimeClient.luau:1017` | write | [N] ต่ำ-กลาง |
| เรียน/อัปเกรดฮาคิ | `HakiCraft {Action="Learn"/"Upgrade", Key}` | `0648_HakiCraftClient.luau:1099`, `:1367` | write | [N] กลาง |
| อัปสเตตัส / รีเซ็ตพอยต์ | `Upgrade <stat>`, `Reset "Reset"` | `0673_Stats.luau:169`, `:180` | write | [N] กลาง-สูง (reset ทำลายสเตตัส) |
| เปิดรายการฉายาทั้งหมด + progress | `Titles {Action="Open"}` (client เป็นคนเริ่ม) | `0675_TitlesClient.luau:1577`, push `:567` | read | [C]/[N] ต่ำ — read-only |
| ดูรายชื่อเซิร์ฟ + join/hop | `GetServers:InvokeServer()` → `JoinServer:InvokeServer(jobId)` | `0663_ServerListClient.luau:1097`, `:653` | read + write | [N] **สูง (ฟีเจอร์)** — เป็น API hop ที่เกมทำเอง; ความเสี่ยง = ถูกจำกัดถ้า server เช็ค |
| ดูเพื่อนที่ออนไลน์ + GameId | `LocalPlayer:GetFriendsOnline(200)` | `0663_ServerListClient.luau:717` | read | [C] ต่ำ (Roblox API) |
| แคสต์สกิลพร้อมจุดเล็งที่กำหนดเอง | `FruitCast/SwordCast/MeleeCast {…, MouseHit=Vector3}` | `0670_SkillPanel.luau:595`, `:602`, `:609` | write | [N] **สูง** — เป็นฐานของ aimbot/auto-combo; server ต้อง validate ระยะ/คูลดาวน์เอง |
| ทิ้งผลไม้ที่ถืออยู่ | `DropTool {}` | `0654_MobileDropClient.luau:173` | write | [N] กลาง — เรียกซ้ำ = ทิ้งของจริง |
| สแกนหาบอสใน Workspace (ESP source) | `Workspace:GetChildren()` + `FindFirstChild("IsBoss")` | `0640_LocalScript.luau:42`, `:46` | read | [C] ต่ำ |
| อ่านของรางวัลบอส (drop table) | `BossRewardReveal.OnClientEvent` | `0641_BossRewardClient.luau:434` | read | [C] ต่ำ |
| เปิด spectator + ส่งแบนผู้เล่น | `PlayerView "Show:<id>"` (push), `BanUsers <name>` | `0671_LocalScript.luau:111`, `:200` | write | [N] **สูงถ้าไม่มีการตรวจสิทธิ์** — ยังไม่ยืนยัน |
| ส่งผลมินิเกม lockpick สำเร็จ | `FloppaRescue {Action="LockpickDone", Cell}` | `0643_FloppaRescueClient.luau:989` | write | [N] **สูงถ้า server เชื่อ** — ยังไม่ยืนยัน |
| อ่านตำแหน่ง quest/จุดส่งเควส | `IslandQuestPos`, `QuestGiverPos` attributes | `0652_QuestTrackClient.luau:265`, `:282` | read | [C] ต่ำ (มี waypoint อยู่แล้วในเกม) |

### แยกให้ชัด: client-side ล้วน vs ส่งแพ็กเก็ต

- **client-side ล้วน (ไม่มี Send เลย)**: `Boss` (สแกน Workspace), `SafeZoneIndicator` (attributes), `ShiftLockButton`/`ShiftGUI`, `UpdateLogs`/`XmasFx`, `RaceBadge`, `Hit` (รับ push), `GlobalBoost` (รับ push), `FruitSpin` (รับ push), `BossReward` (รับ push), `Load`, `Notify`, `Cmdr` — แก้ไข/อ่านได้โดยไม่แตะ server
- **ยิงแพ็กเก็ตแต่เป็น read/request**: `Titles Open`, `CodeList Request`, `Stats GetStats`, `Storage GetStorage`, `Trade GetItems`, `IslandQuest Where`, `DailyLogin Open`, `PlayTime Open`, `ServerList GetServers`, `GetFriendsOnline` (local API)
- **ยิงแพ็กเก็ตแบบ write (server ต้อง validate)**: ซื้อของทุกชนิด, สปิน, เทรด, เคลมรางวัล, อัปเกรด, เรียนฮาคิ, แคสต์สกิล, ทิ้งของ, `SettingsUpdate`, `PvPToggle`, `BanUsers`, `LockpickDone`, `DropTool`
- ข้อควรจำตามกฎ decompile: การที่ client ไม่ตรวจอะไร **ไม่ใช่หลักฐานว่า server ไม่ตรวจ** — ทุกแถว [N] ที่เป็นความเสี่ยงคือ *สมมติฐาน* ต้องยิงจริงในเกมถึงจะสรุปได้

## Feature candidates

| # | ฟีเจอร์ client (เช่น auto-buy, auto-spin, server hop, HUD read) | ทำได้ไหม + ต้องใช้ | หลักฐาน | ความมั่นใจ |
|---|---|---|---|---|
| 1 | **Server hop / server browser ในตัว client** — ลิสต์เซิร์ฟพร้อมคน/region แล้วกระโดด | ทำได้: เรียก `GetServers:InvokeServer()` แล้ว `JoinServer:InvokeServer(jobId)`; ต้องมี RemoteFunction เดิมของเกม | `0663_ServerListClient.luau:1097`,`:653` | สูง — โค้ดเกมเรียกแบบนี้ตรง ๆ |
| 2 | **Fruit radar / sniping ข้ามเซิร์ฟ** — หาเซิร์ฟที่มีผลที่ต้องการ | ทำได้เชิงโครง: UI แสดง `Fruits`/`Rare` ต่อเซิร์ฟ แต่ถูก gate ด้วย attribute `FruitRadar`; ต้องพิสูจน์ว่า payload ส่งมาแม้ไม่มีพาส | `0663_ServerListClient.luau:272`,`:778` | กลาง — ยังไม่รู้ว่า server ตัดข้อมูลตอนไม่มีพาส |
| 3 | **Trade scanner / scam alert** — อ่านของอีกฝ่ายก่อนกดยืนยัน | ทำได้: hook `TradeEvent` แล้วอ่าน `OtherItems`, `OtherConfirmed`, `Countdown` | `0677_MainTrade.luau:1969`,`:1985`,`:2008` | สูง |
| 4 | **Inventory/Storage viewer + ค้นหา** — ดูของทั้งกระเป๋านอก UI | ทำได้: ขอ `StorageRequest {action="GetStorage"}` แล้วอ่าน `StorageSync{type="Full"}` | `0674_MainStorage.luau:2021`,`:1959` | สูง |
| 5 | **Pity/สปิน tracker overlay** | ทำได้: อ่าน `Pity*`, `PityMax*`, `PityTier*` จาก attributes | `0672_SpinMenuClient.luau:318-326` | สูง (อ่าน attribute ตรง) |
| 6 | **Auto-spin loop** (กด Spin ซ้ำเมื่อ pity/เงินพร้อม) | ทำได้: `SpinMenu {Action="Spin", System, Count=1..10, StopAt}`; ต้องรู้ `System` จาก push `Menu` ก่อน; `Action="Auto"` มีอยู่แต่ผูก `AutoPassId` (gamepass) | `0672_SpinMenuClient.luau:793`,`:827`,`:551` | กลาง-สูง (กลไกชัด; อัตราจำกัดไม่รู้) |
| 7 | **Auto-buy ผลเงินสด** (ซื้อเมื่อราคา/สต็อกเข้าเงื่อนไข) | ทำได้: `OpenFruitShop {Action="BuyCash", FruitName}`; ต้องรอ push ราคา/สต็อกและเช็ค `Limit` 2/วัน | `0655_LocalScript.luau:370`,`:572` | กลาง — server มี limit/restock |
| 8 | **Auto-claim เควส/daily/playtime** | ทำได้: ยิง `ClaimQuestReward`, `DailyLogin Claim`, `PlayTime Claim` ตาม state ที่ push มา | `0658_LocalScript.luau:503`, `0642:1188`, `0656:1017` | กลาง |
| 9 | **Combat assist: auto-cast สกิลพร้อมเล็ง** | ทำได้: `FruitCast/SwordCast/MeleeCast` รับ `MouseHit` (Vector3) + อ่าน `CD_*` กัน spam | `0670_SkillPanel.luau:595`,`:753` | สูงเชิงกลไก, กลางเชิงผล (server validate) |
| 10 | **Boss ESP/แจ้งเตือน** | ทำได้: สแกน `Workspace` หา `IsBoss` + `Humanoid.Health` (เกมทำเองอยู่แล้ว) | `0640_LocalScript.luau:42`,`:46` | สูง |
| 11 | **Auto-upgrade ฮาคิ/สเตตัส** | ทำได้: `HakiCraft Upgrade/Learn`, `Upgrade <stat>` ตามเงื่อนไขที่ push มา | `0648_HakiCraftClient.luau:1099`, `0673_Stats.luau:169` | กลาง |
| 12 | **Settings key probing** (ทดลองส่ง key แปลก) | ทำได้เชิงทดลอง: `SettingsUpdate {Key=..., Value=...}`; ต้องยิงจริงเพื่อดูว่า server เก็บ key ดิบหรือ whitelist | `0664_LocalScript.luau:136` | ต่ำ — เป็นสมมติฐาน ต้องทดสอบ |
| 13 | **Instant lockpick (FloppaRescue)** | อาจได้: ส่ง `LockpickDone {Cell}` ตรง; ถ้า server ไม่ตรวจเวลาจะข้ามมินิเกม | `0643_FloppaRescueClient.luau:989` | ต่ำ-กลาง — เสี่ยงผิดกฎเกมชัด |
| 14 | **BanUsers probe** | อาจได้: `BanUsers <playerName>` จาก spectator UI; ต้องรู้ว่ามีสิทธิ์ไหม | `0671_LocalScript.luau:200` | ต่ำ — เสี่ยงสูงสุด |
| 15 | **Quest waypoint overlay** | ทำได้: อ่าน `IslandQuestPos`/`QuestGiverPos` (Vector3) มาวาด marker เอง | `0652_QuestTrackClient.luau:265`,`:282` | สูง (แต่เกมมีให้อยู่แล้ว) |

## Unknowns

- **server validation ทุก action**: ดัมป์มีแต่ client; ไม่รู้ว่า `OpenFruitShop BuyCash`, `Spin`, `TradeEvent SetItem`, `Upgrade`, `ClaimQuestReward` มีการเช็คระยะ/เงิน/คูลดาวน์/rate limit ฝั่ง server แค่ไหน — ต้องยิงสดถึงจะสรุป
- **`SettingsUpdate` key whitelist**: ไม่เห็นรายการ key ที่ server ยอมรับ; ไม่รู้ว่าเขียนลง `Setting_*` attribute ตรง ๆ หรือ map ภายใน (ถ้าตรง ๆ = attribute injection)
- **`FruitRadar` gating อยู่ฝั่งไหน**: client แค่ซ่อนข้อความ (`0663_ServerListClient.luau:778`) แต่ไม่รู้ว่า `GetServers` ส่ง `Fruits`/`Rare` มาเมื่อไม่มีพาสหรือไม่
- **`BanUsers` / `PlayerView`**: ไม่รู้ว่า server ตรวจสิทธิ์ผู้ชม/แอดมินหรือไม่; `PlayerView "Show:<id>"` ถูกส่งจาก server เท่านั้นในโค้ดนี้
- **`LockpickDone`**: ไม่รู้ว่า server ตรวจเวลา/ตำแหน่ง/สถานะเคสก่อนรับผล
- **ความหมายของ `StopAt` ในสปิน**: client ส่งชื่อผลที่อยากหยุด แต่ผลจริงมาจาก server (`New`/`Results`); ไม่รู้ว่า server ใช้ `StopAt` เป็นเพียง animation hint หรือเชื่อเป็นผล
- **อัตรา/ขนาดแพ็กเก็ตของ RemoteAsync**: Send ถูก batch ต่อ frame (`0434_RemoteAsync.luau:1135`); ไม่รู้ว่า server throttle ต่อ event name เท่าไร
- **`AutoSpin`/`FastSpin` gamepass**: `0672:827` ผูก `AutoPassId` และ `0669:68-74` ขายเป็น gamepass; ไม่รู้ว่า `Action="Auto"` ถูกปฏิเสธเมื่อไม่มีพาสหรือแค่ซ่อน UI
- **Storage slot schema**: รู้แค่ `action/slot/from/to`; ไม่รู้ความหมายเลข slot (ต้องเห็น payload `StorageSync` จริง)
- **Trade `ItemId`/`UUID`**: รูปแบบ `"MAT:<name>"` สำหรับ material และ `UUID` สำหรับไอเท็มอื่น (`0677:923`,`:1097`) — ไม่รู้ว่า server ตรวจ ownership ต่อ UUID หรือไม่
- **จอที่ไม่มี script (Cmdr/Load/Notify)**: พฤติกรรมจริงอยู่ใน PlayerScripts/ReplicatedStorage ซึ่งเป็นขอบเขตของ agent อื่น (`docs/survey/player-scripts.md`)
