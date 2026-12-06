# Prior art — combat research

> ขอบเขต: งานวิจัยภายนอก (web) สำหรับ rebuild auto-attack ของ `gluesea-client`
> เกมเป้าหมาย: PlaceId `120105249098353` — "Glue sea | 4.9 ✂️" by **Glue legacy**
> ข้อเท็จจริงภายใน (ชื่อ channel `RemoteAsync` = SwordCast / FruitCast / MeleeCast / Skill / Combat, attr `IsSword` / `IsFruit` / `RawFruit` / `isCombat`) มาจาก **ดัมป์ของเราเอง** ไม่ใช่จากเว็บ — ในรายงานนี้จะระบุว่า "จากดัมป์" ทุกครั้ง เพื่อไม่ให้ปนกับหลักฐานเว็บ
> วันที่ค้น: 2026-12-06

## สรุป

1. **เกมนี้มีตัวตนจริงและตรงกับที่เราดัมป์มา** — "Glue sea | 4.9 ✂️" creator *Glue legacy*, UniverseId `10768842791`, One Piece clone (Devil Fruits / Haki / sword / melee), controls: `Q` dash, `Spacebar` geppo, `K` haki, `Z X C V F` skills. ตรงกับ skill keybinds ที่เราจะใช้ schedule ทุกประการ. ความเชื่อมั่น: **สูง**
2. **สคริปต์สาธารณะสำหรับเกมนี้มีน้อยมาก —พบเพียง 1 รายการเดียวทั้งเว็บที่ค้นได้** คือ NexaHub v1.1 Open Beta บน rscripts.net (โพสต์ ~2026-12-04). ไม่พบใน GitHub, Pastebin, ScriptBlox หรือ Reddit เลย. ความเชื่อมั่น: **สูง** (สำหรับคำว่า "เท่าที่ค้นเจอ")
3. **ไม่มีโค้ดสาธารณะใดใช้ชื่อ `RemoteAsync` / `SwordCast` / `FruitCast` / `MeleeCast`** — ชื่อ channel พวกนี้ไม่ปรากฏบนเว็บ; เราเป็นเจ้าของข้อมูลชุดนี้จากดัมป์แต่ผู้เดียว. ห้ามอ้างว่ามีคนอื่นยืนยันชื่อเหล่านี้. ความเชื่อมั่น: **สูง**
4. **แต่ feature list ของ NexaHub ตรงกับโมเดลของเราเชิงแนวคิด**: "Auto Combat & Skills (M1 Combat, Sword & Fruit Casts)" = แยก M1 / sword / fruit casting, "Auto Face Target" = หันตัวเข้าหาเป้า, "Skill Aimbot w/ Velocity Prediction" = ยิง skill แบบ lead เป้า, "Zero Idle Startup Loops" = มี startup gate ก่อน cast แรก. ความเชื่อมั่น: **กลาง** (เป็นคำโฆษณา hub ไม่ใช่โค้ดที่อ่านได้)
5. **Hub นี้เขียนว่า "Single-Target Hitbox Expander (Doesn't work)"** — คือคนเขียน hub ทำ hitbox expander ให้เกมนี้ไม่สำเร็จ. ตีความได้ 2 ทาง: (a) server ตรวจ hit ด้วยระยะจริง (b) implementation ของเขาพังเอง. **ยังไม่ยืนยัน** ว่าเป็นเพราะ server validation. ความเชื่อมั่น: **ต่ำ**
6. **บทเรียนสำคัญที่สุดจาก prior art**: "no cooldown" ที่ดัง ๆ ในเกมตระกูลนี้ (Blox Fruits `AttackNoCD`) **ไม่ใช่การปิด CD ฝั่ง client** แต่คือการ reproduce seed ของ validator ฝั่ง client แล้วยิง `RegisterAttack` + `RegisterHit` พร้อม token ที่คำนวณถูกต้อง. มันได้ผลเพราะ server ของเกมนั้นเชื่อ token ที่ client คำนวณ — **ไม่ transferable** มาที่เกมเราเว้นแต่ server เราจะออกแบบแบบเดียวกัน. ความเชื่อมั่น: **กลาง** (โค้ดสาธารณะมีจริง แต่ไม่ได้รันทดสอบ)
7. **หลัก platform ที่ใช้ตัดสินใจได้ทันที**:
   - RemoteEvent/UnreliableRemoteEvent ถูกจำกัด **~500 requests/วินาที ต่อ client** (share กันทุก remote ชนิดเดียวกัน) — official docs. **สูง**
   - Reliable remote ถูก batch รวมเป็น buffer ต่อ frame แล้ว flush ตอน Heartbeat → ยิง 5 skill ในเฟรมเดียว = ไปถึง server พร้อมกัน เสี่ยงถูกตัดเพราะ state ยังไม่เปลี่ยน. **กลาง**
   - UnreliableRemoteEvent payload เกิน 1000 bytes = ถูก drop เงียบ ๆ. **สูง**
   - Character เป็นของ client (network ownership) → ตำแหน่ง/การหันหน้าเป็น client-authoritative แต่ server ที่เก็บ position history สามารถ reject hit ที่เป็นไปไม่ได้. **สูง**
   - Server **มองไม่เห็น animation** ที่ client เล่น (Animator) → animation lock ส่วนใหญ่เป็นข้อจำกัดฝั่ง client เท่านั้น. **กลาง**
   - Cooldown ที่อยู่ใน LocalScript คือ "คำแนะนำ" ไม่ใช่กฎ — exploit เรียก remote ตรงข้ามได้เสมอ. **สูง**
