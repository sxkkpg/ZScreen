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
  <a href="#-แก้ปัญหา">แก้ปัญหา</a> ·
  <a href="#-english">English</a>
</p>

---

ZScreen เป็นแอป iPhone สำหรับจอรถที่ใช้ระบบ **EasyConn / Carbit** คือจอที่ขึ้น QR ให้สแกนตอนจะต่อมือถือ
ทำมาเพื่อ **Zontes 125X / 150X** เป็นหลัก เป็นโปรเจกต์ส่วนตัว ไม่ใช่แอปทางการ และไม่มีบน App Store

## ✨ ทำอะไรได้

**หน้าปัดบนจอรถ**
- ความเร็วจาก GPS พร้อมขีดวัด ขีดเป็นสีขาว ค่อยๆ ไล่เป็นสีเหลืองที่ 80 และสีแดงที่ 100 km/h ขีดส่วนสีแดงกะพริบเตือน ตั้งจุดเปลี่ยนสีให้ตรงกับรถตัวเองได้
- แถบข้อมูลด้านล่าง: นาฬิกา ทิศ อุณหภูมิและสภาพอากาศ ระยะทริป เวลาขี่ ความเร็วเฉลี่ย ความเร็วสูงสุด ความสูง และแบตมือถือ เลือกเปิด/ปิดได้ทีละอย่าง
- รถจอดนิ่ง ความเร็วขึ้น 0 ทันที
- ล็อกจอ iPhone ระหว่างขี่ได้ ภาพยังส่งต่อ

**แชร์จอ (Mirror)**
- ส่งทั้งจอ iPhone ขึ้นรถ ใช้กับ Google Maps, Apple Maps หรือ Waze ได้
- สลับจากหน้าปัดเป็นแชร์จอบนการเชื่อมต่อเดิม จอรถจึงไม่ต้องต่อใหม่
- ล็อกจอเมื่อไหร่ จอรถจะกลับเป็นหน้าปัดเอง

**ปรับแต่ง**
- หน้าปัด 8 แบบ: สปอร์ต, ดิจิทัล, แถบตั้ง, วงแหวน, เข็มวงโค้ง, มินิมอล, ตัวเลขใหญ่, คลาสสิก
- ชุดสีสำเร็จ 13 แบบ หรือเลือกสีเองแล้วบันทึกเป็นธีมของตัวเอง
- ลายพื้นหลัง 5 แบบ หรือใช้รูปของตัวเอง
- ฟอนต์ 4 แบบ หน่วยเลือกได้ทั้ง km/h และ mph
- ตอนเชื่อมต่อ จอรถจะเล่นแอนิเมชันต้อนรับ หรือใช้คลิปของตัวเองยาวไม่เกิน 8 วินาทีก็ได้
- ปรับแล้วเห็นภาพตัวอย่างทันที

## 📱 ต้องมีอะไรบ้าง

- iPhone ที่เป็น iOS 16 ขึ้นไป
- รถที่จอมี QR สำหรับต่อมือถือ ทดสอบกับ Zontes 125X/150X ส่วนรุ่นอื่นที่ใช้จอ Carbit แบบเดียวกันน่าจะใช้ได้ แต่ยังไม่ได้ลอง
- คอม Windows หรือ Mac ไว้ลงแอป

## 📦 ติดตั้ง

**1. โหลดแอป**
เข้าหน้า [Releases](../../releases/latest) แล้วโหลดไฟล์ `ZScreen.ipa`

