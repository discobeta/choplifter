import AVFoundation
import QuartzCore

struct MusicTrack {
    let title: String
    let file: String
}

/// Plays the soundtrack as a looping playlist. Tracks advance automatically when one ends,
/// and the player can skip ahead at any time (controller X, keyboard N).
final class MusicManager: NSObject, AVAudioPlayerDelegate {
    static let shared = MusicManager()

    let tracks: [MusicTrack] = [
        MusicTrack(title: "Fortunate Son", file: "fortunate-son"),
        MusicTrack(title: "Proud Mary (8-bit)", file: "proud-mary-8bit"),
        MusicTrack(title: "Green River (8-bit)", file: "green-river-8bit"),
        MusicTrack(title: "Down on the Corner (8-bit)", file: "down-on-the-corner-8bit"),
        MusicTrack(title: "Bad Moon Rising (8-bit)", file: "bad-moon-rising-8bit"),
        MusicTrack(title: "Carry On Wayward Son (8-bit)", file: "carry-on-wayward-son-8bit"),
        MusicTrack(title: "The Final Countdown (8-bit)", file: "the-final-countdown-8bit"),
        MusicTrack(title: "Eye of the Tiger (8-bit)", file: "eye-of-the-tiger-8bit")
    ]

    private(set) var currentIndex = 0
    private var player: AVAudioPlayer?

    /// Scenes hook this to show a "now playing" toast whenever the track changes.
    var onTrackChanged: ((MusicTrack) -> Void)?
    /// Scenes hook this to confirm a pause or resume requested by the player.
    var onPauseChanged: ((Bool) -> Void)?

    /// True while the player has paused the soundtrack. Skipping a track resumes it.
    private(set) var isPausedByUser = false

    var currentTrack: MusicTrack { tracks[currentIndex] }

    private override init() {
        super.init()
    }

    func startBackgroundMusic() {
        if let player {
            if !player.isPlaying { player.play() }
            return
        }
        play(index: currentIndex)
    }

    private var lastSkipTime: TimeInterval = 0
    private var lastToggleTime: TimeInterval = 0

    func skipToNextTrack() {
        // A single keypress can arrive via both the key-command path and the scene; debounce it.
        let now = CACurrentMediaTime()
        guard now - lastSkipTime > 0.3 else { return }
        lastSkipTime = now
        play(index: (currentIndex + 1) % tracks.count)
    }

    /// Pauses the soundtrack, or resumes it where it left off.
    func togglePaused() {
        let now = CACurrentMediaTime()
        guard now - lastToggleTime > 0.3 else { return }
        lastToggleTime = now

        isPausedByUser.toggle()
        if isPausedByUser {
            player?.pause()
        } else if let player {
            player.play()
        } else {
            play(index: currentIndex)
        }
        onPauseChanged?(isPausedByUser)
    }

    private func play(index: Int) {
        guard !tracks.isEmpty else { return }
        let track = tracks[index]

        guard let url = Bundle.main.url(forResource: track.file, withExtension: "mp3") else {
            assertionFailure("Missing soundtrack resource: \(track.file).mp3")
            // Skip over a missing file rather than stalling the playlist.
            if tracks.count > 1 { play(index: (index + 1) % tracks.count) }
            return
        }

        do {
            let newPlayer = try AVAudioPlayer(contentsOf: url)
            newPlayer.delegate = self
            newPlayer.numberOfLoops = 0
            newPlayer.volume = 0.7
            newPlayer.prepareToPlay()
            player?.stop()
            player = newPlayer
            currentIndex = index
            newPlayer.play()
            if isPausedByUser {
                isPausedByUser = false
                onPauseChanged?(false)
            }
            onTrackChanged?(track)
        } catch {
            assertionFailure("Failed to load soundtrack: \(error)")
        }
    }

    // MARK: - AVAudioPlayerDelegate

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        guard !isPausedByUser else { return }
        skipToNextTrack()
    }
}
