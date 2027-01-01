# rotnw-semicolon (v1.2.0)

โปรแกรม mod loader + installer แบบ standalone ของ **rotnw-semicolon** (ไม่ต้องติดตั้ง BetterRTNW ก่อน):

- รวมฟีเจอร์ของ BetterRTNW ไว้ครบทั้ง 22 ฟีเจอร์ (Boss Presets, Apocalypse Auto, Recycle & Dismantle Filters,
  Compact Channel UI, Short Guarantee Text, Endless Tower 1F Button, Compact Legend Cup Button,
  Raid Frame Improvement, Suppress Raid Popup in Combat, Claims Event Widget, Full-Map Chest Markers,
  Guild League Battle Export, Giant Fly Wing Button, Char Sim Export, Combat Log, Extended Options,
  Weight Breakdown, Nameplate Filter, Banquet Frame Switch, HUD Chat Channels, Pet Auto Switch, Tweaks)
- เปิด/ปิดทุกฟีเจอร์ได้ที่ **Settings > Semicolon** ในเกม (log อยู่ที่ `rotnw-semicolon.log`)
- ติดตั้งบนเกมสดได้ทันที สำรอง/คืน loader ต้นฉบับของเกมได้ และยังอัปเกรดจาก loader เดิมของ rotnw-semicolon/BetterRTNW ได้
- build จาก repo นี้ได้เองด้วย `build.cmd` (vendored Lua 5.4.4 + portable Python bootstrap)

ฟีเจอร์เสริมของ rotnw-semicolon:

> เมื่อกด **Apply** ใน **Boss Presets** สำเร็จ ระบบจะรัน **Apocalypse Auto**
> โอน traits ให้อัตโนมัติแบบเงียบ ๆ อยู่เบื้องหลัง โดยไม่ต้องเปิดหน้า
> Apocalypse Absorb ทิ้งไว้
>
> แต่ละ **Boss Preset** ตั้งค่า **Absorb Plan** ได้เองเหมือนหน้า Preset ของ
> **Apocalypse Auto** (ปุ่มขวาล่างหน้า Absorb) เช่น เลือก trait ต่อช่อง gear,
> เรียงลำดับ, `=`, ตัวกรองคุณภาพ และ toggle ต่าง ๆ จากนั้นตอนกด Apply
> ระบบจะใช้แผนนั้นกับ **Sky scheme ปัจจุบัน** โดยไม่เลือกและไม่สลับ scheme
> ถ้าไม่ได้ตั้ง Absorb Plan จะ fallback ไปใช้แผน Apocalypse Auto ของ
> scheme ปัจจุบันเหมือนเดิม

ใช้รายการ trait ที่บันทึกไว้ในแผนของ Apocalypse Auto / Absorb Plan ตามปกติ

## Rune Engine Preset (v0.10.0+)

- ใน **Boss Presets** และ **Hotkey Presets** ทุก preset มีแถว **Rune** (ปุ่ม **Select**)
  ให้เลือก **preset ของ Rune Engine ในเกม** (รายชื่อ preset ที่มีในเกม) หรือเลือก **None**
- กด **Apply** (หรือ Auto switch / hotkey) ระบบจะสลับ Rune Engine ตามลำดับ **หลังสุด**:
  Ammo/Element → Cards → Special Skills → Absorb → Rune
- ถ้าไม่ได้ตั้ง Rune ไว้ จะข้าม (log `BOSS_PRESETS_RUNE skip ... reason=not-set`)
- ถ้า preset ของเกมที่เก็บไว้ไม่มีอยู่แล้ว / ถูกล็อก / สลับไม่สำเร็จ จะ **คง rune เดิม** ไว้
  และเขียน log `BOSS_PRESETS_RUNE skip ... reason=preset-missing|locked|rejected`
- ใช้ระบบ Scheme ของเกม (`Scheme.Type.Talent`) ผ่าน `SchemeController:ChangeScheme`
  แบบเงียบ (ไม่เด้งข้อความแจ้ง) และเคารพ Guild Gate / ช่วงที่ Apply กำลังทำงาน
- สำเร็จจะเห็น log `BOSS_PRESETS_RUNE done key=<key> name=<ชื่อ preset> id=<schemeId>`
- ข้อมูลเก็บในช่อง `r` ของ preset (ชื่อ preset ของเกม) แยกตาม playerId เหมือนเดิม

## Ammo / Element Preset

- ใน **Boss Presets** และ **Hotkey Presets** มีช่อง **Ammo / Element** เป็นไอคอนสี่เหลี่ยมเล็ก ๆ แบบเดียวกับ Special Skills
  - แสดงไอคอนลูกธนู / กระสุน / ไอเทมสลับธาตุของรายการที่เลือกอยู่ (ยังไม่เลือกแสดง `+`)
  - กดไอคอนเพื่อเปิด picker เป็นกริดไอคอนของตัวเลือกตามอาชีพปัจจุบัน + ช่อง **Keep current** และ **None**
  - **None** = สลับเป็นค่า default/base ของอาชีพจาก `JobSpecialSwitchButtonConfig` ช่องที่ 5
    (อาชีพสาย Element = ไม่มีธาตุ, Archer/Gunslinger = ลูกธนู/กระสุนพื้นฐาน) ไม่ต้องมีไอเทมในกระเป๋า
- รายการตัวเลือกมาจาก `JobSpecialSwitchButtonConfig`:
  - Archer (401) และสายต่อยอด → ลูกธนู
  - Gunslinger (801) และสายต่อยอด → กระสุน
  - อาชีพอื่น ๆ / default (101) → ไอเทมสลับธาตุอาวุธ 4 ธาตุ
- ข้อมูลเก็บในช่อง `e` ของ preset (`itemId`; `0` = None; ไม่มีค่า = Keep)
- กด Apply จะสลับรายการนี้ **เป็นขั้นแรกสุด ก่อน Special Skills/Cards/Absorb/Rune** โดยเรียก
  `BagMainController:SetArrowType(itemId)` และรอ event `OnReceiveArrowTypeData`
  (timeout 1.5 วินาที; กรณี None จะ resolve itemId เป็นค่า default ของอาชีพตอน Apply)
- ถ้าไอเทมไม่พอ / มีรายการเดิมอยู่แล้ว / ไม่มีค่า default ของอาชีพ / เกมไม่ตอบรับ
  จะข้ามแบบไม่ทำให้ Apply ล้มทั้งชุด พร้อม log `BOSS_PRESETS_AMMO skip ...`;
  สำเร็จจะเห็น `BOSS_PRESETS_AMMO done key=<key> item=<itemId|none(id)>`

## Pet Auto Switch (v1.2.0+)

- ในหน้า **Pet → ออกรบ** มีสวิตช์ **Auto** อยู่ข้างปุ่ม `?` (แสดงเฉพาะแท็บออกรบ)
  - สวิตช์แบบรางมน + วงกลมขาว: เปิด = รางสีฟ้า/วงกลมขวา, ปิด = รางสีเทา/วงกลมซ้าย
  - กดเพื่อเปิด/ปิด และบันทึกแยกต่อ character ใน `PlayerPrefs` (`BRTNW_PetAutoSwitch_<playerId>`)
- เมื่อเปิด Auto ระบบจะสลับ寵ออกรบตัวปัจจุบันตามลำดับ
  **ตำแหน่งต่อสู้ → สำรอง 1 → สำรอง 2 → สำรอง 3 → วนกลับ**
- หน่วงให้寵แต่ละตัวอยู่ครบ **5 วินาที** ก่อนสลับตัวถัดไป
  - ถ้าครบ 5 วิแล้ว寵ถัดไปยังติดคูลดาวน์ (`GetBattleSummonOffPetData` + `PetGameSettingConfig.PetSwitchTime`) จะรอจนพร้อม
  - ถ้า寵ปัจจุบันตายหรือยังไม่มี寵ออกสนาม จะสลับ/เรียกตัวถัดไปทันที
  - ข้ามช่องว่างและ寵ที่ยังตายอยู่
- ทำงานเฉพาะตอนต่อสู้ ไม่ spectate ไม่ขี่/ปีน และไม่ติดข้อจำกัด PetList ของดันเจี้ยน;
  กันส่ง RPC ซ้ำระหว่างรอ resposta, timeout/backoff, และ resync ถ้าผู้ใช้สลับ寵เอง
- สลับผ่าน `PetMainController:RpcC2BSummonPet(petId)`; ดู log ได้ที่ `PET_AUTO_SWITCH` ใน `rotnw-semicolon.log`

## Boss Presets Auto Switch (v0.9.2+)

ในหน้า **Presets** ของ Boss Presets (ปุ่ม Presets ในป๊อปอัป) มีแถว **Auto switch**
เหนือแถว Absorb สำหรับเปิด/ปิดราย preset:

- **เปิดราย preset:** กดปุ่ม On/Off ในแถว Auto switch ของบอสนั้น (บันทึกใน `preset.auto`)
- **trigger หลังตีโดนครั้งแรก:** ระบบดัก event ดาเมจของเกม (`XHDamageShow.Init`)
  แล้วอ่านเป้าหมายกับ `monsterId` จาก object ของมอน/บอสนั้น การล็อกเป้าหรือเลือกเป้าเฉย ๆ
  จะยังไม่สลับ
