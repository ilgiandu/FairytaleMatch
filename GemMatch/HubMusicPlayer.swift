import AVFoundation
import SwiftUI

/// Looped `menu_sound` BGM for the whole app; respects the Musica toggle.
@MainActor
final class HubMusicPlayer {
    static let shared = HubMusicPlayer()

    private var player: AVAudioPlayer?
    private var wantsMusic = false
    private var didPrepare = false
    private var prepareTask: Task<Void, Never>?

    func prepare() {
        guard !didPrepare else { return }
        didPrepare = true
        prepareTask = Task { await finishPrepare() }
    }

    private func finishPrepare() async {
        guard let url = Bundle.main.url(forResource: "menu_sound", withExtension: "m4a") else { return }

        do {
            try await AppAudioSession.activateAmbientMixing()

            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = -1
            player.volume = 0.55
            await AppAudioSession.prepareToPlay(player)
            self.player = player
            syncPlayback()
        } catch {
            self.player = nil
        }
    }

    /// Keep `true` while the app wants BGM (hub + gameplay). Toggle / scene phase still gate playback.
    func setHubActive(_ active: Bool) {
        wantsMusic = active
        syncPlayback()
    }

    func syncPlayback() {
        prepare()
        guard let player else { return }

        let shouldPlay = wantsMusic && GameFeedback.isMusicEnabled
        if shouldPlay {
            if !player.isPlaying {
                player.play()
            }
        } else if player.isPlaying {
            player.pause()
        }
    }

    func handleScenePhase(_ phase: ScenePhase) {
        switch phase {
        case .active:
            syncPlayback()
        case .inactive, .background:
            if player?.isPlaying == true {
                player?.pause()
            }
        @unknown default:
            break
        }
    }
}
