import SpriteKit

// MARK: - Physics Categories
struct PhysicsCategory {
    static let none: UInt32 = 0
    static let helicopter: UInt32 = 1 << 0
    static let ground: UInt32 = 1 << 1
    static let hostage: UInt32 = 1 << 2
    static let playerBullet: UInt32 = 1 << 3
    static let playerBomb: UInt32 = 1 << 4
    static let enemyBullet: UInt32 = 1 << 5
    static let tank: UInt32 = 1 << 6
    static let jet: UInt32 = 1 << 7
    static let barracks: UInt32 = 1 << 8
    static let base: UInt32 = 1 << 9
    static let boss: UInt32 = 1 << 10
}

// MARK: - Game Configuration
struct GameConfig {
    // World
    static let worldWidth: CGFloat = 8000
    static let groundLevel: CGFloat = 100
    static let sceneSize = CGSize(width: 1920, height: 1080)

    // Levels
    /// Number of missions to complete before the campaign is won. Each uses a different backdrop.
    static let totalLevels = 20
    /// Extra danger applied at the start of each level beyond the first.
    static let dangerPerLevel = 2

    // Positions
    static let baseX: CGFloat = 600
    static let barracksPositions: [CGFloat] = [2500, 4000, 5500, 7000]

    // Helicopter
    static let maxPassengers = 16
    static let playerLives = 3
    static let helicopterHealth = 3
    static let helicopterSpeed: CGFloat = 350
    static let helicopterSize = CGSize(width: 80, height: 35)
    static let rotorWidth: CGFloat = 70

    // Helicopter tilt
    static let helicopterTiltAngle: CGFloat = 12.0 * .pi / 180.0  // ~12 degrees
    static let helicopterTiltLerpSpeed: CGFloat = 10.0             // radians/sec interpolation rate
    static let helicopterTurnDuration: TimeInterval = 0.24

    // Helicopter boost
    static let boostSpeedMultiplier: CGFloat = 1.9
    static let boostDuration: TimeInterval = 1.6
    static let boostCooldown: TimeInterval = 5.0
    static let boostTiltMultiplier: CGFloat = 1.5

    // Main rotor revolutions per second; the tail rotor spins proportionally faster.
    static let rotorSpeedFlying: CGFloat = 4.0
    static let rotorSpeedGrounded: CGFloat = 1.6
    static let rotorSpeedBoosting: CGFloat = 6.5

    // Hostages
    static let hostagesPerBarracks = 16
    static let totalBarracks = 4
    static let hostageWalkSpeed: CGFloat = 50
    static let hostageBoardingRange: CGFloat = 250
    static let hostageSize = CGSize(width: 9 * 0.88, height: 20 * 0.88)
    static let hostageVisualScale: CGFloat = 0.85 * 0.88

    // Bullets
    static let playerBulletSpeed: CGFloat = 800
    static let bulletSize = CGSize(width: 6, height: 3)
    static let playerFireRate: TimeInterval = 0.15
    static let playerBombSpeed: CGFloat = 220
    static let playerBombSize = CGSize(width: 12, height: 16)
    static let playerBombVisualSize = CGSize(width: 32, height: 14)
    static let playerBombCooldown: TimeInterval = 0.35
    static let playerBombBlastRadius: CGFloat = 130

    // Tanks
    static let tankSpeed: CGFloat = 60
    static let jeepArtworkWidth: CGFloat = 156
    static let jeepVisualWidth: CGFloat = jeepArtworkWidth * 0.88
    static let tankBulletSpeed: CGFloat = 300
    static let tankSize = CGSize(width: 60, height: 30)
    static let tankTurretSize = CGSize(width: 30, height: 12)
    static let tankHealth = 2
    static let tankFireInterval: TimeInterval = 2.5
    static let tankShellSize = CGSize(width: 20, height: 7)
    /// Downward acceleration on tank shells (points/s^2). Gentle, so rounds lob in a shallow arc.
    static let tankShellGravity: CGFloat = 140

    // Sea levels (carrier, islands, gunboats)
    static let carrierDeckWidth: CGFloat = 560
    static let carrierLandingWidth: CGFloat = 480
    /// Flat, landable top of each island; the slopes into the water extend beyond this.
    static let islandWidth: CGFloat = 700
    static let boatSpeed: CGFloat = 90
    static let boatHealth = 2
    /// Warships: slow, tough, and fire from two turrets in turn.
    static let warshipSpeed: CGFloat = 45
    static let warshipHealth = 6
    static let warshipFireInterval: TimeInterval = 1.3
    /// Cap on warships afloat at once; further spawns fall back to gunboats.
    static let maxActiveWarships = 3
    /// Height above the water at which the low-altitude warning starts flashing.
    static let waterWarningHeight: CGFloat = 110

