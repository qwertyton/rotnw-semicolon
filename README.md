# rotnw-semicolon (v0.8.8)

เพิ่มความสามารถให้ BetterRTNW:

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

## Boss Presets Special Skills (v0.8.6+)

หน้า Special Skills ใน Boss Presets รองรับ 5 ช่อง gear:

- **Weapon (5), Armor (4), Garment (7), Accessory 1 (9), Accessory 2 (10)**
- แสดงผลเป็นตาราง 2 คอลัมน์ (ไล่แถวอัตโนมัติ) ในป๊อปอัป Boss Preset
- Auto เลือก/โอน Special Skill พร้อมกันทุกช่อง โดยไม่ให้ `StuntGroup` ชนกันข้ามช่อง
  และจะสลับให้เฉพาะเมื่อค่าที่ได้ดีกว่าเดิม
- เลือกเองรายช่องได้ (`{t = skillId}`) และหน้าต่างเลือก skill จะซ่อน group ที่ถูกใช้โดยช่องที่ fix ไว้แล้วทุกช่อง
- ยังใช้เงื่อนไขเดิม: ไอเทมผูก账号, `IsStuntSlotOpen(slot)`, donor ที่โอนได้ฟรี และ `EquipSwapType_Stunt`

## Dismantle Filters: Keep Top 2 (v0.8.0+)

เพิ่มปุ่ม **Top 2** ข้างปุ่ม **Filters** ในหน้าแยก Starcore (Apocalypse/apo):

- ปุ่ม Top 2 แสดงเฉพาะแท็บแยก Starcore (ไม่แสดงในหน้าแยก gear หรือขาย gear)
- กดแล้วเปิด panel **Keep Top 2** คล้าย Filters เลือก trait ได้หลายตัวพร้อมกัน
- ปุ่ม **All traits** ใน panel เปิดโหมดให้ Starcore **ทุกชิ้น** เข้าจัดอันดับอัตโนมัติ (ไม่ต้องเลือก trait;
  ปุ่มบนหน้าแยกจะแสดง `Top 2 (All)`); ถ้าอยู่ในโหมดนี้แล้วกด trait ตัวใดตัวหนึ่ง ระบบจะออกจากโหมด All
  และเลือกทุก trait ยกเว้นตัวที่กด
- การเปิด/ปิด **All traits** ไม่ลบ trait ที่ผู้ใช้เลือกไว้ก่อนหน้า: ปิด All แล้วรายการที่เลือกไว้จะกลับมาครบ (v0.8.7)
- ระบบเก็บ Starcore ไว้ **Top 2 ต่อ trait ที่เลือก × ชนิด gear** (อาวุธ โล่ เสื้อ ผ้าคลุม เท้า ประดับ;
  Starcore เครื่องประดับที่ใช้ได้ทั้งช่อง 9/10 ถือเป็นชนิดเดียวกัน) (v0.8.8)
  - เลือก `ATK%` → เก็บ `ATK%` ของอาวุธ 2 ชิ้น, `ATK%` ของประดับ 2 ชิ้น, และ `ATK%` ของชนิดอื่นถ้ามี
  - ถ้าเลือกหลาย trait จะเก็บ Top 2 ให้แยกกันทุก trait (Starcore ที่มีทั้งสอง trait ถูกเก็บครั้งเดียว)
  - กด `All traits` → ทำแบบเดียวกันกับทุก trait อัตโนมัติ
  - ลูกแก้วที่ถูกเก็บไว้จะถูกเก็บทั้งลูก ออฟอื่นที่ติดมาด้วยไม่ถูกลบ/ไม่ถูกตัดออก
