import SpriteKit

/// Procedurally drawn rank patch: stripes for seamen, chevrons for petty officers, chevrons
/// under rockers for chiefs, sleeve stripes for officers and stars for admirals. Drawn to fit
/// a `size` box, navy patch behind.
class RankInsigniaNode: SKNode {

    init(rank: NavyRank, size: CGFloat) {
        super.init()
        build(rank: rank, size: size)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func build(rank: NavyRank, size: CGFloat) {
        let navy = UIColor(red: 0.07, green: 0.12, blue: 0.26, alpha: 1.0)
        let border = UIColor(red: 0.85, green: 0.70, blue: 0.30, alpha: 1.0)
        let gold = UIColor(red: 0.98, green: 0.80, blue: 0.30, alpha: 1.0)
        let white = UIColor(white: 0.95, alpha: 1.0)
        let red = UIColor(red: 0.80, green: 0.18, blue: 0.16, alpha: 1.0)

        let patch = SKShapeNode(path: {
            let p = CGMutablePath()
            let w = size, h = size * 1.1
            p.move(to: CGPoint(x: -w / 2, y: h / 2))
            p.addLine(to: CGPoint(x: w / 2, y: h / 2))
            p.addLine(to: CGPoint(x: w / 2, y: -h * 0.2))
            p.addQuadCurve(to: CGPoint(x: 0, y: -h / 2), control: CGPoint(x: w * 0.42, y: -h * 0.48))
            p.addQuadCurve(to: CGPoint(x: -w / 2, y: -h * 0.2), control: CGPoint(x: -w * 0.42, y: -h * 0.48))
            p.closeSubpath()
            return p
        }())
        patch.fillColor = navy
        patch.strokeColor = border
        patch.lineWidth = max(2, size * 0.03)
        addChild(patch)

        let unit = size * 0.13          // spacing between repeated marks
        let stroke = max(2, size * 0.06)

        func chevron(y: CGFloat, color: UIColor, width: CGFloat) {
            let path = CGMutablePath()
            path.move(to: CGPoint(x: -width / 2, y: y - unit * 0.9))
            path.addLine(to: CGPoint(x: 0, y: y))
            path.addLine(to: CGPoint(x: width / 2, y: y - unit * 0.9))
            let node = SKShapeNode(path: path)
            node.strokeColor = color
            node.lineWidth = stroke
            node.lineCap = .round
            node.lineJoin = .round
            addChild(node)
        }

        func rocker(y: CGFloat, color: UIColor, width: CGFloat) {
            let path = CGMutablePath()
            path.move(to: CGPoint(x: -width / 2, y: y - unit * 0.5))
            path.addQuadCurve(to: CGPoint(x: width / 2, y: y - unit * 0.5), control: CGPoint(x: 0, y: y + unit * 0.5))
            let node = SKShapeNode(path: path)
            node.strokeColor = color
            node.lineWidth = stroke
            node.lineCap = .round
            addChild(node)
        }

        func star(at point: CGPoint, radius: CGFloat, color: UIColor) {
            let path = CGMutablePath()
            for i in 0..<10 {
                let r = i % 2 == 0 ? radius : radius * 0.45
                let angle = CGFloat(i) * .pi / 5 - .pi / 2
                let p = CGPoint(x: point.x + cos(angle) * r, y: point.y - sin(angle) * r)
                if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
            }
            path.closeSubpath()
            let node = SKShapeNode(path: path)
            node.fillColor = color
            node.strokeColor = .clear
            addChild(node)
        }

        func bar(y: CGFloat, color: UIColor, width: CGFloat, thickness: CGFloat) {
            let node = SKSpriteNode(color: color, size: CGSize(width: width, height: thickness))
            node.position = CGPoint(x: 0, y: y)
            addChild(node)
        }

        let markWidth = size * 0.62

        switch rank.tier {
        case .enlisted:
            // Diagonal hash marks.
            for i in 0..<rank.grade {
                let y = CGFloat(i) * unit - CGFloat(rank.grade - 1) * unit / 2
                let path = CGMutablePath()
                path.move(to: CGPoint(x: -markWidth / 2, y: y - unit * 0.35))
                path.addLine(to: CGPoint(x: markWidth / 2, y: y + unit * 0.35))
                let node = SKShapeNode(path: path)
                node.strokeColor = white
                node.lineWidth = stroke
                node.lineCap = .round
                addChild(node)
            }

        case .pettyOfficer:
            let base = -size * 0.26
            for i in 0..<rank.grade {
                chevron(y: base + CGFloat(i) * unit, color: i == 0 ? red : white, width: markWidth)
            }
            star(at: CGPoint(x: 0, y: size * 0.30), radius: size * 0.09, color: gold)

        case .chief:
            let base = -size * 0.34
            for i in 0..<3 {
                chevron(y: base + CGFloat(i) * unit, color: i == 0 ? red : white, width: markWidth)
            }
            for i in 0..<rank.grade {
                rocker(y: size * 0.06 + CGFloat(i) * unit * 0.8, color: white, width: markWidth)
            }
            star(at: CGPoint(x: 0, y: size * 0.36), radius: size * 0.07, color: gold)

        case .officer:
            // Sleeve stripes: a half stripe for junior grade, otherwise full stripes.
            let count = rank.grade
            let thickness = size * 0.06
            let base = -size * 0.24
            for i in 0..<count {
                let isHalf = (rank.grade == 2 && i == 1)
                bar(y: base + CGFloat(i) * unit * 0.85, color: gold, width: markWidth, thickness: isHalf ? thickness * 0.5 : thickness)
            }
            star(at: CGPoint(x: 0, y: size * 0.30), radius: size * 0.09, color: gold)

        case .flag:
            let count = rank.grade
            let spacing = size * 0.17
            for i in 0..<count {
                let x = (CGFloat(i) - CGFloat(count - 1) / 2) * spacing
                star(at: CGPoint(x: x, y: size * 0.12), radius: size * 0.075, color: gold)
            }
            bar(y: -size * 0.18, color: gold, width: markWidth, thickness: size * 0.11)
            bar(y: -size * 0.32, color: gold, width: markWidth, thickness: size * 0.05)
        }
    }
}
