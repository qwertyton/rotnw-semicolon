rotnw-semicolon v{{VERSION}} - วิธีใช้งาน

ไฟล์นี้คือโปรแกรม loader/installer แบบ standalone ของ rotnw-semicolon
รวมฟีเจอร์ของ BetterRTNW ไว้ครบทั้งชุดในตัว ไม่ต้องติดตั้ง BetterRTNW ก่อน
และไม่ต้องมี Python ในเครื่อง
เปิดใช้งานโดยดับเบิลคลิก rotnw-semicolon.cmd (หรือ rotnw-semicolon.exe)

--------------------------------------------------------------------
ความสามารถ
--------------------------------------------------------------------
- รวมฟีเจอร์ของ BetterRTNW ทั้งหมด (22 ฟีเจอร์): Boss Presets, Apocalypse Auto,
  Recycle & Dismantle Filters, Compact Channel UI, Short Guarantee Text,
  Endless Tower 1F Button, Compact Legend Cup Button, Raid Frame Improvement,
  Suppress Raid Popup in Combat, Claims Event Widget, Full-Map Chest Markers,
  Guild League Battle Export, Giant Fly Wing Button, Char Sim Export, Combat Log,
  Extended Options, Weight Breakdown, Nameplate Filter, Banquet Frame Switch,
  HUD Chat Channels, Pet Auto Switch, Tweaks และฟีเจอร์เสริมของ rotnw-semicolon (Absorb หลัง Apply,
  Absorb Plan/Templates, Hotkey Presets, Rune Engine Preset, Auto switch,
  Auto Target Select, Guild Gate, Own Guild Check)
- เปิด/ปิดทุกฟีเจอร์ได้ที่ Settings > Semicolon ในเกม
- หลังกด Apply ในหน้า Boss Presets สำเร็จ ระบบจะรัน Apocalypse Auto
  เพื่อโอน traits ให้อัตโนมัติแบบเงียบ ๆ อยู่เบื้องหลัง
- ตั้งค่า Absorb Plan ต่อ Boss Preset ได้ในหน้าต่าง Presets ด้านบน
  โดยกด Configure แล้วเลือก trait ต่อช่อง gear เรียงลำดับ, =, ตัวกรองคุณภาพ
  และ toggle เหมือน Apocalypse Auto (หน้า Absorb Plan ใช้ธีม Dracula)
- หน้า + Add แสดง trait เป็นตารางปุ่ม 4 คอลัมน์พร้อมหัวข้อหมวดคั่น และเพิ่มความสูงปุ่ม/label เป็น 72 px เพื่อให้อ่านชื่อ trait เต็มได้ทั้งหมด
- ลำดับช่อง gear ในหน้า Absorb Plan: 5, 6, 6a, 4, 7, 8, 9, 10 (ย้าย Armor ไปอยู่หลัง Off-Hand)
- ตอนกด Apply ระบบใช้ Sky scheme ปัจจุบันเท่านั้น ไม่เลือกและไม่สลับ scheme
- ถ้าได้ตั้ง Absorb Plan ไว้สำหรับ Boss Preset นั้น จะใช้รายการ trait และตัวเลือก
  จาก Absorb Plan ของ Boss Preset นั้นกับ scheme ปัจจุบัน
- ถ้าไม่ได้ตั้ง Absorb Plan ต่อ Boss Preset ไว้ จะใช้แผน Apocalypse Auto
  ของ Sky scheme ปัจจุบัน ณ ตอนกด Apply เหมือนเดิม (อ่านจาก
  SkyStarModel.currentEditSlotId และ caseID ของช่องนั้น ถ้าไม่พบจะใช้
  scheme ของช่องอุปกรณ์ที่ใช้งานอยู่)
- ไม่ต้องเปิดหน้า Apocalypse Absorb ทิ้งไว้
- ไม่มีการถามยืนยันทีละรายการ
- ไม่สลับโหมดโจมตี (6 / 6a) ใช้โหมดปัจจุบันเท่านั้น
- ถ้า Apocalypse Auto กำลังทำงานอยู่ ระบบจะข้ามเพื่อไม่ให้ชนกัน
- ระหว่างที่ระบบเบื้องหลังกำลังโอนอยู่ หากกด Apply ซ้ำจะถูกข้ามก่อน
  (รอจนกว่าจะเสร็จแล้วค่อยกด Apply ใหม่)
