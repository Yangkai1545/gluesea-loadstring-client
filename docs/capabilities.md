# Capability map — gluesea-client (survey 2026-12-06)

> สรุปจาก `docs/survey/` ทั้ง 6 ไฟล์ (5 agents, 1,300+ บรรทัด, 600+ citations)
> ทุกข้อมีหลักฐานในไฟล์ survey — ที่นี่เก็บเฉพาะ "ทำอะไรได้ / เสี่ยงแค่ไหน / ยังต้องพิสูจน์อะไร"

## Risk legend

| สัญลักษณ์ | ความหมาย |
|---|---|
| 🟢 | read-only ล้วน (อ่าน object/attribute/remote ที่เกมส่งมา) — ปลอดภัยต่อผู้เล่น ไม่ผิดกฎ |
| 🟡 | ต้องส่ง packet ผ่าน `Networks:Send` หรือ remote ของเกม — **ยังไม่มี server code ในดัมป์** จึงไม่รู้ว่า server ตรวจแค่ไหน |
| 🔴 | ผิดกฎเกมชัด / เสี่ยงแบน / แตะ admin surface — **ไม่ทำใน client นี้** |

## 1. แกนเน็ตเวิร์ก (ข้อเท็จจริงที่ทั้ง client จะใช้)

| เรื่อง | ข้อเท็จจริง | หลักฐาน |
|---|---|---|
| ช่องทาง | **142 channels** (String 28 / Table 113 / ObjectValue 1; unreliable 3: `Swim`, `Shake`, `MonsterFx`) ผ่าน `RemoteAsync_Central` + `RemoteAsync_Unreliable` ตัวเดียว | `survey/core-net.md` |
| ส่ง | `Networks:Send(name, payload)` (batch 1 packet/frame) | `0297_Networks.luau:23` |
| รับ | `Networks:Connect(name, fn)` — **เก็บ handler ได้ 1 ตัว/ชื่อ** → Connect ทับช่องที่เกมใช้ = ฆ่า handler เกม (ต้อง tap ผ่าน upvalue แทน) | `0297_Networks.luau:313`, `0434_RemoteAsync.luau:1222` |
| Rate limit | RemoteAsync **100 batch/s/player**, Replica **120 signal/s** | `0434_RemoteAsync.luau:1197` |
| Payload ผิดชนิด | ถูกแปลงเงียบ (number→0, string→tostring, table→`{}`) — ไม่ error | `survey/core-net.md` |
| Replica | `ReplicaClient.OnNew("PlayerData")` อ่าน store ได้: `UserID / Exp / RequireExp / Lv / Cash` — **เขียนกลับไม่ได้** | `0435_ReplicaClient.luau:145` |
| คูลดาวน์จริง | attribute `CD_<item>_<key>` เทียบ `workspace:GetServerTimeNow()` (ไม่ใช่ค่าตายตัวใน Config) | `0670_SkillPanel.luau:753`, `:1870` |

## 2. Visuals / Intel (🟢 ทั้งหมด)

