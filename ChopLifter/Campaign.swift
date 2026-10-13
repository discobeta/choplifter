import SpriteKit

/// One continuous evacuation, told across the existing ten playable missions.
struct CampaignMission {
    let title: String
    let location: String
    let briefing: String
    let aftermath: String
    let radio: String
    let terrain: LevelTheme.Terrain
    let night: Bool
    let storm: Bool
    enum Environment: String, CaseIterable {
        case desert, beach, river, city, village

        var operationsTitle: String {
            switch self {
            case .desert: return "DESERT OPERATIONS"
            case .beach: return "BEACH LANDING"
            case .river: return "JUNGLE RIVER"
            case .city: return "URBAN EXTRACTION"
            case .village: return "VILLAGE EVACUATION"
            }
        }
    }
    let environment: Environment
    let backgroundVariant: Int
    var artwork: String { "background_\(environment.rawValue)_\(backgroundVariant)" }

    static let all: [CampaignMission] = [
        .init(title: "FIRST LIGHT", location: "KHE RIVER / 0600", briefing: "A broken transmission reaches the airfield. Families are trapped in four camps upriver. You are callsign Lantern. Open the compounds and bring them home.", aftermath: "The first survivors carry a hand-drawn map. More camps lie beyond the tree line. Lantern is their only way out.", radio: "LANTERN, this is HAVEN. Follow the river. Bring them home.", terrain: .land, night: false, storm: false, environment: .village, backgroundVariant: 1),
        .init(title: "BROKEN STREETS", location: "OLD CITY / 1740", briefing: "Smoke is rising over the old city. The road convoy never arrived. Follow the survivors' map through the wrecked streets and evacuate the compounds before the corridor closes.", aftermath: "A rescued radio operator hears a distress call from the desert ridge. The signal is weak, but someone is still transmitting.", radio: "HAVEN: Smoke ahead. Clear the camp doors, then hold your fire.", terrain: .land, night: false, storm: false, environment: .city, backgroundVariant: 1),
        .init(title: "SILENT FREQUENCY", location: "DESERT RELAY / 2215", briefing: "A sandstorm has swallowed the desert relay. A radio team and local guides are being held near the old listening posts. Follow the moonlit dunes, watch the patrols, and recover the people behind the signal.", aftermath: "The operator restores contact with the river fleet. First, Lantern must cross the dust front and reach the camps beyond the dry wash.", radio: "RADIO TEAM: We can hear your rotors. Do not leave us here.", terrain: .land, night: true, storm: false, environment: .desert, backgroundVariant: 1),
        .init(title: "DUST FRONT", location: "DRY WASH / 0430", briefing: "Wind has buried the only road east. Stranded evacuees have taken shelter in guarded compounds beneath the mesas. Keep the helicopter steady and return to Haven for repairs between lifts.", aftermath: "The desert corridor is clear. Beyond it, floodwater has split the jungle villages into islands. Haven moves the rescue operation onto the river.", radio: "HAVEN: Weather closing in. Your pad is lit and ready.", terrain: .land, night: false, storm: true, environment: .desert, backgroundVariant: 2),
        .init(title: "RIVER CROSSING", location: "FLOODED DELTA / 0710", briefing: "The flood has cut the villages off. Your new home is the rescue carrier. Land only on islands or the flight deck; the river will swallow the helicopter.", aftermath: "The delta survivors report another camp along a jungle tributary. The rescue route follows the muddy riverbank inland.", radio: "CARRIER: Deck is clear. Islands only, Lantern. Watch the water.", terrain: .sea, night: false, storm: false, environment: .river, backgroundVariant: 1),
        .init(title: "CANOPY RUN", location: "JUNGLE TRIBUTARY / 1030", briefing: "Patrols are tightening their grip on the jungle riverbank. The camps beneath the canopy hold the last missing convoy. Make short rescue runs and use the base defenses for cover.", aftermath: "The convoy is accounted for. Their medic points toward an abandoned field hospital beyond the smoke.", radio: "HAVEN: Patrols on the valley floor. Keep your approach clear.", terrain: .land, night: false, storm: false, environment: .river, backgroundVariant: 2),
        .init(title: "EMBER VILLAGE", location: "OLD FIELD HOSPITAL / 1820", briefing: "The field hospital has been evacuated into nearby compounds. Its staff stayed behind with the wounded. Break open the shelters and get everyone you can to the landing zone.", aftermath: "The medics are safe. One final transmission arrives from the night watch: the coastal route is under attack.", radio: "MEDIC: We have people waiting. Give us a safe place to board.", terrain: .land, night: false, storm: false, environment: .village, backgroundVariant: 2),
        .init(title: "LAST TRANSMISSION", location: "RUINED HARBOR / 2340", briefing: "The relay in the ruined harbor is surrounded. Recover the signal crew and the villagers sheltering in the damaged warehouses. Their charts mark the only passage through the approaching storm.", aftermath: "The charts reveal a narrow coastal passage. Dawn is close. The last inland camps are directly in your flight path.", radio: "RELAY: Passage coordinates confirmed. We are coming to you.", terrain: .land, night: true, storm: false, environment: .city, backgroundVariant: 2),
        .init(title: "DAWN CORRIDOR", location: "LANDING BEACH / 0520", briefing: "This is the final shoreline sweep. Land on the sandy coastal strip, open every camp, and return the survivors to Haven. The carrier cannot hold offshore much longer.", aftermath: "Haven closes behind the final flight. Ahead lies the storm, the waiting carrier, and one last chain of islands.", radio: "HAVEN: Last inland lift. We will keep the lights on for you.", terrain: .land, night: false, storm: false, environment: .beach, backgroundVariant: 1),
        .init(title: "THE LONG WAY HOME", location: "OUTER BEACHES / 0610", briefing: "The last evacuees are stranded on storm-battered beach islands. Gunboats block the coastal passage and lightning covers the fleet. Land only on the islands or carrier deck. Bring your passengers home.", aftermath: "The carrier turns toward open water. The radio finally falls quiet. For everyone you brought aboard, the river now leads home.", radio: "CARRIER: Lantern, we have you in sight. Bring them home.", terrain: .sea, night: true, storm: true, environment: .beach, backgroundVariant: 2)
    ]
    static func mission(_ level: Int) -> CampaignMission { all[max(0, min(all.count - 1, level - 1))] }
}

