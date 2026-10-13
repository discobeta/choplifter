import AVFoundation
import QuartzCore

struct MusicTrack: Equatable {
    let title: String
    let artist: String
    let album: String
    let artwork: String
    let file: String
    let unlockLevel: Int
    let version: String

    var displayTitle: String { version.isEmpty ? title : "\(title) (\(version))" }

    static let catalog: [MusicTrack] = [
        .init(title: "All Along the Watchtower", artist: "Jimi Hendrix", album: "Electric Ladyland", artwork: "album_electric_ladyland", file: "all-along-the-watchtower-8bit", unlockLevel: 1, version: "8-bit · Omnigrad"),
        .init(title: "Fortunate Son", artist: "Creedence Clearwater Revival", album: "Willy and the Poor Boys", artwork: "album_willy_and_the_poor_boys", file: "fortunate-son", unlockLevel: 2, version: ""),
        .init(title: "Proud Mary", artist: "Creedence Clearwater Revival", album: "Bayou Country", artwork: "album_bayou_country", file: "proud-mary-8bit", unlockLevel: 3, version: "8-bit"),
        .init(title: "Green River", artist: "Creedence Clearwater Revival", album: "Green River", artwork: "album_green_river", file: "green-river-8bit", unlockLevel: 4, version: "8-bit"),
        .init(title: "Down on the Corner", artist: "Creedence Clearwater Revival", album: "Willy and the Poor Boys", artwork: "album_willy_and_the_poor_boys", file: "down-on-the-corner-8bit", unlockLevel: 5, version: "8-bit"),
        .init(title: "Bad Moon Rising", artist: "Creedence Clearwater Revival", album: "Green River", artwork: "album_green_river", file: "bad-moon-rising-8bit", unlockLevel: 6, version: "8-bit"),
        .init(title: "Carry On Wayward Son", artist: "Kansas", album: "Leftoverture", artwork: "album_leftoverture", file: "carry-on-wayward-son-8bit", unlockLevel: 7, version: "8-bit"),
        .init(title: "The Final Countdown", artist: "Europe", album: "The Final Countdown", artwork: "album_the_final_countdown", file: "the-final-countdown-8bit", unlockLevel: 8, version: "8-bit"),
        .init(title: "Eye of the Tiger", artist: "Survivor", album: "Eye of the Tiger", artwork: "album_eye_of_the_tiger", file: "eye-of-the-tiger-8bit", unlockLevel: 9, version: "8-bit"),
        .init(title: "Take On Me", artist: "a-ha", album: "Hunting High and Low", artwork: "album_hunting_high_and_low", file: "take-on-me-8bit", unlockLevel: 10, version: "8-bit · UwUrGot")
    ]
}

/// Each pilot's reached levels determine the looping playlist, including manual skips.
final class MusicManager: NSObject, AVAudioPlayerDelegate {
    static let shared = MusicManager()
    let tracks = MusicTrack.catalog
    private(set) var currentIndex = 0
    private(set) var unlockedLevel = 1
    private(set) var isPausedByUser = false
    private(set) var playbackError: String?
    private var player: AVAudioPlayer?
    private var profileID: UUID?
    private var guestReachedLevel = 1
    private var lastSkipTime: TimeInterval = 0
    private var lastToggleTime: TimeInterval = 0

    var onTrackChanged: ((MusicTrack) -> Void)?
    var onPauseChanged: ((Bool) -> Void)?
    var currentTrack: MusicTrack { tracks[currentIndex] }
    var isPlaying: Bool { player?.isPlaying ?? false }
    var availableTracks: [MusicTrack] { tracks.filter { $0.unlockLevel <= unlockedLevel } }

    private override init() { super.init() }

    /// Progress already lives in the pilot save; existing pilots get their earned songs too.
    func synchronizeProgress() {
        let profile = ProfileStore.shared.current
        let changedPilot = profileID != profile?.id
        if changedPilot { guestReachedLevel = 1 }
        profileID = profile?.id
        unlockedLevel = profile?.highestUnlockedLevel ?? guestReachedLevel
        if changedPilot || currentTrack.unlockLevel > unlockedLevel {
            currentIndex = 0
            if player != nil { play(index: 0, resume: false) }
        }
    }

    /// Introduces the reached level's song, then continues through all earned tracks.
    func beginMission(level: Int) {
        if ProfileStore.shared.current == nil {
            guestReachedLevel = max(guestReachedLevel, min(GameConfig.totalLevels, max(1, level)))
        }
        synchronizeProgress()
        guard let index = tracks.firstIndex(where: { $0.unlockLevel == level }),
              tracks[index].unlockLevel <= unlockedLevel else { return }
        if player == nil || currentIndex != index { play(index: index, resume: false) }
    }

    func startBackgroundMusic() {
        synchronizeProgress()
        guard !isPausedByUser else { return }
        if let player {
            if !player.isPlaying { player.play() }
        } else {
            play(index: currentIndex, resume: false)
        }
    }

    @discardableResult
    func selectTrack(at index: Int) -> Bool {
        synchronizeProgress()
        guard tracks.indices.contains(index), tracks[index].unlockLevel <= unlockedLevel else { return false }
        return play(index: index, resume: true)
    }

    func skipToNextTrack() {
        let now = CACurrentMediaTime()
        guard now - lastSkipTime > 0.3 else { return }
        lastSkipTime = now
        advanceTrack(resume: true)
    }

    /// Natural song endings bypass button debounce, including the one-song looping case.
    func advanceTrack(resume: Bool = false) {
        synchronizeProgress()
        play(index: (currentIndex + 1) % availableTracks.count, resume: resume)
    }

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
            play(index: currentIndex, resume: false)
        }
        onPauseChanged?(isPausedByUser)
    }

    @discardableResult
    private func play(index: Int, resume: Bool) -> Bool {
        let available = availableTracks
        guard available.indices.contains(index) else { return false }
        // A damaged/missing resource cannot recurse forever or escape the unlocked playlist.
        for offset in 0..<available.count {
            let candidate = (index + offset) % available.count
            let track = available[candidate]
            guard let url = Bundle.main.url(forResource: track.file, withExtension: "mp3"),
                  let newPlayer = try? AVAudioPlayer(contentsOf: url) else { continue }
            newPlayer.delegate = self
            newPlayer.numberOfLoops = 0
            newPlayer.volume = 0.7
            newPlayer.prepareToPlay()
            player?.stop()
            player = newPlayer
            currentIndex = candidate
            playbackError = nil
            if resume && isPausedByUser {
                isPausedByUser = false
                onPauseChanged?(false)
            }
            if !isPausedByUser { newPlayer.play() }
            onTrackChanged?(track)
            return true
        }
        player?.stop()
        player = nil
        playbackError = "Soundtrack unavailable"
        return false
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        guard player === self.player, !isPausedByUser else { return }
        advanceTrack()
    }
}
