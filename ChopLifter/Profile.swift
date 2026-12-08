import Foundation

// MARK: - Navy Ranks

/// One step on the promotion ladder. Every `missionsPerRank` completed missions earn the next.
struct NavyRank {
    enum Tier {
        case enlisted, pettyOfficer, chief, officer, flag
    }

    let title: String
    let tier: Tier
    /// 1-based position within the tier; drives the insignia (stripes, chevrons, bars, stars).
    let grade: Int
    /// One line read out at the promotion ceremony.
    let citation: String

    static let missionsPerRank = 10

    static let all: [NavyRank] = [
        NavyRank(title: "Seaman Recruit", tier: .enlisted, grade: 1, citation: "Welcome aboard. Keep your rotor clear and your hostages counted."),
        NavyRank(title: "Seaman Apprentice", tier: .enlisted, grade: 2, citation: "Ten sorties flown. The deck crew is starting to learn your name."),
        NavyRank(title: "Seaman", tier: .enlisted, grade: 3, citation: "You bring them home. That is the whole job, and you are doing it."),
        NavyRank(title: "Petty Officer Third Class", tier: .pettyOfficer, grade: 1, citation: "First chevron. New pilots now ask how you fly the approach."),
        NavyRank(title: "Petty Officer Second Class", tier: .pettyOfficer, grade: 2, citation: "Cool under fire. The jeeps have started to fear that silhouette."),
        NavyRank(title: "Petty Officer First Class", tier: .pettyOfficer, grade: 3, citation: "Three chevrons and a spotless rescue record."),
        NavyRank(title: "Chief Petty Officer", tier: .chief, grade: 1, citation: "The Chief. When the radio crackles, the whole squadron listens."),
        NavyRank(title: "Senior Chief Petty Officer", tier: .chief, grade: 2, citation: "Fifty missions. Legend status on every carrier in the fleet."),
        NavyRank(title: "Master Chief Petty Officer", tier: .chief, grade: 3, citation: "Master Chief. There is no tougher wings in the enlisted ranks."),
        NavyRank(title: "Ensign", tier: .officer, grade: 1, citation: "Commissioned. Gold on your sleeve and a squadron at your back."),
        NavyRank(title: "Lieutenant Junior Grade", tier: .officer, grade: 2, citation: "Junior grade, senior nerve."),
        NavyRank(title: "Lieutenant", tier: .officer, grade: 3, citation: "Two full stripes. Flight lead on every hostage run."),
        NavyRank(title: "Lieutenant Commander", tier: .officer, grade: 4, citation: "You plan the raids now. They still let you fly them."),
        NavyRank(title: "Commander", tier: .officer, grade: 5, citation: "Commander. Your call sign is painted on the carrier's island."),
        NavyRank(title: "Captain", tier: .officer, grade: 6, citation: "Four stripes. The ship is yours, and so is the sky above it."),
        NavyRank(title: "Rear Admiral (Lower Half)", tier: .flag, grade: 1, citation: "Flag rank. One star, one hundred and fifty rescues behind it."),
        NavyRank(title: "Rear Admiral", tier: .flag, grade: 2, citation: "Two stars. Task forces move when you say so."),
        NavyRank(title: "Vice Admiral", tier: .flag, grade: 3, citation: "Three stars, and still first into the hot zone."),
        NavyRank(title: "Admiral", tier: .flag, grade: 4, citation: "Four stars. The fleet flies your doctrine."),
        NavyRank(title: "Fleet Admiral", tier: .flag, grade: 5, citation: "Five stars. There is nothing left to promote you to, only more hostages to save.")
    ]

    static func index(forMissions missions: Int) -> Int {
        min(all.count - 1, max(0, missions) / missionsPerRank)
    }

    /// Missions still needed for the next rank, or nil at the top of the ladder.
    static func missionsToNextRank(forMissions missions: Int) -> Int? {
        let index = index(forMissions: missions)
        guard index < all.count - 1 else { return nil }
        return (index + 1) * missionsPerRank - missions
    }
}

// MARK: - Pilot Profile

/// One local player. Everything here is persisted on the device by `ProfileStore`.
struct PilotProfile: Codable, Equatable {
    var id: UUID
    var name: String
    /// Emoji shown next to the name.
    var avatar: String
    /// Every mission win counts, including replays; drives the rank.
    var missionsCompleted: Int
    var completedLevels: Set<Int>
    /// Best score per level, keyed by the level number as a string (JSON-friendly).
    var bestScores: [String: Int]
    var totalRescued: Int
    var createdAt: Date
    var stats: PilotStats
    /// Badge id to the moment it was earned.
    var badges: [String: Date]

    init(name: String, avatar: String) {
        id = UUID()
        self.name = name
        self.avatar = avatar
        missionsCompleted = 0
        completedLevels = []
        bestScores = [:]
        totalRescued = 0
        createdAt = Date()
        stats = PilotStats()
        badges = [:]
    }

