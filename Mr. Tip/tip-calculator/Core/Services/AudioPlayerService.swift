import AVFoundation
import Foundation

@MainActor
protocol AudioPlayerService {
    func playSound()
}

/// AVAudioPlayer is isolated to a non-main actor so preparing and starting
/// playback never runs on the UI thread.
private actor AudioPlaybackWorker {
    private let url: URL
    private var player: AVAudioPlayer?

    init(url: URL) {
        self.url = url
    }

    func prepare() {
        guard player == nil else { return }

        do {
            let audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer.volume = 0.22
            audioPlayer.prepareToPlay()
            player = audioPlayer
        } catch {
            // Sound is optional UI feedback. A missing or invalid resource
            // must never interrupt the app's primary interaction.
            assertionFailure("Unable to prepare tap sound: \\(error.localizedDescription)")
        }
    }

    func play() {
        guard let player else { return }
        if player.isPlaying {
            player.stop()
        }
        player.currentTime = 0
        player.play()
    }
}

@MainActor
final class DefaultAudioPlayer: AudioPlayerService {
    private let worker: AudioPlaybackWorker

    init() {
        if let url = Bundle.main.url(forResource: "muted-tap", withExtension: "wav") {
            worker = AudioPlaybackWorker(url: url)
            Task {
                await worker.prepare()
            }
        } else {
            // Keep the service safe if the optional sound resource is absent.
            worker = AudioPlaybackWorker(url: URL(fileURLWithPath: "/"))
        }
    }

    func playSound() {
        Task {
            await worker.play()
        }
    }
}