- **คะแนนที่ใช้จัดอันดับคือคะแนนรวมของทั้งชิ้น** (ทุก trait ในชิ้นนั้นนับรวมกัน ไม่ใช่แค่ trait ที่เลือก):
  - trait ที่เป็น `%` ใช้ค่า % ปัจจุบัน (effective value = `attr_value × ตัวคูณฤดูกาล` เหมือน Apocalypse Auto)
  - trait แบบตัวเลขที่ไม่มี `%` ใช้ค่าตัวเลขนั้น
  - trait ประเภท skill/buff ที่ไม่มีตัวเลข ใช้ quality ในการจัดอันดับ
- เก็บเพียง 2 ชิ้นแบบเคร่งครัดต่อ (trait × ชนิด gear); ชิ้นที่เหลือ (คะแนนต่ำกว่า) จะอยู่ในรายการแยก;
  ถ้าคะแนนเท่ากันเรียงตามผลรวม quality สูงก่อน แล้วตาม uuid
- ทำงานร่วมกับ Filters เดิมได้: Starcore ที่ Filters เดิมเก็บไว้หรือ Top 2 เก็บไว้จะถูกเก็บ (union)
- บันทึกแยกตามผู้เล่นใน `PlayerPrefs` key `BRTNW_DismantleFilters_<playerId>` ฟิลด์ `top` และ `topAll`
- เปลี่ยนตัวเลือกแล้วระบบคำนวณรายการแยกใหม่ทันทีผ่าน `ClickFilter()` เหมือน Filters เดิม
- ดู log ได้ที่ `BRTNW_loader.log` คำว่า `DISMANTLE_FILTERS`

## Own Guild Check (v0.8.3+)

ทุกคนที่ใช้โปรแกรมนี้ตรวจ**ชื่อกิลของตัวละครตัวเองจากข้อมูลในเกมจริง**ได้ผ่าน log:

- ระหว่างเกมรัน bridge จะอ่าน `RoleInfoModel.playerData.guildData.guildName`
  (พร้อมชื่อตัวละคร `playerData.name`, `playerId`, `guildUUId`) ทุก 2 วินาที
- จะเขียนบรรทัดนี้ลง `BRTNW_loader.log` เมื่อโหลดครั้งแรกและเมื่อค่าเปลี่ยน:
  `OWN_GUILD name=<ชื่อกิล> role=<ชื่อตัวละคร> playerId=<id> guildId=<guildUUId>`
- ถ้าไม่มีกิลจะแสดง `name=<none>`; ถ้าออก/สลับตัวละครจะ log ค่าใหม่เมื่อพร้อม
- ดูได้ด้วยการค้นหา `OWN_GUILD` ใน `BRTNW_loader.log`
- มี API ให้ฟีเจอร์อื่นเรียกใช้: `BRTNW.OwnGuildName()` (คืนชื่อกิล หรือ `nil` ถ้าไม่มีกิล)

## Guild Gate (v0.8.4+)

จำกัดการใช้งานฟีเจอร์ที่ rotnw-semicolon เพิ่ม/แก้ ให้เฉพาะตัวละครที่อยู่กิล `HorizOn`:

- ตรวจจาก `RoleInfoModel.playerData.guildData.guildName` แบบตัดช่องว่างหัวท้ายและตรงตัวพิมพ์เล็ก/ใหญ่ (`HorizOn` เท่านั้น)
- ค่าเริ่มต้นคือยังไม่ผ่าน (ซ่อนไว้ก่อน) จนกว่าจะยืนยันชื่อกิลได้; ไม่มีกิล/อ่านไม่ได้/ชื่ออื่น = ไม่ผ่าน
- เมื่อไม่ผ่าน: ปิดฟีเจอร์ `boss_presets`, `dismantle_filters`, `auto_target_select` ชั่วคราว (ไม่เขียนทับค่าตั้งเดิมของผู้ใช้), ซ่อนปุ่ม/panel ทั้งหมด, ซ่อนรายการใน BetterRTNW Settings และกัน `BRTNW.SetEnabled` ไม่ให้เปิดกลับ
- Absorb-after-Boss จะไม่เริ่มทำงานถ้าไม่ผ่าน และหยุดทันทีถ้ากิลเปลี่ยนระหว่างทำงาน
- เช็กซ้ำทุก 2 วินาทีตาม Own Guild Check; เปลี่ยนตัวละคร/ออกหรือเข้ากิลแล้วอัปเดตอัตโนมัติ
- ดูสถานะได้จาก log คำว่า `GUILD_GATE allowed=0|1 guild=<ชื่อกิล>` (ไม่มีข้อความแจ้งในเกม)

