<p align="center">
  <img src="design/logo.svg" width="128" alt="ZScreen">
</p>

<h1 align="center">ZScreen</h1>

<p align="center">
  ส่งหน้าปัดหรือหน้าจอ iPhone ขึ้นจอ TFT ของมอเตอร์ไซค์ผ่าน Wi-Fi ของรถ<br>
  สแกน QR ครั้งเดียว ครั้งต่อไปแค่เปิดแอป
</p>

<p align="center">
  <a href="../../releases/latest"><b>โหลดเวอร์ชันล่าสุด</b></a> ·
  <a href="#-ติดตั้ง">ติดตั้ง</a> ·
  <a href="#-ใช้งาน">ใช้งาน</a> ·
  <a href="#-english">English</a>
</p>

---

ZScreen เป็นแอป iPhone สำหรับจอรถที่ใช้ระบบ **EasyConn / Carbit** (จอที่ขึ้น QR ให้สแกนตอนจะต่อมือถือ)
ทำมาเพื่อ **Zontes 125X / 150X** เป็นหลัก เป็นโปรเจกต์ส่วนตัว ไม่ใช่แอปทางการ และไม่มีบน App Store

## ✨ ทำอะไรได้

**หน้าปัด**
- ความเร็วจาก GPS นาฬิกา ทิศ อุณหภูมิและสภาพอากาศ ระยะทริป เวลาขี่ ความเร็วเฉลี่ย ความเร็วสูงสุด ความสูง แบตมือถือพร้อมสถานะชาร์จ
- ขีดวัดตั้งความเร็วสูงสุดให้ตรงกับรถได้ (ค่าเริ่มต้น 130) ขีดเป็นสีขาวแล้วค่อยๆ ไล่เป็นสีเหลืองที่ 100 และสีแดงที่ 115 พอเข้าโซนแดง ขีดส่วนสีแดงจะกะพริบเตือน
- ล็อกจอ iPhone ระหว่างขี่ได้ ภาพยังส่งต่อ
- รถจอดนิ่ง ความเร็วขึ้น 0 ทันที ไม่ค้างค่าเก่า

**Mirror**
- ส่งทั้งจอ iPhone ขึ้นรถ ใช้กับ Google Maps, Apple Maps, Waze ได้
- สลับจากหน้าปัดไป Mirror บนการเชื่อมต่อเดิม จอรถไม่ต้องต่อใหม่ จึงไม่ค้าง
- ล็อกจอเมื่อไหร่ จอรถกลับเป็นหน้าปัดเอง

**ปรับแต่ง**
- หน้าปัด 8 แบบ: สปอร์ต (แถบ LED แบบมอเตอร์ไซค์), ดิจิทัล (ตัวเลข 7 ส่วนแบบจอ LCD), แถบตั้ง, วงแหวน, เข็มวงโค้ง, มินิมอล, ตัวเลขใหญ่, คลาสสิก
- หน้าปรับแต่งมีภาพตัวอย่างค้างไว้ด้านบน และภาพย่อของหน้าปัดทุกแบบในสีที่เลือก ปรับอะไรก็เห็นผลทันที
- ชุดสีสำเร็จ 13 แบบ
- บันทึกธีมของตัวเองได้ เลือกสีทีละส่วน ลายพื้นหลัง 5 แบบ หรือใช้รูปของตัวเอง
- แอนิเมชันต้อนรับตอนเชื่อมต่อ: ขีดความเร็วกวาดขึ้นสุดแล้วลง หรือใช้คลิปของตัวเอง (ยาวสุด 8 วินาที)
- ฟอนต์ 4 แบบ, km/h หรือ mph, เตือนความเร็วเกิน, ธีมแอปมืด/สว่าง, ภาษาไทยและอังกฤษ