8. **สรุปเชิง стратегия**: เราไม่ควร chase "bypass" ที่ยังไม่มีหลักฐาน แต่ควรทำ scheduler ที่ (ก) ยิง remote ตัวเดียวกับที่เกมยิงเอง (ข) sync stance ก่อน cast (ค) pace ให้ห่างกันอย่างน้อย 1 frame ต่อ cast (ง) aim ด้วยการหมุน character root ไปที่ root ของเป้า + lead ด้วย velocity (จ) retry แบบมีหลักฐาน (ดู CD attr เปลี่ยนจริง) ไม่ใช่ยิงรัว.

## แหล่งที่ค้น

| URL | what it is | ใช้ได้/ไม่ได้ | confidence |
|---|---|---|---|
| https://www.roblox.com/games/120105249098353/Glue-sea-4-9 | หน้าหลักเกม: creator, controls (Q/Space/K/Z X C V F), รายชื่อ fruit, level cap 4150 | ใช้ได้ — ยืนยัน identity + keybinds | สูง |
| https://roterminal.co/g/10768842791-glue-sea-haki-upgrade | UniverseId `10768842791`, stats (peak ~2,014, visits 367k), อัปเดต 28 Nov 2026 | ใช้ได้ — ยืนยัน universe และความ aktif ของเกม | สูง |
| https://www.gluesea.wiki/ | community wiki ของเกม (fruits, haki, controls, game passes) | ใช้ได้ — บริบทเกม | กลาง |
| https://www.gluesea.wiki/weapons/glue-sea-yoru | Yoru Z = blast forward, X = focused slash; ยืนยันว่า Z/X เป็น skill จริงและมี shapes ต่างกัน | ใช้ได้ — ใช้ design การ aim ต่อ skill | กลาง |
| https://www.gluesea.wiki/quests/glue-sea-level-quests | ระดับเลเวล, island gates, Haki quests | ใช้ได้ — บริบท auto-farm route | กลาง |
| https://rscripts.net/script/keyless-nexahub-or-auto-farm-pvp-aimbot-fruit-glide-and-es-xQ3b | **สคริปต์เดียวที่พบสำหรับเกมนี้** — NexaHub v1.1 Open Beta; feature list (M1 Combat, Sword & Fruit Casts, Skill Aimbot w/ Velocity Prediction, Auto Face Target, HBE "Doesn't work") | ใช้ได้บางส่วน — ได้ feature model, ไม่ได้โค้ด (Cloudflare 403) | กลาง |
| https://rscripts.net/game/glue-sea-49 | หน้ารวม script ของเกม: "1 script, 1 keyless, added this week" | ใช้ได้ — ยืนยันว่ามีสคริปต์สาธารณะเพียง 1 ตัว | สูง |
| https://github.com/SSN31/test | repo ของ SSN/Senn (เจ้าของ NexaHub) — มี `TheForge`, `PhantomForc-NexaHub3131`, `Protected_*.lua` แต่ **ไม่มีไฟล์ Glue sea** | ใช้ไม่ได้กับเกมนี้ — ยืนยันว่าไม่มี source leak | สูง |
| https://scriptblox.com/u/Senn | โปรไฟล์ผู้เขียน NexaHub (12 scripts, ไม่มี Glue sea) | ใช้ได้ — ยืนยันว่า hub ไม่ได้ลง ScriptBlox สำหรับเกมนี้ | กลาง |
| https://gist.github.com/CoderNro/34d864fa7d35afd5cf3fe98ccea3605d | ตัวอย่าง Blox Fruits "fast attack" แบบ naive: `Combat:FireServer("Attack")` ทุก 0.3–0.5s + TP ไป HRP | ใช้ได้ — ตัวอย่าง "derpy" ที่เราไม่ควรทำ | กลาง |
| https://github.com/Jeanjosie123/BloxFruitBeta | Blox Fruits `AttackNoCD`: อ่าน upvalue ของ `AC.attack` (seed), คำนวณ `u12`, ยิง `Remotes.Validator` + `RigControllerEvent("hit", ...)` | ใช้ได้ — หลักฐาน pattern "validator seed" | กลาง |
| https://raw.githubusercontent.com/Huylovemy/Huyscript/refs/heads/main/newscript.txt | `RE/RegisterAttack` (ยิง 0,1,2,3) + `RE/RegisterHit` (part, table) — แสดง payload หลาย shape ต่อ channel | ใช้ได้ — ตัวอย่างการยิง channel ตรง | กลาง |
| https://haxhell.com/scripts/auto-kill-open-source-with-fast-attack | สร้าง `SessionID` จาก `UserId` + pointer ของ combat thread, ยิง `RegisterAttack:FireServer(0.5)` + `RegisterHit:FireServer(part, {}, nil, sessionId)` | ใช้ได้ — หลักฐานว่าเกมบางเกมผูก session token กับ hit | กลาง |
| https://devforum.roblox.com/t/patching-hitbox-expanders-hbe/4959566 | server-side HBE fix: เก็บ position history 1 วิ, hit ต้องอยู่ห่างจากขนาดจริง ≤0.5 stud และ part ต้องอยู่ใกล้ตำแหน่งจริง ≤1.5 stud ภายใน ping window | ใช้ได้ — โมเดล validation ที่เกมน่าจะใช้ | สูง |
| https://devforum.roblox.com/t/token-based-hitbox-extender-anticheat/2310217 | token ต่อ hit (ใช้ซ้ำไม่ได้) + `GetPartBoundsInBox` ฝั่ง server แทน `Touched` | ใช้ได้ — อธิบายว่าทำไม hit บางเกมปลอมไม่ได้ | สูง |
| https://devforum.roblox.com/t/what-is-a-hitbox-expander-how-to-prevent-it/682634 | HBE 101: client เปลี่ยน size ได้ แต่ server เห็นของจริง; ต้องทำ damage ฝั่ง server | ใช้ได้ — พื้นฐาน | สูง |
| https://devforum.roblox.com/t/issue-with-teleport-exploiters-in-my-sword-fighting-game/1280374 | "circle reach": magnitude check 12 studs เป็นมาตรฐานกัน TP-hit ในเกม sword | ใช้ได้ — ยืนยันว่า TP-hit ถูกกันด้วย radius check | กลาง |
| https://create.roblox.com/docs/reference/engine/classes/RemoteEvent | official: throttle ~500 req/s ต่อ client (share ทุก remote ชนิดเดียวกัน), buffer event จำนวนมากก่อน throw "invocation discarded" | ใช้ได้ — ตัวเลข official | สูง |
| https://create.roblox.com/docs/reference/engine/classes/UnreliableRemoteEvent | payload >1000 bytes ถูก drop; unreliable ไม่รับประกันลำดับ | ใช้ได้ — ข้อจำกัด payload | สูง |
| https://devforum.roblox.com/t/best-way-to-get-around-roblox-throttling-remote-event-calls-from-client/1430686 | warning "appears to be spamming remote events" + release note 337 เรื่อง anti-DOS throttle | ใช้ได้ — ยืนยันว่ามี anti-spam จริง | กลาง |
| https://devforum.roblox.com/t/what-is-the-remote-event-client-server-limit/3327869 | community อ้าง 15 events/s (ไม่ตรงกับ docs 500/s) | ใช้ไม่ได้เชิงตัวเลข — ขัดกับ official | ต่ำ |
| https://create.roblox.com/docs/physics/network-ownership | client เป็นเจ้าของ character parts; `Touched` ผูกกับ ownership → client ยิง Touched ปลอมได้; server ต้อง validate | ใช้ได้ — อธิบาย desync/TP-hit | สูง |
| https://devforum.roblox.com/t/is-this-a-good-way-to-do-client-sided-hit-detection/801052 | `.Touched` บน part ที่ client เป็นเจ้าของ = จุดอ่อนที่สุดของ engine | ใช้ได้ — เสริมข้อก่อน | กลาง |
| https://devforum.roblox.com/t/i-do-cooldowns-in-local-scripts/1022103 | cooldown ใน LocalScript ถูกแก้เป็น 0 ได้; ต้องอยู่ server | ใช้ได้ — ฐานของกฎ "no CD = ยังไม่ยืนยัน" | สูง |
| https://devforum.roblox.com/t/how-to-prevent-exploiters-from-tampering-with-cooldowns/3084687 | ส่งแค่ keybind ไป server ให้ server เป็นคน map เป็น skill + CD | ใช้ได้ — pattern ออกแบบ protocol | สูง |
| https://devforum.roblox.com/t/cooldown-gui-on-client-or-server-side/591994 | server ใช้ future-time check, client ใช้ prediction แสดงผล | ใช้ได้ — ยืนยันว่า CD ฝั่ง client เป็น display | สูง |
| https://picoo.io/how-to-make/roblox-cooldown-system | flood guard 100ms ต่อ cast + ใช้ `os.clock()` (monotonic) แทน `tick()` | ใช้ได้ — ตัวเลข flood guard ที่อ้างอิงได้ | กลาง |
| https://devforum.roblox.com/t/notblackrus-player-animator/4658388 | "Servers cannot see animations" — server เห็นแค่ track ที่ replicate ไม่เห็นสถานะจริง | ใช้ได้ — animation lock เป็นฝั่ง client | กลาง |
| https://devforum.roblox.com/t/animation-engine-runtime-changes-and-fixes/1320674 | priority/blending, `AnimationTrack.Priority` ไม่ replicate | ใช้ได้ — เหตุผลว่าทำไม server ใช้ anim เป็น gate ไม่ได้ | สูง |
| https://devforum.roblox.com/t/tools-new-parent-is-delayed-when-using-humanoidequiptool-potential-studio-bug/3667271 | `EquipTool` จาก backpack มี delay ~16–20ms เพราะ server ส่งกลับให้ client equip | ใช้ได้ — budget สำหรับ stance switch | กลาง |
| https://create.roblox.com/docs/reference/engine/classes/Tool | `Tool:Activate()` / `Activated` ฝั่ง client (Capabilities: Input) | ใช้ได้ — ทางเลือกแทน synthetic click | สูง |
| https://devforum.roblox.com/t/packet-networking-library/3573907 | Packet: batch ทุก event เป็น Buffer เดียว, มี rate limit ฝั่ง server | ใช้ได้ — ยืนยันว่าเกมยุคใหม่ใช้ buffer bus | กลาง |
| https://xopoiii.github.io/BlinkBlox/guides/bandwidth/ | reliable traffic ถูก batch ต่อ frame แล้ว flush ตอน Heartbeat; unreliable ส่งทีละ packet | ใช้ได้ — อธิบาย "ยิงพร้อมกันแล้วไปถึงพร้อมกัน" | ต่ำ |
| https://torascripts.org/heian-jujutsu-shenanigans-script-pastebin/ | paste ของ hub Jujutsu Shenanigans: "measured-RTT ping compensation, FPS-independent time leases, combo-chain holds, predicted reach + facing gate (never from behind), snap+track facing, resend-until-confirmed block" | ใช้ได้ — pattern ที่ตรงกับโจทย์เราที่สุด | กลาง |
| https://rscript.info/top-jujutsu-shenanigans-script-2026-with-auto-combo/ | feature list auto combo: chain M1 → skills, camera lock, predictive parry | ใช้ได้ — ยืนยันว่า auto-combo = chain ข้ามช่อง | ต่ำ |
| https://luapaste.com/the-strongest-battlegrounds/auto-combo-script/ | TSB auto combo: combo presets, "fires each skill at the right point", auto target, reset-aware | ใช้ได้ — design ของ combo route | ต่ำ |
| https://deltaexecutor.uk.com/tsb-script/ | บทความอธิบายว่า "no cooldown" เป็น feature ที่ hub โฆษณา + เตือนว่าเป็น flare gun | ใช้ไม่ได้เป็นหลักฐานว่าได้ผล — ใช้เป็นบริบท | ต่ำ |
| https://github.com/emanoel998/Vox-seas | auto-farm ทั่วไป: หา target จากชื่อ, ใช้ `HumanoidRootPart`, ยิงทุก 0.3s | ใช้ได้ — ตัวอย่าง target selection แบบ root | ต่ำ |
| https://www.reddit.com/r/robloxhackers/comments/1vbs9fm/what_blox_fruits_script_do_yall_use/ | วงการ script Blox Fruits: hub ปลอม/เลิกพัฒนา/churn เร็ว | ใช้ได้ — เตือนเรื่องความน่าเชื่อถือของ hub | ต่ำ |