- ฟีเจอร์ Auto Target Select (v0.5.0+): เปิด/ปิดได้ใน Semicolon Settings >
  Features > Tools ระบบจะเลือกรายการเป้าหมายแรกในรายการเป้าหมายของเกมให้
  อัตโนมัติเมื่อยังไม่มีเป้าหมายปัจจุบันที่ยังอยู่ในรายการ โดยคงเป้าหมายที่
  ผู้เล่นเลือกเองไว้ถ้ายังอยู่ในรายการ และรีเฟรชรายการเบื้องหลังทุก 1 วินาที
  แม้แผงรายการเป้าหมายจะถูกพับอยู่ (log คำว่า TARGET_AUTO_SELECT)
- วิธีตั้งชื่อผู้เล่นเป้าหมาย (v0.6.0): เปิดรายการเป้าหมายในเกม -> กดไอคอนเฟือง ->
  กดปุ่ม Auto Target List จะเปิดหน้าต่างจัดการรายชื่อในเกม
  * Priority names: รายชื่อเป้าหมายหลักพร้อมลำดับ #1, #2, ... และปุ่ม UP / DN / X
    (เลื่อนลำดับขึ้น/ลง/ลบออกจากลิสต์) ระบบเลือกชื่อที่ลำดับน้อยที่สุดที่อยู่ในรายการก่อนเสมอ
  * Current targets: รายชื่อทั้งหมดที่อยู่ในรายการเป้าหมายตอนนี้ กดที่ชื่อเพื่อเพิ่มเข้าลิสต์
  * ถ้าไม่มีชื่อในลิสต์ที่อยู่ในรายการ จะเลือกเป้าหมายแรกตามลำดับของเกมให้แทน
  * Priority names ชนะเสมอ: ถ้ามีชื่อใน Priority names อยู่ในรายการ ระบบจะสลับไปโจมตี
    เป้าหมายนั้นทันที (ลำดับน้อยสุดก่อน) แม้จะกดเลือกเป้าหมายอื่นอยู่ก่อนแล้ว
  * ถ้าไม่มีชื่อใน Priority names อยู่ในรายการแล้วแตะเลือกเป้าหมายอื่นเอง
    ระบบจะยึดเป้าหมายนั้นไว้จนกว่าจะหลุดจากรายการ
- ฟีเจอร์ Own Guild Check (v0.8.3): ตรวจชื่อกิลของตัวละครตัวเองจากในเกม
  ระบบจะเขียน `OWN_GUILD name=<ชื่อกิล> role=<ชื่อตัวละคร> playerId=<id> guildId=<guildUUId>`
  ลง `rotnw-semicolon.log` เมื่อโหลดครั้งแรกและเมื่อเปลี่ยน (ไม่มีกิลแสดง `name=<none>`)
  ค้นหาคำว่า `OWN_GUILD` ใน log ได้เลย
- ฟีเจอร์ Guild Gate (v0.8.4): ฟีเจอร์ที่ rotnw-semicolon เพิ่ม/แก้ทั้งหมด
  (Boss Presets + Absorb Plan + โอน trait อัตโนมัติ, Dismantle Filters,
  Auto Target Select) จะใช้งานได้เฉพาะตัวละครที่อยู่กิล `HorizOn` (ตรงตัวพิมพ์เล็ก/ใหญ่)
  หรือเป็นตัวละครข้อยกเว้น `playerId 60016915` (ใช้ได้เสมอแม้ไม่มีกิล)
  ถ้าไม่อยู่กิลหรือยังอ่านชื่อกิลไม่ได้ ระบบจะซ่อน UI เงียบ ๆ โดยไม่แจ้งในเกม
  และไม่เขียนทับค่าตั้งเปิด/ปิดเดิมของผู้ใช้ (ดูสถานะได้จาก log คำว่า `GUILD_GATE allowed=0|1 guild=... playerId=...`)
- Boss Presets Special Skills (v0.8.6): รองรับ 5 ช่อง คือ Weapon, Armor, Garment,
  Accessory 1 และ Accessory 2 โดยเลือก/โอน skill อัตโนมัติพร้อมกันทั้ง 5 ช่อง
  (ไม่ให้ StuntGroup ชนกันข้ามช่อง) และเลือกเองรายช่องได้เหมือนเดิม