- **สลับเต็มชุด:** เมื่อบอสที่ตีตรงกับ preset ที่เปิด Auto switch และยังไม่ได้ใช้ preset นั้นอยู่
  จะสั่ง Apply แทนผู้ใช้ให้อัตโนมัติ: การ์ดในช่อง → Special Skills → Absorb
  (ถ้าไม่ได้ตั้ง Absorb Plan ไว้ ใช้แผน Apocalypse Auto ของ Sky scheme ปัจจุบันเหมือนเดิม)
- **เป้าไม่ตรง / ไม่ได้เปิด auto / เป้าหาย:** คงของเดิมไว้ ไม่ revert
- **สั่งไม่สำเร็จ หรือเกมไม่ยอมให้เปลี่ยนกลางแบทเทิล:** ข้ามเป้านั้นไปเลย ไม่รอ ไม่ลองซ้ำ
  (ดูเหตุผลใน log)
- **ไม่ทำซ้ำ:** เป้าเดิมที่จัดการแล้ว และ preset เดียวกับที่เพิ่งใช้อยู่ จะไม่ Apply/Absorb ซ้ำ
- **ไม่ตัดกลางทาง:** ถ้า Apply หรือ Absorb ยังทำงานอยู่ จะเก็บเฉพาะเป้าล่าสุดไว้ 1 เป้า
  แล้วค่อยเช็กใหม่ตอนว่าง (ถ้าเป้านั้นตาย/หายไปแล้วจะทิ้ง)
- **บอส `monsterId` เดียวกันหลาย content:** เลือก preset ตามลำดับ content ใน catalog
  และ log รายการที่ชนกัน (`candidates=...`) ไว้
- **ผลข้างเคียง:** ถ้าโดนหลายตัวพร้อมกัน (AoE) จะเลือกเป้าที่ lock อยู่ก่อนถ้าตรง ไม่งั้นเอาตัวแรกที่แมต
  และถ้าเป้าเปลี่ยนระหว่าง Absorb จะทำรอบปัจจุบันให้จบก่อนแล้วค่อยสลับไปเป้าใหม่
- ใช้ได้เฉพาะเมื่อฟีเจอร์ `boss_presets` เปิดอยู่ (รวมถึงผ่าน Guild Gate) และไม่ทำงานชนกับ
  Apocalypse Auto หรือช่วงที่ `BattleStarted()` บล็อกอยู่
- ดู log ได้ที่ `rotnw-semicolon.log` โดยค้นคำว่า `BOSS_PRESETS_AUTO`
  (`hook ready`, `hit`, `queued`, `applied`, `failed`, `skip`, `drop`, `probe`)

## Absorb Templates (v0.9.8+)

ในหน้า **Absorb Plan** (ทั้ง Boss Presets และ Hotkey Presets) กดปุ่ม **Templates**:

- **Save current as template** → ตั้งชื่อแล้วบันทึก Absorb Plan ปัจจุบันทั้งชุด
  (trait list, `=`, quality filter, toggles) เก็บได้สูงสุด **10 templates**
- **Use** → เติม template ลง Absorb Plan ปัจจุบันทันที แล้วกด Done เพื่อบันทึก
- **Delete** → ลบ template
- เก็บแยกต่อ playerId ใน `PlayerPrefs` (`BRTNW_AbsorbTemplates_<playerId>`)

## Hotkey Presets (v0.9.7+)

ในหน้าต่าง **Boss Presets** กดปุ่ม **Hotkeys** ที่หัวหน้าต่างเพื่อเปิดหน้า **Hotkey Presets**:

- มี 9 ช่อง ผูกกับ **Ctrl+1 – Ctrl+9**
- ไม่เลือก Content/Boss; แต่ละช่องตั้งค่าได้:
  - **Cards**: เลือกการ์ดเจาะจงรายช่อง gear/hole
  - **Special Skills**: เลือก skill เจาะจงรายช่อง gear
  - **Absorb Plan**: ใช้ planner เดิม (trait list, `=`, quality filter, toggles)
- กด hotkey → Apply ตามลำดับ **Cards → Special Skills → Absorb** บน Sky scheme ปัจจุบัน
- ถ้าการ์ด/skill ที่เลือกไว้ไม่มีแล้ว จะคงของเดิมในช่องนั้น
- ตรวจ Guild Gate / feature enabled / รอ Apply หรือ Absorb เดิม / BattleStarted และข้ามขณะเปิด popup/แชท
- ดู log ได้ที่ `HOTKEY_PRESETS` ใน `rotnw-semicolon.log`

## Boss Presets Special Skills (v0.8.6+)

หน้า Special Skills ใน Boss Presets รองรับ 5 ช่อง gear:

- **Weapon (5), Armor (4), Garment (7), Accessory 1 (9), Accessory 2 (10)**
- แสดงผลเป็นตาราง 2 คอลัมน์ (ไล่แถวอัตโนมัติ) ในป๊อปอัป Boss Preset
- Auto เลือก/โอน Special Skill พร้อมกันทุกช่อง โดยไม่ให้ `StuntGroup` ชนกันข้ามช่อง
  และจะสลับให้เฉพาะเมื่อค่าที่ได้ดีกว่าเดิม
- เลือกเองรายช่องได้ (`{t = skillId}`) และหน้าต่างเลือก skill จะซ่อน group ที่ถูกใช้โดยช่องที่ fix ไว้แล้วทุกช่อง
- ยังใช้เงื่อนไขเดิม: ไอเทมผูก账号, `IsStuntSlotOpen(slot)`, donor ที่โอนได้ฟรี และ `EquipSwapType_Stunt`

## Own Guild Check (v0.8.3+)

ทุกคนที่ใช้โปรแกรมนี้ตรวจ**ชื่อกิลของตัวละครตัวเองจากข้อมูลในเกมจริง**ได้ผ่าน log:

- ระหว่างเกมรัน bridge จะอ่าน `RoleInfoModel.playerData.guildData.guildName`
  (พร้อมชื่อตัวละคร `playerData.name`, `playerId`, `guildUUId`) ทุก 2 วินาที
- จะเขียนบรรทัดนี้ลง `rotnw-semicolon.log` เมื่อโหลดครั้งแรกและเมื่อค่าเปลี่ยน:
  `OWN_GUILD name=<ชื่อกิล> role=<ชื่อตัวละคร> playerId=<id> guildId=<guildUUId>`
- ถ้าไม่มีกิลจะแสดง `name=<none>`; ถ้าออก/สลับตัวละครจะ log ค่าใหม่เมื่อพร้อม
- ดูได้ด้วยการค้นหา `OWN_GUILD` ใน `rotnw-semicolon.log`
- มี API ให้ฟีเจอร์อื่นเรียกใช้: `BRTNW.OwnGuildName()` (คืนชื่อกิล หรือ `nil` ถ้าไม่มีกิล)

## Guild Gate (v0.8.4+)

จำกัดการใช้งานฟีเจอร์ที่ rotnw-semicolon เพิ่ม/แก้ ให้เฉพาะตัวละครที่อยู่กิล `HorizOn`
และตัวละครข้อยกเว้นที่ระบุ `playerId` ไว้:

- ตรวจจาก `RoleInfoModel.playerData.guildData.guildName` แบบตัดช่องว่างหัวท้ายและตรงตัวพิมพ์เล็ก/ใหญ่ (`HorizOn` เท่านั้น)
- ข้อยกเว้น: `playerId = 60016915` ใช้ได้เสมอแม้อยู่กิลอื่นหรือไม่มีกิลเลย (ไม่ต้องเช็คกิล) — ถ้าสลับไปตัวละครอื่นที่ไม่ใช่ `HorizOn` และไม่ใช่ `60016915` จะถูกบล็อกทันที
- ค่าเริ่มต้นคือยังไม่ผ่าน (ซ่อนไว้ก่อน) จนกว่าจะยืนยันชื่อกิลได้; ไม่มีกิล/อ่านไม่ได้/ชื่ออื่นที่ไม่ใช่ข้อยกเว้น = ไม่ผ่าน
- เมื่อไม่ผ่าน: ปิดฟีเจอร์ `boss_presets`, `dismantle_filters`, `auto_target_select` ชั่วคราว (ไม่เขียนทับค่าตั้งเดิมของผู้ใช้), ซ่อนปุ่ม/panel ทั้งหมด, ซ่อนรายการใน Semicolon Settings และกัน `BRTNW.SetEnabled` ไม่ให้เปิดกลับ
- Absorb-after-Boss จะไม่เริ่มทำงานถ้าไม่ผ่าน และหยุดทันทีถ้ากิลเปลี่ยนระหว่างทำงาน
- เช็กซ้ำทุก 2 วินาทีตาม Own Guild Check; เปลี่ยนตัวละคร/ออกหรือเข้ากิลแล้วอัปเดตอัตโนมัติ
- ดูสถานะได้จาก log คำว่า `GUILD_GATE allowed=0|1 guild=<ชื่อกิล> playerId=<id>` (ไม่มีข้อความแจ้งในเกม)

## Unknown Loader Fallback (v0.8.4+, installer)

ถ้า loader ที่ติดตั้งอยู่มี SHA-256 ไม่ตรงกับ base หรือรุ่นเก่าที่รู้จัก:

- ในเมนูจะถามยืนยันก่อน; แบบ CLI ใช้ `--install --allow-unknown`
- ระบบสำรองไฟล์เดิมไว้ที่ `%LOCALAPPDATA%\BRTNW-Absorb-After-Boss\foreign-BRTNW_Main-<SHA256>.bundle`
- Uninstall จะคืน loader ตัวเดิมจาก backup นี้ (ตรวจ SHA-256 ก่อนเขียนทับ) แทนการคืน base เดิม

## Auto Target Select + Priority Target List (v0.5.0+, UI v0.6.0)

เพิ่มฟีเจอร์ **Auto Target Select** เปิด/ปิดได้ใน Semicolon Settings > Features > Tools:

- เฝ้าดูรายการเป้าหมายในเกม (`MainGame/UI/Module/GuildGVG/View/TargetListView`)
  และเลือกเป้าหมายอัตโนมัติ
- **UI จัดการรายชื่อเป้าหมายหลัก (v0.6.0):** เปิดรายการเป้าหมายในเกม → กดไอคอนเฟือง →
  กดปุ่ม **Auto Target List** จะเปิดหน้าต่างในเกมแสดง:
  - **Priority names** รายชื่อเป้าหมายหลักพร้อมลำดับ `#1, #2, ...` และปุ่ม `UP` / `DN` / `X`
    (เลื่อนลำดับขึ้น/ลง และลบชื่อออกจาก list) — ระบบจะเลือกชื่อที่อยู่ **ลำดับน้อยที่สุด**
    ที่ปรากฏในรายการเป้าหมายก่อนเสมอ (บันทึกเป็นรายการคั่นบรรทัดใน `PlayerPrefs`
    คีย์ `BRTNW_AutoTarget_Name`)
  - **Current targets** รายชื่อทั้งหมดที่อยู่ในรายการเป้าหมายปัจจุบัน กดที่ชื่อเพื่อเพิ่มเข้า
    Priority names (ชื่อที่เพิ่มแล้วจะแสดง `[added]`)
  - ทั้งสองคอลัมน์เลื่อนแยกอิสระด้วยล้อเมาส์หรือลากเลื่อน และแสดงรายการครบทุกแถว
  - ถ้าไม่มีชื่อใน Priority names ที่อยู่ในรายการ จะ fallback ไปเลือกเป้าหมายแรกตามลำดับของเกม
- Priority names ชนะเสมอ: ถ้ามีชื่อใน Priority names ปรากฏในรายการเป้าหมาย ระบบจะสลับไป
  โจมตีเป้าหมายนั้นทันที (ลำดับน้อยสุดก่อน) แม้ผู้เล่นจะกดเลือกเป้าหมายอื่นเองอยู่ก่อนแล้ว
  หรือเป้าหมายนั้นเพิ่งเข้ามาในรายการภายหลัง
- manual hold มีผลเฉพาะเมื่อไม่มีชื่อใน Priority names อยู่ในรายการ: ถ้าผู้เล่นแตะเลือก
  เป้าหมายอื่นเอง ระบบจะยึดเป้าหมายนั้นไว้ตราบใดที่ยังอยู่ในรายการ แล้วค่อยกลับไปใช้
  Priority names อัตโนมัติเมื่อมี priority target เข้ามาหรือเป้าหมายนั้นหลุดจากรายการ
- รีเฟรชรายการในเบื้องหลังทุก 1 วินาทีแม้แผงรายการเป้าหมายจะถูกพับอยู่
- เรียก API เดียวกับปุ่มเลือกเป้าหมายในรายการ (`XHSGObjectBridge.SetSkillTargetId`
  + event `k_HeroSelectTarget` + `OperateModel:SetCurLockTarget`) และรองรับรุ่นเก่าที่ใช้
  `ObjectManager.m_Hero.m_XHSkillComponent:SetSkillTargetID`
- ข้ามเมื่อเกมอยู่ในเงื่อนไขเดียวกับปุ่มเลือกในรายการ (team follow / dungeon automation)
- ดู log ได้ที่ `rotnw-semicolon.log` โดยค้นคำว่า `TARGET_AUTO_SELECT`
  (มี `priority add/remove/move`, `manual hold`, `selected ... order=...`)

## สิ่งที่ต้องรู้ก่อนใช้

- ในหน้าต่าง **Presets** ด้านบน ถัดจากแถว Content/Boss จะมีแถว **Absorb**
  แสดงสถานะย่อและปุ่ม **Configure**
- กด **Configure** เพื่อเปิดหน้า **Absorb Plan** ของ Boss Preset นั้น:
  - เลือกช่อง gear: `4, 5, 6, 6a, 7, 8, 9, 10`
    (ลำดับปุ่มในหน้า Absorb Plan เป็น `5, 6, 6a, 4, 7, 8, 9, 10` โดยย้าย Armor ไปอยู่หลัง Off-Hand แล้ว)
  - เพิ่ม (`+ Add`), ลบ (`X`), เลื่อนลำดับ (`^` / `v`), ผูก `=`, Clear
  - ตัวกรองคุณภาพ Starcore traits
  - toggle: `Quality before rank`, `Swap unwanted regardless of quality`,
    `Prefer Stellar Power`
  - กด `Done` เพื่อบันทึก, กด `X` / คลิกนอกหน้าต่างเพื่อยกเลิกการแก้ไข
  - หน้า Absorb Plan ใช้ธีม **Dracula** (พื้นเข้ม `#282A36`, แถบ `#44475A`, ตัวอักษร `#F8F8F2`, accent ม่วง/ชมพู/เขียว/ฟ้า) และปุ่ม Configure ในแถว Absorb ใช้สีม่วง Dracula
  - หน้า `+ Add` แสดง trait เป็นตารางปุ่ม 4 คอลัมน์ในแต่ละหมวด พร้อมหัวข้อหมวดคั่น และเพิ่มความสูงปุ่ม/label เป็น 72 px เพื่อให้อ่านชื่อ trait เต็มได้ทั้งหมด (หากมีหลายหมวดสามารถเลื่อนดูได้)
- บันทึกแยกตาม boss key ใน `preset.a` ของ Boss Preset นั้น
- ตอนกด **Apply** ระบบใช้ **Sky scheme ปัจจุบัน** เท่านั้น
  - ไม่มีการเลือก scheme, ไม่เรียก `SchemeController:CheckAllCondition`
    และไม่สลับ scheme
  - ถ้ามี Absorb Plan ที่มี trait อย่างน้อยหนึ่งช่อง จะใช้รายการ trait และ
    settings (คุณภาพ/toggle) จาก Absorb Plan ของ Boss Preset นั้น
    ช่องที่ไม่ได้ตั้งรายการ trait ไว้จะถูกข้าม ไม่ไปดึงแผน global มาแทน
  - ถ้าไม่ได้ตั้ง Absorb Plan (หรือแผนว่าง) จะ fallback ไปใช้แผนของ
    Apocalypse Auto กับ scheme ปัจจุบัน ณ ตอนกด Apply (อ่านจาก
    `SkyStarModel.currentEditSlotId` และ `caseID` ของช่องนั้น ถ้าไม่พบจะใช้
    scheme ของช่องอุปกรณ์ที่ใช้งานอยู่)
  - ค่า `preset.a` แบบตัวเลขจาก v0.3.0 จะถูกมองข้ามและถือว่ายังไม่ได้ตั้งค่า
- **ไม่ต้องเปิดหน้า Apocalypse Absorb ค้างไว้** และไม่ต้องเปิดหน้านั้นก่อนกด Apply
  ตัว bridge จะ `require` โมดูล `SkyStarHelper`, `SkyStarModel`,
  `SkyStarController`, `BagMainModel` ผ่าน loader hook ให้เองถ้ายังไม่ถูกโหลด
- **Weapon (5) กับ Off-Hand (6/6a) ใช้ pool Starcore เดียวกัน:** ระบบจะเรียงชิ้นที่มีคุณภาพสีสูงกว่า
  (แดง > ส้ม > ม่วง > ฟ้า > เขียว) ให้ทำก่อน เพื่อให้อาวุธสีแดงได้ trait ที่ดีที่สุดก่อน
  ถ้าไม่มีสีแดงจะไล่ตามสีถัดไป และถ้าสีเท่ากันจะคงลำดับเดิมของเกม
  (ดู log `BOSS_PRESETS_ABSORB weapon priority order=... quality5=... quality6=...`)
- ต้องเปิดฟีเจอร์ **`apocalypse_auto_transfer`** ไว้ใน Settings > Semicolon
- ไม่มีการถามยืนยันทีละรายการ และไม่เปลี่ยนโหมดโจมตี `6` / `6a`
  (ใช้โหมดปัจจุบันเท่านั้น ไม่เรียก `ReqUseAtkSkyStar`)
- เริ่มทำงานประมาณ 800 ms หลัง `BossPresets.Apply` สำเร็จ (เผื่อเวลาให้ Special Skills swap และโมเดลเกมนิ่งก่อน โดยเฉพาะ Armor slot 4)
- จำกัด 8 ครั้งต่อช่องต่อรอบ (ค่าเดียวกับ Apocalypse Auto) และ timeout 10 วินาทีต่อช่อง
- ถ้า Apocalypse Auto กำลังทำงานอยู่ หรือมีรอบโอนค้างอยู่ ระบบจะข้ามเพื่อไม่ให้ชนกัน
- ระหว่างรอผลจากเซิร์ฟเวอร์จะ poll `BagMainModel:GetSlotItem(slotId):GetSkyStarInfo().entryAttrs`
  ทุก 200 ms และยืนยันว่า trait ตรงกับแผนก่อนไปช่อง/ครั้งถัดไป
