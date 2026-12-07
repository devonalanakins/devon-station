import SwiftUI
import StationCore

struct OverviewScreen: View {
    let scope: Workspace?
    let projects: [Project]
    let open: (Route) -> Void
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        StationPage(title: "Overview", subtitle: scope?.title ?? "Choose an available workspace.") {
            SourceLabel(title: "Example workspace")
            if scope?.id == FixtureCatalog.research {
                StationCard(elevated: true) {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 20) {
                            hero.fixedSize(horizontal: true, vertical: false)
                            LatticePlot(angle: 35, showAxes: false, showEdges: true)
                                .frame(width: 170, height: 135)
                        }
                        VStack(alignment: .leading, spacing: 12) {
                            hero
                            if !size.isAccessibilitySize {
                                LatticePlot(angle: 35, showAxes: false, showEdges: true).frame(height: 128)
                            }
                        }
                    }
                }
            }
            if let project = projects.first {
                LazyVGrid(columns: overviewColumns, alignment: .leading, spacing: 16) {
                    StationCard {
                        SectionTitle("Next action")
                        Button { open(.project(project.id)) } label: {
                            StationRow(title: project.nextAction, subtitle: project.title, symbol: "arrow.forward")
                        }
                        .buttonStyle(.plain)
                    }
                    StationCard {
                        SectionTitle("Project evidence")
                        Button { open(.project(project.id)) } label: {
                            StationRow(title: project.title, subtitle: "Example record", symbol: "doc.text")
                        }
                        .buttonStyle(.plain)
                    }
                }
            } else {
                StationEmpty(title: "No projects", symbol: "folder", message: "Projects appear here when this workspace contains records.")
            }
        }
    }

    private var overviewColumns: [GridItem] {
        let width: GridItem.Size = size.isAccessibilitySize ? .flexible() : .adaptive(minimum: 240)
        return [GridItem(width, spacing: 16, alignment: .top)]
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 12) {
            SourceLabel(title: "Resume research", symbol: "point.3.connected.trianglepath.dotted")
            Text("Long Horizon").font(.largeTitle.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text("Explore how a finite lattice changes with your view.")
                .font(.subheadline)
            Button { open(.research(.sandbox)) } label: {
                Label("Open lattice", systemImage: "arrow.right")
                    .foregroundStyle(StationPalette(scheme: scheme).accentLabel)
                    .frame(minHeight: 32)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("open-lattice")
        }
    }
}

struct ProjectsScreen: View {
    let scopeName: String?
    let projects: [Project]
    @State private var query = ""

    private var results: [Project] {
        let terms = query.split(whereSeparator: \.isWhitespace)
        return projects.filter { project in
            terms.allSatisfy { project.title.localizedStandardContains(String($0)) }
        }
    }

    var body: some View {
        StationPage(title: "Projects", subtitle: scopeName ?? "Choose an available workspace.") {
            SourceLabel(title: "Example records")
            TextField("Filter projects", text: $query).textFieldStyle(.roundedBorder)
            if results.isEmpty {
                StationEmpty(title: projects.isEmpty ? "No projects" : "No matching projects",
                             symbol: "folder", message: "The project list shows records for the selected workspace.")
            }
            ForEach(results) { project in
                StationCard {
                    NavigationLink(value: Route.project(project.id)) {
                        StationRow(title: project.title, subtitle: project.nextAction, symbol: "folder")
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("project-\(project.id)")
                }
            }
        }
    }
}

struct ProjectScreen: View {
    let project: Project

    var body: some View {
        StationPage(title: project.title, subtitle: project.objective) {
            SourceLabel(title: "Example project")
            StationCard {
                SectionTitle("Milestone")
                Text(project.milestone)
                Divider()
                SectionTitle("Next action")
                Text(project.nextAction)
            }
            StationCard {
                SectionTitle("Evidence")
                SourceLabel(title: "Local example", symbol: "doc.text")
                Text(project.exampleEvidence)
            }
            if project.scope == FixtureCatalog.software && project.id == "native-replacement" {
                PublicEvidenceCard(scope: project.scope, project: project.id)
            }
        }
    }
}

private struct PublicEvidenceCard: View {
    let scope: Workspace.ID
    let project: Project.ID
    @State private var state = EvidenceState.idle
    @State private var request = 0

