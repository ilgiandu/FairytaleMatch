import AVFoundation
import SwiftUI

/// Looped `menu_sound` BGM for the whole app; respects the Musica toggle.
@MainActor
final class HubMusicPlayer {
    static let shared = HubMusicPlayer()

    private var player: AVAudioPlayer?
    private var wantsMusic = false
    private var didPrepare = false

    func prepare() {
        guard !didPrepare else { return }
        didPrepare = true

        guard let url = Bundle.main.url(forResource: "menu_sound", withExtension: "m4a") else { return }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)

            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = -1
            player.volume = 0.55
            player.prepareToPlay()
            self.player = player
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