- v0.8.9: ลบฟีเจอร์ Top 2 ออกจาก Dismantle Filters ทั้งหมด
- v0.9.0: ปรับ Absorb หลัง Apply ให้เสถียรขึ้น: หน่วง 800 ms ก่อนเริ่ม, ตรวจ `level`
  ตอนยืนยันผล move, final audit หลังจบทุกช่อง (log `verify slot=...`, `verify=ok` หรือ
  `verify=mismatch` และลองซ้ำ 1 รอบถ้ามี move ค้าง), เรียง Weapon (5) กับ Off-Hand (6/6a)
  ให้อาวุธสีคุณภาพสูงกว่า (แดง > ส้ม > ม่วง > ฟ้า > เขียว) ทำก่อน
- v1.2.0: เพิ่ม Pet Auto Switch (สวิตช์ Auto ข้างปุ่ม ? ในหน้า Pet → ออกรบ, สลับ寵ออกรบตามลำดับ
  ตำแหน่งต่อสู้ → สำรอง 1-3 วนกลับ, หน่วงตัวละ 5 วินาที, เคารพคูลดาวน์/寵ตาย/ช่องว่าง,
  จำสถานะแยกต่อ character) และ Ammo / Element Preset เลือก None (ค่า default ของอาชีพ)
  พร้อมสลับเป็นขั้นแรกก่อน Special Skills/Cards/Absorb/Rune
- v1.1.0: เพิ่ม Ammo / Element Preset (ไอคอนลูกธนู/กระสุน/ไอเทมสลับธาตุใน Boss Presets และ Hotkey Presets,
  เลือกผ่าน picker (มี Keep current/None), Apply เป็นขั้นแรกก่อน Special Skills และ Absorb) และปรับเมนู standalone เป็นแบบ BetterRTNW
  (กล่อง Status ด้านบน, เลือกด้วยปุ่มลูกศร + Enter, เพิ่ม Exit)
- v1.0.0: เปลี่ยนเป็น loader ของ rotnw-semicolon เอง ไม่ต้องพึ่ง BetterRTNW,
  รวมฟีเจอร์ BetterRTNW ครบ 21 ฟีเจอร์, ติดตั้งบนเกมสดได้ทันที (สำรอง/คืน loader ต้นฉบับเกม),
  Settings tab ชื่อ Semicolon, log ไฟล์ `rotnw-semicolon.log`
- v0.9.1: รองรับ BetterRTNW v0.1.7 (`BRTNW_Main` base hash `BDB28B7C...`) โดย patch ทับ loader รุ่นใหม่
  และหา proto index ของ Boss Presets / Dismantle Filters ตาม marker อัตโนมัติ (39/41 แทน 40/42);
  ยังรองรับ base เดิม `BB6573D4...` และ loader ที่แพตช์รุ่นก่อนหน้าในการอัปเกรด/ถอนการติดตั้ง
- v0.10.0: เพิ่ม Rune Engine Preset: แต่ละ preset ของ Boss Presets และ Hotkey Presets เลือก
  preset ของ Rune Engine ในเกมได้ (แถว Rune → Select) ตอน Apply จะสลับ Rune เป็นขั้นตอนสุดท้าย
  หลัง Absorb; ถ้าไม่ได้ตั้ง/ preset หาย/ถูกล็อก/สลับไม่สำเร็จจะคง rune เดิม พร้อม log `BOSS_PRESETS_RUNE`
- v0.9.9: ลบปุ่ม Copy ออกจากหน้า Absorb Templates เหลือ Use / Delete / Save current as template
- v0.9.8: เพิ่ม Absorb Templates ในหน้า Absorb Plan: บันทึก/ตั้งชื่อ template เองได้สูงสุด 10 รายการ,
  กด Use เพื่อเติม config ทั้งชุด, Delete ได้ ใช้ร่วมกันทั้ง Boss Presets และ Hotkey Presets
- v0.9.7: เพิ่ม Hotkey Presets ผูกกับ Ctrl+1..Ctrl+9: ตั้งค่า Cards รายช่อง (เลือกการ์ดเจาะจง),
  Special Skills รายช่อง (เลือก skill เจาะจง) และ Absorb Plan; กด hotkey แล้ว Apply ครบ
  Cards → Special Skills → Absorb โดยไม่เลือก Content/Boss