## Unknown Loader Fallback (v0.8.4+, installer)

ถ้า loader ที่ติดตั้งอยู่มี SHA-256 ไม่ตรงกับ base หรือรุ่นเก่าที่รู้จัก:

- ในเมนูจะถามยืนยันก่อน; แบบ CLI ใช้ `--install --allow-unknown`
- ระบบสำรองไฟล์เดิมไว้ที่ `%LOCALAPPDATA%\BRTNW-Absorb-After-Boss\foreign-BRTNW_Main-<SHA256>.bundle`
- Uninstall จะคืน loader ตัวเดิมจาก backup นี้ (ตรวจ SHA-256 ก่อนเขียนทับ) แทนการคืน base เดิม

## Auto Target Select + Priority Target List (v0.5.0+, UI v0.6.0)

เพิ่มฟีเจอร์ **Auto Target Select** เปิด/ปิดได้ใน BetterRTNW Settings > Features > Tools:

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
- ดู log ได้ที่ `BRTNW_loader.log` โดยค้นคำว่า `TARGET_AUTO_SELECT`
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
- ต้องเปิดฟีเจอร์ **`apocalypse_auto_transfer`** ไว้ใน BetterRTNW
- ไม่มีการถามยืนยันทีละรายการ และไม่เปลี่ยนโหมดโจมตี `6` / `6a`
  (ใช้โหมดปัจจุบันเท่านั้น ไม่เรียก `ReqUseAtkSkyStar`)
- เริ่มทำงานประมาณ 200 ms หลัง `BossPresets.Apply` สำเร็จ
- จำกัด 8 ครั้งต่อช่องต่อรอบ (ค่าเดียวกับ Apocalypse Auto) และ timeout 10 วินาทีต่อช่อง
- ถ้า Apocalypse Auto กำลังทำงานอยู่ หรือมีรอบโอนค้างอยู่ ระบบจะข้ามเพื่อไม่ให้ชนกัน
- ระหว่างรอผลจากเซิร์ฟเวอร์จะ poll `BagMainModel:GetSlotItem(slotId):GetSkyStarInfo().entryAttrs`
  ทุก 200 ms และยืนยันว่า trait ตรงกับแผนก่อนไปช่อง/ครั้งถัดไป
- ดู log ได้ที่ `BRTNW_loader.log` โดยค้นคำว่า `BOSS_PRESETS_ABSORB`

## การติดตั้งสำหรับผู้ใช้ทั่วไป (Standalone)

ไม่ต้องมี Python ในเครื่อง ใช้โฟลเดอร์:

```text
D:\rotnw-semicolon\
```

เปิดใช้งานโดยดับเบิลคลิก `rotnw-semicolon.cmd` แล้วเลือกเมนู:

1. ติดตั้ง / อัปเกรดเป็นรุ่นนี้
2. ตรวจสอบ / อัปเดตออนไลน์จาก GitHub
3. ถอนการติดตั้ง (คืน BetterRTNW loader เดิม)
4. เปลี่ยนโฟลเดอร์เกม
5. ตรวจสอบสถานะและ SHA-256 แบบละเอียด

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

