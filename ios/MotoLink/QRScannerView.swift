import SwiftUI
import AVFoundation
import PhotosUI
import Vision
import EasyConnKit

final class ScannerCamera: NSObject, ObservableObject, AVCaptureMetadataOutputObjectsDelegate {
    enum Status { case starting, running, denied, unavailable }

    @Published private(set) var status: Status = .starting
    @Published private(set) var torchOn = false
    @Published private(set) var hasTorch = false

    let session = AVCaptureSession()
    var onCode: ((String) -> Void)?

    private let queue = DispatchQueue(label: "motolink.scanner")
    private var device: AVCaptureDevice?
    private var delivered = false
    private var sweep: DispatchSourceTimer?
    private var sweepStep = 0
    private static let sweepPlan: [(bias: Float, zoom: CGFloat)] = [
        (-1, 1), (-2, 1), (-3, 1), (-1.5, 1.6), (-2.5, 1.6), (0, 1), (-0.5, 1.6),
    ]

    private(set) var baseZoom: CGFloat = 1

    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            queue.async { self.configureAndRun() }
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { ok in
                if ok { self.queue.async { self.configureAndRun() } } else { self.publish(.denied) }
            }
        default:
            publish(.denied)
        }
    }

    func stop() {
        queue.async {
            self.sweep?.cancel()
            self.sweep = nil
            if self.session.isRunning { self.session.stopRunning() }
            self.setTorch(false)
        }
    }

    func resetDelivery() { queue.async { self.delivered = false } }

    private func publish(_ s: Status) { DispatchQueue.main.async { self.status = s } }

    private func configureAndRun() {
        guard device == nil else {
            if !session.isRunning { session.startRunning() }
            return
        }

        let discovery = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInTripleCamera, .builtInDualWideCamera, .builtInDualCamera, .builtInWideAngleCamera],
            mediaType: .video, position: .back)
        guard let cam = discovery.devices.first, let input = try? AVCaptureDeviceInput(device: cam) else {
            publish(.unavailable)
            return
        }
        session.beginConfiguration()
        session.sessionPreset = .high
        guard session.canAddInput(input) else { session.commitConfiguration(); publish(.unavailable); return }
        session.addInput(input)
        let output = AVCaptureMetadataOutput()
        guard session.canAddOutput(output) else { session.commitConfiguration(); publish(.unavailable); return }
        session.addOutput(output)
        output.setMetadataObjectsDelegate(self, queue: queue)
        output.metadataObjectTypes = [.qr]
        session.commitConfiguration()

        device = cam
        let switchOver = cam.virtualDeviceSwitchOverVideoZoomFactors.first.map { CGFloat(truncating: $0) } ?? 1
        baseZoom = cam.isVirtualDevice ? switchOver : 1

        do {
            try cam.lockForConfiguration()
            if cam.isFocusModeSupported(.continuousAutoFocus) { cam.focusMode = .continuousAutoFocus }
            if cam.isAutoFocusRangeRestrictionSupported { cam.autoFocusRangeRestriction = .near }
            if cam.isExposureModeSupported(.continuousAutoExposure) { cam.exposureMode = .continuousAutoExposure }
            if cam.isLowLightBoostSupported { cam.automaticallyEnablesLowLightBoostWhenAvailable = true }
            cam.videoZoomFactor = baseZoom
            cam.unlockForConfiguration()
        } catch {}

        DispatchQueue.main.async { self.hasTorch = cam.hasTorch }
        session.startRunning()
        publish(.running)
        startSweep()
    }

    private func startSweep() {
        sweep?.cancel()
        sweepStep = 0
        applySweepStep()
        let t = DispatchSource.makeTimerSource(queue: queue)
        t.schedule(deadline: .now() + 1.0, repeating: 1.0)
        t.setEventHandler { [weak self] in
            guard let self, !self.delivered else { return }
            self.sweepStep = (self.sweepStep + 1) % Self.sweepPlan.count
            self.applySweepStep()
        }
        t.resume()
        sweep = t
    }

    private func applySweepStep() {
        guard let cam = device, (try? cam.lockForConfiguration()) != nil else { return }
        let step = Self.sweepPlan[sweepStep]
        let bias = max(cam.minExposureTargetBias, min(step.bias, cam.maxExposureTargetBias))
        cam.setExposureTargetBias(bias, completionHandler: nil)
        let z = baseZoom * step.zoom
        cam.videoZoomFactor = max(cam.minAvailableVideoZoomFactor, min(z, cam.maxAvailableVideoZoomFactor))
        cam.unlockForConfiguration()
    }

    func toggleTorch() {
        let on = !torchOn
        queue.async { self.setTorch(on) }
    }

    private func setTorch(_ on: Bool) {
        guard let cam = device, cam.hasTorch, (try? cam.lockForConfiguration()) != nil else { return }
        if on { try? cam.setTorchModeOn(level: 0.6) } else { cam.torchMode = .off }
        cam.unlockForConfiguration()
        DispatchQueue.main.async { self.torchOn = on }
    }

    func focus(at point: CGPoint) {
        queue.async {
            guard let cam = self.device, (try? cam.lockForConfiguration()) != nil else { return }
            if cam.isFocusPointOfInterestSupported {
                cam.focusPointOfInterest = point
                cam.focusMode = cam.isFocusModeSupported(.continuousAutoFocus) ? .continuousAutoFocus : .autoFocus
            }
            if cam.isExposurePointOfInterestSupported {
                cam.exposurePointOfInterest = point
                cam.exposureMode = .continuousAutoExposure
            }
            cam.unlockForConfiguration()
        }
    }

    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput objects: [AVMetadataObject],
                        from connection: AVCaptureConnection) {
        guard !delivered,
              let code = objects.compactMap({ ($0 as? AVMetadataMachineReadableCodeObject)?.stringValue }).first,
              !code.isEmpty else { return }
        delivered = true
        DispatchQueue.main.async { self.onCode?(code) }
    }

    static func decode(_ image: UIImage, completion: @escaping (String?) -> Void) {
        guard let cg = image.cgImage else { completion(nil); return }
        let request = VNDetectBarcodesRequest { req, _ in
            let value = (req.results as? [VNBarcodeObservation])?.compactMap { $0.payloadStringValue }.first
            DispatchQueue.main.async { completion(value) }
        }
        request.symbologies = [.qr]
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try VNImageRequestHandler(cgImage: cg, orientation: .up).perform([request])
            } catch {
                DispatchQueue.main.async { completion(nil) }
            }
        }
    }
}

