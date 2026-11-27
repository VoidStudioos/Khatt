import SwiftUI

/// Ultra-high performance background pattern renderer for lined, grid, and dot templates.
public struct PaperBackgroundView: View {
    let template: PaperTemplate

    public init(template: PaperTemplate) {
        self.template = template
    }

    public var body: some View {
        Canvas { context, size in
            let lineColor = Color.khattDivider
            let resolvedLineColor = context.resolve(lineColor)

            switch template {
            case .blank:
                break // Empty canvas

            case .lined:
                let spacing = template.lineSpacing
                var y = spacing + 40 // Top margin header offset
                while y < size.height {
                    var path = Path()
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                    context.stroke(path, with: resolvedLineColor, lineWidth: 0.8)
                    y += spacing
                }

            case .grid:
                let spacing = template.lineSpacing
                // Horizontal lines
                var y: CGFloat = 0
                while y < size.height {
                    var path = Path()
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                    context.stroke(path, with: resolvedLineColor, lineWidth: 0.6)
                    y += spacing
                }
                // Vertical lines
                var x: CGFloat = 0
                while x < size.width {
                    var path = Path()
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: size.height))
                    context.stroke(path, with: resolvedLineColor, lineWidth: 0.6)
                    x += spacing
                }

            case .dot:
                let spacing = template.lineSpacing
                var y = spacing
                while y < size.height {
                    var x = spacing
                    while x < size.width {
                        let dotRect = CGRect(x: x - 1, y: y - 1, width: 2, height: 2)
                        context.fill(Path(ellipseIn: dotRect), with: resolvedLineColor)
                        x += spacing
                    }
                    y += spacing
                }
            }
        }
        .background(Color.khattBackground)
        .ignoresSafeArea()
    }
}