| ฟีเจอร์ | ข้อมูลจริง | หลักฐาน |
|---|---|---|
| Player ESP | `Players/<name>` attrs 75/168 ตัว replicate: `Level`, `Rebirth`, `Race`, `Bounty`, `THB`, token, `Pity*`, `InCombat/InSafeZone/PvP`, `BusoLevel` + `Humanoid.Health` | `survey/player-state.md` |
| ใครถือผลไม้อะไร | `Backpack/<Tool>` attr `FruitName` / `IsFruit` / `StorageCategory` | `attributes.tsv:17109` |
| Threat score | character attrs `Defense / Strength / FruitDamage / BusoMultiplier`, `HakiActive`, `KenDodges` | `attributes.tsv:6-17` |
| Monster ESP | `Workspace/Map/Monsters` 198 model / 45 สายพันธุ์; HP ≈ Lv×9–12, elite/boss Lv×30–46 → แยกบอสด้วย HP/Lv; `AISleep` = หลับ | `survey/world-surfaces.md` |
| Fruit radar | `workspace.Map.SpawnedFruits` (`<Fruit> Fruit`), ระยะ = studs/3.5; เกมมี FruitRadar attribute ให้เปิดเองด้วย | `0475_FruitRadarClient.luau:212` |
| NPC/quest ESP | `Map/QuestNpc` 29, `WorldNpc` 17, `MapNpc` 14 + marker ที่เกมทำไว้ (`QuestMarker`, `SecretQuestMarker`, `CaptainMarker`) | `0481_HideMarkersClient.luau:4-16` |
| Event timer | World Boss / Raid / Dragon / Fruit Altar = BillboardGui ข้อความล้วน อ่านแล้ว parse ได้ | `props/Workspace.p001.tsv` |
| Cooldown HUD | `CD_*` attribute + `GetServerTimeNow()` — แม่นกว่าตาราง Config | `0670_SkillPanel.luau` |
| Damage counter / DPS | `MonsterFx.Kind="Damage"` + `Amount` | `0495_MonsterFxClient.luau:250` |
| Boss telegraph | `WorldBossFx` payload `Telegraph{Pos,Radius,Time}` → วาดวงหลบ | `0535_WorldBossClient.luau:304` |
| Trade scanner | `TradeEvent` ส่ง `OtherItems / OtherConfirmed / Countdown` มาก่อนยืนยัน | `0677_MainTrade.luau:1969` |

## 3. Navigation / World

| ฟีเจอร์ | ข้อมูล | ระดับ |
|---|---|---|
| Teleport menu | **105 จุด / 11 หมวด** (Swords 17, Fighting 7, Fruits 6, Haki 5, Race 3, Quests 23, Secret 7, Bosses 3, Activities 9, Boats 10, Spawns 15) — `Vector3` ตรง ๆ | 🟡 (CFrame set = client แก้ตำแหน่ง) |
| Island list | 19 เกาะ + ช่วงเลเวล (`3DMap`); anchor อาจเลื่อน (`IslandMoveOffset` 593 แถว) → อ่าน CFrame สด | 🟡 |
| Spawn points | `Map/SpawnPoint/1..17` | 🟡 |
| Waypoint arrow | `ArrowModule.GenerateArrow(player, pos, id)` — part ฝั่ง client | 🟢 |
| Safe-zone overlay | `Map/SafeZones` + attr `NoCombat` + Player `InSafeZone/InFairZone` | 🟢 |
| Fullbright / noclip | local property + `BoatNav.GetWaterTopAt` ช่วยเช็กจุดลงน้ำ | 🟡 |
| Boat/SeaBeast tracker | tag `BoatVehicle` (2), `SeaBeastSpawn` 13 จุด (folder ว่างตอนดัมป์ = เกิดตอนรัน) | 🟢 |

## 4. Combat automation

| ฟีเจอร์ | กลไก | ระดับ |
|---|---|---|
| Auto-cast Sword | `Networks:Send("SwordCast", {Fruit=<tool>, Skill=<Z/X/C/V/E/F>, MouseHit=Vector3})` — ต้องถือ Tool `IsSword=true` | 🟡 |
| Auto-cast Melee / Fruit | `MeleeCast {Melee, Skill, MouseHit}` / `FruitCast {Fruit, Skill, MouseHit}` | 🟡 |
| Aim | `SkillAimClient.OnCast / SetHeld` + `Config.SkillAim.SendRate/TurnSharpness`; เกมยิง raycast 6 hop เอง | 🟢 (local) |
| Target selection | มอนใน `Map/Monsters` + `Humanoid` + `AISleep`, ระยะ studs/3.5, เป้าตาม FOV | 🟢 |
| Skill range visualizer | `FruitSkillRange` 17 ชุด `Shape/Range/Radius` (สูงสุด Hie Z 200, Gura V radius 120) | 🟢 |
| Minigame assistant | Sea Beast ส่ง `Result{Success}` เอง (`0511:339`), Sea Boxing `Hit/Block` (`0512:274`) | 🟡 (server อาจตรวจ timing) |
| Hitbox local | `Combat.HitboxModule.Fire` คืน Model/Humanoid — ใช้เป็น target finder ไม่ส่ง damage | 🟢 |

