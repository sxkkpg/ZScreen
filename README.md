<p align="center">
  <img src="design/logo.svg" width="128" alt="ZScreen">
</p>

<h1 align="center">ZScreen</h1>

<p align="center">
  ส่งหน้าปัดหรือหน้าจอ iPhone ขึ้นจอ TFT ของมอเตอร์ไซค์<br>
  สแกน QR ต่อ Wi-Fi รถ แล้วขี่ได้เลย ล็อกจอ iPhone ภาพก็ยังส่งต่อ
</p>

<p align="center">
  <a href="../../releases/latest"><b>⬇ โหลดเวอร์ชันล่าสุด</b></a> ·
  <a href="#ติดตั้ง">ติดตั้ง</a> ·
  <a href="#ใช้งาน">ใช้งาน</a> ·
  <a href="#english">English</a>
</p>

---

ZScreen เป็นแอป iPhone สำหรับจอรถที่ใช้ระบบ **EasyConn / Carbit** (จอที่ขึ้น QR ให้สแกนตอนจะต่อมือถือ)
ทำมาเพื่อ **Zontes 125X / 150X** เป็นหลัก เป็นโปรเจกต์ส่วนตัว ไม่ใช่แอปทางการ ไม่มีบน App Store

## จุดเด่น

| | |
|---|---|
| 🏍️ **หน้าปัด** | ความเร็วจาก GPS นาฬิกา ทิศ ทริป ความเร็วสูงสุด แบต iPhone ล็อกจอแล้วภาพยังวิ่งต่อ |
| 📱 **Mirror** | ส่งทั้งจอ iPhone ขึ้นรถ ใช้กับ Google Maps, Apple Maps, Waze ได้ สลับจากหน้าปัดไป Mirror บนการเชื่อมต่อเดิม จอรถไม่ค้าง ล็อกจอเมื่อไหร่จะกลับเป็นหน้าปัดเอง |
| 🎬 **ต้อนรับ** | เชื่อมต่อปุ๊บ จอรถเล่นแอนิเมชันกวาดขีดความเร็วขึ้นสุดแล้วลง เหมือนเปิดกุญแจรถจริง |
| 📊 **ขีดความเร็ว** | แถบขีดบอกความเร็วแบบไฟ LED ขีดท้ายเป็นสีเตือน พร้อมแบตมือถือและสถานะชาร์จ |
| ⚡ **ลื่นและสด** | แอปทำภาพตอนจอรถขอพอดี ไม่มีภาพค้างคิว ความเร็วเป็น 0 ทันทีที่รถหยุด |
| 🔌 **ต่อเอง** | สแกนครั้งเดียว ครั้งต่อไปแค่เปิดแอป มันหาจอรถและเชื่อมให้เอง หลุดก็ต่อกลับเอง |
| 🎨 **ปรับได้ทุกอย่าง** | 13 ชุดสี บันทึกธีมของตัวเองได้ 5 รูปแบบหน้าปัด (รวมเข็มวงโค้งและสปอร์ต) 5 ลายพื้นหลัง 4 ฟอนต์ km/h หรือ mph เตือนความเร็วเกิน รูปพื้นหลัง |
| 🌗 **แอป** | ธีมมืด สว่าง หรือตามระบบ ภาษาไทยและอังกฤษ แอนิเมชันทั้งแอป |
| 🔒 **ปลอดภัย** | ไม่ใช้อินเทอร์เน็ต ไม่มีบัญชี ไม่เก็บสถิติ รหัส Wi-Fi เก็บใน Keychain |

ค่าภาพทั้งหมดตั้งไว้ให้ดีที่สุดแล้ว ไม่ต้องเข้าไปปรับเอง ถ้าอยากปรับจริงๆ อยู่ใน ตั้งค่า › ขั้นสูง

## ต้องมีอะไรบ้าง

- iPhone ที่เป็น iOS 16 ขึ้นไป
- รถที่จอมี QR สำหรับต่อมือถือ ทดสอบโปรโตคอลกับ Zontes 125X/150X ส่วนรุ่นอื่นที่ใช้จอ Carbit แบบเดียวกันน่าจะใช้ได้ แต่ยังไม่ได้ลอง
- คอม Windows หรือ Mac ไว้ลงแอป

---

## ติดตั้ง

**1. โหลดแอป**
เข้าหน้า [Releases](../../releases/latest) แล้วโหลด `ZScreen.ipa`

