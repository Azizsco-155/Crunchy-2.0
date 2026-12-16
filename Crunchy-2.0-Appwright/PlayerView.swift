import SwiftUI
import AVFoundation
import Combine

/// Surface de lecture : `AVPlayerLayer` dans une vue UIKit.
struct VideoSurface: UIViewRepresentable {
    let player: AVPlayer
    var gravity: AVLayerVideoGravity = .resizeAspect

    func makeUIView(context: Context) -> PlayerSurfaceView {
        let view = PlayerSurfaceView()
        view.playerLayer.player = player
        view.playerLayer.videoGravity = gravity
        return view
    }

    func updateUIView(_ uiView: PlayerSurfaceView, context: Context) {
        uiView.playerLayer.player = player
        uiView.playerLayer.videoGravity = gravity
    }
}

final class PlayerSurfaceView: UIView {
    override static var layerClass: AnyClass { AVPlayerLayer.self }
    var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
}

/// Pilote la lecture d'un flux dans `AVPlayer` et expose un état lisible par l'interface.
final class PlaybackModel: ObservableObject {
    enum Phase: Equatable {
        case loading
        case ready
        case failed(String)
    }

    let player = AVPlayer()

    @Published private(set) var phase: Phase = .loading
    @Published private(set) var isPlaying = false
    @Published private(set) var currentTime: Double = 0
    @Published private(set) var duration: Double = 0

    private var itemStatusObserver: AnyCancellable?
    private var timeControlObserver: AnyCancellable?
    private var timeObserver: Any?
    private var loadedURL: URL?

    init() {
        // Le son doit sortir même si le commutateur silencieux est actif.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)

        timeControlObserver = player
            .publisher(for: \.timeControlStatus, options: [.initial, .new])
            .receive(on: RunLoop.main)
            .sink { [weak self] status in
                self?.isPlaying = status == .playing
            }

        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.25, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            let seconds = time.seconds
            guard seconds.isFinite else { return }
            self?.currentTime = seconds
        }
    }

    deinit {
        if let timeObserver {
            player.removeTimeObserver(timeObserver)
        }
    }

    func load(_ url: URL, autoplay: Bool = true) {
        guard loadedURL != url else { return }
        loadedURL = url
        phase = .loading
        currentTime = 0
        duration = 0

        let item = AVPlayerItem(url: url)
        itemStatusObserver = item
            .publisher(for: \.status, options: [.initial, .new])
            .receive(on: RunLoop.main)
            .sink { [weak self] status in
                guard let self else { return }
                switch status {
                case .readyToPlay:
                    let seconds = item.duration.seconds
                    if seconds.isFinite, seconds > 0 {
                        self.duration = seconds
                    }
                    self.phase = .ready
                    if autoplay {
                        self.player.play()
                    }
                case .failed:
                    let message = item.error?.localizedDescription ?? "Le flux n’a pas pu être chargé."
                    self.phase = .failed(message)
                case .unknown:
                    self.phase = .loading
                @unknown default:
                    break
                }
            }
        player.replaceCurrentItem(with: item)
    }

    func retry(_ url: URL) {
        player.pause()
        player.replaceCurrentItem(with: nil)
        itemStatusObserver = nil
        loadedURL = nil
        load(url)
    }

    func togglePlayback() {
        if isPlaying {
            player.pause()
        } else {
            player.play()
        }
    }

    func seek(to seconds: Double) {
        let target = CMTime(seconds: max(0, seconds), preferredTimescale: 600)
        player.seek(to: target, toleranceBefore: .zero, toleranceAfter: .zero)
        currentTime = max(0, seconds)
    }

    func skip(by seconds: Double) {
        seek(to: currentTime + seconds)
    }

    func stop() {
        player.pause()
        player.replaceCurrentItem(with: nil)
        itemStatusObserver = nil
        loadedURL = nil
        phase = .loading
    }
}

/// Lecteur vidéo plein écran : lecture, contrôles, passage en paysage.
struct PlayerView: View {
    let source: PlayerSource

    @StateObject private var model = PlaybackModel()
    @Environment(\.dismiss) private var dismiss

    @AppStorage("crunchy.autoplay") private var autoplay = true
    @AppStorage("crunchy.keepScreenAwake") private var keepScreenAwake = true

    @State private var isFullscreen = false
    @State private var showsControls = true
    @State private var isScrubbing = false
    @State private var scrubTime: Double = 0
    @State private var hideTask: Task<Void, Never>?

    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()

            if isFullscreen {
                stage
                    .ignoresSafeArea()
            } else {
                VStack(spacing: 0) {
                    stage
                        .aspectRatio(16.0 / 9.0, contentMode: .fit)
                    infoPanel
                    Spacer(minLength: 0)
                }
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .animation(.easeInOut(duration: 0.25), value: isFullscreen)
        .onAppear {
            model.load(source.url, autoplay: autoplay)
            UIApplication.shared.isIdleTimerDisabled = keepScreenAwake
            scheduleHide()
        }
        .onDisappear {
            hideTask?.cancel()
            model.stop()
            UIApplication.shared.isIdleTimerDisabled = false
            OrientationManager.shared.unlockToPortrait()
        }
    }