- หลังจบทุกช่องจะรอ 400 ms แล้วตรวจซ้ำ (`final audit`) ว่าไม่มี move ค้างจริง
  โดย log `BOSS_PRESETS_ABSORB verify slot=<id> ok=1|0 key=<slotKey> keys=<trait ที่อยู่จริง> missing=<trait ที่ตั้งไว้แต่ยังไม่ติด>`
  และสรุปท้าย `done ... verify=ok` หรือ `verify=mismatch slots=...`; ถ้ายังมี move ค้างและไม่มี move ที่ fail จะลองรอบใหม่ให้ 1 ครั้ง
- ดู log ได้ที่ `rotnw-semicolon.log` โดยค้นคำว่า `BOSS_PRESETS_ABSORB`

## การติดตั้งสำหรับผู้ใช้ทั่วไป (Standalone)

ไม่ต้องมี Python ในเครื่อง ใช้โฟลเดอร์:

```text
D:\rotnw-semicolon\
```

เปิดใช้งานโดยดับเบิลคลิก `rotnw-semicolon.cmd` แล้วเลือกเมนูด้วยปุ่ม `↑/↓` และ `Enter`
(`Esc` เพื่อออก, กดตัวเลข 1-5 เพื่อเลือกรายการ หรือ 0 เพื่อเลือก Exit แล้วกด Enter):

1. ติดตั้ง / อัปเกรดเป็นรุ่นนี้
2. ตรวจสอบ / อัปเดตออนไลน์จาก GitHub
3. ถอนการติดตั้ง (คืน loader เดิม: loader ต้นฉบับเกม หรือ loader ของ BetterRTNW ถ้ามีอยู่ก่อนติดตั้ง)
4. เปลี่ยนโฟลเดอร์เกม
5. ตรวจสอบสถานะและ SHA-256 แบบละเอียด
6. Exit

หน้าจอเมนูมีกล่อง Status ด้านบนแบบ BetterRTNW แสดงสถานะ loader, โฟลเดอร์เกม และไฟล์สำรอง
ถ้ารันแบบไม่มี console โต้ตอบ (เช่น pipe ผ่านสคริปต์) จะใช้เมนูพิมพ์ตัวเลข `1-5, 0` แบบเดิม

รายละเอียดทั้งหมดอยู่ใน `อ่านก่อนใช้.txt` ในโฟลเดอร์ standalone

### ไฟล์ในชุด standalone

- `rotnw-semicolon.exe` - โปรแกรมติดตั้ง/ถอน/ตรวจสอบ (PyInstaller onefile)
- `rotnw-semicolon.cmd` - เปิดเมนู
- `Update.cmd` - ตรวจสอบและอัปเดตออนไลน์จาก GitHub
- `version.json` - manifest เวอร์ชันและ SHA-256 ของ exe สำหรับระบบอัปเดต
- `อ่านก่อนใช้.txt` - คู่มือภาษาไทย
- `SHA256SUMS.txt` - SHA-256 ของไฟล์ทั้งหมดในชุด

### การอัปเดตออนไลน์ (GitHub)

แหล่งอัปเดต: `https://github.com/qwertyton/rotnw-semicolon`

- รายการ `Check / install online update from GitHub` (หรือเมนู `2`) ใน `rotnw-semicolon.cmd` หรือ `Update.cmd` จะเรียก
  `rotnw-semicolon.exe --update` เพื่อตรวจ `releases/latest` ผ่าน GitHub API
- ถ้ามีเวอร์ชันใหม่ จะดาวน์โหลด `rotnw-semicolon.exe` จาก Release
  ตรวจ SHA-256 จาก `version.json` / Release asset digest / `SHA256SUMS.txt`
  ก่อนเขียนทับโปรแกรมเดิม แล้วเปิดโปรแกรมเวอร์ชันใหม่ให้อัตโนมัติ
- หลังเปิดเวอร์ชันใหม่ ให้เลือกเมนู `1` เพื่ออัปเดต loader ของเกมให้ตรงกับรุ่นนั้น
- ตรวจอย่างเดียว: `rotnw-semicolon.exe --check-update`
- อัปเดตแบบไม่ถามยืนยัน: `rotnw-semicolon.exe --update --yes`
- หากไม่มีอินเทอร์เน็ต ยังดาวน์โหลดโฟลเดอร์รุ่นใหม่มาแล้วเลือกเมนู `1` แบบ offline ได้เหมือนเดิม

การเผยแพร่ Release (สำหรับผู้ดูแล repo):
1. สร้าง public repository `qwertyton/rotnw-semicolon`
2. สร้าง Release tag เช่น `v0.4.6` และอัปโหลดไฟล์ `rotnw-semicolon.exe`
   กับ `version.json` จากโฟลเดอร์ `D:\rotnw-semicolon\`
3. Release ล่าสุดต้องมีไฟล์ทั้งสองแนบอยู่ โปรแกรมจึงจะตรวจและอัปเดตได้

### ความปลอดภัยของตัวติดตั้ง

- ตรวจ SHA-256 ของ `BRTNW_Main.bundle` ที่ฝังในโปรแกรมเทียบกับ `patch.json`
  ทุกครั้งก่อนติดตั้ง
- ตรวจ SHA-256 ของ loader เดิมก่อนเขียนทับ ถ้าเป็น loader ต้นฉบับเกม (`C6D06F8E...`),
  loader ของ BetterRTNW รุ่นเดิม หรือ loader ของ rotnw-semicolon รุ่นเก่าที่รู้จักจะติดตั้งได้;
  ถ้าเป็น hash ที่ไม่รู้จักจะไม่แตะไฟล์
- เก็บ loader เดิมไว้ที่:
  `%LOCALAPPDATA%\BRTNW-Absorb-After-Boss\base-BRTNW_Main.bundle`
  (ยังใช้โฟลเดอร์ state/backup ชื่อเดิมเพื่อให้อัปเกรดจากรุ่นก่อนหน้าได้ต่อเนื่อง)
- state อยู่ที่ `%LOCALAPPDATA%\BRTNW-Absorb-After-Boss\state.json`
- ตรวจอัตโนมัติทั้งเส้นทาง `v6` และ `v7` ใต้โฟลเดอร์เกม
  (`%APPDATA%\gnjoy\roworldsea` เป็นค่าเริ่มต้น)
- ปฏิเสธการติดตั้ง/ถอนถ้า `game.exe` / ตัวเกมยังเปิดอยู่
- เขียนไฟล์แบบ atomic (`temp` + `os.replace`) และตรวจ SHA-256 หลังเขียน
  ถ้าไม่ตรงจะคืนค่าจาก backup
- ตรวจ SHA-256 ของ `rotnw-semicolon.exe` ที่ดาวน์โหลดจาก GitHub Release
  เทียบกับ `version.json` / Release digest / `SHA256SUMS.txt` ก่อนเขียนทับโปรแกรม
- โปรแกรมเชื่อมต่ออินเทอร์เน็ตเฉพาะการตรวจสอบ/ดาวน์โหลดอัปเดตจาก GitHub เท่านั้น ไม่ส่งข้อมูลผู้ใช้

### การอัปเกรดจากรุ่นเก่า

รองรับการอัปเกรดจาก loader ที่แพตช์ไว้ก่อนหน้า (v1, pre-release v2, v0.2.0 ถึง v0.7.1)
โดยตรวจไฟล์สำรอง loader เดิมที่ถูกต้องจาก:

- `%LOCALAPPDATA%\BRTNW-Absorb-After-Boss\base-BRTNW_Main.bundle`
- `%LOCALAPPDATA%\BetterRTNW\absorb-after-boss-preset\base-BRTNW_Main.bundle`

ถ้าไม่พบไฟล์สำรองที่ถูกต้อง โปรแกรมจะไม่เขียนทับ loader เก่าและแนะนำให้ถอนรุ่นเก่าก่อน

## วิธีทดสอบในเกม

1. ปิดเกมให้สนิทแล้วเปิดใหม่ (ถ้าเพิ่งติดตั้ง/อัปเดต)
2. ยังไม่ต้องเปิดหน้า Apocalypse Absorb
3. เข้า Boss Presets เปิด Boss Preset ที่ต้องการ จะเห็นแถว **Absorb**
   กด **Configure** แล้วตั้ง trait ต่อช่อง gear และตัวเลือกที่ต้องการ จากนั้นกด **Done**
   (หรือเว้นว่างไว้เพื่อใช้แผน Apocalypse Auto ของ scheme ปัจจุบัน)
4. กด **Apply**
5. ดู log ที่:
   `%USERPROFILE%\AppData\LocalLow\roworldsea_aos\GRAVITY\rotnw-semicolon.log`
   ควรเห็น:

```text
BOSS_PRESETS_ABSORB start scheme=100 configured=1
BOSS_PRESETS_ABSORB done scheme=100 moves=<n>
```

กรณีใช้แผน global ของ Apocalypse Auto (ไม่ได้ตั้ง Absorb Plan) จะเห็น `configured=0`
ส่วนกรณีข้าม/ผิดพลาดจะเห็นข้อความเช่น

```text
BOSS_PRESETS_ABSORB skipped: no plan for scheme ...
BOSS_PRESETS_ABSORB skipped: Apocalypse Auto is running
BOSS_PRESETS_ABSORB timeout scheme=... sent=1 slot=...
BOSS_PRESETS_ABSORB rpc failed ...
```

### ผลทดสอบล่าสุด

- 2026-12-19: build v0.2.0 (`1957D3E6...`) ทดสอบโอน traits ในเกมจริงผ่าน
  (log `start scheme=701`, `done scheme=701 moves=1`)
- 2026-12-19: build v0.3.0 (`553E5C3C...`) เพิ่ม Absorb Scheme ต่อ Boss Preset
  (ต่อมาเปลี่ยนแนวทางเป็น Absorb Plan ใน v0.4.0)
- 2026-12-19: build v0.4.0 (`8488FBB6...`) เปลี่ยน Absorb เป็น Absorb Plan
  แบบ Apocalypse Auto ต่อ Boss Preset และใช้กับ scheme ปัจจุบันเท่านั้น
  ผ่านการทดสอบ offline: `test_bridge.py` (19 scenarios), `test_boss_presets.py`,
  `verify_bundle.py`, `test_runtime_wrapper.py` และ tolua.dll load/execute
  ของ compiled Boss Presets feature
- 2026-12-19: build v0.4.1 (`72923D52...`) เปลี่ยนธีมหน้า Absorb Plan และปุ่ม
  Configure เป็นธีม Dracula พร้อมทดสอบ offline ชุดเดิมผ่านทั้งหมด
- 2026-12-19: build v0.4.2 (`8C5E7070...`) ปรับหน้า `+ Add` เป็นตารางปุ่มสั้น ๆ
  ในบล็อกเดียว ใช้ชื่อย่อเพื่อลดการเลื่อนลง พร้อมทดสอบ offline ผ่านทั้งหมด
- 2026-12-19: build v0.4.3 (`0D341895...`) เพิ่มหัวข้อหมวดคั่นในหน้า `+ Add`
  กลับมาแสดงชื่อ trait เต็ม และเพิ่มความสูงปุ่ม/label เป็น 72 px ให้อ่านข้อความได้ครบ
- 2026-12-19: build v0.4.4 (`5F796158...`) ย้ายปุ่ม Armor ไปอยู่หลัง Off-Hand
  ในหน้า Absorb Plan (ลำดับปุ่ม `5, 6, 6a, 4, 7, 8, 9, 10`)
- 2026-12-19: build v0.4.5 เปลี่ยนชื่อโปรแกรม standalone เป็น **rotnw-semicolon**
  (`rotnw-semicolon.exe` / `rotnw-semicolon.cmd`) โดยยังใช้ state/backup เดิมเพื่ออัปเกรดต่อเนื่องได้
- 2026-12-19: build v0.4.6 เพิ่มระบบอัปเดตออนไลน์ผ่าน GitHub
  `https://github.com/qwertyton/rotnw-semicolon` พร้อม `version.json` และตรวจ SHA-256
