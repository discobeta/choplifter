import Foundation

// MARK: - Stats

/// Lifetime tallies for one pilot. Badges are earned by crossing thresholds on these.
struct PilotStats: Codable, Equatable {
    var tanksDestroyed = 0
    var shipsSunk = 0
    var jetsDowned = 0
    var bombKills = 0
    var hostagesKilled = 0
    var fullLoads = 0
    var cleanSweeps = 0
    var flawlessLevels = 0
    var ditches = 0
    var campaignsCompleted = 0
}

/// Something notable that happened in play, reported by GameScene.
enum GameEvent {
    case tankDestroyed
    case shipSunk
    case jetDowned
    case bombKill
    case hostagesKilled(Int)
    case hostagesDelivered(Int)
    case levelCompleted(level: Int, cleanSweep: Bool, flawless: Bool)
    case ditched
}

// MARK: - Badges

struct Badge: Equatable {
    let id: String
    let icon: String
    let title: String
    let detail: String
    /// Earned once this returns true for the pilot.
    let condition: (PilotProfile) -> Bool

    static func == (lhs: Badge, rhs: Badge) -> Bool { lhs.id == rhs.id }
}

enum BadgeCatalog {
    static let all: [Badge] = [
        Badge(id: "first_tank", icon: "🎯", title: "First Blood", detail: "Destroy your first jeep") { $0.stats.tanksDestroyed >= 1 },
        Badge(id: "tank_25", icon: "💥", title: "Jeep Hunter", detail: "Destroy 25 jeeps") { $0.stats.tanksDestroyed >= 25 },
        Badge(id: "tank_100", icon: "🔥", title: "Armor Breaker", detail: "Destroy 100 jeeps") { $0.stats.tanksDestroyed >= 100 },
        Badge(id: "ship_10", icon: "⚓️", title: "Sea Wolf", detail: "Sink 10 enemy ships") { $0.stats.shipsSunk >= 10 },
        Badge(id: "first_jet", icon: "✈️", title: "Ace of the Sky", detail: "Shoot down a jet with your own guns") { $0.stats.jetsDowned >= 1 },
        Badge(id: "jet_10", icon: "🦅", title: "Top Gun", detail: "Shoot down 10 jets") { $0.stats.jetsDowned >= 10 },
        Badge(id: "bomb_20", icon: "🧨", title: "Bombardier", detail: "Destroy 20 targets with bombs") { $0.stats.bombKills >= 20 },
        Badge(id: "rescue_100", icon: "🛟", title: "Guardian Angel", detail: "Rescue 100 hostages") { $0.totalRescued >= 100 },
        Badge(id: "rescue_500", icon: "🏅", title: "Savior", detail: "Rescue 500 hostages") { $0.totalRescued >= 500 },
        Badge(id: "full_load", icon: "🚁", title: "Full House", detail: "Deliver 16 hostages in one trip") { $0.stats.fullLoads >= 1 },
        Badge(id: "clean_sweep", icon: "✨", title: "Clean Sweep", detail: "Finish a level without losing a hostage") { $0.stats.cleanSweeps >= 1 },
        Badge(id: "flawless", icon: "🛡️", title: "Untouchable", detail: "Finish a level without losing a life") { $0.stats.flawlessLevels >= 1 },
        Badge(id: "campaign", icon: "🏆", title: "Campaign Veteran", detail: "Complete the final level") { $0.stats.campaignsCompleted >= 1 },
        Badge(id: "grim_100", icon: "💀", title: "War Is Hell", detail: "100 hostages lost on your watch") { $0.stats.hostagesKilled >= 100 },
        Badge(id: "swim_call", icon: "🌊", title: "Swim Call", detail: "Ditch the chopper in the sea") { $0.stats.ditches >= 1 }
    ]

    static func badge(id: String) -> Badge? {
        all.first { $0.id == id }
    }
}

// MARK: - Recording

extension ProfileStore {

    /// Applies an event to the signed-in pilot, saves, and returns any badges just earned.
    @discardableResult
    func record(_ event: GameEvent) -> [Badge] {
        guard let id = currentProfileID, let index = profiles.firstIndex(where: { $0.id == id }) else { return [] }
        var profile = profiles[index]

        switch event {
        case .tankDestroyed:
            profile.stats.tanksDestroyed += 1
        case .shipSunk:
            profile.stats.shipsSunk += 1
        case .jetDowned:
            profile.stats.jetsDowned += 1
        case .bombKill:
            profile.stats.bombKills += 1
        case .hostagesKilled(let count):
            profile.stats.hostagesKilled += count
        case .hostagesDelivered(let count):
            // totalRescued is bumped by the mission record; only the trip size matters here.
            if count >= GameConfig.maxPassengers { profile.stats.fullLoads += 1 }
        case .levelCompleted(let level, let cleanSweep, let flawless):
            if cleanSweep { profile.stats.cleanSweeps += 1 }
            if flawless { profile.stats.flawlessLevels += 1 }
            if level >= GameConfig.totalLevels { profile.stats.campaignsCompleted += 1 }
        case .ditched:
            profile.stats.ditches += 1
        }

        let earned = BadgeCatalog.all.filter { profile.badges[$0.id] == nil && $0.condition(profile) }
        for badge in earned {
            profile.badges[badge.id] = Date()
        }
        replace(profile)
        return earned
    }
}
