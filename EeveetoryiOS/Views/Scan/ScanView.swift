// Views/Scan/ScanView.swift
// Eeveetory — Scan Tab (AVFoundation camera + Vision OCR)

import SwiftUI
import AVFoundation
import Vision
import UIKit

struct ScanView: View {
    @State private var capturedImage:   UIImage? = nil
    @State private var scanning        = false
    @State private var triggerCapture  = false
    @State private var statusText      = "Align card in frame and tap Capture"
    @State private var ocrName         = ""
    @State private var matches:        [PokeTCGCard] = []
    @State private var showResults     = false
    @State private var noMatch         = false
    @State private var showAddCard: PokeTCGCard? = nil
    @State private var permissionDenied = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                if permissionDenied {
                    permissionView
                } else if noMatch {
                    noMatchView
                } else {
                    cameraOverlay
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showResults) {
                MatchResultsSheet(
                    matches:       matches,
                    capturedImage: capturedImage,
                    ocrName:       ocrName,
                    onSelect:      { card in
                        showResults = false
                        showAddCard = card
                    },
                    onRetry: {
                        showResults = false
                        resetState()
                    }
                )
            }
            .fullScreenCover(item: $showAddCard) { card in
                NavigationStack {
                    AddCardView(pokeTCGCard: card)
                }
            }
        }
        .onAppear { checkCameraPermission() }
    }

    // ── Camera overlay ────────────────────────────────────────────────────────

    var cameraOverlay: some View {
        ZStack {
            CameraPreviewView(onCapture: { image in
                triggerCapture = false   // reset immediately so updateUIViewController won't re-fire
                capturedImage = image
                Task { await processCapture(image: image) }
            }, triggerCapture: $triggerCapture)

            // Dim layers + card frame
            GeometryReader { geo in
                let frameW: CGFloat = 260
                let frameH: CGFloat = 363
                let midX = (geo.size.width - frameW) / 2
                let midY = (geo.size.height - frameH) / 2

                ZStack {
                    // Top dim
                    Color.black.opacity(0.7)
                        .frame(width: geo.size.width, height: midY)
                        .position(x: geo.size.width/2, y: midY/2)

                    // Bottom dim
                    Color.black.opacity(0.7)
                        .frame(width: geo.size.width, height: geo.size.height - midY - frameH)
                        .position(x: geo.size.width/2, y: midY + frameH + (geo.size.height - midY - frameH)/2)

                    // Left dim
                    Color.black.opacity(0.7)
                        .frame(width: midX, height: frameH)
                        .position(x: midX/2, y: midY + frameH/2)

                    // Right dim
                    Color.black.opacity(0.7)
                        .frame(width: midX, height: frameH)
                        .position(x: midX + frameW + midX/2, y: midY + frameH/2)

                    // Corner brackets
                    ForEach(["TL","TR","BL","BR"], id: \.self) { corner in
                        CardCorner(corner: corner, frameW: frameW, frameH: frameH, midX: midX, midY: midY)
                    }

                    // Scanning overlay
                    if scanning {
                        VStack(spacing: 10) {
                            ProgressView().tint(.evPurple).scaleEffect(1.5)
                            Text(statusText)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.evPurple)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 20)
                        }
                        .frame(width: frameW, height: frameH)
                        .background(Color.black.opacity(0.75))
                        .position(x: midX + frameW/2, y: midY + frameH/2)
                    }
                }
            }

            // Status + controls at bottom
            VStack {
                Spacer()
                VStack(spacing: 20) {
                    Text(statusText)
                        .font(.system(size: 13))
                        .foregroundStyle(Color.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)

                    HStack(spacing: 32) {
                        // Manual search
                        NavigationLink(destination: SearchView(isAddMode: true)) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 20))
                                .frame(width: 48, height: 48)
                                .background(Color.white.opacity(0.15))
                                .clipShape(Circle())
                                .foregroundStyle(.white)
                        }

                        // Capture button
                        CaptureButton(scanning: scanning) {
                            if !scanning { startCapture() }
                        }

                        // Spacer placeholder
                        Color.clear.frame(width: 48, height: 48)
                    }
                }
                .padding(.bottom, 40)
            }
        }
    }

    // ── Permission denied view ────────────────────────────────────────────────

    var permissionView: some View {
        ZStack {
            Color.evBg.ignoresSafeArea()
            VStack(spacing: 16) {
                Text("📷").font(.system(size: 56))
                Text("Camera Access Needed")
                    .font(.system(size: 22, weight: .black)).foregroundStyle(.white)
                Text("Eeveetory needs camera access to scan Pokémon cards.")
                    .font(.system(size: 14)).foregroundStyle(Color.evSubtext)
                    .multilineTextAlignment(.center)
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                .padding(.horizontal, 28).padding(.vertical, 14)
                .background(Color.evPurple).cornerRadius(14)
            }
            .padding(32)
        }
    }

    // ── No match view ─────────────────────────────────────────────────────────

    var noMatchView: some View {
        ZStack {
            Color.evBg.ignoresSafeArea()
            VStack(spacing: 16) {
                if let img = capturedImage {
                    Image(uiImage: img)
                        .resizable().scaledToFill()
                        .frame(maxWidth: .infinity, maxHeight: 140)
                        .clipped().cornerRadius(12)
                        .padding(.horizontal, 16)
                }
                Text("😕").font(.system(size: 52))
                Text("No match found")
                    .font(.system(size: 20, weight: .black)).foregroundStyle(.white)
                Text(ocrName.isEmpty
                     ? "Could not read text from the card.\nMake sure the card name is clearly visible."
                     : "Read \"\(ocrName)\" — no cards matched.\nTry better lighting or a straighter angle.")
                    .font(.system(size: 13)).foregroundStyle(Color.evSubtext)
                    .multilineTextAlignment(.center)
                EVButton(title: "Try Again") { resetState() }
                    .padding(.horizontal, 32)
                NavigationLink(destination: SearchView(isAddMode: true)) {
                    Text("Search Manually Instead")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.evPurple)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.evPurple.opacity(0.4), lineWidth: 1.5))
                        .padding(.horizontal, 32)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    // ── OCR + PokéTCG processing ──────────────────────────────────────────────

    func startCapture() {
        scanning = true
        statusText = "Capturing..."
        triggerCapture = true   // single pulse — reset in onCapture callback
    }

    func processCapture(image: UIImage) async {
        guard let cgImage = image.cgImage else {
            scanning = false; noMatch = true; return
        }

        statusText = "Reading card text..."

        // Vision OCR
        let req = VNRecognizeTextRequest()
        req.recognitionLevel = .accurate
        req.usesLanguageCorrection = true

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try? handler.perform([req])

        let observations = req.results ?? []
        let fullText = observations.map { $0.topCandidates(1).first?.string ?? "" }.joined(separator: "\n")

        guard !fullText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            await MainActor.run { scanning = false; noMatch = true }
            return
        }

        let cardName = extractCardName(observations: observations, fullText: fullText)
        let setNumber = extractSetNumber(fullText)
        await MainActor.run { ocrName = cardName ?? "" }

        guard let name = cardName else {
            await MainActor.run { scanning = false; noMatch = true }
            return
        }

        await MainActor.run { statusText = "Searching for \"\(name)\"..." }

        let queries = buildQueries(name, setNumber)
        var found: [PokeTCGCard] = []

        for q in queries {
            if let result = try? await PokeTCGService.shared.searchCards(query: q, page: 1, pageSize: 12),
               !result.cards.isEmpty {
                found = result.cards
                break
            }
        }

        await MainActor.run {
            scanning = false
            statusText = "Align card in frame and tap Capture"
            if found.isEmpty {
                noMatch = true
            } else {
                matches = found
                showResults = true
            }
        }
    }

    func resetState() {
        capturedImage  = nil
        scanning       = false
        triggerCapture = false
        noMatch        = false
        matches        = []
        ocrName        = ""
        statusText     = "Align card in frame and tap Capture"
    }

    func checkCameraPermission() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .denied, .restricted: permissionDenied = true
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async { permissionDenied = !granted }
            }
        default: break
        }
    }

    // ── OCR helpers (mirrors scan.tsx logic) ──────────────────────────────────

    func extractCardName(observations: [VNRecognizedTextObservation], fullText: String) -> String? {
        // Strategy: largest bounding box height = card name (biggest font)
        let candidates = observations.compactMap { obs -> (text: String, height: CGFloat)? in
            guard let top = obs.topCandidates(1).first else { return nil }
            let text = top.string.trimmingCharacters(in: .whitespaces)
            guard isLikelyCardName(text) else { return nil }
            return (cleanOcrName(text), obs.boundingBox.height)
        }.filter { !$0.text.isEmpty }

        if let best = candidates.sorted(by: { $0.height > $1.height }).first {
            return best.text
        }
        // Fallback: first suitable line
        let lines = fullText.split(separator: "\n").map { String($0).trimmingCharacters(in: .whitespaces) }
        return lines.first(where: { isLikelyCardName($0) }).map { cleanOcrName($0) }
    }

    func cleanOcrName(_ raw: String) -> String {
        var name = raw.trimmingCharacters(in: .whitespaces)
        // Strip leading non-uppercase letters
        if let range = name.range(of: "[A-Z]", options: .regularExpression) {
            name = String(name[range.lowerBound...])
        }
        name = name.split(separator: "\n").first.map(String.init) ?? name
        name = name.split(separator: "|").first.map(String.init) ?? name
        name = name.split(separator: "-").first.map(String.init) ?? name
        return name.trimmingCharacters(in: .whitespaces)
    }

    func isLikelyCardName(_ text: String) -> Bool {
        let t = text.trimmingCharacters(in: .whitespaces)
        guard t.count >= 2 && t.count <= 25 else { return false }
        let badPatterns = ["©","illus.","nintendo","game freak","pokemon tcg","sun &","moon","sword","shield","scarlet","violet"]
        for bp in badPatterns { if t.lowercased().contains(bp) { return false } }
        let mechanics = ["HP","GX","EX","VMAX","VSTAR","BASIC","TRAINER","SUPPORTER","ITEM","STADIUM"]
        if mechanics.contains(t.uppercased()) { return false }
        let energies = ["fire","water","grass","lightning","psychic","fighting","darkness","metal","fairy","dragon","colorless"]
        if energies.contains(t.lowercased()) { return false }
        let allNumeric = t.allSatisfy { $0.isNumber || $0 == "/" || $0 == "-" || $0 == " " }
        if allNumeric { return false }
        return true
    }

    func extractSetNumber(_ text: String) -> String? {
        let pattern = #"\b(\d{1,3})\s*/\s*(\d{1,3})\b"#
        guard let range = text.range(of: pattern, options: .regularExpression) else { return nil }
        return String(text[range]).replacingOccurrences(of: " ", with: "")
    }

    func buildQueries(_ name: String, _ setNumber: String?) -> [String] {
        var queries: [String] = []
        let base  = name.replacingOccurrences(of: #"\s+(ex|gx|v|vmax|vstar)$"#, with: "", options: .regularExpression, range: nil)
        let clean = base.components(separatedBy: CharacterSet.alphanumerics.union(.whitespaces).inverted).joined().trimmingCharacters(in: .whitespaces)
        if let num = setNumber { queries.append("name:\"\(clean)\" number:\(num.split(separator: "/").first.map(String.init) ?? "")") }
        queries.append("name:\"\(clean)\"")
        if let first = clean.split(separator: " ").first.map(String.init), first.count >= 3, first != clean {
            queries.append("name:\"\(first)*\"")
        }
        queries.append("name:\"\(clean)*\"")
        return queries
    }
}