- 2026-12-20: build v0.4.7 เปลี่ยนข้อความเมนูและข้อความในโปรแกรม standalone เป็นภาษาอังกฤษทั้งหมด
- 2027-01-02: build v1.2.0 เพิ่ม **Pet Auto Switch** (สวิตช์ Auto ข้างปุ่ม `?` ในหน้า Pet → ออกรบ,
  สลับ寵ออกรบตามลำดับตำแหน่งต่อสู้ → สำรอง 1-3 วนกลับ, หน่วงตัวละ 5 วินาที,
  เคารพคูลดาวน์/寵ตาย/ช่องว่าง, จำสถานะแยกต่อ character) และอัปเดต **Ammo / Element Preset**
  ให้เลือก **None** (ค่า default ของอาชีพ) ได้ พร้อมสลับ Ammo/Element เป็นขั้นแรกก่อน Special Skills/Cards/Absorb/Rune
- 2027-01-01: build v1.1.0 เพิ่ม **Ammo / Element Preset** ใน Boss Presets และ Hotkey Presets
  เป็นไทล์ไอคอนสี่เหลี่ยมแบบ Special Skills (ลูกธนู/กระสุน/ไอเทมสลับธาตุตามอาชีพ)
  กดเปิด picker กริดไอคอน + Keep current/None, Apply เป็นขั้นแรกก่อน Special Skills/Absorb
  (`BagMainController:SetArrowType` + `OnReceiveArrowTypeData`); ปรับเมนู standalone
  เป็นกล่อง Status แบบ BetterRTNW เลือกด้วยปุ่มลูกศร + Enter และเพิ่ม Exit
- 2026-12-31: build v1.0.0 เปลี่ยนเป็น standalone loader ของ rotnw-semicolon ไม่ต้องพึ่ง BetterRTNW,
  รวมฟีเจอร์ BetterRTNW ครบ 21 ฟีเจอร์, ติดตั้งบนเกมสดได้ทันที, Settings tab ชื่อ Semicolon,
  log `rotnw-semicolon.log`, build ได้เองด้วย `build.cmd` (vendored Lua 5.4.4 + portable Python)
- 2026-12-31: build v0.10.1 แก้ Rune Engine Preset ให้รองรับ object แบบ `userdata` ของเกม
  (รายชื่อ preset ขึ้นครบและสลับ Rune ได้) และรองรับแพตช์เกม 2026-12-31 ที่เปลี่ยน loader bundle
  เป็น `Remote\d6\e1889e...9efc....bundle` โดยคงไฟล์แพตช์เกมใหม่ไว้ครบ
- 2026-12-30: build v0.10.0 เพิ่ม **Rune Engine Preset** ใน Boss Presets และ Hotkey Presets:
  แต่ละ preset เลือก preset ของ Rune Engine ในเกมได้ (แถว Rune → Select) ตอน Apply
  จะสลับ Rune เป็น **ขั้นตอนสุดท้ายหลัง Absorb** (Cards → Special Skills → Absorb → Rune),
  Auto switch/hotkey ก็สลับให้ด้วย; ถ้าไม่ได้ตั้ง/ preset หาย/ถูกล็อก/สลับไม่สำเร็จจะคง rune เดิม
  พร้อม log `BOSS_PRESETS_RUNE`
- 2026-12-30: build v0.9.9 ลบปุ่ม Copy ออกจากหน้า Absorb Templates
- 2026-12-30: build v0.9.8 เพิ่ม **Absorb Templates** ในหน้า Absorb Plan:
  บันทึก config ปัจจุบันเป็น template ตั้งชื่อเองได้ สูงสุด 10 รายการ, กด Use เพื่อเติม
  Absorb Plan ทั้งชุดทันที, Delete; ใช้ร่วมได้ทั้ง
  Boss Presets และ Hotkey Presets และเก็บแยกต่อ playerId
- 2026-12-30: build v0.9.7 เพิ่ม **Hotkey Presets** (`Ctrl+1` – `Ctrl+9`):
  หน้า UI แยกต่างหากไม่เลือก Content/Boss ตั้งค่า Cards (เลือกการ์ดเจาะจงรายช่อง),
  Special Skills (เลือก skill เจาะจงรายช่อง) และ Absorb Plan ต่อปุ่ม; กดปุ่มลัดแล้ว
  Apply ครบ Cards → Special Skills → Absorb บน Sky scheme ปัจจุบัน พร้อม guard
  guild gate / battle / busy / popup / chat และ log `HOTKEY_PRESETS`
- 2026-12-30: build v0.9.6 แก้ Absorb อนูบิส (`cz:8000301`) ไม่ตรง config:
  คืน `seasonStat` ใน `fixedOrder` ให้ trait พิเศษ seasonal (เช่น `a184`/`a185`) และ skill
  ถูกเลือกก่อนตามลำดับในแผนเหมือนเดิม ไม่ให้หลุดไปแพ้กลุ่ม `=`;
  เพิ่ม regression test ใน `tools\test_apocalypse_auto.py`
- 2026-12-30: build v0.9.5 ปรับ logic เลือก trait ของ Absorb ให้ตรงตามชนิดที่แผนกำหนด:
  ต่อ key เลือกตามคุณภาพสี แดง > ส้ม > ม่วง > ฟ้า > เขียว แล้วค่าพลังสูงสุดในสีนั้น,
  ไม่ให้ Stellar/season/`strength()` แซงลำดับคุณภาพหรือเปลี่ยนชนิด trait, ถ้าไม่มีتی trait
  ที่ต้องการในคุณภาพที่เปิดใช้จะคง trait เดิม, รองรับ `=` แบบกลุ่มตัวเลือก และ pool ร่วม
  ระหว่างอาวุธโดยเลือกจาก roll ที่เหลือตามลำดับเดิม; เพิ่มเทสต์ `tools\test_apocalypse_auto.py`