## Game-specific findings

### 1) ตัวเกม
- ชื่อจริง: **Glue sea | 4.9 ✂️**, creator **Glue legacy**, PlaceId `120105249098353`, UniverseId `10768842791`, สร้าง 2026-10-01, อัปเดตถี่ (4.6 → 4.7 → 4.9 ภายใน ~2 สัปดาห์). ที่มา: หน้าหลักเกม + roterminal. **สูง**
- Controls ตรงกับที่เราต้องการ: `Q` dash, `Spacebar` geppo, `K` haki, `Z X C V F` skills. ที่มา: หน้าเกม + gluesea.wiki (Yoru Z/X). **สูง**
- Devil fruits ในเกม: Bari, Bomu, Gomu, Goro, Gura, Hie, Maku, Mera, Mero, Moko, Ope, Pika, Suke, Suna, Yami, Yuki. ที่มา: หน้าเกม. **สูง** — ใช้ได้กับ fruit routing ใน client (ชื่อ fruit = ชื่อ module ที่คาดว่าใช้)
- เกมประกาศตัวเองว่า "inspired by Glue piece" — มีเกมต้นทางชื่อ **Glue Piece** (fandom) ที่มี moveset table พร้อมคอลัมน์ cooldown แต่ค่าส่วนใหญ่เป็น TBA → **ใช้เป็นตัวเลข CD ไม่ได้**. ที่มา: https://glue-piece.fandom.com/wiki/Three_Sword_Style. **กลาง**

