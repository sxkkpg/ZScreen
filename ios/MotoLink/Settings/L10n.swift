import Foundation

enum L: String {
    case tabHome, tabMirror, tabSettings

    case connect, stop, dim, resetTrip, tapToWake, previewHint, waitingFirstFrame
    case setupTitle, scanQR, rescan, step2Title, step3Title, doIt, copyPassword, openWifi, refreshIP
    case connectedBanner, phone, replayIntro
    case notOnWifi, speed, trip, encoder, sending, waitingGPS, hardware, screenOff
    case lockTipTitle, lockTipBody

    case stIdle, stProbing, stWaiting, stHandshake, stStreaming, stFailed

    case mirrorTitle, mirrorBody, mirrorPicture, fitFit, fitFill, flipRotation, mirrorRotateHint
    case mirrorConnectFirst, mirrorOnLink, mirrorStart, mirrorStopShare, bikeSection, appSection
    case mirrorLimitTitle, mirrorLimitBody, mirrorFallback, mirrorFallbackHint, mirrorActive, mirrorInactive

    case appearance, appearanceSystem, appearanceDark, appearanceLight, language, languageSystem
    case appColor, dashSection, dashTheme, dashColors, colorBackground, colorText, colorSecondary, colorAccent, colorAlert
    case layoutArc, layoutSport, bgStyle, bgSolid, bgGradient, bgGlow, bgCarbon, bgGrid
    case connectionHint, permissionsHint, styleSection
    case mirrorJoining
    case capStop, capDimTrip, capScan, capConnect, capMirrorStart, capMirrorStop
    case layoutRing, layoutDigital, layoutColumn, layoutHint
    case myThemes, myThemesHint, saveTheme, deleteTheme, myThemeName
    case layout, layoutClassic, layoutBig, layoutMinimal, font, fontStandard, fontRounded, fontMono, fontCondensed
    case unit, clock24, fields, fieldClock, fieldHeading, fieldTrip, fieldMax, fieldBattery, fieldSpeedBar, welcomeAnim
    case speedAlert, speedAlertOff, background, choosePhoto, removePhoto, photoOpacity, safeArea, safeAreaHint
    case connection, bikeWifi, autoConnect, bikeIP, bikeIPPlaceholder, keepScreenOn
    case video, dashFps, dashKbps, mirrorFps, mirrorKbps, keyframe, forceSoftware, videoHint
    case permissions, permCamera, permLocation, permNetwork, allow, openAppSettings
    case help, log, showOnboarding, about, version, sourceCode, credits, license, resetSettings, resetConfirm
    case presets, preview, done
    case advanced, advancedHint, recommendedVideo, recommendedActive, support, lookSection

    case obTagline, obF1, obF2, obF3, obF4, obStart, obPermTitle, obPermBody, obNetDetail, obLocDetail, obCamDetail, obAllowAll, obDone

    case dashWaitGPS, dashTrip, dashMax, dashBattery, dashRideTime, dashAltitude, dashAvg, fieldAvg
    case fieldTemp, fieldRideTime, fieldAltitude, gaugeSection, gaugeHint, gaugeMax, warnFrom, redFrom, blinkNearMax, colorWarn
    case welcomeSection, clipChoose, clipReplace, clipUse, clipRemove, clipHint, clipFailed

    case qrInvalid, qrSaved, qrSavedCopied, passwordCopied, wifiDirectWarn

    case scanTitle, scanHint, scanBrightness, scanZoom, scanFromPhoto, scanPaste, scanPastePlaceholder
    case scanNoCamera, scanNoQRInPhoto, cancel, ok, lnDenied, sampleValues

    case hintScanFirst, hintJoinWifi, hintProbingLong, hintWaitingLong, hintStreaming
    case helpTitle, helpLink, helpSubtitle, appFontNote, mirrorStep1, mirrorStep2, mirrorStep3
    case q1, a1, q2, a2, q3, a3, q4, a4, q5, a5, q6, a6, q7, a7, q8, a8, q9, a9

    func text(_ lang: AppSettings.Language) -> String {
        let pair = L.table[self] ?? (rawValue, rawValue)
        return Self.isThai(lang) ? pair.0 : pair.1
    }

    static func isThai(_ lang: AppSettings.Language) -> Bool {
        switch lang {
        case .th: return true
        case .en: return false
        case .system: return Locale.preferredLanguages.first?.hasPrefix("th") ?? false
        }
    }