- เมนู `2` ใน `rotnw-semicolon.cmd` หรือ `Update.cmd` จะเรียก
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
- ตรวจ SHA-256 ของ loader เดิมก่อนเขียนทับ ถ้าเป็น hash ที่ไม่รู้จักจะไม่แตะไฟล์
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
   `%USERPROFILE%\AppData\LocalLow\roworldsea_aos\GRAVITY\BRTNW_loader.log`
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
- 2026-12-23: build v0.8.8 แก้ Top 2 ให้เก็บ Top 2 ต่อ trait × ชนิด gear (อาวุธ/โล่/เสื้อ/ผ้าคลุม/เท้า/ประดับ),
  All traits ทำทุก trait, ลูกแก้วที่เก็บไม่ลบออฟอื่นที่ติดมา และไม่ให้ trait อื่นในชิ้นเดียวกันถูกตัดทิ้ง
- 2026-12-22: build v0.8.7 แก้ Top 2: กด All traits แล้วไม่ลบ trait ที่เลือกไว้เดิม (การเปิด/ปิด All ไม่ทำลาย selection เดิม)
- 2026-12-22: build v0.8.6 ขยาย Special Skills ใน Boss Presets เป็น 5 ช่อง (Weapon, Armor, Garment, Accessory 1, Accessory 2),
  ปรับ Auto planner ให้เลือกพร้อมกันทุกช่องโดยไม่ให้ StuntGroup ชนกัน, แก้ตัวกรอง group ในหน้าต่างเลือก skill ให้ครบทุกช่องที่ fix ไว้
- 2026-12-22: build v0.8.5 แก้ Guild Gate ไม่ตามตัวละครใหม่หลัง logout/สลับตัวละคร: ผูก poll/restart timer กับ Main HUD `OnInit`
  ของแต่ละ scene, refresh gate ตอนเปิด/รีเฟรช Auto Target และเพิ่ม legacy hash v0.8.3 (`F7C8DC16...`) กับ v0.8.4 (`C96D8B05...`) ให้อัปเกรดได้
- 2026-12-22: build v0.8.4 เพิ่ม Guild Gate (ใช้ได้เฉพาะตัวละครในกิล `HorizOn`, ซ่อน UI เงียบ ๆ ถ้าไม่ผ่าน)
  และ Unknown Loader Fallback (`--allow-unknown` + สำรอง/คืน loader ต่างถิ่น); อัปเดตจาก loader v0.8.3 (`F7C8DC16...`)
- 2026-12-22: build v0.8.3 เพิ่ม Own Guild Check: อ่านชื่อกิลของตัวละครตัวเองจาก `RoleInfoModel.playerData.guildData.guildName`
  ในเกมจริงแล้วเขียน log `OWN_GUILD name=... role=... playerId=... guildId=...` เมื่อโหลดและเมื่อเปลี่ยน
  พร้อม API `BRTNW.OwnGuildName()` และรองรับอัปเกรดจาก loader v0.8.2 (`9C658D9C...`)
- 2026-12-22: build v0.8.2 แก้ Top 2 ให้เก็บ 2 ชิ้นต่อชนิดช่อง gear โดยคิด **คะแนนรวมจากทุก trait
  ที่อยู่ใน Starcore ชิ้นนั้น** (รวม trait ที่ไม่ได้เลือกด้วย); เฉพาะชิ้นที่มี trait ที่เลือกจะเข้าจัดอันดับ
  (All traits = ทุกชิ้นเข้าจัดอันดับ), ชิ้นที่เหลือมีคะแนนต่ำกว่าจึงอยู่ในรายการแยก
  พร้อมรองรับอัปเกรดจาก loader v0.8.1 (`D08F0F81...`)
- 2026-12-22: build v0.8.1 เพิ่มปุ่ม **All traits** ใน panel Keep Top 2:
  เปิดโหมดเก็บ Top 2 ของทุก trait × ทุกชนิดช่อง gear อัตโนมัติ (ปุ่มบนหน้าแยกแสดง `Top 2 (All)`)
  บันทึกเป็น `topAll`; กด trait ตัวใดตัวหนึ่งขณะอยู่ในโหมด All จะออกจากโหมด All และเลือกทุก trait ยกเว้นตัวที่กด
  พร้อมรองรับอัปเกรดจาก loader v0.8.0 (`7FB412E9...`)