### 2) สคริปต์สาธารณะของเกมนี้
- **มีเพียง 1 รายการ**: NexaHub v1.1 Open Beta (rscripts, ~2026-12-04). feature list ที่เกี่ยวข้องตรง ๆ:
  - "Auto Mob & Boss Farm (Smooth Hover, **Auto Face Target**, Boss Priority)"
  - "PvP & Player Combat (Target Player Dropdown, PvP Farm Lock, **Skill Aimbot w/ Velocity Prediction**)"
  - "Auto Combat & Skills (**M1 Combat, Sword & Fruit Casts**)"
  - "**Single-Target Hitbox Expander (Doesn't work)**, Event-Driven Speed Boost & R15-Safe Noclip"
  - "Anti-AFK & **Zero Idle Startup Loops**"
  ที่มา: rscripts listing. **กลาง** (เป็นคำโฆษณา ไม่ใช่โค้ด)
- **ไม่มีโค้ดให้อ่าน**: หน้าเว็บมี "21 lines · 784 B" แต่เป็น instruction + loadstring และถูก Cloudflare gate (403 ทั้ง direct และผ่าน proxy). repo ผู้เขียน (`SSN31/test`) ไม่มีไฟล์เกมนี้. **สูง**
- **ไม่มีหลักฐานว่า NexaHub ใช้ `RemoteAsync` หรือชื่อ channel เดียวกับเรา** — feature list พูดถึง "Sword & Fruit Casts" ซึ่ง *สอดคล้อง* กับ SwordCast/FruitCast แต่ไม่ได้ยืนยันชื่อ. ห้ามเขียนในโค้ดว่าอ้างอิงจาก hub. **สูง**
- ScriptBlox / GitHub / Pastebin / Reddit: ไม่พบสคริปต์เกมนี้. ค้นแล้วหลาย query ("Glue sea" + script/auto farm/exploit, place id, NexaHub + Glue). **สูง**
- ความหมาย: เราไม่มี prior art เฉพาะเกมให้ลอก → ต้องออกแบบจาก (ก) ดัมป์ของเรา (ค01–ค03) + (ข) pattern จากเกมตระกูลเดียวกัน (Blox Fruits / TSB / JJS). **สูง**

