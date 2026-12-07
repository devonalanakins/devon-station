import SwiftUI
import StationCore

struct ResearchHome: View {
    @Environment(\.colorScheme) private var scheme
    let workspace: Workspace?
    let selectResearch: () -> Void
    let researchAvailable: Bool

    var body: some View {
        StationPage(title: "Research", subtitle: "Post-quantum cryptography and reproducible mathematical work.") {
            if workspace?.id == FixtureCatalog.research {
                StationCard(elevated: true) {
                    SourceLabel(title: "PQC laboratory · Local example")
                    SectionTitle("A finite integer lattice")
                    Text("How do three integer coordinates define points in a bounded lattice?")
                    NavigationLink(value: Route.research(.sandbox)) {
                        StationRow(title: "Open lattice", subtitle: "75 points · interactive projection", symbol: "cube")
                    }
                    .buttonStyle(.plain)
                }
                ForEach(ResearchSection.allCases) { section in
                    StationCard {
                        NavigationLink(value: Route.research(section)) {
                            StationRow(title: section.rawValue, subtitle: section.summary, symbol: "doc.text")
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("research-\(section.rawValue)")
                    }
                }
            } else {
                StationEmpty(title: "Lab workspace required", symbol: "lock",
                             message: "Research records are scoped to Long Horizon Lab.")
                if researchAvailable {
                    Button(action: selectResearch) {
                        Text("Use Long Horizon Lab")
                            .foregroundStyle(StationPalette(scheme: scheme).accentLabel)
                            .frame(minHeight: 32)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
    }
}

struct ResearchDetail: View {
    let section: ResearchSection
    @State private var planPresented = false

    var body: some View {
        StationPage(title: section == .sandbox ? "Lattice visualizer" : section.rawValue,
                    subtitle: section.summary) {
            SourceLabel(title: "Local mathematical example")
            switch section {
            case .sandbox:
                LatticeControls()
                NavigationLink("Open notebook", value: Route.research(.notebook))
                    .frame(minHeight: 44)
            case .library:
                StationCard {
                    SectionTitle("Definitions")
                    Text("A lattice with the standard basis is the set of all integer triples in three-dimensional space. The visualizer shows a finite subset.")
                }
            case .notebook:
                StationCard {
                    SectionTitle("Question")
                    Text("Which points lie in this bounded subset of the standard integer lattice?")
                    SectionTitle("Basis and bounds")
                    Text("e₁ = (1, 0, 0), e₂ = (0, 1, 0), e₃ = (0, 0, 1)")
                        .font(.body.monospaced())
                    Text("Use integer coefficients x and y from −2 through 2 and z from −1 through 1. The view projects the resulting triples onto a plane.")
                }
                NavigationLink("View results", value: Route.research(.results)).frame(minHeight: 44)
            case .proofs:
                StationEmpty(title: "No proof receipt", symbol: "checkmark.seal",
                             message: "Formal verification requires a theorem statement, proof artifact and checker output.")
            case .compute:
                StationCard {
                    SectionTitle("Local enumeration")
                    Text("The example uses the built-in integer coordinate ranges.")
                    SourceLabel(title: "Remote execution unavailable", symbol: "lock")
                    Button("Review example plan") { planPresented = true }.frame(minHeight: 44)
                }
            case .results:
                StationCard {
                    SectionTitle("Enumeration")
                    Text("\(Lattice.points.count) integer triples")
                        .font(.title2.monospacedDigit())
                    Text("Five x values, five y values and three z values give 5 × 5 × 3 distinct points. Evidence type: finite enumeration.")
                }
            }
        }
        .alert("Example plan", isPresented: $planPresented) {
            Button("Done", role: .cancel) {}
        } message: {
            Text("Input: standard integer basis and bounded ranges. Output: a local point count. Provider, source revision and budget approval are required for a remote execution plan.")
        }
    }
}

private struct LatticeControls: View {
    private static let initialAngle = 35.0
    private static let rotationRange = -180.0...180.0
    private static let rotationStep = 15.0

    @State private var angle = LatticeControls.initialAngle
    @State private var showAxes = true
    @State private var showEdges = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        StationCard(elevated: true) {
            LatticePlot(angle: angle, showAxes: showAxes, showEdges: showEdges)
                .frame(height: typeSize.isAccessibilitySize ? 150 : 260)
            Text("\(Lattice.points.count) points. x and y from −2 to 2, z from −1 to 1. Standard integer basis.")
                .font(.subheadline)
                .accessibilityLabel("\(Lattice.points.count) points in the standard integer basis. x and y each range from negative two to two. z ranges from negative one to one.")
            Text("Rotation \(Int(angle.rounded()))°")
                .font(.subheadline.monospacedDigit())
                .accessibilityIdentifier("lattice-angle-readout")
            Slider(value: $angle, in: Self.rotationRange, step: 1) {
                Text("Rotation")
            }
            .frame(minHeight: 44)
            .accessibilityValue(Text("\(Int(angle.rounded())) degrees"))
            .accessibilityIdentifier("lattice-rotation")
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { rotationButtons }
                VStack(alignment: .leading, spacing: 8) { rotationButtons }
            }
            Toggle("Show axes", isOn: $showAxes).frame(minHeight: 44)
            Toggle("Show connections", isOn: $showEdges).frame(minHeight: 44)
            Button("Reset view") {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) {
                    angle = Self.initialAngle
                    showAxes = true
                    showEdges = true
                }
            }
            .frame(minHeight: 44)
            .accessibilityIdentifier("lattice-reset")
        }
    }

    @ViewBuilder private var rotationButtons: some View {
        Button {
            rotate(by: -Self.rotationStep)
        } label: {
            Label("Rotate left", systemImage: "arrow.counterclockwise")
                .frame(minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityHint("Decreases the angle by up to 15 degrees")
        .accessibilityIdentifier("lattice-rotate-left")
        .keyboardShortcut(.leftArrow, modifiers: .option)
        .disabled(angle <= Self.rotationRange.lowerBound)

        Button {
            rotate(by: Self.rotationStep)
        } label: {
            Label("Rotate right", systemImage: "arrow.clockwise")
                .frame(minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityHint("Increases the angle by up to 15 degrees")
        .accessibilityIdentifier("lattice-rotate-right")
        .keyboardShortcut(.rightArrow, modifiers: .option)
        .disabled(angle >= Self.rotationRange.upperBound)
    }

    private func rotate(by delta: Double) {
        angle = min(max(angle + delta, Self.rotationRange.lowerBound), Self.rotationRange.upperBound)
    }
}

struct LatticePlot: View {
    var angle: Double
    let showAxes: Bool
    let showEdges: Bool
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = StationPalette(scheme: scheme)
        Canvas { context, size in
            let scale = min(size.width / 7, size.height / 5.6)
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            var edges = Path()
            let points = Lattice.points.map { ($0, Lattice.project($0, azimuth: angle)) }

            func location(_ projection: Lattice.Projection) -> CGPoint {
                CGPoint(x: center.x + projection.x * scale, y: center.y - projection.y * scale)
            }

            if showEdges {
                for (point, projection) in points {
                    for neighbor in Lattice.forwardNeighbors(of: point) {
                        edges.move(to: location(projection))
                        edges.addLine(to: location(Lattice.project(neighbor, azimuth: angle)))
                    }
                }
                context.stroke(edges, with: .color(palette.accent.opacity(0.37)), lineWidth: 0.85)
            }

            for (_, projection) in points.sorted(by: { $0.1.depth < $1.1.depth }) {
                let p = location(projection)
                let radius = max(1.5, min(3.4, scale * 0.065))
                let bounds = CGRect(x: p.x - radius, y: p.y - radius, width: radius * 2, height: radius * 2)
                context.fill(Path(ellipseIn: bounds), with: .color(palette.accent))
            }

            if showAxes {
                let axes = [("x", Lattice.Point(3, 0, 0)), ("y", Lattice.Point(0, 3, 0)), ("z", Lattice.Point(0, 0, 2))]
                for (name, axis) in axes {
                    let end = location(Lattice.project(axis, azimuth: angle))
                    let axisPath = Path { path in
                        path.move(to: center)
                        path.addLine(to: end)
                    }
                    context.stroke(axisPath, with: .color(palette.text.opacity(0.72)), lineWidth: 1.1)
                    context.draw(Text(name).font(.caption.monospaced()).foregroundStyle(palette.text),
                                 at: CGPoint(x: end.x, y: end.y - 8))
                }
            }
        }
        .background(palette.canvas, in: RoundedRectangle(cornerRadius: 14))
        .accessibilityHidden(true)
    }
}
