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
        .init(title: "Take On Me", artist: "a-ha", album: "Hunting High and Low", artwork: "album_hunting_high_and_low", file: "take-on-me-8bit", unlockLevel: 10, version: "8-bit · UwUrGot"),
        // Mekong Crossing uses mission artwork for each track.
        .init(title: "My Life, My Rules", artist: "DJ Elynzoo", album: "My Life, My Rules", artwork: "album_my_life_my_rules", file: "my-life-my-rules", unlockLevel: 11, version: ""),
        .init(title: "Never Gonna Give You Up", artist: "Rick Astley", album: "Whenever You Need Somebody", artwork: "album_never_gonna_give_you_up", file: "never-gonna-give-you-up-8bit", unlockLevel: 12, version: "8-bit"),
        .init(title: "Money for Nothing", artist: "Dire Straits", album: "Brothers in Arms", artwork: "album_money_for_nothing", file: "money-for-nothing-8bit", unlockLevel: 13, version: "8-bit · Raxlen Slice"),
        .init(title: "Rockit", artist: "Herbie Hancock", album: "Future Shock", artwork: "album_rockit", file: "rockit-8bit", unlockLevel: 14, version: "8-bit · Raxlen Slice"),
        .init(title: "Any Way You Want It", artist: "Journey", album: "Departure", artwork: "album_any_way_you_want_it", file: "any-way-you-want-it-8bit", unlockLevel: 15, version: "8-bit · Raxlen Slice"),
        .init(title: "Paradise City", artist: "Guns N' Roses", album: "Appetite for Destruction", artwork: "album_paradise_city", file: "paradise-city-8bit", unlockLevel: 16, version: "8-bit · Raxlen Slice"),
        .init(title: "We're Not Gonna Take It", artist: "Twisted Sister", album: "Stay Hungry", artwork: "album_were_not_gonna_take_it", file: "were-not-gonna-take-it-8bit", unlockLevel: 17, version: "8-bit · Raxlen Slice"),
        .init(title: "Girls, Girls, Girls", artist: "Mötley Crüe", album: "Girls, Girls, Girls", artwork: "album_girls_girls_girls", file: "girls-girls-girls-8bit", unlockLevel: 18, version: "8-bit · Raxlen Slice"),
        .init(title: "Everybody Wants to Rule the World", artist: "Tears for Fears", album: "Songs from the Big Chair", artwork: "album_everybody_wants_to_rule_the_world", file: "everybody-wants-to-rule-the-world-8bit", unlockLevel: 19, version: "8-bit · Raxlen Slice"),
        .init(title: "Take My Breath Away", artist: "Berlin", album: "Top Gun (Original Motion Picture Soundtrack)", artwork: "album_take_my_breath_away", file: "take-my-breath-away-8bit", unlockLevel: 20, version: "8-bit · Raxlen Slice")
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