### 3) สิ่งที่ hub บอกเป็นนัยเกี่ยวกับ server ของเกมนี้
- "Hitbox Expander doesn't work" → ถ้าเชื่อ hub แปลว่า server ไม่ได้ใช้ hitbox ที่ client เห็นในการตัดสิน damage (หรือใช้ระยะจาก root) — **ยังไม่ยืนยัน**. ถ้าจริง จะตรงกับโมเดล HBE patch ของ devforum (server เก็บ position history แล้วเช็กว่า hit เป็นไปได้). **ต่ำ**
- "Skill Aimbot w/ Velocity Prediction" → hub ต้อง lead เป้า แปลว่า skill ของเกมนี้มี projectile/travel time หรือ server ตรวจทิศทาง ณ เวลายิง. **กลาง**
- "Zero Idle Startup Loops" → hub เคยมีปัญหา startup loop (น่าจะรอ character/tool ไม่ครบแล้วยิงทิ้ง) → บทเรียนตรงกับ first-cast gate ของเรา. **กลาง**
- "Event-Driven Speed Boost" → hub ใช้ event (เช่น remote ที่เกมยิงมา) เป็นตัว trigger ไม่ใช่ polling → น่าสนใจแต่ไม่มีรายละเอียด. **ต่ำ**

### 4) ข้อควรระวังด้านเวอร์ชัน
- เกมอัปเดต 4.6 → 4.9 ในเวลาไม่ถึง 2 สัปดาห์ (รหน้าเกม/roterminal) → CD, skill list และ payload มีโอกาสเปลี่ยนทุก patch. สคริปต์ที่ hardcode CD จะพังเงียบ ๆ. **สูง**
- Reddit thread ของ Blox Fruits ยืนยันว่า hub ปลอม/เลิกพัฒนาทำให้สคริปต์ "working" จำนวนมากตาย — อย่าเชื่อ status "working" ของ hub. **ต่ำ**

## Reusable patterns

