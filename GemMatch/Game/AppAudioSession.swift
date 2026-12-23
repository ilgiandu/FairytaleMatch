import AVFoundation

/// Shared ambient session for hub music and match SFX.
/// Category is applied once; activation uses the async API on the main thread.
@MainActor
enum AppAudioSession {
    private static var isConfigured = false
    private static var activation: Task<Void, Error>?

    static func activateAmbientMixing() async throws {
        if let activation {
            try await activation.value
            return
        }

        let task = Task { @MainActor in
            let session = AVAudioSession.sharedInstance()
            if !isConfigured {
                try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
                isConfigured = true
            }
            try await activate(session)
        }
        activation = task
        do {
            try await task.value
        } catch {
            activation = nil
            throw error
        }
    }

    private static func activate(_ session: AVAudioSession) async throws {
        if #available(iOS 27.0, *) {
            let activated = try await session.activate()
            guard activated else {
                throw ActivationError.notActivated
            }
        } else {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                DispatchQueue.global(qos: .userInitiated).async {
                    do {
                        try session.setActive(true)
                        continuation.resume()
                    } catch {
                        continuation.resume(throwing: error)
                    }
                }
            }
        }
    }

    private enum ActivationError: Error {
        case notActivated
    }
}