## 5. Economy / GUI automation

| ฟีเจอร์ | กลไก | ระดับ |
|---|---|---|
| Server hop | `GetServers:InvokeServer()` → `{JobId, Players, MaxPlayers, Region}` + `JoinServer:InvokeServer(jobId)` | 🟡 (ผิดกฎถ้าใช้หนี combat) |
| Auto-spin | `SpinMenu {Action="Spin", System, Count, StopAt}`; `Action="Auto"` ผูก gamepass | 🟡 |
| Auto-buy | `OpenFruitShop {Action="BuyCash", FruitName}`, `TokenShopBuy {Shop,Key}`, `SandShopBuy {Key}`; server มี limit/restock | 🟡 |
| Auto-claim | `ClaimQuestReward`, `DailyLogin Claim`, `PlayTime Claim` | 🟡 |
| Storage/inventory viewer | `StorageRequest {action="GetStorage"}` → `StorageSync {type="Full"}` | 🟡 |
| Pity tracker | `Pity* / PityMax* / PityTier*` attributes | 🟢 |
| Inventory value | Backpack tools + `StorageCategory` + ราคาจาก Config | 🟢 |

## 6. Utility

| ฟีเจอร์ | กลไก | ระดับ |
|---|---|---|
| ซ่อน GUI เกม | `UiHide.Acquire(script, {...})` / `Release` | 🟢 |
| Performance | `LowSpec` attribute, `PerformanceMode`, ปิด FX folder (ต้องวัด FPS ก่อนอ้างผล) | 🟢 |
| UI debug | เปิด marker ที่ถูกซ่อน, `UiGuardOpen` | 🟢 |
| Channel browser / packet logger | อ่าน `NetworksTemplate` + tap handler ผ่าน upvalue (`debug.getupvalue`) — ยังไม่ยืนยันว่า executor ทำได้ | 🟡 (dev tool) |

## 7. ทำไม่ได้ / ไม่ทำ

| เรื่อง | ทำไม |
|---|---|
| เงิน/ไอเทม/เลเวล จาก server | Replica เขียนกลับไม่ได้ (guard ฝั่ง client), server script ไม่อยู่ในดัมป์ |
| Cmdr execute | `CmdrFunction:InvokeServer` ตรวจ `Group="DefaultAdmin"` |
| PlayerGui/PlayerScripts ของคนอื่น | เห็นเฉพาะ LocalPlayer |
| `BanUsers`, `AdminPanel`, `LockpickDone`, `SettingsUpdate` probing | 🔴 admin/ผลลัพธ์ที่ client กุเอง — เสี่ยงแบน ไม่ทำ |
| Spin "Auto" ฟรี | ผูก `AutoPassId` (gamepass) — ไม่ bypass |

## 8. ต้องพิสูจน์ในเกม (top unknowns)

1. auto-cast ติด server แค่ไหน (ระยะ/ทิศ/คูลดาวน์ server ตรวจหรือเชื่อ client)
2. `ReplicaClient.Test()` มองเห็น `Cash`/ข้อมูลของผู้เล่นอื่นไหม (ตอนนี้ยืนยันได้แค่ของตัวเอง)
3. tap handler ผ่าน upvalue ได้จริงบน executor (Solara) หรือ Connect ทับจะฆ่า handler เกม
4. ServerList ส่งข้อมูล fruit radar มาแม้ไม่มีพาสไหม
5. Spin/buy/claim rate limit ฝั่ง server
6. Sea Beast / Sea Boxing result ถูกตรวจ timing ไหม
7. เกาะเลื่อน — พิกัดใน `MapPoints` ยังใช้ได้หรือต้องอ่าน CFrame สด
8. FX off ได้ FPS ขึ้นจริงกี่เฟรม (ต้องวัด)

## 9. รายละเอียดเต็ม

`core-net.md` · `config-skills.md` · `player-scripts.md` · `gui-screens.md` · `world-surfaces.md` · `player-state.md` (ใน `docs/survey/`)