**ใช้ง่าย**
- สแกน QR แล้วแอปปรับแสงกล้องให้เอง คัดลอกรหัส Wi-Fi ให้ และเริ่มหาจอรถเอง
- ไอคอนเป็น SVG ทั้งหมด แยกสีตามหมวด
- หลุดแล้วต่อกลับเอง ค่าภาพตั้งไว้ให้ดีที่สุดแล้ว ไม่ต้องปรับ

## 📱 ต้องมีอะไรบ้าง

- iPhone ที่เป็น iOS 16 ขึ้นไป
- รถที่จอมี QR สำหรับต่อมือถือ ทดสอบโปรโตคอลกับ Zontes 125X/150X รุ่นอื่นที่ใช้จอ Carbit แบบเดียวกันน่าจะใช้ได้ แต่ยังไม่ได้ลอง
- คอม Windows หรือ Mac ไว้ลงแอป

## 📦 ติดตั้ง

**1. โหลดแอป**
เข้าหน้า [Releases](../../releases/latest) แล้วโหลด `ZScreen.ipa`

**2. ลงโปรแกรมบนคอม (Windows)**
- iTunes และ iCloud ตัวที่โหลดจากเว็บ Apple (ไม่ใช่ตัวจาก Microsoft Store)
- [Sideloadly](https://sideloadly.io) โหลดจากเว็บนี้เท่านั้น เพราะเว็บปลอมมีเยอะ

ถ้ามี iTunes ตัวจาก Microsoft Store อยู่ ให้ถอนออกก่อน (PowerShell แบบ Run as administrator):
```
Get-AppxPackage -AllUsers *iTunes* | Remove-AppxPackage -AllUsers
```

**3. ลงเข้า iPhone**
1. เสียบสาย แล้วกด "เชื่อถือ" บน iPhone
2. ลาก `ZScreen.ipa` ใส่ Sideloadly ใส่ Apple ID แล้วกด **Start** (แนะนำให้ใช้ Apple ID สำรอง)
3. ที่ iPhone
   - ตั้งค่า › ความเป็นส่วนตัวและความปลอดภัย › **โหมดนักพัฒนา** › เปิด แล้วรีสตาร์ต
   - ตั้งค่า › ทั่วไป › VPN และการจัดการอุปกรณ์ › กด Apple ID ที่ใช้ › **เชื่อถือ**

> Apple ID ฟรีทำให้แอปหมดอายุทุก 7 วัน ครบแล้วเสียบสายกด Start ซ้ำ การตั้งค่าในแอปยังอยู่ครบ

## 🏍️ ใช้งาน

**ครั้งแรก** เปิดแอปแล้วกด **อนุญาตทั้งหมด** (เครือข่ายเฉพาะที่ ตำแหน่ง และกล้อง ต้องอนุญาตครบ)

**ที่รถ (ทำครั้งเดียว)**
1. เปิดเมนูฉายจอบนรถจนขึ้น QR
2. กด **สแกน QR** แอปปรับแสงและซูมให้เอง ถ้ายังไม่ติด ถ่ายรูปจอแล้วกด "จากรูป"
3. แอปคัดลอกรหัส Wi-Fi ให้แล้ว ไปที่ ตั้งค่า › Wi-Fi เลือก Wi-Fi ของรถแล้ววางรหัส
4. กลับมาที่แอป รอให้ขึ้น **LIVE**

**ครั้งต่อไป** ติดรถ แล้วเปิดแอป

**Mirror** เชื่อมต่อให้ขึ้น LIVE ก่อน แล้วไปแท็บ Mirror › **เริ่มแชร์จอ** › Start Broadcast จากนั้นเปิดแอปไหนก็ได้

**ปรับหน้าปัด** ตั้งค่า › หน้าปัดบนจอรถ มีภาพตัวอย่างและปุ่มดูแอนิเมชันต้อนรับ

> ภาพลื่นที่สุดตอนจอ iPhone เปิดอยู่ ถ้าจะประหยัดแบต ให้กด **หรี่จอ** แทนการล็อกจอ

## 🔄 อัปเดต

**ใช้ไฟล์จาก Releases** โหลด `ZScreen.ipa` ตัวใหม่ แล้วลงทับด้วย Sideloadly ไม่ต้องลบตัวเก่า

**แก้โค้ดใน fork ของตัวเอง** อัปไฟล์ผ่านหน้าเว็บ (Add file › Upload files) แล้วลากโฟลเดอร์ทับได้เลย
GitHub Actions จะ build และปล่อยไฟล์ใหม่ใน Releases ให้เอง
ส่วน `.github/workflows/build-ios.yml` ต้องแก้ผ่านปุ่มดินสอ เพราะเว็บไม่รับโฟลเดอร์ที่ขึ้นต้นด้วยจุด

## ⚠️ ข้อจำกัด

- **ต่อ Wi-Fi รถเองไม่ได้** Apple ID ฟรีไม่มีสิทธิ์นี้ ต้องต่อเองครั้งแรก หลังจากนั้น iPhone จะต่อให้เอง
- **ไม่มีรอบเครื่อง น้ำมัน หรือเกียร์** จอรถส่งข้อมูลเหล่านี้ออกมาไม่ได้ ขีดวัดทุกแบบในแอปจึงอ่านจากความเร็ว GPS ซึ่งอัปเดตประมาณวินาทีละครั้ง
- **อุณหภูมิต้องมีเน็ตมือถือ** ตอนต่อ Wi-Fi รถ iPhone จะใช้เน็ตมือถือแทนเอง ถ้าไม่มีสัญญาณ ช่องอุณหภูมิจะไม่ขึ้น
- **Mirror หยุดตอนล็อกจอ** เป็นข้อบังคับของ iOS แอปจึงสลับไปส่งหน้าปัดแทน
- **อย่าปัดปิดแอป** ถ้าปัดทิ้งจากตัวสลับแอป การเชื่อมต่อจะหยุด

## 🔒 ความเป็นส่วนตัว

- ไม่มีบัญชี ไม่เก็บสถิติ ใช้อินเทอร์เน็ตอย่างเดียวคือดึงอุณหภูมิจาก open-meteo.com ทุกประมาณ 15 นาที โดยส่งพิกัดแบบปัดเศษ (ราว 1 กม.) ปิดได้ในหน้าปรับแต่งหน้าปัด
- รับการเชื่อมต่อเฉพาะจากจอรถตัวที่ตอบแอป ส่วนช่องที่ Mirror ใช้ส่งภาพเปิดเฉพาะภายในเครื่อง (127.0.0.1)
- รหัส Wi-Fi รถเก็บใน Keychain เฉพาะเครื่องนี้

รายละเอียดอยู่ใน [SECURITY.md](SECURITY.md)

## 🛠️ ทำงานยังไง

```
iPhone ──probe :10930──▶ จอรถ
iPhone ◀──เชื่อมกลับ :10920-10922── จอรถ   (ยืนยันตัวตนด้วยลายเซ็น RSA)
iPhone ◀──"ขอเฟรมถัดไป"──── จอรถ
iPhone ──H.264 1 เฟรม──▶ จอรถ             (วนไปเรื่อยๆ)
```

- แอปทำภาพตอนจอรถขอเฟรมพอดี ภาพที่ส่งจึงเป็นภาพล่าสุดเสมอ
- ตอนเปิดจอใช้ hardware encoder ของ iPhone พอล็อกจอจะสลับไปใช้ encoder ที่เขียนเอง ซึ่งส่งเฉพาะส่วนของภาพที่เปลี่ยน
- Mirror ส่งภาพที่เข้ารหัสแล้วให้แอปผ่าน loopback แล้วแอปส่งต่อบนการเชื่อมต่อเดิม

```
ios/MotoLink/Dashboard/     วาดหน้าปัดบนจอรถ (ข้อมูล, ตัววาด, รูปแบบหน้าปัด)
ios/MotoLink/               แอป (SwiftUI) ชื่อโฟลเดอร์และ bundle id ยังเป็น MotoLink เพื่อให้ลงทับเวอร์ชันเก่าได้
ios/Broadcast/              ส่วนเสริม Mirror (ReplayKit)
ios/Packages/EasyConnKit/   โปรโตคอล, encoder, ตัวกรองความเร็ว, Mirror relay และเทส
tools/                      ทดสอบกับรถด้วยคอม (Python)
design/                     ไอคอนและโลโก้ (SVG และสคริปต์สร้าง)
```

**ทดสอบกับรถด้วยคอม** ต่อคอมเข้า Wi-Fi รถ แล้วรันในโฟลเดอร์ `tools` (ต้องมี ffmpeg)
```
pip install -r requirements.txt
```
```
python dash_test.py
```
ถ้าไม่มีรถ ให้รัน `python fake_dash.py` ในอีกหน้าต่างก่อน แล้วใช้ `python dash_test.py --host 127.0.0.1`

## 🙏 เครดิต

โปรโตคอล EasyConn/Carbit มาจากการ reverse engineering ของโปรเจกต์เหล่านี้
- [OpenCfMoto](https://github.com/zanderp/open-cfmoto) โดย zanderp
- [RideScreen AA](https://github.com/mgb1982/ridescreen-aa) โดย mgb1982 ซึ่งเพิ่มการรองรับ Zontes
- [Zoontes_Navigate](https://github.com/james0058/Zoontes_Navigate) ส่วน Swift ของโปรโตคอลที่ใช้เป็นฐาน

## 📄 สัญญาอนุญาต

GNU AGPL-3.0 เหมือนโปรเจกต์ต้นทาง ([LICENSE](LICENSE)) ใช้ แก้ และแจกต่อได้ แต่ต้องเปิดซอร์สภายใต้เงื่อนไขเดียวกัน

ไม่มีส่วนเกี่ยวข้องกับ Zontes, CFMoto หรือ Carbit ชื่อเหล่านี้เป็นเครื่องหมายการค้าของเจ้าของ
ใช้งานตามความเสี่ยงของตัวเอง และอย่าเล่นมือถือระหว่างขับขี่

---

## 🌐 English

**ZScreen** streams a dashboard (GPS speed, clock, heading, trip, phone battery) or the whole iPhone
screen to motorcycle TFT dashes that use EasyConn/Carbit (the ones that show a pairing QR code).
It is built for the Zontes 125X/150X.

- Scan the QR once (the camera sweeps exposure on its own) and join the bike's Wi-Fi (the password is copied for you). After that, opening the app is enough.
- Eight dashboard layouts, including a motorcycle-style LED bar, a seven-segment LCD, a vertical LED column, a ring and an arc gauge. The designer keeps a live preview pinned on top and shows every layout as a thumbnail in your colours. There are 13 colour presets plus your own saved themes.
- A welcome sweep plays when the bike connects.
- Mirror rides on the link that is already open: the broadcast extension hands its H.264 to the app over loopback, so the bike never has to reconnect.
- Streaming keeps going with the phone locked. A small software H.264 encoder (I_PCM + P_Skip) takes over when iOS takes the hardware encoder away.
- The speed reads 0 as soon as the bike stops. There is no RPM, fuel or gear: the dash doesn't send them.

Install `ZScreen.ipa` from [Releases](../../releases/latest) with [Sideloadly](https://sideloadly.io). It needs iOS 16 or later. Free Apple IDs need a re-install every 7 days.

The protocol work comes from [OpenCfMoto](https://github.com/zanderp/open-cfmoto),
[RideScreen AA](https://github.com/mgb1982/ridescreen-aa) and
[Zoontes_Navigate](https://github.com/james0058/Zoontes_Navigate). Licensed AGPL-3.0. Not affiliated with
Zontes, CFMoto or Carbit.