- v0.9.6: แก้ Absorb อนูบิสไม่ตรง config: trait พิเศษ seasonal (เช่น a184/a185) และ skill
  ถูกเลือกก่อนตามลำดับแผนเหมือนเดิม ไม่หลุดไปแพ้กลุ่ม `=`
- v0.9.5: ปรับ logic Absorb ให้เลือก trait ตรงชนิดตามแผน: คุณภาพสี แดง > ส้ม > ม่วง > ฟ้า > เขียว,
  ค่าสูงสุดในสีเดียวกัน, คง trait เดิมถ้าไม่มี trait ที่ต้องการ, รองรับ `=` และ pool ร่วมของอาวุธ
- v0.9.4: แก้ Absorb ไม่โอน trait สีส้มเมื่อไม่มีสีแดงใน Starcore โดยไม่ให้การป้องกัน
  Stellar Power บล็อก trait สีส้มที่อยู่ในแผน (แม้ช่องมี trait แดงครบและมี special attr ในแผน)
- v0.9.3: แก้ Auto switch ไม่ทำงาน (hook XHDamageShow.Init ไม่ติดเพราะไม่มี fingerprint
  ใน loader) โดย wrap `Display.Init` ตรง ๆ แทน
- v0.9.2: เพิ่มโหมด Auto switch ต่อ Boss Preset: หลังตีโดนบอสครั้งแรก ระบบจะสลับการ์ด,
  Special Skills และ Absorb ตาม preset นั้นให้อัตโนมัติ (เป้าที่ไม่ตรงคงของเดิม,
  สั่งไม่สำเร็จ/เกมไม่ให้สลับกลางแบทเทิลจะข้ามไปเลย, ไม่ทำซ้ำกับเป้าเดิม)

--------------------------------------------------------------------
วิธีใช้
--------------------------------------------------------------------
1. ดับเบิลคลิก rotnw-semicolon.cmd
2. เลือกรายการ Install / update to this version แล้วกด Enter (ถ้าเคยติดตั้งรุ่นเก่าหรือรุ่นทดสอบก่อนหน้าอยู่ จะอัปเกรดให้)
3. ปิดเกมให้สนิทแล้วเปิดใหม่ (ถ้าเกมเปิดอยู่โปรแกรมจะไม่ยอมติดตั้ง)
4. เข้าเกม เปิด Boss Presets เลือก Boss Preset แล้วกด Configure ที่แถว Absorb เพื่อตั้ง Absorb Plan (ไม่บังคับ)
5. กด Apply ในหน้า Boss Presets ระบบจะโอน traits ตาม Absorb Plan (หรือแผน Apocalypse Auto ของ scheme ปัจจุบันถ้าไม่ได้ตั้ง) โดยไม่ต้องเปิดหน้า Apocalypse Absorb

เมนูในโปรแกรม
หน้าตาแบบ BetterRTNW: มีกล่อง Status ด้านบน และเลือกเมนูด้วยปุ่มลูกศร
  ↑ / ↓ = เลื่อนรายการ
  Enter = ยืนยันรายการที่เลือก
  Esc   = ออก
  1-5   = เลือกรายการที่ 1-5 ทันที, 0 = เลือก Exit (แล้วกด Enter เพื่อยืนยัน)
รายการในเมนู:
  Install / update to this version
  Check / install online update from GitHub
  Uninstall (restore original loader)
  Change game folder
  Detailed status and verification
  Exit

ถ้าโปรแกรมถูกรันโดยไม่มีหน้าจอ console แบบโต้ตอบ (เช่น pipe ผ่านสคริปต์)
จะใช้เมนูพิมพ์ตัวเลขแบบเดิม:
  1 = Install / update to this version
  2 = Check / install online update from GitHub
  3 = Uninstall (restore original loader)
  4 = Change game folder
  5 = Detailed status and verification
  0 = Exit

--------------------------------------------------------------------
โฟลเดอร์เกม
--------------------------------------------------------------------
ค่าเริ่มต้นคือ:
  %APPDATA%\gnjoy\roworldsea