enum CampaignStyle {
    static let ink = UIColor(red: 0.055, green: 0.075, blue: 0.061, alpha: 1)
    static let olive = UIColor(red: 0.22, green: 0.28, blue: 0.18, alpha: 1)
    static let amber = UIColor(red: 0.94, green: 0.66, blue: 0.28, alpha: 1)
    static let paper = UIColor(red: 0.94, green: 0.91, blue: 0.81, alpha: 1)

    static func art(_ name: String, size: CGSize) -> SKSpriteNode {
        let node = SKSpriteNode(imageNamed: name)
        let scale = max(size.width / node.size.width, size.height / node.size.height)
        node.size = CGSize(width: node.size.width * scale, height: node.size.height * scale)
        node.position = CGPoint(x: size.width / 2, y: size.height / 2)
        return node
    }
    static func text(_ text: String, x: CGFloat, y: CGFloat, size: CGFloat, color: UIColor = paper, width: CGFloat = 0, font: String = MenuStyle.monoFont) -> SKLabelNode {
        let label = MenuStyle.label(text, font: font, size: size, color: color, align: .left)
        label.position = CGPoint(x: x, y: y)
        if width > 0 { label.numberOfLines = 0; label.preferredMaxLayoutWidth = width; label.verticalAlignmentMode = .top }
        return label
    }
    static func button(_ title: String, width: CGFloat = 580) -> SKNode {
        let node = SKNode()
        let box = SKShapeNode(rectOf: CGSize(width: width, height: 76), cornerRadius: 4)
        box.fillColor = amber; box.strokeColor = paper.withAlphaComponent(0.5); box.lineWidth = 1
        node.addChild(box)
        let label = MenuStyle.label(title, font: MenuStyle.monoFont, size: 26, color: ink)
        node.addChild(label)
        return node
    }
    /// Native vector wing insignia stays sharp on the title and all menu sizes.
    static func insignia() -> SKNode {
        let node = SKNode()
        for side: CGFloat in [-1, 1] {
            for i in 0..<3 {
                let wing = SKSpriteNode(color: amber, size: CGSize(width: 64 - CGFloat(i) * 12, height: 5))
                wing.position = CGPoint(x: side * (52 - CGFloat(i) * 6), y: 12 - CGFloat(i) * 12)
                node.addChild(wing)
            }
        }
        let ring = SKShapeNode(circleOfRadius: 20)
        ring.strokeColor = amber; ring.lineWidth = 3; node.addChild(ring)
        let h = MenuStyle.label("H", font: MenuStyle.titleFont, size: 30, color: paper)
        node.addChild(h)
        return node
    }
}