struct CameraPreview: UIViewRepresentable {
    let camera: ScannerCamera
    var onTap: (CGPoint) -> Void

    func makeUIView(context: Context) -> PreviewView {
        let v = PreviewView()
        v.previewLayer.session = camera.session
        v.previewLayer.videoGravity = .resizeAspectFill
        v.onTap = { layerPoint, devicePoint in
            camera.focus(at: devicePoint)
            onTap(layerPoint)
        }
        return v
    }

    func updateUIView(_ v: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
        var onTap: ((CGPoint, CGPoint) -> Void)?

        override init(frame: CGRect) {
            super.init(frame: frame)
            addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped(_:))))
        }

        required init?(coder: NSCoder) { fatalError("not used") }

        @objc private func tapped(_ g: UITapGestureRecognizer) {
            let p = g.location(in: self)
            onTap?(p, previewLayer.captureDevicePointConverted(fromLayerPoint: p))
        }
    }
}

struct QRScannerView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    var onCode: (String) -> Void

    @StateObject private var camera = ScannerCamera()
    @State private var scanLine = false
    @State private var found = false
    @State private var focusPoint: CGPoint?
    @State private var photo: PhotosPickerItem?
    @State private var pasting = false
    @State private var pasted = ""
    @State private var message: String?

    init(onCode: @escaping (String) -> Void) { self.onCode = onCode }

    private var accent: Color { .white }

    var body: some View {
        GeometryReader { geo in
            let topSpace: CGFloat = 64
            let bottomSpace: CGFloat = 190
            let avail = max(geo.size.height - topSpace - bottomSpace, 150)
            let box = max(150, min(geo.size.width * 0.70, avail * 0.9, 300))
            let center = CGPoint(x: geo.size.width / 2, y: topSpace + avail / 2)
            ZStack {
                Color.black.ignoresSafeArea()
                if camera.status == .running || camera.status == .starting {
                    CameraPreview(camera: camera) { p in showFocus(p) }
                        .overlay {
                            if let p = focusPoint {
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.yellow, lineWidth: 2)
                                    .frame(width: 70, height: 70)
                                    .position(p)
                                    .transition(.scale(scale: 1.4).combined(with: .opacity))
                                    .allowsHitTesting(false)
                            }
                        }
                        .ignoresSafeArea()
                }
                HoleMask(hole: CGRect(x: center.x - box / 2, y: center.y - box / 2, width: box, height: box))
                    .fill(Color.black.opacity(0.55), style: FillStyle(eoFill: true))
                    .allowsHitTesting(false)
                frame(box: box)
                    .position(center)
                    .allowsHitTesting(false)
                VStack(spacing: 0) {
                    topBar
                    Spacer()
                    if camera.status == .denied || camera.status == .unavailable {
                        noCamera
                        Spacer()
                    }
                    controls
                }
            }
        }
        .onAppear {
            camera.onCode = { code in handle(code) }
            camera.start()
            scanLine = true
        }
        .onDisappear { camera.stop() }
        .onChange(of: photo) { item in loadPhoto(item) }
        .alert(model.t(.scanPaste), isPresented: $pasting) {
            TextField(model.t(.scanPastePlaceholder), text: $pasted)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Button(model.t(.cancel), role: .cancel) { pasted = "" }
            Button(model.t(.ok)) {
                let text = pasted.trimmingCharacters(in: .whitespacesAndNewlines)
                pasted = ""
                if !text.isEmpty { handle(text) }
            }
        }
        .statusBarHidden()
    }

    private func frame(box: CGFloat) -> some View {
        let color = found ? Color.green : accent
        return ZStack {
            Corners()
                .stroke(color, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .frame(width: box, height: box)
                .scaleEffect(found ? 0.94 : 1)
            if !found && camera.status == .running {
                LinearGradient(colors: [color.opacity(0), color.opacity(0.85), color.opacity(0)],
                               startPoint: .leading, endPoint: .trailing)
                    .frame(width: box - 36, height: 3)
                    .offset(y: scanLine ? box / 2 - 24 : -box / 2 + 24)
                    .animation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true), value: scanLine)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.6), value: found)
    }

    private var topBar: some View {
        HStack {
            Button { dismiss() } label: {
                Icon("i-close", size: 18)
                    .frame(width: 40, height: 40)
                    .background(.ultraThinMaterial, in: Circle())
            }
            Spacer()
            Text(model.t(.scanTitle))
                .font(.headline)
            Spacer()
            Button { camera.toggleTorch() } label: {
                Icon("i-torch", size: 20)
                    .opacity(camera.torchOn ? 1 : 0.6)
                    .frame(width: 40, height: 40)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .opacity(camera.hasTorch ? 1 : 0)
            .disabled(!camera.hasTorch)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    private var controls: some View {
        VStack(spacing: 14) {
            Text(message ?? model.t(.scanHint))
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.9))
                .padding(.horizontal, 8)
                .animation(.easeInOut, value: message)

            HStack(spacing: 10) {
                PhotosPicker(selection: $photo, matching: .images) {
                    Label(model.t(.scanFromPhoto), image: "i-picture")
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                Button { pasting = true } label: {
                    Label(model.t(.scanPaste), image: "i-link")
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
        }
        .padding(16)
        .background(.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.bottom, 12)
    }

    private var noCamera: some View {
        VStack(spacing: 12) {
            Icon("i-camera", size: 44)
            Text(model.t(.scanNoCamera)).multilineTextAlignment(.center)
            if camera.status == .denied {
                Button(model.t(.openAppSettings)) {
                    if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
                }
                .buttonStyle(.borderedProminent)
                .tint(accent)
            }
        }
        .foregroundStyle(.white)
        .padding(24)
    }

    private func showFocus(_ p: CGPoint) {
        withAnimation(.easeOut(duration: 0.2)) { focusPoint = p }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 900_000_000)
            withAnimation(.easeIn(duration: 0.2)) { if focusPoint == p { focusPoint = nil } }
        }
    }

    private func handle(_ code: String) {
        guard QrData.parse(code) != nil else {
            message = model.t(.qrInvalid)
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            camera.resetDelivery()
            return
        }
        found = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 450_000_000)
            onCode(code)
            dismiss()
        }
    }

    private func loadPhoto(_ item: PhotosPickerItem?) {
        guard let item else { return }
        Task {
            let data = try? await item.loadTransferable(type: Data.self)
            await MainActor.run {
                photo = nil
                guard let data, let image = UIImage(data: data) else {
                    message = model.t(.scanNoQRInPhoto)
                    return
                }
                ScannerCamera.decode(image) { code in
                    if let code { handle(code) } else { message = model.t(.scanNoQRInPhoto) }
                }
            }
        }
    }
}

struct Corners: Shape {
    func path(in r: CGRect) -> Path {
        let len = min(r.width, r.height) * 0.16
        let rad: CGFloat = 22
        var p = Path()

        p.move(to: CGPoint(x: r.minX, y: r.minY + len))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + rad))
        p.addQuadCurve(to: CGPoint(x: r.minX + rad, y: r.minY), control: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.minX + len, y: r.minY))

        p.move(to: CGPoint(x: r.maxX - len, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - rad, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + rad), control: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + len))

        p.move(to: CGPoint(x: r.maxX, y: r.maxY - len))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - rad))
        p.addQuadCurve(to: CGPoint(x: r.maxX - rad, y: r.maxY), control: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.maxX - len, y: r.maxY))

        p.move(to: CGPoint(x: r.minX + len, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + rad, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY - rad), control: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY - len))
        return p
    }
}

struct HoleMask: Shape {
    var hole: CGRect

    func path(in rect: CGRect) -> Path {
        var p = Path(rect.insetBy(dx: -800, dy: -800))
        p.addRoundedRect(in: hole, cornerSize: CGSize(width: 26, height: 26), style: .continuous)
        return p
    }
}