**2. ลงโปรแกรมบนคอม (Windows)**
- iTunes และ iCloud **ตัวที่โหลดจากเว็บ Apple** ห้ามใช้ตัวจาก Microsoft Store
- [Sideloadly](https://sideloadly.io) โหลดจากเว็บนี้เท่านั้น เพราะเว็บปลอมมีเยอะ

ถ้าเครื่องมี iTunes ตัวจาก Microsoft Store อยู่ ให้ถอนออกก่อน (PowerShell แบบ Run as administrator):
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

---

## ใช้งาน

**ครั้งแรก**: เปิดแอป แล้วกด **อนุญาตทั้งหมด** (เครือข่ายเฉพาะที่ ตำแหน่ง กล้อง ต้องอนุญาตครบ)

**ที่รถ (ทำครั้งเดียว)**
1. เปิดเมนูฉายจอบนรถจนขึ้น QR
2. กด **สแกน QR** ถ้าจอรถสว่างจนกล้องจับไม่ติด ให้เลื่อนแสงกล้องลง หรือถ่ายรูปจอแล้วกด "จากรูป"
3. แอปจะคัดลอกรหัส Wi-Fi ให้เอง ไปที่ ตั้งค่า › Wi-Fi เลือก Wi-Fi ของรถแล้ววางรหัส
4. กลับมาที่แอป ภาพจะขึ้นจอรถเอง

**ครั้งต่อไป**: ติดรถ แล้วเปิดแอป จบ

**Mirror**: เชื่อมต่อในหน้าหลักให้ขึ้น LIVE ก่อน แล้วไปแท็บ Mirror › แตะปุ่มวงกลม › เลือก ZScreen › Start Broadcast แล้วหมุน iPhone เป็นแนวนอน ภาพจะสลับบนการเชื่อมต่อเดิม ไม่ต้องดับรถ

> ภาพลื่นที่สุดตอนจอ iPhone เปิดอยู่ ถ้าจะเก็บแบต ให้กด **หรี่จอ** แทนการล็อกจอ
> ตอนล็อกจอ iOS ไม่ให้ใช้ชิปเข้ารหัสวิดีโอ แอปจึงสลับไปใช้ตัวสำรอง ซึ่งภาพจะหนักกว่า

---

## อัปเดต

**ใช้ไฟล์จาก Releases**: โหลด `ZScreen.ipa` ตัวใหม่ แล้วลงทับด้วย Sideloadly ไม่ต้องลบตัวเก่า

**แก้โค้ดใน fork ของตัวเอง**: อัปไฟล์ผ่านหน้าเว็บ (Add file › Upload files) แล้วลากโฟลเดอร์ทับได้เลย
ไฟล์ชื่อเดียวกันจะถูกแทนที่ GitHub Actions จะ build และปล่อยไฟล์ใหม่ใน Releases ให้เอง
ส่วน `.github/workflows/build-ios.yml` ต้องแก้ผ่านปุ่มดินสอ เพราะเว็บไม่รับโฟลเดอร์ที่ขึ้นต้นด้วยจุด

---

## ข้อจำกัด

- **ต่อ Wi-Fi รถเองไม่ได้**: Apple ID ฟรีไม่มีสิทธิ์นี้ ต้องต่อเองในครั้งแรก หลังจากนั้น iPhone จะต่อให้เอง
- **Mirror หยุดตอนล็อกจอ**: iOS บังคับ แอปจึงสลับไปส่งหน้าปัดแทน
- **ไม่มีข้อมูลจากตัวรถ** (น้ำมัน รอบเครื่อง): จอรถส่งมาแค่การสัมผัส ความเร็วในแอปจึงมาจาก GPS ซึ่งอัปเดตประมาณวินาทีละครั้ง
- **อย่าปัดปิดแอป**: ถ้าปัดทิ้งจากตัวสลับแอป การเชื่อมต่อจะหยุด

## ความเป็นส่วนตัว

แอปไม่ส่งข้อมูลออกอินเทอร์เน็ต และรับการเชื่อมต่อเฉพาะจากจอรถตัวที่ตอบแอปเท่านั้น
ข้อมูลทั้งหมดอยู่ในเครื่อง รายละเอียดอยู่ใน [SECURITY.md](SECURITY.md)

---

## ทำงานยังไง

```
iPhone ──probe :10930──▶ จอรถ
iPhone ◀──เชื่อมกลับ :10920-10922── จอรถ   (จับมือ + ลายเซ็น RSA)
iPhone ◀──"ขอเฟรมถัดไป"──── จอรถ
iPhone ──H.264 1 เฟรม──▶ จอรถ             (วนไปเรื่อยๆ)
```

- แอปทำภาพตอนจอรถขอเฟรมพอดี ภาพที่ส่งจึงเป็นภาพล่าสุดเสมอ ไม่มีเฟรมเก่าค้างคิว
- ตอนเปิดจอใช้ hardware encoder ของ iPhone พอล็อกจอจะสลับไปใช้ encoder ที่เขียนเอง
  ซึ่งส่งเฉพาะช่องภาพที่เปลี่ยน เฟรมที่ไม่มีอะไรเปลี่ยนมีขนาดประมาณ 10 ไบต์
- ความเร็ว GPS ผ่านตัวกรอง ตัดค่าที่แกว่งตอนจอด และถ้าสัญญาณหายเกิน 2.5 วินาทีจะกลับเป็น 0

```
ios/MotoLink/               แอป (SwiftUI)  ชื่อโฟลเดอร์และ bundle id ยังเป็น MotoLink เพื่อให้ลงทับเวอร์ชันเก่าได้
ios/Broadcast/              ส่วนเสริม Mirror (ReplayKit)
ios/Packages/EasyConnKit/   โปรโตคอล, encoder, ตัวกรองความเร็ว, จอจำลอง + เทส
tools/                      ทดสอบกับรถด้วยคอม (Python)
design/                     ไอคอนและโลโก้ (SVG + สคริปต์สร้าง)
```

**ทดสอบกับรถด้วยคอม** (ไม่ต้องใช้ iPhone): ต่อคอมเข้า Wi-Fi รถ แล้วรันในโฟลเดอร์ `tools` (ต้องมี ffmpeg)
```
pip install -r requirements.txt
```
```
python dash_test.py
```
ไม่มีรถ ให้รัน `python fake_dash.py` ในอีกหน้าต่างก่อน แล้วใช้ `python dash_test.py --host 127.0.0.1`

---

## เครดิต

โปรโตคอล EasyConn/Carbit มาจากการ reverse engineering ของโปรเจกต์เหล่านี้
- [OpenCfMoto](https://github.com/zanderp/open-cfmoto) โดย zanderp
- [RideScreen AA](https://github.com/mgb1982/ridescreen-aa) โดย mgb1982 ซึ่งเพิ่มการรองรับ Zontes
- [Zoontes_Navigate](https://github.com/james0058/Zoontes_Navigate) ส่วน Swift ของโปรโตคอลที่ใช้เป็นฐาน

ส่วนที่เขียนขึ้นใหม่ในโปรเจกต์นี้: encoder ตอนจอดับ, การส่งภาพตามจังหวะที่จอขอ, ตัวกรองความเร็ว, ระบบปรับหน้าปัด และหน้าตาแอปทั้งหมด

## สัญญาอนุญาต

GNU AGPL-3.0 เหมือนโปรเจกต์ต้นทาง ([LICENSE](LICENSE)) ใช้ แก้ และแจกต่อได้ แต่ต้องเปิดซอร์สภายใต้เงื่อนไขเดียวกัน

ไม่มีส่วนเกี่ยวข้องกับ Zontes, CFMoto หรือ Carbit ชื่อเหล่านี้เป็นเครื่องหมายการค้าของเจ้าของ
ใช้งานตามความเสี่ยงของตัวเอง และอย่าเล่นมือถือระหว่างขับขี่

---

<a id="english"></a>
## English

**ZScreen** streams a dashboard (GPS speed, clock, heading, trip, battery) or the whole iPhone screen to
motorcycle TFT dashes that use EasyConn/Carbit (the ones that show a pairing QR code). It is built for
the Zontes 125X/150X.

- Scan the QR once and join the bike's Wi-Fi (the password is copied for you). After that, opening the app is enough: it finds the dash, connects, and reconnects on its own.
- Frames are rendered when the dash asks for one, so what reaches the bike is always the newest picture, with no queued frames.
- The speed is filtered: GPS jitter at a standstill reads 0, and a lost fix drops to 0 after 2.5 s.
- Streaming keeps going with the phone locked. When iOS takes the hardware encoder away, a small software H.264 encoder (I_PCM + P_Skip) takes over.
- A welcome sweep plays on the bike when it connects, and an LED-style speed bar, phone battery and charging state sit on the dashboard.
- Mirror rides on the link that is already open: the broadcast extension hands its H.264 to the app over loopback, so the dash never reconnects (no more frozen bike).
- When a Mirror broadcast ends on lock, the bike switches to the dashboard.
- Video settings come tuned. Overrides live in Settings › Advanced.

Install `ZScreen.ipa` from [Releases](../../releases/latest) with [Sideloadly](https://sideloadly.io). It needs iOS 16 or later. Free Apple IDs need a re-install every 7 days.

The protocol work comes from [OpenCfMoto](https://github.com/zanderp/open-cfmoto),
[RideScreen AA](https://github.com/mgb1982/ridescreen-aa) and
[Zoontes_Navigate](https://github.com/james0058/Zoontes_Navigate). Licensed AGPL-3.0. Not affiliated with
Zontes, CFMoto or Carbit.