| pattern | ทำอะไร | หลักฐาน/ที่มา | ความเสี่ยง |
|---|---|---|---|
| Direct remote fire (ข้าม input/animation) | เรียก `FireServer` ของ channel ตรง ๆ แทนการกดปุ่ม/เล่น anim — ตัด animation lock ฝั่ง client ออก | Blox Fruits: `RegisterAttack:FireServer`, `RegisterHit:FireServer` (haxhell, Huylovemy, BloxFruitBeta); NexaHub "Sword & Fruit Casts" | server อาจมี state gate ของตัวเอง (cast time/stance) → cast ถูกทิ้งเงียบ ๆ; ต้องยืนยันด้วย CD attr |
| Stance/weapon sync ก่อน cast | ส่ง channel บอก "ถืออะไรอยู่" ก่อนยิง hit เสมอ | Blox Fruits ยิง `RigControllerEvent("weaponChange", bladeName)` ก่อน `"hit"` (BloxFruitBeta); เกมเรามี `Combat` + `isCombat` (จากดัมป์) | ถ้า stance ไม่ตรง server ตัดทั้ง cast; ต้องรอ 1–2 frame ให้ replicate |
| M1 + skill weaving | ใช้ M1 เป็น filler ระหว่างรอ CD ของ skill — ไม่ปล่อยมือ | TSB auto combo ("chains M1s and moves"), JJS auto combo, NexaHub "M1 Combat" | M1 อาจมี swing limit / combo counter ที่ server นับ → ยิงถี่เกินแล้ว miss |
| Per-slot cooldown tracking | แต่ละปุ่ม (Z/X/C/V/F) มี timer ของตัวเอง อ่านจาก CD attribute/ค่าเกม ไม่ใช่ hardcode | JJS paste (NH Cooldown Viewer) อ่าน `ReplicatedStorage.Modules.UltNames` ของเกมจริงเป็นรายชื่อ move; c02 ของเราเจอ CD attributes | attribute อาจอัปเดตช้ากว่าความจริง 1 frame → ยิงก่อน ready เล็กน้อย |
| FPS-independent scheduling | ใช้ timestamp (`os.clock`) + Heartbeat ไม่ใช้ `wait(0.3)` | JJS paste: "FPS-independent time leases"; picoo.io แนะนำ `os.clock` ไม่ใช่ `tick` | ถ้าใช้ `tick()` และ server ปรับ clock → เพี้ยน |
| Velocity prediction (lead aim) | ยิงไปข้างหน้าเป้าตาม `AssemblyLinearVelocity * (ping + castDelay)` | NexaHub "Skill Aimbot w/ Velocity Prediction" | lead ผิดตอนเป้าเปลี่ยนทิศ → พลาด; ต้อง clamp |
| Face target / snap+track facing | หมุน character root ให้ LookVector ชี้เป้าก่อนยิง (ไม่ใช่แค่หมุนกล้อง) | NexaHub "Auto Face Target"; JJS paste "snap+track facing", "predicted reach + facing gate (never from behind)" | server อาจเช็ก dot(LookVector, toTarget) → ต้องหันจริง ไม่ใช่กล้อง |
| Aim ที่ root vs part | เกมส่วนใหญ่คิดระยะจาก `HumanoidRootPart`; hit table บางเกมรับ part เจาะจง (แขน/ขา) | Vox-seas/Huylovemy ใช้ `HumanoidRootPart`; haxhell ส่ง `RightLowerLeg`; HBE patch เช็ก part position | ถ้า server ตรวจ part ที่ส่งมา ต้องส่ง part ที่ถูกจริง ไม่ใช่ root มั่ว |
| Teleport-hit / desync | TP ไปติดเป้าแล้วยิงให้อยู่ในระยะ | BloxFruitsBeta/ CoderNro TP ไป `HumanoidRootPart`; circle reach 12 studs | เกม sword ส่วนใหญ่มี magnitude check + position history → TP-hit ไม่ผ่าน; เสี่ยง flagged |
| "No cooldown" ผ่าน validator seed | อ่าน upvalue ของฟังก์ชัน attack ฝั่ง client (seed), คำนวณค่าต่อไป, แนบ token ที่ถูกต้องไปกับ hit | BloxFruitsBeta `debug.getupvalue(AC.attack, 4..7)` + `Remotes.Validator`; haxhell `SessionID` | ผูกกับ implementation ของเกมนั้น ๆ 100%; เกมเราไม่มีหลักฐานว่ามี validator แบบนี้ → **ยังไม่ยืนยัน**; ถ้าผิดรูป server ตัด/แบน |
| Token ต่อ hit (anti-replay) | server ออก token ใช้ครั้งเดียวต่อ hit — กันคนยิงซ้ำ | devforum token-based HBE thread | ถ้าเจอ token ต้องขอจาก server ก่อนยิง ไม่ใช่ generate เอง |
| Resend-until-confirmed | ยิงแล้วรอสัญญาณยืนยัน (CD เปลี่ยน/effect ขึ้น) ถ้าไม่มีภายใน X ms ยิงซ้ำ 1 ครั้ง | JJS paste "resend-until-confirmed block" | ยิงซ้ำมากเกิน = flood guard / 500/s / ถูกมองเป็น spam |
| Startup gate (first cast) | รอ character + tool + SkillInfo + stance นิ่งก่อน cast แรก | NexaHub "Zero Idle Startup Loops"; tool equip delay ~16–20ms (devforum) | ถ้าไม่รอ → cast แรกหาย (ปัญหาคลาสสิกของ auto-attack) |
| Batch bus (แบบ RemoteAsync) | เกมยุคใหม่รวมทุก action ไว้ remote เดียว + channel string/buffer | Packet library (batch + buffer); เกมเราใช้ `RemoteAsync` (จากดัมป์) | ต้องส่ง payload ให้ตรง schema เป๊ะ; ผิด type = ถูกทิ้งทั้ง packet |
| Animation เป็น gate ฝั่ง client | เกมส่วนใหญ่ lock input ระหว่างเล่น anim แต่ server ไม่เห็น anim | devforum: servers cannot see animations | ถ้าเรา fire remote ตรง จะข้าม lock ได้ — แต่ถ้า server นับ cast time เองจะโดนตัด |
| Flood guard 100ms | กันการยิงรัวเกินจาก client เดียว | picoo.io cooldown recipe | เกมอาจมี floor ต่ำกว่า/สูงกว่า → ต้องวัดจาก CD attr จริง |