- 2026-12-30: build v0.9.4 แก้ Absorb ไม่ยอมโอน trait สีส้มเมื่อไม่มีสีแดงใน Starcore:
  trait สีส้มที่อยู่ในแผนจะไม่ถูกบล็อกเพราะการป้องกัน Stellar Power อีกต่อไป
  (แม้ช่องมี trait แดงครบและแผนมี special attr ที่นับ Stellar อยู่) โดยแพตช์ proto 40
  `apocalypse_auto_transfer` จาก `src\apocalypse_auto.lua` พร้อมเทสต์ `tools\test_apocalypse_auto.py`
- 2026-12-29: build v0.9.3 แก้ Auto switch ไม่ทำงานในเกมจริง: เปลี่ยนจาก `F:After(XHDamageShow, "Init")`
  ที่ล้มเหลวเพราะ loader ไม่มี fingerprint `XHDamageShow|Init` เป็นการ wrap `Display.Init` ตรง ๆ
  (คงผลลัพธ์เดิมทุกค่าและกัน error ใน callback ไม่ให้กระทบเกม) พร้อมอัปเดตเทสต์ให้จำลอง error fingerprint
- 2026-12-29: build v0.9.2 เพิ่ม **Boss Presets Auto Switch** ต่อ preset:
  หลังตีโดนบอสครั้งแรกจะ Apply การ์ด + Special Skills + Absorb ให้อัตโนมัติ,
  เป้าที่ไม่ตรงคงของเดิม, สั่งไม่สำเร็จ/เกมไม่ให้สลับกลางแบทเทิลจะข้ามไปเลย,
  เก็บเป้าล่าสุดไว้ 1 เป้าตอน Apply/Absorb ยังทำงานอยู่ และไม่ทำซ้ำกับเป้าเดิม;
  เพิ่ม `boss.AbsorbBusy()` ใน bridge และเทสต์ `tools\test_boss_target_auto.py`
  (12 scenarios) พร้อมรองรับอัปเกรดจาก loader v0.9.1 (`680CBF5C...`);
  Guild Gate เพิ่มข้อยกเว้น `playerId 60016915` (ใช้ได้แม้ไม่มีกิล) และ log `GUILD_GATE` แสดง `playerId`
- 2026-12-25: build v0.9.1 รองรับ BetterRTNW v0.1.7 ที่แพตช์ `BRTNW_Main` ใหม่
  (base hash `BDB28B7CFC95CC3029759C346000F9A8E36A8D6EE1283AB973594FB8B46B81A5`):
  build patch บน loader รุ่นใหม่แทน loader เดิม, ค้นหา proto index ของ Boss Presets / Dismantle Filters
  ตาม marker อัตโนมัติ (39/41 แทน 40/42), ปรับ TextAsset alignment ของ loader ใหม่,
  installer ยอมรับ base ทั้งรุ่นใหม่และรุ่นเดิม (`BB6573D4...`) รวมถึง loader v0.9.0 (`33089892...`)
  และรองรับอัปเกรดจาก loader v0.8.9 (`0371E876...`)
- 2026-12-25: build v0.9.0 ปรับ Absorb หลัง Apply ให้เสถียรขึ้น:
  หน่วง 800 ms ก่อนเริ่ม Absorb (ให้ Special Skills swap/โมเดลนิ่ง), ตรวจ `level` ตอนยืนยันผล move,
  เพิ่ม final audit หลังจบทุกช่องพร้อม log `BOSS_PRESETS_ABSORB verify slot=... ok=1|0 key=... keys=... missing=...`
  และสรุป `verify=ok` / `verify=mismatch slots=...` (ลองซ้ำ 1 รอบถ้ามี move ค้าง),
  เรียง Weapon (5) กับ Off-Hand (6/6a) ให้อาวุธสีคุณภาพสูงกว่า (แดง > ส้ม > ม่วง > ฟ้า > เขียว) ทำก่อน
  พร้อม log `weapon priority order=... quality5=... quality6=...` และรองรับอัปเกรดจาก loader v0.8.9 เดิม (`0371E876...`)
- 2026-12-23: build v0.8.9 ลบฟีเจอร์ Top 2 ออกจาก Dismantle Filters ทั้งหมด
- 2026-12-22: build v0.8.6 ขยาย Special Skills ใน Boss Presets เป็น 5 ช่อง (Weapon, Armor, Garment, Accessory 1, Accessory 2),
  ปรับ Auto planner ให้เลือกพร้อมกันทุกช่องโดยไม่ให้ StuntGroup ชนกัน, แก้ตัวกรอง group ในหน้าต่างเลือก skill ให้ครบทุกช่องที่ fix ไว้
- 2026-12-22: build v0.8.5 แก้ Guild Gate ไม่ตามตัวละครใหม่หลัง logout/สลับตัวละคร: ผูก poll/restart timer กับ Main HUD `OnInit`
  ของแต่ละ scene, refresh gate ตอนเปิด/รีเฟรช Auto Target และเพิ่ม legacy hash v0.8.3 (`F7C8DC16...`) กับ v0.8.4 (`C96D8B05...`) ให้อัปเกรดได้
- 2026-12-22: build v0.8.4 เพิ่ม Guild Gate (ใช้ได้เฉพาะตัวละครในกิล `HorizOn`, ซ่อน UI เงียบ ๆ ถ้าไม่ผ่าน)
  และ Unknown Loader Fallback (`--allow-unknown` + สำรอง/คืน loader ต่างถิ่น); อัปเดตจาก loader v0.8.3 (`F7C8DC16...`)
- 2026-12-22: build v0.8.3 เพิ่ม Own Guild Check: อ่านชื่อกิลของตัวละครตัวเองจาก `RoleInfoModel.playerData.guildData.guildName`
  ในเกมจริงแล้วเขียน log `OWN_GUILD name=... role=... playerId=... guildId=...` เมื่อโหลดและเมื่อเปลี่ยน
  พร้อม API `BRTNW.OwnGuildName()` และรองรับอัปเกรดจาก loader v0.8.2 (`9C658D9C...`)
- 2026-12-20: build v0.7.2 แก้ Auto Target List เลื่อนรายการไม่ได้:
  แยก Priority names และ Current targets เป็น ScrollRect อิสระต่อกัน รองรับล้อเมาส์และลากเลื่อน,
  แสดงครบทุกแถว (ไม่มี `+N more`), คงตำแหน่ง scroll ตอน refresh และรีเซ็ตเมื่อเปิดแผง
  พร้อมรองรับอัปเกรดจาก loader v0.7.1 เดิม (`5296D8F3...`)
- 2026-12-20: build v0.7.1 แก้ Absorb หลัง Apply ไม่เปลี่ยน/เปลี่ยนไม่ครบ:
  Apply ใหม่ระหว่าง absorb ทำงานจะแทนรอบเดิม, slot ที่ไม่ได้ตั้ง Absorb Plan ใช้ global plan ต่อ,
  key 6/6a ใช้รายการร่วมกัน, timeout/error ต่อ move มี retry แล้วข้าม slot แทนการ abort ทั้งงาน,
  ตรวจผล transfer ยืดหยุ่นขึ้น, `sendRemove` รอ event อัปเดตโมเดล, เพิ่ม log สาเหตุที่ข้ามแต่ละ slot
  และรองรับอัปเกรดจาก loader v0.7.0 เดิม (`5B579D28...`)
- 2026-12-20: build v0.7.0 แก้ Auto Target Select สลับไปเป้าหมาย priority แล้วเด้งกลับเป้าหมายเดิม:
  เรียก `OperateModel:SetCurLockTarget(id)` ควบคู่กับ `SetSkillTargetId` + `k_HeroSelectTarget`
  เพื่อล็อกเป้าหมายให้ค้างอยู่ที่ priority name (log เตือน `SetCurLockTarget missing/error` ถ้า API ไม่พร้อม)
- 2026-12-20: build v0.6.9 แก้ Auto Target Select ไม่ยอมสลับไปโจมตี Priority names
  ขณะที่กำลัง fix เป้าหมายอื่นอยู่ (manual hold เคยชนะ priority): ตอนนี้ Priority names
  ชนะ manual hold เสมอเมื่อชื่อนั้นอยู่ในรายการ รวมถึงตอนที่ priority target เพิ่งเข้ามาใหม่
  และเพิ่มเทสต์ `tools\test_target_auto.py` เป็น 13 scenarios
- 2026-12-20: build v0.6.8 ปุ่ม Auto Target List เป็นลูกของ settingObj (แสดงเฉพาะตอนกดเฟือง)
  วางไว้มุมขวาบนของกล่องตัวกรองสีขาว (anchor 1,1 pivot 0,1 offset 10,-8) พื้นหลังสีฟ้า ตัวหนังสือขาว
- 2026-12-20: build v0.6.7 ย้ายปุ่ม Auto Target List ไปอยู่ข้างปุ่มเฟือง (settingBtn)
  ในแถวหัวรายการเป้าหมาย และเปลี่ยนพื้นหลังปุ่มเป็นสีฟ้า (0.35/0.64/0.96)
- 2026-12-20: build v0.6.6 เพิ่มพื้นหลังเทาโปร่งแสง (สี 0.17/0.18/0.22 alpha 0.92)
  ให้หน้าต่าง Auto Target List โดยคงตัวหนังสือสีขาวและเลย์เอาต์เดิม
