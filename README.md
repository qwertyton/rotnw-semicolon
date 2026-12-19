# rotnw-semicolon (v0.4.7)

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

รองรับการอัปเกรดจาก loader ที่แพตช์ไว้ก่อนหน้า (v1, pre-release v2, v0.2.0, v0.3.0, v0.4.0, v0.4.1, v0.4.2 และ v0.4.3)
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
- ยังรอการยืนยัน Absorb Plan + Apply ในเกมจริงหลังติดตั้ง v0.4.7

## Develop / Build

### ไฟล์สำคัญ

- `src\boss_presets.lua` - แหล่งที่มาของฟีเจอร์ Boss Presets ที่มี Absorb Plan
  (planner UI, storage field `a` เป็นตาราง plan, API `M.Absorb` / `M.AbsorbDraft` /
  `M.SetAbsorb`, `M.Plan` ส่ง `key`)
- `src\bridge.lua` - bridge รัน Apocalypse Auto transfer อยู่เบื้องหลัง
  (hook `BossPresets.Run`, ใช้ `M.Absorb`, `M.SlotKey`, `M.Planned`,
  `M.State`, `M.Settings`, `M.NextMove`, RPC `SkyStarController:ReqSkyStarAffix`;
  ใช้ scheme ปัจจุบันเท่านั้น ไม่สลับ scheme)
- `dist\BRTNW_Main.bundle` - loader bundle ที่แพตช์แล้ว
- `dist\patch.json` - hash และ metadata ของ patch
- `tools\build_patch.py` - compile `src\boss_presets.lua` เป็น Lua 5.4.4 bytecode
  แทน proto 40 ของ outer loader แล้วห่อ embedded Main ด้วย `src\bridge.lua`
- `tools\luac54dump.py` - parser/rotator Lua 5.4 รวม proto ranges
- `tools\compile_lua544.py` - helper compile Lua 5.4.4 (รองรับ BOM)
- `tools\verify_bundle.py` - ตรวจ TextAsset diff, wrapper, proto 40 และ metadata
- `tools\test_bridge.py` - ทดสอบ logic ของ bridge ใน Lua mock (19 scenarios)
- `tools\test_boss_presets.py` - ทดสอบ storage/API ของ Absorb Plan
- `tools\test_runtime_wrapper.py` - ทดสอบ wrapper + bridge ใน tolua.dll VM
- `tools\load_with_tolua.py` - ตรวจว่า outer chunk โหลดได้ใน tolua.dll จริง
- `standalone\app.py` - source ของโปรแกรม standalone installer/menu
- `standalone\build.py` - PyInstaller packaging + สร้างโฟลเดอร์ standalone, `version.json` และ `SHA256SUMS.txt`
- `standalone\test_installer.py` - ทดสอบ exe แบบ end-to-end
- `standalone\test_updater.py` - ทดสอบระบบอัปเดตออนไลน์ด้วย GitHub API จำลอง
- `standalone\readme_th.txt` - template คู่มือในชุด standalone

### Hash สำคัญของ build ปัจจุบัน (v0.4.7)

- Standalone EXE SHA-256:
  `2C24D94311A0D8DFD0694763DA5E0D713067C034DC80BC57EE28C31E2053D896`
- Base BetterRTNW loader SHA-256:
  `BB6573D49D1577DD9C09F7FD3FAFDD73FE67EB7CD1C406B60785B8443EE6237F`
- Patched bundle SHA-256:
  `5F7961583A47958F561C6B072FA86F5BF6767C32611A2829C4BBB2C88390BC94`
- Boss Presets source SHA-256:
  `8744975B5AD5CD569A944D3863DA45D8A7E665B7BD719A81DD8CE3793F1A9DEB`
- Boss Presets proto 40 SHA-256:
  `CC19163E09908AAEA03CB5A66D8716D30F0F40BD2EF50F36C4737DA12F4FDDB2`
- Bridge wrapper SHA-256:
  `AF526A94BE260B81C2AF0DE6A031DAE8F6654B448F0954500CFF668885FCF79B`
- Legacy/pre-release loader hashes ที่อัปเกรดได้:
  - `254718942528803B50FDEC416C513A0F6542AFFA8F0CE46C0C83DC1DC4EF3183` (v1)
  - `F38568DB38EA09904895FD4B4DD860D7DFEE32E1D905C74E6CD5140A78A5AF4F` (pre-release v2)
  - `1957D3E629C071372C7B60EBF84A3F62DD24263AFFD512D26406CF55F4F77453` (v0.2.0)
  - `553E5C3CD6A325174419992DA2591090128E71E62D8C5419C9C881BF99D9CA35` (v0.3.0)
  - `8488FBB6374BBED09282D1ED1C51B6141E5EF09C0B7FF07E28D58C5C10531088` (v0.4.0)
  - `72923D52862900665472B0D1FD90E0FA7E4AA3713ADB5D863545160A4C3B6A87` (v0.4.1)
  - `8C5E7070A9F80D336C30CD63BB21896B3CB82375E5284D39AAF28F75D7D13CF9` (v0.4.2)
  - `0D3418953CE332CD598C9293094AA5EDCF78E4811879D8A7BE609B0E9D2F79E6` (v0.4.3)

### คำสั่ง build และทดสอบ

```powershell
cd D:\BetterRTNW-win-x64\absorb-after-boss-preset
python tools\test_bridge.py
python tools\test_boss_presets.py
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