    var body: some View {
        StationCard {
            SectionTitle("Public GitHub source")
            Text("Read the current main branch revision for the public DevonStation repository.")
                .font(.subheadline)
            switch state {
            case .idle:
                SourceLabel(title: "Ready to check")
            case .loading:
                ProgressView("Checking GitHub")
            case let .observed(receipt):
                SourceLabel(title: "Observed branch revision", symbol: "checkmark.circle")
                receiptView(receipt)
            case let .stale(receipt, failure):
                SourceLabel(title: "Earlier observation", symbol: "clock.arrow.circlepath")
                receiptView(receipt)
                Text(message(failure))
            case let .failed(failure):
                SourceLabel(title: message(failure), symbol: "exclamationmark.circle")
            }
            Button(request == 0 ? "Check public source" : "Check again") { request += 1 }
                .frame(minHeight: 44)
                .disabled(state == .loading)
        }
        .task(id: request) {
            guard request > 0 else { return }
            let previous = state.previousReceipt
            state = .loading
            do {
                let evidence = try await GitHubPublicEvidence().latest(in: scope, project: project)
                try Task.checkCancellation()
                state = .observed(evidence)
            } catch is CancellationError {
                state = previous.map(EvidenceState.observed) ?? .idle
            } catch {
                let reason = (error as? EvidenceFailure) ?? .unavailable
                state = previous.map { .stale($0, reason) } ?? .failed(reason)
            }
        }
    }

    @ViewBuilder
    private func receiptView(_ evidence: Evidence) -> some View {
        ViewThatFits(in: .horizontal) {
            Text(evidence.revision).font(.footnote.monospaced()).fixedSize()
            Text(verbatim: evidence.revision.map(String.init).joined(separator: "\u{200B}"))
                .font(.footnote.monospaced())
                .accessibilityLabel(Text(verbatim: evidence.revision))
        }
        Text(evidence.observedAt, format: .dateTime.year().month().day().hour().minute().second())
            .font(.subheadline)
        Link("Open exact commit", destination: evidence.source)
            .frame(minHeight: 44)
    }

    private func message(_ failure: EvidenceFailure) -> String {
        switch failure {
        case .offline: "Offline. Reconnect to check GitHub."
        case .denied: "GitHub denied the request."
        case .unavailable: "GitHub is unavailable. Try again later."
        case .invalidResponse: "GitHub returned an unexpected response."
        }
    }
}

struct WorkspacesScreen: View {
    let workspaces: [Workspace]
    let selected: Workspace.ID?

    var body: some View {
        StationPage(title: "Workspaces", subtitle: "Open a workspace to review its scope.") {
            SourceLabel(title: "Example workspaces")
            if workspaces.isEmpty {
                StationEmpty(title: "No workspace access", symbol: "lock", message: "There are no available workspaces.")
            }
            ForEach(workspaces) { workspace in
                StationCard {
                    NavigationLink(value: Route.workspace(workspace.id)) {
                        StationRow(title: workspace.title,
                                   subtitle: workspace.id == selected ? "\(workspace.category.rawValue) · Selected" : workspace.category.rawValue,
                                   symbol: "square.3.layers.3d")
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("workspace-\(workspace.id)")
                }
            }
        }
    }
}

struct WorkspaceScreen: View {
    @Environment(\.colorScheme) private var scheme
    let workspace: Workspace
    let active: Bool
    let documents: [WorkspaceDocument]
    let select: () -> Void

    var body: some View {
        StationPage(title: workspace.title, subtitle: workspace.category.rawValue) {
            SourceLabel(title: active ? "Selected example workspace" : "Example workspace")
            if active {
                StationCard {
                    SectionTitle("Goal")
                    Text(workspace.goal)
                    Divider()
                    SectionTitle("Review decision")
                    Text(workspace.decision)
                }
                StationCard {
                    SectionTitle("Deliverable")
                    if documents.isEmpty {
                        Text(workspace.deliverable)
                    } else {
                        ForEach(documents) { document in
                            NavigationLink(value: Route.document(document.id)) {
                                StationRow(title: document.title, subtitle: document.summary, symbol: "doc.text")
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("document-\(document.id)")
                        }
                    }
                }
            } else {
                Button(action: select) {
                    Text("Use this workspace")
                        .foregroundStyle(StationPalette(scheme: scheme).accentLabel)
                        .frame(minHeight: 32)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("select-workspace")
            }
        }
    }
}

struct WorkspaceDocumentScreen: View {
    let document: WorkspaceDocument
    let workspaceTitle: String

    var body: some View {
        StationPage(title: document.title, subtitle: workspaceTitle) {
            SourceLabel(title: "Example document", symbol: "doc.text")
            StationCard {
                SectionTitle(document.summary)
                Text(document.body)
            }
        }
    }
}
