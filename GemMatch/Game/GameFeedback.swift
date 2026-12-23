import AudioToolbox
import AVFoundation
import UIKit

@MainActor
enum GameFeedback {
    private static let audio = TonePlayer()
    static var isSFXEnabled = true
    static var isMusicEnabled = true

    static func prepare() {
        audio.prepare()
        UIImpactFeedbackGenerator(style: .light).prepare()
        UIImpactFeedbackGenerator(style: .medium).prepare()
        UIImpactFeedbackGenerator(style: .heavy).prepare()
        UINotificationFeedbackGenerator().prepare()
        UISelectionFeedbackGenerator().prepare()
    }

    static func select() {
        UISelectionFeedbackGenerator().selectionChanged()
        guard isSFXEnabled else { return }
        audio.play(frequency: 660, duration: 0.04, volume: 0.18)
    }

    static func invalidMove() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        guard isSFXEnabled else { return }
        audio.play(frequency: 220, duration: 0.08, volume: 0.2)
    }

    static func match(combo: Int, createdSpecial: Bool) {
        if createdSpecial {
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred(intensity: 1)
            guard isSFXEnabled else { return }
            audio.play(frequency: 880, duration: 0.09, volume: 0.28)
            audio.play(frequency: 1175, duration: 0.10, volume: 0.22, delay: 0.07)
            return
        }

        if combo >= 3 {
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred(intensity: 1)
            guard isSFXEnabled else { return }
            audio.play(frequency: 740, duration: 0.07, volume: 0.26)
            audio.play(frequency: 988, duration: 0.09, volume: 0.24, delay: 0.06)
        } else if combo == 2 {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.9)
            guard isSFXEnabled else { return }
            audio.play(frequency: 700, duration: 0.07, volume: 0.24)
            audio.play(frequency: 880, duration: 0.08, volume: 0.2, delay: 0.05)
        } else {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.75)
            guard isSFXEnabled else { return }
            audio.play(frequency: 620, duration: 0.06, volume: 0.22)
        }
    }

    static func specialCombo() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred(intensity: 1)
        guard isSFXEnabled else { return }
        audio.play(frequency: 523, duration: 0.07, volume: 0.26)
        audio.play(frequency: 784, duration: 0.09, volume: 0.28, delay: 0.06)
        audio.play(frequency: 1046, duration: 0.12, volume: 0.3, delay: 0.14)
    }

    static func win() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        guard isSFXEnabled else { return }
        audio.play(frequency: 523, duration: 0.08, volume: 0.24)
        audio.play(frequency: 659, duration: 0.08, volume: 0.24, delay: 0.08)
        audio.play(frequency: 784, duration: 0.12, volume: 0.28, delay: 0.16)
    }

    static func lose() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
        guard isSFXEnabled else { return }
        audio.play(frequency: 392, duration: 0.10, volume: 0.22)
        audio.play(frequency: 311, duration: 0.14, volume: 0.2, delay: 0.10)
    }
}

@MainActor
private final class TonePlayer {
    private var engine: AVAudioEngine?
    private var player: AVAudioPlayerNode?
    private var isReady = false
    private var didFail = false
    private var prepareTask: Task<Void, Never>?

    func prepare() {
        guard !isReady, !didFail, prepareTask == nil else { return }
        prepareTask = Task { await finishPrepare() }
    }

    private func finishPrepare() async {
        do {
            try await AppAudioSession.activateAmbientMixing()

            let engine = AVAudioEngine()
            let player = AVAudioPlayerNode()
            engine.attach(player)
            let format = AVAudioFormat(standardFormatWithSampleRate: 22_050, channels: 1)!
            engine.connect(player, to: engine.mainMixerNode, format: format)
            engine.mainMixerNode.outputVolume = 1
            try await AppAudioSession.startEngine(engine)
            player.play()

            self.engine = engine
            self.player = player
            isReady = true
        } catch {
            isReady = false
            didFail = true
        }
    }

    func play(frequency: Double, duration: Double, volume: Float, delay: TimeInterval = 0) {
        prepare()
        if isReady {
            schedule(frequency: frequency, duration: duration, volume: volume, delay: delay)
            return
        }
        if didFail {
            AudioServicesPlaySystemSound(1_104)
            return
        }

        Task { @MainActor in
            await prepareTask?.value
            guard self.isReady else {
                AudioServicesPlaySystemSound(1_104)
                return
            }
            self.schedule(frequency: frequency, duration: duration, volume: volume, delay: delay)
        }
    }

    private func schedule(frequency: Double, duration: Double, volume: Float, delay: TimeInterval) {
        guard isReady, let player, let engine else {
            AudioServicesPlaySystemSound(1_104)
            return
        }

        let work: @MainActor @Sendable () -> Void = {
            guard let buffer = Self.makeBuffer(
                frequency: frequency,
                duration: duration,
                volume: volume,
                format: player.outputFormat(forBus: 0)
            ) else { return }

            if !engine.isRunning {
                Task { @MainActor in
                    try? await AppAudioSession.startEngine(engine)
                    player.play()
                    Self.enqueue(buffer, on: player)
                }
                return
            }
            Self.enqueue(buffer, on: player)
        }

        if delay > 0 {
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(delay))
                work()
            }
        } else {
            work()
        }
    }

    private static func enqueue(_ buffer: AVAudioPCMBuffer, on player: AVAudioPlayerNode) {
        player.scheduleBuffer(buffer, completionHandler: nil)
    }

    private static func makeBuffer(
        frequency: Double,
        duration: Double,
        volume: Float,
        format: AVAudioFormat
    ) -> AVAudioPCMBuffer? {
        let sampleRate = format.sampleRate
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount
        guard let channel = buffer.floatChannelData?[0] else { return nil }

        let twoPi = 2.0 * Double.pi
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            let envelope = Float(sin(Double.pi * min(1, t / duration)))
            let sample = Float(sin(twoPi * frequency * t)) * volume * envelope
            channel[i] = sample
        }
        return buffer
    }
}