    // MARK: - Scène de lecture

    private var stage: some View {
        ZStack {
            Color.black

            VideoSurface(player: model.player)
                .aspectRatio(16.0 / 9.0, contentMode: .fit)

            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { toggleControls() }

            phaseOverlay

            if showsControls {
                controls
                    .transition(.opacity)
            }
        }
    }

    @ViewBuilder
    private var phaseOverlay: some View {
        switch model.phase {
        case .loading:
            VStack(spacing: 10) {
                ProgressView()
                    .tint(.white)
                Text("Chargement du flux…")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.85))
            }
            .padding(18)
            .background(.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 14))

        case .failed(let message):
            VStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.largeTitle)
                    .foregroundStyle(.orange)
                Text("Lecture impossible")
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                Button("Réessayer") { model.retry(source.url) }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
            }
            .padding(18)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.black.opacity(0.78))

        case .ready:
            EmptyView()
        }
    }

    // MARK: - Contrôles

    private var controls: some View {
        VStack(spacing: 0) {
            topBar
            Spacer(minLength: 0)
            centerControls
            Spacer(minLength: 0)
            bottomBar
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background {
            LinearGradient(
                colors: [.black.opacity(0.6), .clear, .black.opacity(0.78)],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)
        }
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.headline)
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            .accessibilityLabel("Fermer le lecteur")

            Text(source.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(1)

            Spacer(minLength: 4)

            Button {
                toggleFullscreen()
            } label: {
                Image(systemName: isFullscreen ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                    .font(.headline)
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            .accessibilityLabel(isFullscreen ? "Quitter le plein écran" : "Passer en plein écran")
        }
    }

    private var centerControls: some View {
        HStack(spacing: 34) {
            Button {
                model.skip(by: -10)
            } label: {
                Image(systemName: "gobackward.10")
                    .font(.title2)
                    .frame(width: 52, height: 52)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            .accessibilityLabel("Reculer de 10 secondes")

            Button {
                model.togglePlayback()
                scheduleHide()
            } label: {
                Image(systemName: model.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 62))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            .accessibilityLabel(model.isPlaying ? "Mettre en pause" : "Reprendre la lecture")

            Button {
                model.skip(by: 10)
            } label: {
                Image(systemName: "goforward.10")
                    .font(.title2)
                    .frame(width: 52, height: 52)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            .accessibilityLabel("Avancer de 10 secondes")
        }
    }

    private var bottomBar: some View {
        VStack(spacing: 2) {
            Slider(
                value: Binding(
                    get: { isScrubbing ? scrubTime : model.currentTime },
                    set: { scrubTime = $0 }
                ),
                in: 0...max(1, model.duration),
                onEditingChanged: { editing in
                    isScrubbing = editing
                    if !editing {
                        model.seek(to: scrubTime)
                        scheduleHide()
                    }
                }
            )
            .tint(.orange)
            .accessibilityLabel("Position de lecture")

            HStack(spacing: 10) {
                Text(formatted(isScrubbing ? scrubTime : model.currentTime))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.9))

                Spacer()

                Text(source.badge)
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(.ultraThinMaterial, in: Capsule())
                    .foregroundStyle(.white)

                Spacer()

                Text(formatted(model.duration))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.9))
            }
        }
    }

    // MARK: - Informations (mode portrait)

    private var infoPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(source.title)
                        .font(.title3.bold())
                    Text(source.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 4)
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                .accessibilityLabel("Fermer le lecteur")
            }

            Text(source.details)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 14) {
                Label(source.badge, systemImage: "checkmark.seal")
                Label(hostLabel, systemImage: "network")
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.orange)

            Text("Flux diffusé depuis \(hostLabel). Œuvre libre de droits de la Blender Foundation ; les plateformes officielles d'animés restent accessibles par leurs propres applications.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemBackground))
    }

    private var hostLabel: String {
        source.url.host ?? "source inconnue"
    }

    // MARK: - Actions

    private func toggleControls() {
        withAnimation(.easeOut(duration: 0.18)) {
            showsControls.toggle()
        }
        if showsControls {
            scheduleHide()
        }
    }

    private func toggleFullscreen() {
        withAnimation(.easeInOut(duration: 0.25)) {
            isFullscreen.toggle()
        }
        if isFullscreen {
            OrientationManager.shared.lockLandscape()
        } else {
            OrientationManager.shared.unlockToPortrait()
        }
        scheduleHide()
    }

    private func scheduleHide() {
        hideTask?.cancel()
        guard model.isPlaying else { return }
        hideTask = Task {
            try? await Task.sleep(nanoseconds: 3_500_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.2)) {
                showsControls = false
            }
        }
    }

    private func formatted(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%d:%02d", minutes, secs)
    }
}