โปรแกรมจะค้นหาไฟล์ loader ใต้โฟลเดอร์นี้ทั้งแบบ v6 และ v7 โดยอัตโนมัติ
ถ้าเกมอยู่ที่อื่น ให้เลือกรายการ Change game folder แล้ววางโฟลเดอร์เกม เช่น
  C:\Users\ชื่อผู้ใช้\AppData\Roaming\gnjoy\roworldsea
หรือวาง path ของไฟล์ .bundle โดยตรงก็ได้

--------------------------------------------------------------------
ไฟล์ที่แก้ และไฟล์สำรอง
--------------------------------------------------------------------
โปรแกรมจะเก็บข้อมูล/sำรองไว้ที่:
  %LOCALAPPDATA%\BRTNW-Absorb-After-Boss\

ไฟล์ loader ของเกมที่ถูกแทนที่:
  Ragnarok The New World\v6\roworld\game_Data\PersistentData\Remote\d6\
  e1889e3acd4a418f30206474ca439a19_9efc025d858f570ac6210b747e4811d6.bundle
(หรือ v7 ตามที่พบในเครื่อง)

ก่อนเขียนไฟล์จะตรวจ SHA-256 ของ loader เดิมและไฟล์ที่ฝังในโปรแกรมเสมอ
ถ้าไม่ตรงจะไม่เขียนทับ และจะเก็บ loader เดิมไว้ที่:
  base-BRTNW_Main.bundle
ไม่ว่าจะเป็น loader ต้นฉบับของเกม (ติดตั้งบนเกมสด) หรือ loader ของ BetterRTNW
ถ้ามีอยู่ก่อนติดตั้ง เพื่อให้เมนู 3 คืนค่าได้ตลอด

ถ้าเคยติดตั้งรุ่นเก่า (v1 หรือรุ่นก่อนหน้า) และมีไฟล์สำรองเดิมอยู่ที่
  %LOCALAPPDATA%\BetterRTNW\absorb-after-boss-preset\base-BRTNW_Main.bundle
โปรแกรมจะตรวจและนำมาใช้ต่อให้อัตโนมัติ
ถ้าไม่พบไฟล์สำรองดังกล่าว ให้ถอนรุ่นเก่าด้วยตัวถอนของรุ่นเก่าก่อน แล้วค่อยติดตั้งรุ่นนี้

--------------------------------------------------------------------
การอัปเดตออนไลน์
--------------------------------------------------------------------
แหล่งอัปเดต:
  https://github.com/qwertyton/rotnw-semicolon

วิธีอัปเดต:
- ดับเบิลคลิก Update.cmd หรือเลือกเมนู 2 ใน rotnw-semicolon.cmd
- โปรแกรมจะตรวจ Release ล่าสุดจาก GitHub ผ่าน API
- ถ้ามีรุ่นใหม่ จะดาวน์โหลด rotnw-semicolon.exe และตรวจ SHA-256
  จาก version.json / Release digest / SHA256SUMS.txt ก่อนเขียนทับ
- หลังอัปเดต โปรแกรมจะปิดตัวเดิมและเปิดเวอร์ชันใหม่ให้อัตโนมัติ
- หลังเปิดเวอร์ชันใหม่ ให้เลือกเมนู 1 เพื่ออัปเดต loader ของเกมให้ตรงกับรุ่นนี้ (ถ้ามี)
- ตรวจอย่างเดียวไม่ติดตั้ง: rotnw-semicolon.exe --check-update
- อัปเดตแบบไม่ถามยืนยัน: rotnw-semicolon.exe --update --yes

หมายเหตุ:
- ต้องเชื่อมต่ออินเทอร์เน็ตและเข้า GitHub ได้
- repository ต้องเป็นสาธารณะและมี Release ล่าสุดที่มีไฟล์
  rotnw-semicolon.exe และ version.json แนบอยู่
- ถ้าไม่มีเน็ต สามารถดาวน์โหลดโฟลเดอร์รุ่นใหม่มาแล้วรัน rotnw-semicolon.cmd
  เลือกเมนู 1 แทนได้ ระบบใช้ไฟล์สำรอง loader เดิมร่วมกับรุ่นเก่าได้

--------------------------------------------------------------------
ตรวจสอบการทำงาน / แก้ปัญหา
--------------------------------------------------------------------
ดู log ของ rotnw-semicolon ที่:
  %USERPROFILE%\AppData\LocalLow\roworldsea_aos\GRAVITY\rotnw-semicolon.log