- 2026-12-22: build v0.8.0 เพิ่มปุ่ม **Top 2** ข้างปุ่ม Filters ในหน้าแยก Starcore:
  เปิด panel Keep Top 2 เลือก trait ได้หลายตัว เก็บ Starcore ไว้ 2 อันที่มีค่าสูงสุดต่อ trait × ชนิดช่อง gear
  (% ใช้ค่า %, flat ใช้ตัวเลข, skill/buff ใช้ quality), ใช้ effective value ตามฤดูกาล, tie-break ด้วย quality/uuid
  ทำงานร่วมกับ Filters เดิมแบบ union และบันทึกใน `top`; เพิ่ม `src\dismantle_filters.lua`,
  `tools\test_dismantle_top2.py` และรองรับอัปเกรดจาก loader v0.7.2 (`D6453B00...`)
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

- `src\boss_presets.lua` - แหล่งที่มาของฟีเจอร์ Boss Presets ที่มี Absorb Plan
  (planner UI, storage field `a` เป็นตาราง plan, API `M.Absorb` / `M.AbsorbDraft` /
  `M.SetAbsorb`, `M.Plan` ส่ง `key`)
- `src\dismantle_filters.lua` - แหล่งที่มาของฟีเจอร์ Recycle & Dismantle Filters
  (มีปุ่ม **Top 2** / panel **Keep Top 2**, API `M.TopKeepSet()` / `M.TopKept(itemData)`)
- `src\bridge.lua` - bridge รัน Apocalypse Auto transfer อยู่เบื้องหลัง
  (hook `BossPresets.Run`, ใช้ `M.Absorb`, `M.SlotKey`, `M.Planned`,
  `M.State`, `M.Settings`, `M.NextMove`, RPC `SkyStarController:ReqSkyStarAffix`;
  ใช้ scheme ปัจจุบันเท่านั้น ไม่สลับ scheme) และ define ฟีเจอร์ Auto Target Select
  (`BRTNW.Define("auto_target_select", ...)`, hook `TargetListView.OnOpen` /
  `OnClose` / `RefreshTargetList`)
- `dist\BRTNW_Main.bundle` - loader bundle ที่แพตช์แล้ว
- `dist\patch.json` - hash และ metadata ของ patch
- `tools\build_patch.py` - compile `src\boss_presets.lua` และ `src\dismantle_filters.lua`
  เป็น Lua 5.4.4 bytecode แทน proto 40 และ proto 42 ของ outer loader
  แล้วห่อ embedded Main ด้วย `src\bridge.lua`
- `tools\test_dismantle_top2.py` - ทดสอบ logic Keep Top 2, การจัดกลุ่มตาม trait/gear slot,
  ค่า effective %, tie-break, hook `IsMeetFilter`, ปุ่ม และ UI panel
- `tools\luac54dump.py` - parser/rotator Lua 5.4 รวม proto ranges
- `tools\compile_lua544.py` - helper compile Lua 5.4.4 (รองรับ BOM)
- `tools\verify_bundle.py` - ตรวจ TextAsset diff, wrapper, proto 40 และ metadata
- `tools\test_bridge.py` - ทดสอบ logic ของ bridge ใน Lua mock (19 scenarios)
- `tools\test_target_auto.py` - ทดสอบ logic + UI smoke/scroll ของ Auto Target Select ใน Lua mock (14 scenarios)
- `tools\test_boss_presets.py` - ทดสอบ storage/API ของ Absorb Plan
- `tools\test_runtime_wrapper.py` - ทดสอบ wrapper + bridge ใน tolua.dll VM
- `tools\load_with_tolua.py` - ตรวจว่า outer chunk โหลดได้ใน tolua.dll จริง
- `standalone\app.py` - source ของโปรแกรม standalone installer/menu
- `standalone\build.py` - PyInstaller packaging + สร้างโฟลเดอร์ standalone, `version.json` และ `SHA256SUMS.txt`
- `standalone\test_installer.py` - ทดสอบ exe แบบ end-to-end
- `standalone\test_updater.py` - ทดสอบระบบอัปเดตออนไลน์ด้วย GitHub API จำลอง
- `standalone\readme_th.txt` - template คู่มือในชุด standalone