- 2026-12-20: build v0.6.5 เปลี่ยน UI Auto Target List เป็นตัวหนังสือสีขาวล้วน
  ไม่มีพื้นหลัง/กรอบ/แถบสี (ปุ่มเป็น hit box โปร่งใส) แสดงเป็น 2 คอลัมน์ Priority names | Current targets
  เลิกใช้ ScrollRect และเพิ่ม log `panel error` ถ้า redraw ผิดพลาด
- 2026-12-20: build v0.6.4 แก้หน้าต่าง Auto Target List ถูก UI เกมบัง/แสดงทับ:
  attach modal ไว้ใต้ RectTransform root สูงสุด (Canvas root) แทน parent ที่ต่ำกว่า
  และตั้งเป็น last sibling ทุกครั้งที่เปิด
- 2026-12-20: build v0.6.3 แก้ตัวหนังสือ UI ไม่แสดง: ใช้ kit/font ของ Boss Presets HUD โดยตรง
  (`h.kit.layer`) เป็นหลัก และ fallback ใช้ makeKit เดิม พร้อม log `fontSource=bosspresetskit`
- 2026-12-20: build v0.6.2 แก้ตัวหนังสือ UI ไม่แสดง: ใช้ font/UI host จาก Boss Presets HUD
  (`BRTNW.BossPresets.Hud()`) เป็นหลัก ซึ่งเป็น font ชุดเดียวกับ UI ที่แสดงผลได้จริง
  พร้อม log `ui ready fontSource=...`
- 2026-12-20: build v0.6.1 แก้ปุ่ม Auto Target List ไม่แสดง: เพิ่ม fallback หา font จาก
  SGText ของ TargetListView เอง (ไม่พึ่ง DwonRightView/SkillView_PC OnInit อย่างเดียว)
  และเพิ่ม log `TARGET_AUTO_SELECT open ...` / `ui ready` / `missing ...`
- 2026-12-20: build v0.6.0 เพิ่ม UI ในเกม **Auto Target List** (ปุ่มในแผงเฟืองของรายการเป้าหมาย)
  จัดการ Priority names หลายชื่อ เลือกลำดับน้อยสุดก่อน มีปุ่ม UP/DN/X และแสดง Current targets
  ทั้งหมด กดเพิ่มเข้าลิสต์ได้ พร้อม manual hold และ `tools\test_target_auto.py` (12 scenarios)
- 2026-12-20: build v0.5.1 เพิ่มการจำชื่อผู้เล่นเป้าหมายจากการแตะชื่อในรายการเป้าหมาย
  (ต่อมา v0.6.0 เปลี่ยนเป็น Priority names list ใน UI)
- 2026-12-20: build v0.5.0 เพิ่มฟีเจอร์ Auto Target Select ใน `src\bridge.lua`
  พร้อม `tools\test_target_auto.py` และผ่านการทดสอบ offline ชุดเดิมทั้งหมด
- ยังรอการยืนยัน Absorb Plan + Apply และ Auto Target Select + UI ในเกมจริงหลังติดตั้ง v0.6.1

## Develop / Build

### ไฟล์สำคัญ

- `src\boss_presets.lua` - แหล่งที่มาของฟีเจอร์ Boss Presets ที่มี Absorb Plan และ Auto Switch
  (planner UI, storage field `a` เป็นตาราง plan และ `auto` เป็น flag ต่อ preset,
  API `M.Absorb` / `M.AbsorbDraft` / `M.SetAbsorb`, `M.IsAuto` / `M.SetAuto` /
  `M.AutoMatches` / `M.ApplyTo` / `M.Busy`, `M.Plan` ส่ง `key`;
  hook `XHDamageShow.Init` เพื่อดักการตีโดนครั้งแรก)
- `src\dismantle_filters.lua` - แหล่งที่มาของฟีเจอร์ Recycle & Dismantle Filters
- `src\apocalypse_auto.lua` - แหล่งที่มา Apocalypse Auto (แก้ logic เลือก trait ตามชนิด/คุณภาพสีและไม่ให้ Stellar Power บล็อก)
- `src\loader_base.lua` - loader framework + Settings tab "Semicolon" (ปรับมาจาก source ของ BetterRTNW v0.1.42)
- `src\features\*.lua` - ฟีเจอร์ของ BetterRTNW ที่ copy เข้ามาอีก 18 ฟีเจอร์ + `pet-auto-switch.lua` (ฟีเจอร์เพิ่มเอง)
- `src\bridge.lua` - bridge รัน Apocalypse Auto transfer อยู่เบื้องหลัง
  (hook `BossPresets.Run`, ใช้ `M.Absorb`, `M.SlotKey`, `M.Planned`,
  `M.State`, `M.Settings`, `M.NextMove`, RPC `SkyStarController:ReqSkyStarAffix`;
  ใช้ scheme ปัจจุบันเท่านั้น ไม่สลับ scheme และเปิด `boss.AbsorbBusy()` ให้ Auto Switch
  รอ Absorb จบก่อนสลับรอบถัดไป; หลัง Absorb จบจะสลับ Rune Engine preset ของเกมเป็นขั้นตอนสุดท้าย
  ผ่าน `SchemeController:ChangeScheme` และ expose `boss.RunePresets()`) และ define ฟีเจอร์ Auto Target Select
  (`BRTNW.Define("auto_target_select", ...)`, hook `TargetListView.OnOpen` /
  `OnClose` / `RefreshTargetList`)
- `dist\BRTNW_Main.bundle` - loader bundle ที่แพตช์แล้ว
- `dist\patch.json` - hash และ metadata ของ patch
- `tools\build_loader.py` - build หลัก: รวม loader framework + ฟีเจอร์ทั้งหมด + bridge
  เป็น Lua chunk เดียว, compile ด้วย Lua 5.4.4 (vendored), remap opcode และ patch
  `Main.lua` ลงใน `assets\stock-main-d6.bundle` (bundle ต้นฉบับเกม hash `C6D06F8E...`)
- `tools\luac54dump.py` - parser/rotator Lua 5.4 รวม proto ranges
- `tools\compile_lua544.py` + `tools\lua544_compile.lua` - helper compile Lua 5.4.4 ด้วย `tools\vendor\lua54\lua54.exe`
- `tools\verify_bundle.py` - ตรวจ TextAsset diff (เปลี่ยนเฉพาะ `Main.lua`), loader chunk, marker ฟีเจอร์ และ metadata
- `tools\test_loader_framework.py` - ทดสอบ loader framework (OnModule, After/Before/Wrap, toggle, catalog)
- `tools\build_patch.py` - build แบบเดิม (patch ทับ loader ของ BetterRTNW) เก็บไว้เป็น legacy ไม่ใช้ใน build ใหม่
- `build.cmd` / `build.ps1` - bootstrap Python portable + pip packages + รัน build/test ทั้งหมด
- `assets\stock-main-d6.bundle` - bundle ต้นฉบับของเกมสำหรับเป็นฐาน build
- `tools\vendor\lua54\lua54.exe` - Lua 5.4.4 สำหรับ compile (พร้อม LICENSE)
- `tools\test_bridge.py` - ทดสอบ logic ของ bridge ใน Lua mock (36 scenarios รวม Rune Engine preset)
- `tools\test_apocalypse_auto.py` - ทดสอบลำดับคุณภาพสี ค่าพลังสูงสุด `=` pool ร่วม และการคง trait เดิม
- `tools\test_target_auto.py` - ทดสอบ logic + UI smoke/scroll ของ Auto Target Select ใน Lua mock (14 scenarios)
- `tools\test_boss_presets.py` - ทดสอบ storage/API ของ Absorb Plan, Auto switch flag และ Rune preset
- `tools\test_pet_auto_switch.py` - ทดสอบสวิตช์ Auto, การจำสถานะต่อ character, ลำดับ寵, คูลดาวน์, การหน่วง 5 วินาที และ guard ต่าง ๆ
- `tools\test_boss_target_auto.py` - ทดสอบ Auto Switch ใน Lua mock (12 scenarios:
  first hit, per-preset flag, duplicate monsterId, pet/other caster, busy queue,
  dead pending target, AbsorbBusy, failure/battle skip, manual apply, guild gate)
- `tools\test_runtime_wrapper.py` - ทดสอบ wrapper + bridge ใน tolua.dll VM
- `tools\load_with_tolua.py` - ตรวจว่า outer chunk โหลดได้ใน tolua.dll จริง
- `standalone\app.py` - source ของโปรแกรม standalone installer/menu
- `standalone\build.py` - PyInstaller packaging + สร้างโฟลเดอร์ standalone, `version.json` และ `SHA256SUMS.txt`
- `standalone\test_installer.py` - ทดสอบ exe แบบ end-to-end
- `standalone\test_updater.py` - ทดสอบระบบอัปเดตออนไลน์ด้วย GitHub API จำลอง
- `standalone\readme_th.txt` - template คู่มือในชุด standalone

### Hash สำคัญของ build ปัจจุบัน (v1.2.0)

- Stock game bundle SHA-256:
  `C6D06F8ECDEAE2B3827F7DDE665C82E7D4B902B40109EEE32A2FF563604FA2F9` (size 77175)
- Original game Main.lua SHA-256:
  `E390E4F9F3F9428876A983FF005D40208A0ABBAB7A26D18135C42B08CC28F6F8` (size 18919)