**2. ลงโปรแกรมบนคอม (Windows)**
- iTunes และ iCloud ตัวที่โหลดจากเว็บ Apple (ไม่ใช่ตัวจาก Microsoft Store)
- [Sideloadly](https://sideloadly.io) โหลดจากเว็บนี้เท่านั้น เพราะมีเว็บปลอมเยอะ

**3. ลงเข้า iPhone**
1. เสียบสาย แล้วกด "เชื่อถือ" บน iPhone
2. ลาก `ZScreen.ipa` ใส่ Sideloadly ใส่ Apple ID แล้วกด **Start** (แนะนำให้ใช้ Apple ID สำรอง)
3. ที่ iPhone
   - ตั้งค่า › ความเป็นส่วนตัวและความปลอดภัย › **โหมดนักพัฒนา** › เปิด แล้วรีสตาร์ต
   - ตั้งค่า › ทั่วไป › VPN และการจัดการอุปกรณ์ › กด Apple ID ที่ใช้ › **เชื่อถือ**

> ถ้าใช้ Apple ID ฟรี แอปจะหมดอายุทุก 7 วัน ครบแล้วเสียบสายกด Start ใหม่ การตั้งค่าในแอปยังอยู่ครบ

**อัปเดตเวอร์ชันใหม่** โหลด `ZScreen.ipa` ตัวล่าสุดจาก Releases แล้วลงทับด้วย Sideloadly ได้เลย ไม่ต้องลบตัวเก่า

## 🏍️ ใช้งาน

**ครั้งแรก** เปิดแอปแล้วกด **อนุญาตทั้งหมด** ต้องอนุญาตครบทั้ง 3 อย่าง:
- **เครือข่ายเฉพาะที่** ใช้ค้นหาและส่งภาพไปที่จอรถ
- **ตำแหน่ง** ใช้วัดความเร็ว และให้แอปทำงานต่อได้ตอนล็อกจอ
- **กล้อง** ใช้สแกน QR

**ที่รถ (ทำครั้งเดียว)**
1. บนรถ กดปุ่ม **SET ค้างไว้** จนจอขึ้นหน้า QR
2. กด **สแกน QR** แล้วเล็งไปที่จอรถ แอปจะปรับแสงให้เอง
3. แอปคัดลอกรหัส Wi-Fi ให้แล้ว ไปที่ ตั้งค่า › Wi-Fi เลือก Wi-Fi ของรถแล้ววางรหัส
4. กลับมาที่แอป รอจนขึ้น **LIVE**

**ครั้งต่อไป** ติดรถ → กดปุ่ม **SET ค้างไว้** ให้ขึ้นหน้า QR (จอรถจะรับการเชื่อมต่อเฉพาะตอนเปิดหน้านี้ ต้องทำทุกครั้งที่ติดรถ) → เปิดแอป แอปจะเชื่อมต่อให้เอง

**แชร์จอ** กดเชื่อมต่อให้ขึ้น LIVE ก่อน แล้วไปแท็บ Mirror › **เริ่มแชร์จอ** › Start Broadcast จากนั้นเปิดแอปนำทาง แล้วหมุน iPhone เป็นแนวนอน

**ปรับหน้าปัด** ไปที่ ตั้งค่า › หน้าปัดบนจอรถ

> ถ้าอยากให้ภาพลื่นที่สุด ให้เปิดจอ iPhone ค้างไว้ แล้วกด **หรี่จอ** แทนการล็อกจอ

## 🔧 แก้ปัญหา

| อาการ | วิธีแก้ |
|---|---|
| หาจอรถไม่เจอ | กด SET บนรถค้างไว้ให้ขึ้นหน้า QR แล้วเปิดค้างไว้ · iPhone ต้องต่อ Wi-Fi ของรถ ไม่ใช่เน็ตบ้าน · เปิด ตั้งค่า › ZScreen › เครือข่ายเฉพาะที่ |
| สแกน QR ไม่ติด | เล็งค้างไว้สักครู่ หรือถ่ายรูปจอรถแล้วกด "จากรูป" |
| แชร์จอแล้วจอรถค้าง | กดเชื่อมต่อให้ขึ้น LIVE ก่อนแล้วค่อยแชร์จอ ถ้าจอรถค้างไปแล้ว ให้ดับรถแล้วติดใหม่หนึ่งครั้ง |
| ล็อกจอแล้วภาพหยุด | อนุญาตตำแหน่ง · อย่าปัดปิดแอป · ปิดโหมดประหยัดพลังงานระหว่างขี่ |
| แอปเปิดไม่ขึ้นหลัง 7 วัน | เสียบสายแล้วลงทับด้วย Sideloadly ใหม่ |
| ความเร็วไม่ตรงกับไมล์รถ | ไมล์รถส่วนใหญ่ตั้งให้บอกเกินจริงประมาณ 5–10% ตัวเลขจาก GPS ใกล้เคียงความเร็วจริงมากกว่า |

ในแอปมีคู่มือแก้ปัญหาที่ ตั้งค่า › ช่วยเหลือ

## ⚠️ ข้อจำกัด

- **ไม่มีรอบเครื่อง น้ำมัน หรือเกียร์** จอรถไม่ส่งข้อมูลเหล่านี้ออกมา ขีดวัดทุกแบบจึงอ่านจากความเร็ว GPS ซึ่งอัปเดตประมาณวินาทีละครั้ง
- **ต้องต่อ Wi-Fi รถเองครั้งแรก** Apple ID ฟรีไม่มีสิทธิ์ให้แอปต่อ Wi-Fi เอง หลังจากนั้น iPhone จะต่อให้เอง
- **แชร์จอหยุดตอนล็อกจอ** เป็นข้อบังคับของ iOS แอปจึงสลับไปส่งหน้าปัดแทน
- **อุณหภูมิต้องมีเน็ตมือถือ** ถ้าไม่มีสัญญาณ ช่องอุณหภูมิจะไม่ขึ้น

## 🔒 ความเป็นส่วนตัว

- ไม่มีบัญชีและไม่เก็บสถิติ
- ใช้อินเทอร์เน็ตอย่างเดียวคือดึงอุณหภูมิจาก open-meteo.com ทุกประมาณ 15 นาที โดยส่งพิกัดแบบหยาบราว 1 กม. ถ้าไม่ต้องการ ปิดได้ในหน้าปรับแต่งหน้าปัด
- รับการเชื่อมต่อจากจอรถตัวที่ตอบแอปเท่านั้น
- รหัส Wi-Fi รถเก็บใน Keychain ของเครื่องนี้เท่านั้น ลบแอปแล้วข้อมูลหายหมด

รายละเอียดอยู่ใน [SECURITY.md](SECURITY.md)

## 🙏 เครดิต

ข้อมูลการทำงานของระบบ EasyConn/Carbit มาจากโปรเจกต์เหล่านี้:
- [OpenCfMoto](https://github.com/zanderp/open-cfmoto) โดย zanderp
- [RideScreen AA](https://github.com/mgb1982/ridescreen-aa) โดย mgb1982 ซึ่งเพิ่มการรองรับ Zontes
- [Zoontes_Navigate](https://github.com/james0058/Zoontes_Navigate)

## 📄 สัญญาอนุญาต

GNU AGPL-3.0 ([LICENSE](LICENSE)) ใช้ แก้ไข และแจกต่อได้ แต่ต้องเปิดซอร์สภายใต้เงื่อนไขเดียวกัน

ไม่มีส่วนเกี่ยวข้องกับ Zontes, CFMoto หรือ Carbit ชื่อเหล่านี้เป็นเครื่องหมายการค้าของเจ้าของ
ใช้งานตามความเสี่ยงของตัวเอง และอย่าเล่นมือถือระหว่างขับขี่

---

## 🌐 English

**ZScreen** shows a dashboard or your whole iPhone screen on motorcycle TFT dashes that use
EasyConn/Carbit, the ones that show a pairing QR code. It is built for the Zontes 125X/150X.

- **Dashboard:** GPS speed with a gauge that goes white → yellow (80) → red (100 km/h). The marks are adjustable, and the red part flashes.
- **Info strip:** clock, heading, temperature, trip, ride time, average, max, altitude and battery.
- **Screen sharing:** works with navigation apps and switches over the open link, so the bike doesn't freeze.
- **Customising:** 8 layouts, 13 colour presets plus your own themes, backgrounds, fonts, and a welcome animation or your own clip.
- **Setup:** scan the QR once. On every ride, hold the bike's SET button until the QR page shows, then open the app and it connects on its own.

To install, download `ZScreen.ipa` from [Releases](../../releases/latest) and install it with [Sideloadly](https://sideloadly.io).
It needs iOS 16 or later. On a free Apple ID you have to re-install every 7 days.

The only Internet use is the temperature, from open-meteo.com, with your position rounded to about 1 km. You can turn it off.
There is no RPM, fuel or gear, because the dash doesn't send them.

Protocol work comes from [OpenCfMoto](https://github.com/zanderp/open-cfmoto),
[RideScreen AA](https://github.com/mgb1982/ridescreen-aa) and
[Zoontes_Navigate](https://github.com/james0058/Zoontes_Navigate). Licensed AGPL-3.0. ZScreen is not affiliated with
Zontes, CFMoto or Carbit.