### Hash สำคัญของ build ปัจจุบัน (v0.8.8)

- Standalone EXE SHA-256:
  `74853A1093765C90E97E66F1522839B9CDB45881EE2E7B6A4851D1B09D0B8157`
- Base BetterRTNW loader SHA-256:
  `BB6573D49D1577DD9C09F7FD3FAFDD73FE67EB7CD1C406B60785B8443EE6237F`
- Patched bundle SHA-256:
  `4DD65086D877B668C50C15B93A09EEB085F8DCD2F10A4EA4638372ACBF9DDE3F`
- Boss Presets source SHA-256:
  `5D7BF0275A12654FECB6B1ED896ED14F8663DB05F502E79B0582622F71A60296`
- Boss Presets proto 40 SHA-256:
  `5D731111DD80C562DC2DC75C5D8FA5BAED1001F87AAC7261D2C957A8F7AC31DE`
- Dismantle Filters source SHA-256:
  `5B9952C4D7D63264BC486913A0C95FCF98D37643E83004175EF3AA4E21CF6BA6`
- Dismantle Filters proto 42 SHA-256:
  `46FD50CFF332022381B08006922C8978712BC1B7809EEC43CC59F7FBE4CD9069`
  (size 46751)
- Bridge wrapper SHA-256:
  `851F8DFB54C2AD5FE4BDF9BF8EB2EC2050793EF7A28165DD6C16759BE2379EEF`
- Legacy/pre-release loader hashes ที่อัปเกรดได้:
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
# ถ้าไม่พบ tools\py310 ให้ชี้ Py310/Lupa 1.11 (Lua 5.4.4) เองก่อน build
$env:RTNW_LUA544_PYTHON = "D:\BetterRTNW-win-x64\tools\py310\python\python.exe"
python tools\test_bridge.py
python tools\test_target_auto.py
python tools\test_boss_presets.py
python tools\test_dismantle_top2.py
python tools\build_patch.py
python tools\verify_bundle.py
python tools\test_runtime_wrapper.py
python standalone\build.py
python standalone\test_installer.py
python standalone\test_updater.py
```

`build_patch.py` จะเลือก base bundle จาก:
1. ไฟล์ loader ที่ติดตั้งอยู่ ถ้า hash ตรงกับ base ที่รู้จัก
2. `%LOCALAPPDATA%\BRTNW-Absorb-After-Boss\base-BRTNW_Main.bundle`
3. `%LOCALAPPDATA%\BetterRTNW\absorb-after-boss-preset\base-BRTNW_Main.bundle`

ถ้า loader ที่ติดตั้งอยู่ไม่ใช่ base ที่รู้จักและไม่พบ backup ที่ถูกต้อง
script จะหยุดและไม่พยายาม wrap loader ที่อาจแพตช์อยู่แล้ว
สามารถระบุ base bundle เองได้:

```powershell
python tools\build_patch.py "C:\path\to\original\loader.bundle"
```

### Legacy scripts

`install.ps1`, `uninstall.ps1`, `install.cmd`, `uninstall.cmd` เป็นสคริปต์รุ่นแรก
ยังคงเก็บไว้แต่ไม่แนะนำให้ใช้แทน standalone installer แล้ว
(standalone มี process guard, state แยกส่วน, atomic write และตรวจ backup ที่ครบกว่า)