    private static let table: [L: (String, String)] = [
        .tabHome: ("หน้าหลัก", "Home"),
        .connectedBanner: ("เชื่อมต่อจอรถแล้ว", "Connected to the bike"),
        .phone: ("มือถือ", "Phone"),
        .replayIntro: ("ดูแอนิเมชันต้อนรับ", "Play welcome animation"),
        .tabMirror: ("Mirror", "Mirror"),
        .tabSettings: ("ตั้งค่า", "Settings"),

        .connect: ("เชื่อมต่อจอรถ", "Connect to bike"),
        .stop: ("หยุด", "Stop"),
        .dim: ("หรี่จอ", "Dim screen"),
        .resetTrip: ("รีเซ็ตทริป", "Reset trip"),
        .tapToWake: ("แตะเพื่อเปิดจอ", "Tap to wake"),
        .previewHint: ("ภาพบนจอรถจะแสดงตรงนี้", "The bike screen shows up here"),
        .waitingFirstFrame: ("รอภาพแรก…", "Waiting for the first frame…"),
        .setupTitle: ("ตั้งค่าครั้งแรก", "First-time setup"),
        .scanQR: ("สแกน QR บนจอรถ", "Scan the QR on the bike"),
        .rescan: ("สแกนใหม่", "Rescan"),
        .step2Title: ("ต่อ Wi-Fi รถ", "Join the bike's Wi-Fi"),
        .step3Title: ("ทุกครั้งที่ติดรถ: กด SET ค้างให้ขึ้นหน้า QR แล้วแอปจะเชื่อมต่อเอง", "Every ride: hold SET until the QR page shows; the app connects on its own"),
        .doIt: ("ตัวเลือก", "Do"),
        .copyPassword: ("คัดลอกรหัส Wi-Fi", "Copy Wi-Fi password"),
        .openWifi: ("เปิดหน้า Wi-Fi", "Open Wi-Fi settings"),
        .refreshIP: ("อัปเดต IP", "Refresh IP"),
        .notOnWifi: ("ไม่ได้ต่อ Wi-Fi", "Not on Wi-Fi"),
        .speed: ("ความเร็ว", "Speed"),
        .trip: ("ทริป", "Trip"),
        .encoder: ("Encoder", "Encoder"),
        .sending: ("ส่งภาพ", "Sending"),
        .waitingGPS: ("รอ GPS", "Waiting for GPS"),
        .hardware: ("Hardware", "Hardware"),
        .screenOff: ("โหมดจอดับ", "Screen off (CPU)"),
        .lockTipTitle: ("ล็อกจอ iPhone ได้", "You can lock your iPhone"),
        .lockTipBody: ("ล็อกจอได้เลยระหว่างเชื่อมต่อ หน้าปัดจะส่งต่อเอง แถบสีน้ำเงินด้านบนคือ GPS ที่ช่วยให้แอปทำงานอยู่เบื้องหลัง",
                       "Lock the phone while connected. The app switches to a low-power encoder and keeps the dashboard going. The blue indicator is the GPS keeping the app awake."),

        .stIdle: ("ยังไม่เชื่อมต่อ", "Not connected"),
        .stProbing: ("กำลังหาจอรถ…", "Looking for the bike…"),
        .stWaiting: ("จอรถตอบแล้ว รอจอเชื่อมต่อกลับ…", "Bike answered, waiting for it to connect back…"),
        .stHandshake: ("กำลังยืนยันตัวตนกับจอ…", "Handshaking…"),
        .stStreaming: ("กำลังส่งภาพขึ้นจอรถ", "Streaming to the bike"),
        .stFailed: ("ผิดพลาด", "Error"),

        .mirrorTitle: ("แชร์หน้าจอ iPhone ขึ้นจอรถ", "Share your iPhone screen on the bike"),
        .mirrorBody: ("เหมาะกับ Google Maps, Apple Maps, Waze แตะปุ่มด้านล่าง เลือก ZScreen แล้วกด Start Broadcast",
                      "Good for Google Maps, Apple Maps or Waze. Tap the button below, pick ZScreen, then Start Broadcast."),
        .mirrorPicture: ("ภาพ", "Picture"),
        .fitFit: ("พอดีจอ", "Fit"),
        .fitFill: ("เต็มจอ (ตัดขอบ)", "Fill (crop)"),
        .flipRotation: ("ภาพแนวนอนกลับหัว ให้สลับทิศ", "Landscape upside down? Flip it"),
        .mirrorRotateHint: ("หมุน iPhone เป็นแนวนอน แผนที่จะเต็มจอรถพอดี เปลี่ยนค่านี้แล้วให้เริ่มแชร์จอใหม่",
                            "Turn the iPhone sideways for a full-width map. Restart sharing after changing this."),
        .mirrorLimitTitle: ("ล็อกจอระหว่าง Mirror", "Locking during Mirror"),
        .mirrorLimitBody: ("iOS หยุดการแชร์จอทุกครั้งที่ล็อกเครื่อง แอปนี้จึงสลับไปส่งหน้าปัดแทนให้อัตโนมัติ ปลดล็อกแล้วกด Broadcast อีกครั้งเพื่อกลับมาเป็น Mirror",
                           "iOS ends screen sharing whenever the phone locks. ZScreen then switches the bike to the dashboard automatically. Unlock and start the broadcast again to go back to Mirror."),
        .mirrorFallback: ("ล็อกจอแล้วสลับเป็นหน้าปัดอัตโนมัติ", "Switch to dashboard when the phone locks"),
        .mirrorFallbackHint: ("ต้องอนุญาตตำแหน่งไว้ แอปจึงทำงานเบื้องหลังได้", "Needs location access so the app can stay awake."),
        .mirrorActive: ("กำลังแชร์หน้าจออยู่", "Screen sharing is on"),
        .mirrorInactive: ("ยังไม่ได้แชร์หน้าจอ", "Not sharing the screen"),

        .appearance: ("ธีมแอป", "App theme"),
        .appearanceSystem: ("ตามระบบ", "System"),
        .appearanceDark: ("มืด", "Dark"),
        .appearanceLight: ("สว่าง", "Light"),
        .language: ("ภาษา", "Language"),
        .languageSystem: ("ตามระบบ", "System"),
        .appColor: ("สีหลักของแอป", "App accent colour"),
        .dashSection: ("หน้าปัดบนจอรถ", "Bike dashboard"),
        .dashTheme: ("ชุดสี", "Colour set"),
        .dashColors: ("สีแต่ละส่วน", "Colours"),
        .colorBackground: ("พื้นหลัง", "Background"),
        .colorText: ("ตัวเลขหลัก", "Main text"),
        .colorSecondary: ("ตัวหนังสือรอง", "Secondary text"),
        .colorAccent: ("สีเน้น", "Accent"),
        .colorAlert: ("สีเตือน", "Alert"),
        .layout: ("รูปแบบ", "Layout"),
        .layoutClassic: ("คลาสสิก", "Classic"),
        .layoutBig: ("ตัวเลขใหญ่", "Big speed"),
        .layoutMinimal: ("มินิมอล", "Minimal"),
        .font: ("ฟอนต์", "Font"),
        .fontStandard: ("มาตรฐาน", "Standard"),
        .fontRounded: ("มน", "Rounded"),
        .fontMono: ("โมโน", "Monospaced"),
        .fontCondensed: ("แคบ", "Condensed"),
        .unit: ("หน่วยความเร็ว", "Speed unit"),
        .clock24: ("นาฬิกา 24 ชั่วโมง", "24-hour clock"),
        .fields: ("ข้อมูลที่แสดง", "Shown on the dash"),
        .fieldClock: ("นาฬิกา", "Clock"),
        .fieldHeading: ("ทิศ", "Heading"),
        .fieldTrip: ("ระยะทริป", "Trip distance"),
        .fieldMax: ("ความเร็วสูงสุด", "Top speed"),
        .fieldBattery: ("แบต iPhone", "iPhone battery"),
        .fieldSpeedBar: ("ขีดบอกความเร็ว", "Speed bar"),
        .layoutArc: ("เข็มวงโค้ง", "Arc gauge"),
        .layoutSport: ("สปอร์ต", "Sport"),
        .bgStyle: ("ลายพื้นหลัง", "Background style"),
        .bgSolid: ("สีเรียบ", "Solid"),
        .bgGradient: ("ไล่สี", "Gradient"),
        .bgGlow: ("แสงเรือง", "Glow"),
        .bgCarbon: ("ลายคาร์บอน", "Carbon"),
        .bgGrid: ("ตาราง", "Grid"),
        .layoutRing: ("วงแหวน", "Ring"),
        .mirrorJoining: ("กำลังเชื่อม Mirror เข้ากับการเชื่อมต่อของแอป รอสักครู่…", "Joining Mirror to the app's bike link…"),
        .capStop: ("หยุดส่งภาพขึ้นจอรถ จอรถจะกลับไปหน้าเดิม", "Stops sending to the bike. The bike screen goes back to its own menu."),
        .capDimTrip: ("หรี่จอมือถือเพื่อประหยัดแบตโดยยังส่งภาพต่อ · เริ่มนับทริปใหม่", "Dim the phone to save battery while still streaming · start a new trip"),
        .capScan: ("บนรถ กดปุ่ม SET ค้างไว้จนจอขึ้นหน้า QR แล้วสแกนครั้งเดียวพอ", "On the bike, hold SET until the QR page shows, then scan it. Once is enough."),
        .capConnect: ("บนรถ กดปุ่ม SET ค้างไว้ให้ขึ้นหน้า QR ทุกครั้งที่ติดรถ ต่อ Wi-Fi รถ แล้วกดปุ่มนี้", "Each time you start the bike, hold SET until the QR page shows, join its Wi-Fi, then tap this."),
        .capMirrorStart: ("ส่งทั้งจอ iPhone ขึ้นรถ ใช้กับแอปนำทางได้ ควรเชื่อมต่อในหน้าหลักให้ขึ้น LIVE ก่อน", "Shows your whole iPhone screen on the bike, for navigation apps. Connect on Home until it shows LIVE first."),
        .capMirrorStop: ("หยุดแชร์ แล้วจอรถจะกลับเป็นหน้าปัด", "Stop sharing and the bike goes back to the dashboard."),
        .styleSection: ("รูปแบบ", "Style"),
        .connectionHint: ("สแกน QR ครั้งเดียวพอ แต่ทุกครั้งที่ติดรถ ต้องกดปุ่ม SET บนรถค้างไว้ให้ขึ้นหน้า QR ก่อน จอรถถึงจะรับการเชื่อมต่อ จากนั้นเปิดแอป แอปจะเชื่อมต่อให้เอง", "Scan the QR once. But every time you start the bike, hold its SET button until the QR page shows, or the bike won't accept a connection. Then open the app and it connects on its own."),
        .permissionsHint: ("ต้องอนุญาตครบทั้งสามอย่าง ถ้าเคยกดไม่อนุญาต ให้แก้ในการตั้งค่าของ iPhone", "All three are needed. If you denied one, change it in the iPhone Settings app."),
        .layoutDigital: ("ดิจิทัล", "Digital"),
        .layoutColumn: ("แถบตั้ง", "Column"),
        .layoutHint: ("แตะเพื่อเลือก ภาพด้านบนจะเปลี่ยนตามทันที กดปุ่มเล่นที่มุมภาพเพื่อดูแอนิเมชันต้อนรับ", "Tap to choose. The preview above changes right away. Tap play on the preview to see the welcome animation."),
        .myThemes: ("ธีมของฉัน", "My themes"),
        .myThemesHint: ("ปรับสีด้านล่างให้ถูกใจแล้วกดบันทึก กดค้างที่ธีมเพื่อลบ", "Tune the colours below, then save. Long-press a theme to delete it."),
        .saveTheme: ("บันทึกสีตอนนี้เป็นธีมของฉัน", "Save current colours as my theme"),
        .deleteTheme: ("ลบธีมนี้", "Delete theme"),
        .myThemeName: ("ธีมของฉัน", "My theme"),
        .welcomeAnim: ("แอนิเมชันต้อนรับตอนเชื่อมต่อ", "Welcome animation on connect"),
        .speedAlert: ("เตือนความเร็วเกิน", "Speed alert"),
        .speedAlertOff: ("ปิด", "Off"),
        .background: ("รูปพื้นหลัง", "Background photo"),
        .choosePhoto: ("เลือกรูป", "Choose photo"),
        .removePhoto: ("เอารูปออก", "Remove photo"),
        .photoOpacity: ("ความชัดของรูป", "Photo strength"),
        .safeArea: ("เว้นขอบล่าง", "Bottom margin"),
        .safeAreaHint: ("แถบล่างของจอรถมีข้อมูลรถทับอยู่ ปรับให้ตัวเลขไม่โดนบัง", "The bike draws its own strip at the bottom. Raise the margin until nothing is hidden."),
        .connection: ("การเชื่อมต่อ", "Connection"),
        .bikeWifi: ("Wi-Fi รถ", "Bike Wi-Fi"),
        .autoConnect: ("เชื่อมต่อเองเมื่อเปิดแอป", "Connect when the app opens"),
        .bikeIP: ("IP จอรถ", "Bike IP"),
        .bikeIPPlaceholder: ("เว้นว่าง = หาเอง", "Empty = automatic"),
        .keepScreenOn: ("ไม่ให้จอ iPhone ดับเอง", "Keep the iPhone screen on"),
        .video: ("ภาพและความลื่น", "Video"),
        .advanced: ("ขั้นสูง", "Advanced"),
        .advancedHint: ("ค่าทั้งหมดตั้งไว้ให้ดีที่สุดแล้ว ไม่ต้องแก้ก็ใช้ได้", "Everything here is already tuned. You don't need to change it."),
        .recommendedVideo: ("ใช้ค่าแนะนำ", "Use recommended"),
        .recommendedActive: ("กำลังใช้ค่าแนะนำ", "Using recommended settings"),
        .support: ("ช่วยเหลือ", "Support"),
        .lookSection: ("หน้าตา", "Look"),
        .dashFps: ("หน้าปัด fps", "Dashboard fps"),
        .dashKbps: ("หน้าปัด kbps", "Dashboard kbps"),
        .mirrorFps: ("Mirror fps", "Mirror fps"),
        .mirrorKbps: ("Mirror kbps", "Mirror kbps"),
        .keyframe: ("Keyframe ทุก (วินาที)", "Keyframe every (s)"),
        .forceSoftware: ("ใช้ encoder จอดับตลอด (ทดสอบ)", "Always use the screen-off encoder (test)"),
        .videoHint: ("แอปส่งภาพตามจังหวะที่จอรถขอ ภาพจึงสดที่สุดเสมอ ถ้าภาพแตกให้ลด kbps",
                     "Frames are made the moment the bike asks, so the picture is always fresh. Blocky picture: lower kbps."),
        .permissions: ("สิทธิ์", "Permissions"),
        .permCamera: ("กล้อง (สแกน QR)", "Camera (QR scan)"),
        .permLocation: ("ตำแหน่ง (ความเร็ว, ทำงานตอนล็อกจอ)", "Location (speed, works when locked)"),
        .permNetwork: ("เครือข่ายเฉพาะที่ (คุยกับจอรถ)", "Local network (talks to the bike)"),
        .allow: ("อนุญาต", "Allow"),
        .openAppSettings: ("เปิดการตั้งค่าของแอป", "Open app settings"),
        .help: ("ช่วยเหลือ", "Help"),
        .log: ("Log", "Log"),
        .showOnboarding: ("แสดงหน้าแนะนำอีกครั้ง", "Show the intro again"),
        .about: ("เกี่ยวกับ", "About"),
        .version: ("เวอร์ชัน", "Version"),
        .sourceCode: ("ซอร์สโค้ด", "Source code"),
        .credits: ("ที่มาของโปรโตคอล", "Protocol credits"),
        .license: ("สัญญาอนุญาต", "License"),
        .resetSettings: ("คืนค่าเริ่มต้นทั้งหมด", "Reset all settings"),
        .resetConfirm: ("คืนค่าการตั้งค่าทั้งหมด? Wi-Fi ที่สแกนไว้จะยังอยู่", "Reset every setting? The scanned Wi-Fi stays."),
        .presets: ("ชุดสำเร็จรูป", "Presets"),
        .preview: ("ตัวอย่าง", "Preview"),
        .done: ("เสร็จ", "Done"),

        .obTagline: ("หน้าปัดและแผนที่จาก iPhone ขึ้นจอ Zontes 125X / 150X ผ่าน Wi-Fi ของรถ",
                     "Your iPhone's dashboard and maps on the Zontes 125X / 150X screen, over the bike's Wi-Fi."),
        .obF1: ("หน้าปัด: ความเร็ว นาฬิกา ทิศ ทริป", "Dashboard: speed, clock, heading, trip"),
        .obF2: ("ล็อกจอ iPhone ได้ ภาพยังส่งต่อ", "Lock the iPhone, the dashboard keeps going"),
        .obF3: ("Mirror: เอา Google Maps หรือ Waze ขึ้นจอรถ", "Mirror: Google Maps or Waze on the bike"),
        .obF4: ("ธีม หน้าปัด และพื้นหลัง ปรับได้ตามใจ", "Themes, gauges and backgrounds, all yours"),
        .obStart: ("เริ่มตั้งค่า", "Get started"),
        .obPermTitle: ("สิทธิ์ที่ต้องใช้", "Permissions"),
        .obPermBody: ("ZScreen ต้องใช้สิทธิ์ 3 อย่างนี้ กด อนุญาตทั้งหมด แล้วกดอนุญาตทุกกล่องที่ iPhone ถาม", "ZScreen needs these three. Tap Allow all, then allow every prompt the iPhone shows."),
        .obNetDetail: ("ใช้ค้นหาและส่งภาพไปที่จอรถ ถ้าไม่อนุญาตจะหาจอรถไม่เจอ", "Finds the bike and sends the picture. Without it the bike can't be found."),
        .obLocDetail: ("ใช้วัดความเร็ว และให้แอปส่งภาพต่อได้ตอนล็อกจอ", "Measures speed and keeps streaming while the phone is locked."),
        .obCamDetail: ("ใช้สแกน QR บนจอรถครั้งแรกครั้งเดียว", "Scans the QR on the bike screen, once."),
        .obAllowAll: ("อนุญาตทั้งหมด", "Allow all"),
        .obDone: ("เสร็จแล้ว", "Done"),

        .dashWaitGPS: ("รอ GPS", "NO GPS"),
        .dashTrip: ("ทริป", "TRIP"),
        .dashMax: ("สูงสุด", "MAX"),
        .dashBattery: ("แบต", "BAT"),
        .dashRideTime: ("เวลาขี่", "RIDE"),
        .dashAltitude: ("สูง", "ALT"),
        .dashAvg: ("เฉลี่ย", "AVG"),
        .fieldAvg: ("ความเร็วเฉลี่ย", "Average speed"),
        .fieldTemp: ("อุณหภูมิและสภาพอากาศ", "Temperature and weather"),
        .fieldRideTime: ("เวลาขี่", "Ride time"),
        .fieldAltitude: ("ความสูงจากระดับน้ำทะเล", "Altitude"),
        .gaugeSection: ("ขีดวัดและโซนสี", "Gauge and colour zones"),
        .gaugeHint: ("ตั้งความเร็วสูงสุดให้ตรงกับรถ ขีดจะเป็นสีขาวแล้วไล่เป็นสีเหลืองและสีแดงตามจุดที่ตั้งไว้ พอเข้าโซนแดง ขีดส่วนสีแดงจะกะพริบ", "Set the top of the scale to match your bike. The bar is white, then blends into yellow and red at the marks you set. In the red zone the red part flashes."),
        .gaugeMax: ("ความเร็วสูงสุดของขีด", "Scale top"),
        .warnFrom: ("เริ่มสีเหลือง", "Yellow from"),
        .redFrom: ("เริ่มสีแดง", "Red from"),
        .blinkNearMax: ("กะพริบขีดเมื่อเข้าโซนแดง", "Flash the bar in the red zone"),
        .colorWarn: ("สีโซนเหลือง", "Yellow zone colour"),
        .welcomeSection: ("ตอนเชื่อมต่อ", "On connect"),
        .clipChoose: ("เลือกคลิปต้อนรับของตัวเอง", "Choose your own welcome clip"),
        .clipReplace: ("เปลี่ยนคลิปต้อนรับ", "Replace welcome clip"),
        .clipUse: ("ใช้คลิปแทนแอนิเมชัน", "Use the clip instead of the sweep"),
        .clipRemove: ("ลบคลิป", "Remove clip"),
        .clipHint: ("คลิปจากคลังรูป เล่นได้ยาวสุด 8 วินาที ภาพจะขยายเต็มจอรถแล้วค่อยๆ เปลี่ยนเป็นหน้าปัด ไม่มีเสียง", "A clip from Photos, up to 8 seconds. It fills the bike screen, then fades into the dashboard. No sound."),
        .clipFailed: ("เปิดคลิปนี้ไม่ได้ ลองคลิปอื่นที่สั้นกว่าและเป็นไฟล์ MOV หรือ MP4", "Couldn't open that clip. Try a shorter MOV or MP4."),

        .qrInvalid: ("QR นี้ไม่ใช่ QR ของจอรถ", "This is not a bike pairing QR"),
        .qrSaved: ("บันทึก Wi-Fi รถแล้ว", "Bike Wi-Fi saved"),
        .passwordCopied: ("คัดลอกรหัสแล้ว", "Password copied"),
        .qrSavedCopied: ("บันทึกแล้ว · คัดลอกรหัส Wi-Fi ให้แล้ว ไปต่อ Wi-Fi รถได้เลย", "Saved · Wi-Fi password copied, now join the bike Wi-Fi"),
        .scanTitle: ("สแกน QR บนจอรถ", "Scan the bike's QR"),
        .scanHint: ("เล็ง QR บนจอรถให้อยู่ในกรอบ แอปปรับแสงและซูมให้เอง ถ้ายังไม่ติด ใช้ จากรูป หรือ วางลิงก์",
                    "Point at the QR on the bike screen. Light and zoom adjust on their own. Still nothing? Use Photo or Paste link."),
        .scanBrightness: ("แสงกล้อง", "Camera brightness"),
        .scanZoom: ("ซูม", "Zoom"),
        .scanFromPhoto: ("จากรูป", "From photo"),
        .scanPaste: ("วางลิงก์", "Paste link"),
        .scanPastePlaceholder: ("ลิงก์จาก QR (มี ssid= และ pwd=)", "Link from the QR (has ssid= and pwd=)"),
        .scanNoCamera: ("ใช้กล้องไม่ได้ เปิดสิทธิ์กล้องในการตั้งค่า หรือใช้ปุ่ม จากรูป / วางลิงก์ แทน",
                        "The camera isn't available. Allow camera access in Settings, or use From photo / Paste link."),
        .scanNoQRInPhoto: ("ไม่เจอ QR ในรูปนี้ ลองครอปให้เห็น QR ชัดๆ", "No QR found in that picture. Try a closer crop."),
        .cancel: ("ยกเลิก", "Cancel"),
        .ok: ("ตกลง", "OK"),
        .lnDenied: ("iOS ไม่ให้แอปคุยกับจอรถ เปิด ตั้งค่า > ZScreen > เครือข่ายเฉพาะที่ แล้วลองใหม่",
                    "iOS is blocking the local network. Turn on Settings > ZScreen > Local Network and try again."),
        .sampleValues: ("ตัวอย่าง (ค่าจำลอง)", "Preview (sample values)"),
        .hintScanFirst: ("บนรถ กดปุ่ม SET ค้างไว้จนจอขึ้นหน้า QR แล้วกดสแกน QR ด้านล่าง", "On the bike, hold SET until the QR page shows, then tap Scan QR below."),
        .hintJoinWifi: ("iPhone ยังไม่ได้ต่อ Wi-Fi ของรถ กด ตัวเลือก > คัดลอกรหัส แล้วไปต่อใน ตั้งค่า > Wi-Fi",
                        "The iPhone isn't on the bike's Wi-Fi yet. Tap Do > Copy password, then join it in Settings > Wi-Fi."),
        .hintProbingLong: ("ยังไม่เจอจอรถ ลองกดปุ่ม SET บนรถค้างไว้ให้ขึ้นหน้า QR อีกครั้ง และเช็กว่า iPhone ต่อ Wi-Fi รถอยู่",
                           "Still no bike. Hold SET on the bike again until the QR page shows, and check the iPhone is on the bike Wi-Fi."),
        .hintWaitingLong: ("จอรถตอบแล้วแต่ไม่เชื่อมกลับ ลองออกแล้วเข้าเมนูฉายจอบนรถใหม่ หรือเช็กสิทธิ์เครือข่ายเฉพาะที่",
                           "The bike answered but didn't connect back. Leave and reopen projection on the bike, or check Local Network access."),
        .hintStreaming: ("ล็อกจอ iPhone ได้เลย หน้าปัดจะส่งต่อเอง", "You can lock the iPhone now. The dashboard keeps going."),
        .mirrorStep1: ("เชื่อมต่อจอรถในหน้าหลักให้ขึ้น LIVE", "Connect on the Home tab until it shows LIVE"),
        .mirrorStart: ("เริ่มแชร์จอ", "Start sharing"),
        .mirrorStopShare: ("หยุดแชร์จอ", "Stop sharing"),
        .bikeSection: ("จอรถ", "Bike screen"),
        .appSection: ("แอป", "App"),
        .mirrorConnectFirst: ("ยังไม่ได้เชื่อมต่อจอรถ เชื่อมต่อในหน้าหลักก่อนจะลื่นและไม่ค้าง", "Not connected yet. Connect on the Home tab first for a smooth, freeze-free switch."),
        .mirrorOnLink: ("Mirror กำลังส่งผ่านการเชื่อมต่อเดิม", "Mirror is running over the open bike link"),
        .mirrorStep2: ("กด เริ่มแชร์จอ แล้วกด Start Broadcast", "Tap Start sharing, then Start Broadcast"),
        .mirrorStep3: ("เปิดแอปไหนก็ได้ ภาพจะขึ้นจอรถทันที หมุนเป็นแนวนอนจะเต็มจอ", "Open any app and it shows on the bike. Turn the phone sideways to fill the screen."),
        .helpTitle: ("คู่มือและแก้ปัญหา", "Guide & troubleshooting"),
        .helpLink: ("ติดปัญหา? ดูวิธีแก้", "Stuck? See the fixes"),
        .helpSubtitle: ("ปัญหาที่เจอบ่อยและวิธีแก้แบบสั้นๆ", "Common problems and quick fixes"),
        .appFontNote: ("ฟอนต์ที่เลือกใช้ทั้งในแอปและบนจอรถ", "The font is used in the app and on the bike"),
        .q1: ("หาจอรถไม่เจอ", "The app can't find the bike"),
        .a1: ("1) กดปุ่ม SET บนรถค้างไว้จนจอขึ้นหน้า QR และเปิดหน้านั้นค้างไว้ (ต้องทำทุกครั้งที่ติดรถ) 2) iPhone ต้องต่อ Wi-Fi ของรถ ไม่ใช่เน็ตบ้าน 3) เปิด ตั้งค่า > ZScreen > เครือข่ายเฉพาะที่ 4) ถ้ายังไม่ได้ ใส่ IP จอรถเองใน ตั้งค่า > ขั้นสูง (มักเป็น 192.168.x.1)", "1) Hold SET on the bike until the QR page shows and leave it there (every time you start the bike). 2) The iPhone must be on the bike's Wi-Fi, not your home Wi-Fi. 3) Turn on Settings > ZScreen > Local Network. 4) Still nothing: enter the bike's IP in Settings > Advanced (usually 192.168.x.1)."),
        .q2: ("สแกน QR ไม่ติด", "The QR won't scan"),
        .a2: ("เล็ง QR ให้อยู่ในกรอบแล้วรอสักครู่ แอปจะปรับแสงและซูมให้เอง ถ้ายังไม่ติด แตะที่ QR เพื่อโฟกัส หรือถ่ายรูปจอแล้วกด จากรูป",
              "Keep the QR in the frame for a moment: light and zoom adjust on their own. Still nothing? Tap the QR to focus, or take a photo and use Photo."),
        .q3: ("ภาพกระตุกหรือแตก", "The picture stutters or breaks up"),
        .a3: ("แอปตั้งค่าที่ดีที่สุดไว้ให้แล้ว ถ้าภาพแตกให้ลด kbps ใน ตั้งค่า > ขั้นสูง หรือกด ใช้ค่าแนะนำ เพื่อกลับค่าเดิม ตอนล็อกจอภาพจะหนักขึ้นนิดหน่อย ถ้าอยากลื่นสุดให้เปิดจอค้างแล้วกดหรี่จอแทน",
              "It's already tuned. Blocky: lower kbps in Settings > Advanced, or tap Use recommended to go back. With the phone locked the picture is heavier; for the smoothest result keep the screen on and dim it."),
        .q4: ("ล็อกจอแล้วภาพหยุด", "The picture stops when I lock the phone"),
        .a4: ("อนุญาตตำแหน่งให้แอป (ใช้ให้แอปทำงานเบื้องหลัง) อย่าปัดปิดแอปจากตัวสลับแอป และปิดโหมดประหยัดพลังงานระหว่างขี่ ถ้าใช้ Mirror อยู่ จอรถจะสลับเป็นหน้าปัดเอง",
              "Allow location (it keeps the app running), don't swipe the app away, and turn off Low Power Mode while riding. During Mirror the bike switches to the dashboard on its own."),
        .q5: ("Mirror ภาพเล็กหรือกลับหัว", "Mirror is tiny or upside down"),
        .a5: ("หมุน iPhone เป็นแนวนอน แล้วเลือก เต็มจอ ใน ตั้งค่า > จอรถ > ขนาดภาพ Mirror จากนั้นเริ่มแชร์จอใหม่",
              "Turn the iPhone sideways and pick Fill in Settings > Bike screen > Mirror picture, then start sharing again."),
        .q6: ("แอปเปิดไม่ขึ้นหลังผ่านไป 7 วัน", "The app won't open after 7 days"),
        .a6: ("เป็นข้อจำกัดของ Apple ID ฟรี เสียบสายแล้วลงทับด้วย Sideloadly ใหม่ ข้อมูลในแอปยังอยู่",
              "That's the free Apple ID limit. Plug in and install again with Sideloadly; your settings stay."),
        .q7: ("แบตหมดเร็ว", "Battery drains fast"),
        .a7: ("ล็อกจอหรือกด หรี่จอ ระหว่างขี่ และเสียบชาร์จจาก USB ของรถถ้ามี จอ iPhone กับ GPS คือส่วนที่กินแบตมากที่สุด",
              "Lock or dim the phone while riding, and charge from the bike's USB if it has one. The iPhone screen and GPS use the most power."),
        .q9: ("กด Mirror แล้วจอรถค้าง", "The bike freezes when I start Mirror"),
        .a9: ("กด เชื่อมต่อ ในหน้าหลักให้ขึ้น LIVE ก่อน แล้วค่อยกด เริ่มแชร์จอ ภาพจะสลับบนการเชื่อมต่อเดิม จอรถจึงไม่ค้าง ถ้าจอรถค้างไปแล้ว ให้ดับรถแล้วติดใหม่หนึ่งครั้ง",
              "Tap Connect on Home until it shows LIVE, then Start sharing. The picture switches over the same link, so the bike doesn't freeze. If the bike is already stuck, turn it off and on once."),
        .q8: ("ข้อมูลปลอดภัยไหม", "Is my data safe?"),
        .a8: ("ไม่มีบัญชีและไม่เก็บสถิติ ใช้อินเทอร์เน็ตอย่างเดียวคือดึงอุณหภูมิ โดยส่งพิกัดแบบหยาบราว 1 กม. (ปิดได้ในหน้าปรับแต่งหน้าปัด) รหัส Wi-Fi รถเก็บใน Keychain ของเครื่อง ลบแอปแล้วข้อมูลหายหมด",
              "No accounts, no analytics. The only Internet use is fetching the temperature with a position rounded to about 1 km (you can turn it off in the dashboard designer). The bike Wi-Fi password stays in this phone's Keychain; deleting the app removes everything."),
        .wifiDirectWarn: ("จอนี้ใช้ Wi-Fi Direct อย่างเดียว iPhone อาจต่อไม่ได้", "This dash only offers Wi-Fi Direct, which the iPhone may not join"),
    ]
}