// ── Camera preview UIKit bridge ───────────────────────────────────────────────

struct CameraPreviewView: UIViewControllerRepresentable {
    let onCapture: (UIImage) -> Void
    @Binding var triggerCapture: Bool

    func makeUIViewController(context: Context) -> CameraPreviewController {
        let vc = CameraPreviewController()
        vc.onCapture = onCapture
        return vc
    }

    func updateUIViewController(_ vc: CameraPreviewController, context: Context) {
        if triggerCapture {
            vc.capturePhoto()
        }
    }
}

class CameraPreviewController: UIViewController {
    var onCapture: ((UIImage) -> Void)?
    private var session: AVCaptureSession?
    private var photoOutput: AVCapturePhotoOutput?
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var didCapture = false

    override func viewDidLoad() {
        super.viewDidLoad()
        setupCamera()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    func setupCamera() {
        let session = AVCaptureSession()
        session.sessionPreset = .photo
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input  = try? AVCaptureDeviceInput(device: device) else { return }
        session.addInput(input)
        let output = AVCapturePhotoOutput()
        session.addOutput(output)
        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        layer.frame = view.bounds
        view.layer.addSublayer(layer)
        self.session      = session
        self.photoOutput  = output
        self.previewLayer = layer
        DispatchQueue.global(qos: .background).async { session.startRunning() }
    }

    func capturePhoto() {
        guard !didCapture, let output = photoOutput, session?.isRunning == true else { return }
        didCapture = true
        let settings = AVCapturePhotoSettings()
        output.capturePhoto(with: settings, delegate: self)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        session?.stopRunning()
    }
}

extension CameraPreviewController: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        didCapture = false
        guard let data  = photo.fileDataRepresentation(),
              let image = UIImage(data: data) else { return }
        onCapture?(image)
    }
}