## Recommendations for our client

> หลักการ: **เลียนแบบลำดับที่เกมยิงเอง (จาก ค01) + เคารพ state ที่ server ใช้ตัดสิน (จาก ค02/ค03) + วัดผลทุก cast**. ไม่มีข้อไหนอ้างว่า bypass ได้ — ทุกข้อคือ "ทำให้เร็วและไม่พลาด" ไม่ใช่ "ทำให้ผิดกฎเกม"

1. **Single scheduler, ไม่มี `while wait()` ต่อปุ่ม**
   - ใช้ 1 loop บน `RunService.Heartbeat` (หรือ `task.spawn` + `task.wait()` ขั้นต่ำ 1 frame) และเก็บ `nextReadyAt[channel][key]` เป็น `os.clock()` timestamp.
   - ห้ามใช้ `wait(0.3)` แบบสคริปต์ Blox Fruits naive (CoderNro gist) เพราะ FPS/Heartbeat ไม่คงที่และทำให้ cast ตกหล่น.
   - เหตุผล: hub ระดับสูงใช้ "FPS-independent time leases" (JJS paste) และ `os.clock` แบบ monotonic (picoo.io).

2. **Activation latency: ตัดสินใจแล้วยิงทันทีในเฟรมเดียวกัน — แต่ 1 cast ต่อ 1 เฟรม**
   - เรียกฟังก์ชัน cast ของเกม (หรือ `RemoteAsync:Fire` ตาม ค03) ทันที ไม่รอ animation เล่นจบ.
   - ห้ามยิง 2 cast คนละ channel ในเฟรมเดียวกัน: reliable remote ถูก batch รวม buffer แล้ว flush ตอน Heartbeat (BlinkBlox) → server เห็นพร้อมกันและอาจใช้ state เก่า/ตัดอันที่สอง.
   - เป้า: 1 cast / frame สูงสุด, และห่างกันอย่างน้อย `max(gameCD, 1/60s)`.

3. **First-cast gate (สำคัญที่สุดกับอาการ "derp")**
   - ก่อน cast แรก รอให้ครบ: `Character` + `HumanoidRootPart` + tool ที่มี attr `IsSword`/`IsFruit`/`RawFruit`/`isCombat` + `SwordSkillInfo`/`MeleeSkillInfo`/`FruitSkillInfo` โหลดเสร็จ + stance attr นิ่ง ≥1 เฟรม.
   - รอ `Humanoid:GetState()` ไม่ใช่ Dead/Freefall และ `SpeedCap`/`Stunned` (ตาม ค02) ไม่ block.
   - ถ้า cast แรกยังไม่เปลี่ยน CD → แปลว่า gate ยังไม่ครบ ให้รอแล้วลองใหม่ ไม่ใช่ยิงรัว.
   - อ้างอิง: NexaHub "Zero Idle Startup Loops" + tool equip delay 16–20ms (devforum).

4. **Per-key scheduling ตาม CD จริง**
   - อ่าน CD จาก attribute/ค่าเกม (ค02) ทุกครั้งก่อนยิง; ถ้าอ่านไม่ได้ให้ fallback เป็นค่าคงที่ที่วัดได้จากเกม (ไม่ใช่เดา).
   - ลำดับความสำคัญ: skill ที่ damage/range คุ้ม > skill ที่เหลือ > M1 เป็น filler.
   - M1 ต้องมี spacer ของตัวเอง (เช่น 0.35–0.45s) และไม่ทับกับ skill cast — เกมตระกูลนี้มักนับ M1 combo counter; ยิง M1 ถี่เกินแล้ว server ตัด.
   - เก็บสถิติ: cast ที่ CD เปลี่ยน = accepted; cast ที่ CD ไม่เปลี่ยน = rejected → ใช้ปรับ delay อัตโนมัติ (adaptive backoff).

5. **Target switching**
   - ประเมินเป้าใหม่ทุก ~100–150ms (ไม่ใช่ทุกเฟรม) และ **ห้ามเปลี่ยนเป้าระหว่าง cast ที่ยังไม่ยืนยันผล**.
   - priority: boss/quest mob > player (ถ้า PvP เปิด) > mob ธรรมดา ตามระยะ; ต้องมี range check จาก `HumanoidRootPart` ถึง `HumanoidRootPart` และ (ถ้าเป็นไปได้) line-of-sight.
   - หลัง kill: clear target ทันที + 1 frame ก่อนเลือกเป้าใหม่ กันการยิงศพ.