ค้นหาคำว่า BOSS_PRESETS_ABSORB จะเห็นข้อความเช่น
  BOSS_PRESETS_ABSORB start scheme=100 configured=1
  BOSS_PRESETS_ABSORB done scheme=100 moves=...
  BOSS_PRESETS_ABSORB skipped: no plan for scheme ...
  BOSS_PRESETS_ABSORB skipped: Apocalypse Auto is running
  BOSS_PRESETS_ABSORB timeout scheme=... sent=1 slot=... pos=...

ถ้าไม่เห็น start หลังกด Apply:
- ตรวจว่า Apply สำเร็จ (ถ้า Apply ล้มเหลวจะไม่เริ่มโอน)
- ตรวจว่าเปิดฟีเจอร์ apocalypse_auto_transfer ไว้ใน Settings > Semicolon
- ตรวจว่าไม่ได้เปิด Apocalypse Auto ค้างอยู่
- ถ้าไม่ได้ตั้ง Absorb Plan ของ Boss Preset ไว้ ตรวจว่ามีแผนของ scheme ปัจจุบันบันทึกไว้ใน Apocalypse Auto
- ถ้าตั้ง Absorb Plan ไว้ ตรวจว่าในแผนมี trait อย่างน้อยหนึ่งช่อง (ถ้าไม่มีจะ fallback ไปใช้แผน Apocalypse Auto ของ scheme ปัจจุบัน)

ถ้าเกมแจ้งเตือนไฟล์ loader ไม่ถูกต้อง หรือเกมอัปเดตแล้วใช้ไม่ได้:
- เกมอัปเดตอาจเขียน loader ทับ ให้รัน rotnw-semicolon.exe เลือกเมนู 1 อีกครั้ง
  (ต้องมีรุ่นที่รองรับแพตช์เกมนั้น)
- ระหว่างนี้เมนู 3 จะไม่ยอมเขียนทับ loader ที่ไม่รู้จัก เพื่อความปลอดภัย

ถ้าโปรแกรมแจ้ง `Installed loader does not match any known version`:
- แปลว่า loader ที่ติดตั้งอยู่ไม่ตรงกับ loader ต้นฉบับเกมหรือรุ่นเก่าที่รู้จัก (อาจมาจากโปรแกรมอื่นหรือเกมเวอร์ชันใหม่)
- ในเมนูให้ตอบ `y` เพื่อสำรอง loader เดิมไว้แล้วติดตั้งทับ หรือใช้ CLI `--install --allow-unknown`
- ไฟล์สำรองจะอยู่ที่ `%LOCALAPPDATA%\BRTNW-Absorb-After-Boss\foreign-BRTNW_Main-<SHA256>.bundle`
  และเมนู 3 (Uninstall) จะคืน loader ตัวนี้ให้เหมือนเดิม

ถ้า Windows SmartScreen เตือนเพราะไฟล์ .exe ไม่ได้ลงลายเซ็น:
- ตรวจ SHA-256 กับ SHA256SUMS.txt ก่อน
- เลือก More info แล้ว Run anyway หากตรวจแล้วว่าตรง

--------------------------------------------------------------------
ความปลอดภัย
--------------------------------------------------------------------
- โปรแกรมเชื่อมต่ออินเทอร์เน็ตเฉพาะการตรวจสอบ/ดาวน์โหลดอัปเดตจาก GitHub (https://github.com/qwertyton/rotnw-semicolon) และไม่ส่งข้อมูลผู้ใช้ขึ้นเซิร์ฟเวอร์
- ไฟล์อัปเดตต้องผ่านการตรวจ SHA-256 จาก manifest/digest ของ Release ก่อนเขียนทับโปรแกรมเสมอ
- ไม่แก้ไฟล์อื่นนอกจาก loader bundle เป้าหมาย และไฟล์สำรอง/state ของตัวเอง
- เมนู 3 จะคืน loader เดิมที่สำรองไว้ (loader ต้นฉบับของเกม หรือ loader ของ BetterRTNW ถ้ามีอยู่ก่อนติดตั้ง) ไม่ได้ลบเกมหรือโปรแกรมอื่นออก