- Patched standalone bundle SHA-256:
  `AE2ACFB97E96D543237676F150ABD14B965ECD77A6A53AE833D1BD4E1CB9B87A`
  (size 496328)
- Loader chunk SHA-256/size:
  `loaderChunkSha256` / `loaderChunkSize` ใน `dist\patch.json`
- Standalone EXE SHA-256: ดู `D:\rotnw-semicolon\SHA256SUMS.txt` ของ build ล่าสุด
- Legacy BetterRTNW loader hashes ที่อัปเกรดได้: `C025E42F...`, `BB6573D4...`, `BDB28B7C...`
- Legacy/pre-release loader hashes ที่อัปเกรดได้:
  - `0A6F944C979E928977EC5110338005B69A59F1AB4255CBC26ED0C114C2A92BC7` (v1.0.0, 2026-12-31)
  - `B2C869E07551FE771A99EF21C3AF889A5D34CB63C71B4CC283D724572CDA78E6` (v0.10.0 fix, 2026-12-31)
  - `7A5A2B235A69DA857CE8004F2B6772EE73E2E6B52C81053CA1D86CCA323EDF1F` (v0.10.0)
  - `EA55A12D340725768EAB9F4A7B18428ECEFE2B0DA0A30D5A46B1EC885F579C89` (v0.9.9)
  - `E4CCA4D10F18E69DF7EE18863F16570E540379A7C13FA85B1B404A00C6C72D39` (v0.9.8)
  - `40839FFCF16CB1634C9003AC9CEE46A90D615D240E0954C3DE736032D7BE0A7B` (v0.9.7)
  - `CBD1025AB657630DBD51EEC488CA91A949E0F54423D920594820ADEF78848B29` (v0.9.6)
  - `266B05928C328663BF4D67BAED10A72BAE1139296913E50360FCC8656695EB65` (v0.9.5)
  - `34D2818F4F8B99F2A27A9F97413C94A2717EC32BA18B87E00D464B657EA273AF` (v0.9.4)
  - `28615CF8738BE9E05B9F938A63F413DEA7ADD058ED699DDB47403FB721F2CC0B` (v0.9.3)
  - `023637BE92AF317658B3A2D181F4A08D80B9AA666DAD10E55FD00BB162F94E11` (v0.9.2)
  - `680CBF5C949A2117725A6F5003C0D9672A1B98440676E0F9DE6063FDD09E49D4` (v0.9.1)
  - `330898925532A76DEC4848952707CCC611C3AA2ACAB8554085A7DFF51F22909A` (v0.9.0)
  - `0371E87615863075487C22365B27B4479A6160840056CFCA3A127C14FA0DE4C1` (v0.8.9)
  - `4DD65086D877B668C50C15B93A09EEB085F8DCD2F10A4EA4638372ACBF9DDE3F` (v0.8.8)
  - `320BC2481C73E533C21EEFC47C27D12CC529F88779C2F85B036C95422192A65E` (v0.8.7)
  - `ABCB337F61A1A9D62414FA94C573095001E121F57E4C48F54CD6425606669D58` (v0.8.6)
  - `6F3BAB22707202C0AFFDE034E51FCD5B20EB8E7587373FCFA65377E5D9B1BA56` (v0.8.5)
  - `C96D8B056749FBB54D7421AADB2CEBDDF661683A324C3468AA7871662BF1EE51` (v0.8.4)
  - `F7C8DC16D23363B54698D81D608716C9E971F2BA8DC7A9AFC5006D9E3EC31823` (v0.8.3)
  - `9C658D9CC0F3AA0E5834D2FE62496087E6B5994F4AA409B77F753DFEABCCA700` (v0.8.2)
  - `D08F0F812F30D2DDA83F9A17983E4801FA8C985E1E83CED786D2C61762C04B26` (v0.8.1)
  - `7FB412E97B1DA41FD33D72F338E2DB6F1885B0D6846B0DBFEAE7DC83423B35E5` (v0.8.0)
  - `D6453B00556E6094305AFEDED8691C7FC41D8BDCF86500568933DEF4A34A4BC3` (v0.7.2)
  - `5296D8F3BD15CF67F4D0C6FF08A6AB999386EA211B44A5AE690B863BE034A034` (v0.7.1)
  - `5B579D287AC7E62D5565A1532C16D8BFA63237611D877DE6C6E07E7909651EFE` (v0.7.0)
  - `254718942528803B50FDEC416C513A0F6542AFFA8F0CE46C0C83DC1DC4EF3183` (v1)
  - `F38568DB38EA09904895FD4B4DD860D7DFEE32E1D905C74E6CD5140A78A5AF4F` (pre-release v2)
  - `1957D3E629C071372C7B60EBF84A3F62DD24263AFFD512D26406CF55F4F77453` (v0.2.0)
  - `553E5C3CD6A325174419992DA2591090128E71E62D8C5419C9C881BF99D9CA35` (v0.3.0)
  - `8488FBB6374BBED09282D1ED1C51B6141E5EF09C0B7FF07E28D58C5C10531088` (v0.4.0)
  - `72923D52862900665472B0D1FD90E0FA7E4AA3713ADB5D863545160A4C3B6A87` (v0.4.1)
  - `8C5E7070A9F80D336C30CD63BB21896B3CB82375E5284D39AAF28F75D7D13CF9` (v0.4.2)
  - `0D3418953CE332CD598C9293094AA5EDCF78E4811879D8A7BE609B0E9D2F79E6` (v0.4.3)
  - `5F7961583A47958F561C6B072FA86F5BF6767C32611A2829C4BBB2C88390BC94` (v0.4.7)
  - `88C0FF618D6F0E26A7835DC16600264746CEBF47FAEFA8618D0BC780D3DD7FC4` (v0.5.0 build แรก)
  - `D03EBD0433A6950C7ABBBF0185407CB573AE85BDD54CD19DB65B62E852F7DDCD` (v0.5.1)
  - `F423D50654F0F26B994B1947BBF365FE00F71723EEBD2156792665F0D335729A` (v0.6.0)
  - `45CE38A2FCED1D7BC1A3476C835F9B1C9720EC92B0E8713A320B9DC31320D611` (v0.6.1)
  - `B64E97A150E2EFEB0AEAC05D1CFCB65C42447C7F1923C5D137C8364E3BC70757` (v0.6.2)
  - `C11A35274038B11C10062BED7AA3DF45434A0D140B64DC6D153CC4A532551846` (v0.6.3)
  - `A27C271413888BDA1E2311FC0008EFC722B239C8E112BF327D1F67612D1E0C21` (v0.6.4)
  - `5F159088755A0D2E345F660928776DBF6EB99D08974E7DF7BAF202A44D01D5BB` (v0.6.5)
  - `264017B0E73168A3C25AC2C188C657800F68FB153605A705340A1CD7E2FFBCC8` (v0.6.6)
  - `99293BD94CD6E06F611CED3826C28E21304FA973827BF4EBAFB4523B801A0B3F` (v0.6.7)
  - `1F086BAC60EC4A4BBA2CB4EC367DFDA93EA2A388144D9E885AE917192DA18846` (v0.6.8)
  - `83D63574090881945850E4EA33FAF4448D70F0BAB11DA48BCEF2BE4E9C25A07A` (v0.6.9)

### คำสั่ง build และทดสอบ

```powershell
cd D:\project\rotnw-semicolon
build.cmd
```

`build.ps1` จะ:
1. ถ้าไม่มี `.build-python\python.exe` จะดาวน์โหลด portable Python 3.12 ลง `.build-python\`
   แล้วติดตั้ง packages จาก `requirements-build.txt` (UnityPy, lz4, lupa, pyinstaller)
2. รัน tests ทั้งหมด (loader framework, bridge, target auto, boss presets, stock flow, updater)
3. รัน `tools\build_loader.py` → `dist\BRTNW_Main.bundle` + `dist\patch.json` + copy เข้า `standalone\data\`
4. รัน `tools\verify_bundle.py`, `tools\test_runtime_wrapper.py`
5. รัน `standalone\build.py` → `D:\rotnw-semicolon\` (กำหนดเองได้ด้วย `-OutputDir` หรือ `ROTNW_OUTPUT_DIR`)
6. รัน `standalone\test_installer.py` กับ exe ที่ build

ไม่ต้องใช้ `D:\BetterRTNW-win-x64` หรือ Python 3.10/Lupa 1.11 อีกต่อไป
(Lua 5.4.4 compiler อยู่ใน `tools\vendor\lua54\lua54.exe`)

ฟีเจอร์ของ BetterRTNW ถูก extract ครั้งเดียวจาก patch pack `v0.1.42` ด้วย
`python tools\extract_upstream_sources.py` เป็น source ใน repo แล้ว (build ไม่ต้องใช้ BetterRTNW)
ดู `NOTICE.md` เรื่องเครดิต/สิทธิ์การใช้งาน

### Legacy scripts

`install.ps1`, `uninstall.ps1`, `install.cmd`, `uninstall.cmd` เป็นสคริปต์รุ่นแรก
ยังคงเก็บไว้แต่ไม่แนะนำให้ใช้แทน standalone installer แล้ว
(standalone มี process guard, state แยกส่วน, atomic write และตรวจ backup ที่ครบกว่า)