// ── Corner bracket ────────────────────────────────────────────────────────────

struct CardCorner: View {
    let corner: String
    let frameW, frameH, midX, midY: CGFloat
    let size: CGFloat = 26
    let thickness: CGFloat = 3

    var x: CGFloat { corner.contains("R") ? midX + frameW : midX }
    var y: CGFloat { corner.contains("B") ? midY + frameH : midY }

    var body: some View {
        ZStack {
            // Horizontal arm
            Rectangle()
                .fill(Color.evPurple)
                .frame(width: size, height: thickness)
                .position(x: corner.contains("R") ? x - size/2 : x + size/2,
                          y: y)
            // Vertical arm
            Rectangle()
                .fill(Color.evPurple)
                .frame(width: thickness, height: size)
                .position(x: x,
                          y: corner.contains("B") ? y - size/2 : y + size/2)
        }
    }
}

// ── Capture button ────────────────────────────────────────────────────────────

struct CaptureButton: View {
    let scanning: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(Color.white.opacity(0.15))
                    .frame(width: 72, height: 72)
                    .overlay(Circle().stroke(Color.white, lineWidth: 3))
                Circle().fill(scanning ? Color.evPurple : Color.white)
                    .frame(width: 56, height: 56)
            }
        }
        .disabled(scanning)
        .opacity(scanning ? 0.5 : 1)
    }
}