6. **Aim: หมุน character root ไม่ใช่กล้อง; ยิงที่ root + lead**
   - ก่อนยิงทุกครั้ง: `root.CFrame = CFrame.lookAt(root.Position, predictedPos)` โดย `predictedPos = targetRoot.Position + targetRoot.AssemblyLinearVelocity * (ping/2 + castDelay)`.
   - ใช้ root ของเป้าเป็นหลัก (pattern ของ auto-farm ทั่วไป) แต่ถ้า protocol ของเกมให้ส่ง part refs ให้ส่ง part ที่เกมใช้จริง (อย่าส่ง root มั่ว) — haxhell ส่ง `RightLowerLeg`, HBE patch ตรวจ part position.
   - อย่า aim จากกล้อง: server ตรวจ facing จาก character (dot product) ไม่ใช่ camera.

7. **Stance toggle**
   - เปลี่ยน stance/ถือ tool เฉพาะตอน "ไม่มี cast ค้าง" และต้องรอ 1–2 frame ให้ replication ไปถึง server ก่อนยิง.
   - ตรวจซ้ำด้วย attr (`isCombat`/`IsSword`/`IsFruit`) หลังสลับ; ถ้าไม่ตรงให้สลับใหม่ 1 ครั้งแล้ว bail (ไม่วน).
   - เหตุผล: `EquipTool` จาก backpack มี delay ~16–20ms และ tool ใหม่อาจยังไม่ถูกนับเป็น tool ที่ใช้ได้ (devforum).

8. **กัน packet หาย / cast เงียบ**
   - หลังยิงทุก cast ตั้ง "confirm window" ~250ms: ถ้า CD/effect ไม่เปลี่ยน → retry 1 ครั้งด้วย delay สั้น ๆ (resend-until-confirmed pattern จาก JJS paste).
   - ห้ามยิงซ้ำเกิน 2 ครั้งต่อ cast; ถ้ายังไม่ผ่านให้ mark channel นั้น fail แล้ว fallback ไป M1.
   - เคารพเพดาน: อย่าเกิน ~10–15 remote/s ต่อ client (ต่ำกว่า 500/s ของ engine มาก) และอย่าให้ชน flood guard ของเกม.
   - ถ้าใช้ `UnreliableRemoteEvent` ในอนาคต: ระวัง payload >1000 bytes ถูก drop เงียบ.

9. **หลีกเลี่ยงสิ่งที่ยังไม่มีหลักฐาน**
   - อย่าทำ hitbox expander (hub เองบอกว่าไม่ work; server-side HBE patch เป็น pattern ที่เกมยอดนิยมใช้).
   - อย่าทำ teleport-hit เป็นค่าเริ่มต้น (circle reach 12 studs + position history กันไว้) — ถ้าจะทำ ให้เป็น option ที่ปิดไว้และเตือนผู้ใช้.
   - อย่าประกาศ "no cooldown": cooldown ฝั่ง client เป็น display เท่านั้น; สิ่งที่ทำได้คือ "ยิงให้ตรงจังหวะ CD พร้อมที่สุด" ไม่ใช่ "ข้าม CD".
   - อย่าอ้างว่ามี validator/seed แบบ Blox Fruits จนกว่าค03จะยืนยัน — ถ้าเจอ ให้ทำเป็น plugin แยกต่อเกม ไม่ฝังใน core.

10. **Telemetry ที่ต้องมีตั้งแต่เวอร์ชันแรก**
    - นับ: cast พยายาม / accepted (CD เปลี่ยน) / rejected / retry / latency ตั้งแต่กดถึง CD เปลี่ยน.
    - ใช้ตัวเลขนี้เลือกค่า spacer ต่อ skill และพิสูจน์ว่า "เร็วขึ้น" จริงก่อนอ้างใน README.
    - เก็บเป็น snapshot ต่อเวอร์ชันเกม (4.9 vs 5.0) เพราะเกมอัปเดตถี่และ CD เปลี่ยนได้.

11. **โครงสร้างที่แนะนำ (สอดคล้อง ค01–ค03)**
    - `CastScheduler` — คิว + timestamp + priority + confirm window.
    - `TargetSelector` — ประเมินเป้าเป็นรอบ + lock ระหว่าง cast.
    - `AimController` — lookAt root + lead + clamp.
    - `StanceController` — ตรวจ/สลับ tool + attr + delay.
    - `ChannelAdapter` — ห่อ `RemoteAsync` ต่อ channel (SwordCast/FruitCast/MeleeCast/Skill/Combat) พร้อม schema จาก ค03; ที่เดียวที่รู้ payload.
    - `CastTelemetry` — accepted/rejected/retry.
    - กฎเหล็ก: adapter เป็นที่เดียวที่ยิง remote; scheduler ไม่รู้จักชื่อ channel ตรง ๆ → เปลี่ยนเกม/เปลี่ยน payload แล้วแก้ที่เดียว.