    /// Tolerates profiles saved before stats and badges existed.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        avatar = try c.decode(String.self, forKey: .avatar)
        missionsCompleted = try c.decodeIfPresent(Int.self, forKey: .missionsCompleted) ?? 0
        completedLevels = try c.decodeIfPresent(Set<Int>.self, forKey: .completedLevels) ?? []
        bestScores = try c.decodeIfPresent([String: Int].self, forKey: .bestScores) ?? [:]
        totalRescued = try c.decodeIfPresent(Int.self, forKey: .totalRescued) ?? 0
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        stats = try c.decodeIfPresent(PilotStats.self, forKey: .stats) ?? PilotStats()
        badges = try c.decodeIfPresent([String: Date].self, forKey: .badges) ?? [:]
    }

    /// Earned badges, most recent first.
    var earnedBadges: [Badge] {
        badges.sorted { $0.value > $1.value }.compactMap { BadgeCatalog.badge(id: $0.key) }
    }

    var rankIndex: Int { NavyRank.index(forMissions: missionsCompleted) }
    var rank: NavyRank { NavyRank.all[rankIndex] }

    /// A pilot enlisted under this name flies with every level and song unlocked and cannot be shot down.
    static let cheatName = "ak"
    var isCheatPilot: Bool {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == Self.cheatName
    }

    /// The furthest level the pilot may start: one past their highest completion.
    var highestUnlockedLevel: Int {
        if isCheatPilot { return GameConfig.totalLevels }
        return min(GameConfig.totalLevels, (completedLevels.max() ?? 0) + 1)
    }

    func isUnlocked(_ level: Int) -> Bool { level <= highestUnlockedLevel }
    func hasCompleted(_ level: Int) -> Bool { completedLevels.contains(level) }
    func bestScore(for level: Int) -> Int? { bestScores[String(level)] }
}

// MARK: - Store

/// Local roster of pilots, saved in UserDefaults. One pilot is "current" and receives progress.
final class ProfileStore {
    static let shared = ProfileStore()

    static let avatars = ["🧑‍✈️", "👩‍✈️", "👨‍✈️", "🪖", "🦅", "⚓️", "🐬", "🦈", "🐯", "🚁", "🎖️", "🌊"]

    private(set) var profiles: [PilotProfile] = []
    private(set) var currentProfileID: UUID?

    private let profilesKey = "pilotProfiles"
    private let currentKey = "currentPilotID"

    private init() {
        load()
    }

    var current: PilotProfile? {
        guard let id = currentProfileID else { return nil }
        return profiles.first { $0.id == id }
    }

    @discardableResult
    func createProfile(name: String, avatar: String) -> PilotProfile {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let profile = PilotProfile(name: trimmed.isEmpty ? "PILOT \(profiles.count + 1)" : trimmed, avatar: avatar)
        profiles.append(profile)
        currentProfileID = profile.id
        save()
        return profile
    }

    func select(_ profile: PilotProfile) {
        currentProfileID = profile.id
        save()
    }

    /// Writes back an updated copy of a pilot (matched by id) and saves.
    func replace(_ profile: PilotProfile) {
        guard let index = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        profiles[index] = profile
        save()
    }

    func delete(_ profile: PilotProfile) {
        profiles.removeAll { $0.id == profile.id }
        if currentProfileID == profile.id { currentProfileID = profiles.first?.id }
        save()
    }

    /// Records a mission win for the current pilot. Returns the rank index before and after,
    /// so the caller can stage a promotion when they differ. Nil when nobody is signed in.
    @discardableResult
    func recordMissionComplete(level: Int, score: Int, rescued: Int) -> (before: Int, after: Int)? {
        guard let id = currentProfileID, let index = profiles.firstIndex(where: { $0.id == id }) else { return nil }
        let before = profiles[index].rankIndex
        profiles[index].missionsCompleted += 1
        profiles[index].completedLevels.insert(level)
        profiles[index].totalRescued += rescued
        let key = String(level)
        profiles[index].bestScores[key] = max(profiles[index].bestScores[key] ?? 0, score)
        save()
        return (before, profiles[index].rankIndex)
    }

    // MARK: Persistence

    private func load() {
        let defaults = UserDefaults.standard
        if let data = defaults.data(forKey: profilesKey),
           let decoded = try? JSONDecoder().decode([PilotProfile].self, from: data) {
            profiles = decoded
        }
        if let idString = defaults.string(forKey: currentKey), let id = UUID(uuidString: idString),
           profiles.contains(where: { $0.id == id }) {
            currentProfileID = id
        } else {
            currentProfileID = profiles.first?.id
        }
    }

    private func save() {
        let defaults = UserDefaults.standard
        if let data = try? JSONEncoder().encode(profiles) {
            defaults.set(data, forKey: profilesKey)
        }
        defaults.set(currentProfileID?.uuidString, forKey: currentKey)
        MusicManager.shared.synchronizeProgress()
    }
}