    // Jets
    static let jetFireInterval: TimeInterval = 0.65
    static let jetSpeed: CGFloat = 450
    static let jetBulletSpeed: CGFloat = 400
    static let jetSize = CGSize(width: 50, height: 20)

    // Mekong Crossing enemies
    static let droneSpeed: CGFloat = 250
    static let droneFireInterval: TimeInterval = 1.7
    static let droneStandoff: CGFloat = 380
    static let bomberSpeed: CGFloat = 210
    static let bomberHealth = 4
    static let bomberDropInterval: TimeInterval = 0.5
    static let flakHealth = 3
    static let flakFireInterval: TimeInterval = 2.8
    static let flakRange: CGFloat = 1100
    static let flakShellSpeed: CGFloat = 430
    static let flakFragments = 8
    static let missileTruckSpeed: CGFloat = 32
    static let missileTruckHealth = 3
    static let missileFireInterval: TimeInterval = 5.5
    static let missileRange: CGFloat = 900
    /// Slower than the helicopter, so flying away or boosting always shakes it.
    static let homingMissileSpeed: CGFloat = 320
    static let homingMissileTurnRate: CGFloat = 1.5
    /// Flak, missile trucks and drones hold fire on a helicopter this close to the ground, so landings stay possible.
    static let groundGunMinimumTargetHeight: CGFloat = 170

    // Base
    static let baseSize = CGSize(width: 200, height: 20)
    static let basePadSize = CGSize(width: 120, height: 8)
    static let baseDefenseRadius: CGFloat = 1000
    static let baseMissileInterval: TimeInterval = 2.5
    static let baseMissileFlightTime: TimeInterval = 1.2
    static let baseAirDefenseRadius: CGFloat = 1500
    static let baseAirMissileInterval: TimeInterval = 1.0
    static let baseAirMissileSpeed: CGFloat = 950
    static let baseAirMissileMaxFlightTime: TimeInterval = 3.0

    // Barracks
    static let barracksSize = CGSize(width: 100, height: 60)

    // Scoring
    static let scorePerTankKill = 100
    static let scorePerJetKill = 200
    static let scorePerHostageRescued = 500
    static let scorePerHostageLoaded = 50
    static let scorePerBarracksOpened = 150

    // Colors
    static let skyColor = UIColor(red: 0.35, green: 0.55, blue: 0.85, alpha: 1.0)
    static let groundColor = UIColor(red: 0.3, green: 0.5, blue: 0.2, alpha: 1.0)
    static let dirtColor = UIColor(red: 0.45, green: 0.35, blue: 0.2, alpha: 1.0)
    static let heliColor = UIColor(red: 0.25, green: 0.45, blue: 0.25, alpha: 1.0)
    static let heliDarkColor = UIColor(red: 0.15, green: 0.3, blue: 0.15, alpha: 1.0)
    static let hostageColor = UIColor.yellow
    static let tankColor = UIColor(red: 0.35, green: 0.35, blue: 0.3, alpha: 1.0)
    static let tankDarkColor = UIColor(red: 0.25, green: 0.25, blue: 0.2, alpha: 1.0)
    static let jetColor = UIColor(red: 0.6, green: 0.6, blue: 0.7, alpha: 1.0)
    static let barracksColor = UIColor(red: 0.5, green: 0.3, blue: 0.2, alpha: 1.0)
    static let barracksOpenColor = UIColor(red: 0.35, green: 0.2, blue: 0.12, alpha: 1.0)
    static let baseColor = CampaignStyle.olive
    static let basePadColor = UIColor(red: 0.40, green: 0.39, blue: 0.29, alpha: 1.0)
    static let playerBulletColor = UIColor.yellow
    static let enemyBulletColor = UIColor.red
    static let rotorColor = UIColor(red: 0.4, green: 0.4, blue: 0.4, alpha: 1.0)
}

// MARK: - Enums
enum HeliState {
    case flying, hovering, landing, grounded, takingOff, destroyed
}

enum FacingDirection {
    case left, right, forward
}

enum HostageState {
    case inBuilding, released, walking, boarding, onboard, rescued, dead
}

enum BarracksState {
    case closed, opened, empty
}

enum BulletOwner {
    case player, enemy
}

enum ProjectileKind {
    case bullet, bomb
    /// Tank round: arcs under its own gravity and carries a stylized shell visual.
    case shell
}

// MARK: - Input Delegate
protocol InputDelegate: AnyObject {
    func inputMovement(dx: CGFloat, dy: CGFloat)
    func inputFire()
    func inputStopFire()
    func inputFacingChanged(_ direction: FacingDirection)
    func inputPause()
    func inputBoost()
    func inputNextTrack()
    func inputToggleMusic()
}