// ── Match results sheet ───────────────────────────────────────────────────────

struct MatchResultsSheet: View {
    let matches:       [PokeTCGCard]
    let capturedImage: UIImage?
    let ocrName:       String
    let onSelect:      (PokeTCGCard) -> Void
    let onRetry:       () -> Void
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Color.evBg.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if let img = capturedImage {
                            ZStack(alignment: .bottomLeading) {
                                Image(uiImage: img)
                                    .resizable().scaledToFill()
                                    .frame(maxWidth: .infinity, maxHeight: 110)
                                    .clipped()
                                if !ocrName.isEmpty {
                                    Text("Read: \"\(ocrName)\"")
                                        .font(.system(size: 11))
                                        .foregroundStyle(Color.evPurple.opacity(0.9))
                                        .padding(8)
                                }
                            }
                            .cornerRadius(12)
                            .padding(.horizontal, 16)
                            .padding(.top, 12)
                        }

                        Text("\(matches.count) possible match\(matches.count != 1 ? "es" : "") — tap the correct card")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.evSubtext)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)

                        ForEach(matches) { card in
                            Button { onSelect(card) } label: {
                                HStack(spacing: 12) {
                                    if let small = card.images?.small {
                                        AsyncImage(url: URL(string: small)) { img in
                                            img.resizable().aspectRatio(contentMode: .fit)
                                        } placeholder: {
                                            Color.evCard
                                        }
                                        .frame(width: 52, height: 72)
                                        .cornerRadius(6)
                                    }
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(card.name)
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundStyle(.white)
                                            .lineLimit(1)
                                        Text("\(card.set.name) · #\(card.number)")
                                            .font(.system(size: 11))
                                            .foregroundStyle(Color.evSubtext)
                                        if let rarity = card.rarity {
                                            RarityBadge(rarity: rarity)
                                        }
                                    }
                                    Spacer()
                                    if let price = card.marketPrice() {
                                        Text("$\(price, specifier: "%.2f")")
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(Color.evGreen)
                                    }
                                    Image(systemName: "chevron.right")
                                        .foregroundStyle(Color.evPurple)
                                }
                                .padding(10)
                                .background(Color.evCard)
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.evBorder, lineWidth: 1))
                                .cornerRadius(12)
                                .padding(.horizontal, 16)
                                .padding(.bottom, 10)
                            }
                        }
                    }
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("Select Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Retry") { onRetry() }
                        .foregroundStyle(Color.evSubtext)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink("Manual Search", destination: SearchView(isAddMode: true))
                        .foregroundStyle(Color.evPurple)
                }
            }
        }
    }
}
