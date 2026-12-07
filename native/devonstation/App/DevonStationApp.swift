import SwiftUI
import StationCore

@main
struct DevonStationApp: App {
    var body: some Scene {
        WindowGroup {
            StationRoot(catalog: .demo)
            #if os(macOS)
                .frame(minWidth: 480, minHeight: 420)
            #endif
        }
        #if os(macOS)
        .defaultSize(width: 1120, height: 780)
        #endif
    }
}

private enum Appearance: String, CaseIterable {
    case system = "System", light = "Light", dark = "Dark"

    var scheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

private enum Panel: String, Identifiable {
    case search, settings
    var id: Self { self }
}

struct StationRoot: View {
    let catalog: FixtureCatalog
    @Environment(\.colorScheme) private var scheme
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var sizeClass
    #endif

    @SceneStorage("station.destination") private var savedDestination = Destination.overview.rawValue
    @SceneStorage("station.scope") private var savedScope = FixtureCatalog.research
    @AppStorage("station.appearance") private var appearance = Appearance.system
    @State private var columns: NavigationSplitViewVisibility = .all
    @State private var paths: [Destination: [Route]] = [:]
    @State private var panel: Panel?
    @State private var pendingSearchRoute: Route?
    @State private var pendingNavigation: Route?

    private var selection: Binding<Destination> {
        Binding(get: { Destination(rawValue: savedDestination) ?? .overview }, set: { destination in
            if pendingNavigation?.destination != destination { pendingNavigation = nil }
            savedDestination = destination.rawValue
        })
    }

    private var scope: Workspace? {
        (try? catalog.workspace(savedScope)) ?? catalog.workspaces.first
    }

    var body: some View {
        let palette = StationPalette(scheme: scheme)
        navigation
            .tint(palette.accent)
            .preferredColorScheme(appearance.scheme)
            .sheet(item: $panel, onDismiss: openPendingSearchRoute) { item in
                switch item {
                case .search:
                    SearchPanel(catalog: catalog, scope: scope?.id, open: { route in
                        pendingSearchRoute = route
                        panel = nil
                    }, close: { panel = nil })
                case .settings:
                    NavigationStack {
                        Form {
                            Picker("Appearance", selection: $appearance) {
                                ForEach(Appearance.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                            }
                            Section("Connections") {
                                Text("Public GitHub evidence is available on request in the Software Studio.")
                                Text("Knowledge and Long Horizon are disconnected.")
                            }
                            Section("Privacy") {
                                Text("Workspace content is synthetic. The app saves appearance and navigation preferences on this device.")
                            }
                        }
                        .navigationTitle("Settings")
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) { Button("Done") { panel = nil } }
                        }
                    }
                }
            }
    }

    @ViewBuilder private var navigation: some View {
        #if os(iOS)
        if sizeClass == .compact {
            TabView(selection: selection) {
                ForEach(Destination.allCases) { destination in
                    stack(destination)
                        .tabItem { Label(destination.rawValue, systemImage: destination.symbol) }
                        .tag(destination)
                }
            }
        } else {
            split
        }
        #else
        split
        #endif
    }

    private var split: some View {
        NavigationSplitView(columnVisibility: $columns) {
            List(selection: Binding<Destination?>(
                get: { selection.wrappedValue },
                set: { if let destination = $0 { selection.wrappedValue = destination } }
            )) {
                ForEach(Destination.allCases) { destination in
                    NavigationLink(value: destination) {
                        Label(destination.rawValue, systemImage: destination.symbol)
                    }
                    .tag(destination)
                    .accessibilityIdentifier("destination-\(destination.rawValue)")
                }
            }
            .listStyle(.sidebar)
            .scrollContentBackground(.hidden)
            .background(StationPalette(scheme: scheme).navigation)
            .navigationTitle("DevonStation")
            .navigationSplitViewColumnWidth(min: 175, ideal: 210)
        } detail: {
            stack(selection.wrappedValue)
                .id(selection.wrappedValue)
        }
        .navigationSplitViewStyle(.balanced)
    }

    private func stack(_ destination: Destination) -> some View {
        let path = Binding<[Route]>(get: { paths[destination, default: []] },
                                    set: { paths[destination] = $0 })
        return NavigationStack(path: path) {
            root(destination)
                .toolbar { stationActions }
                .navigationDestination(for: Route.self) { route in
                    detail(route)
                        .toolbar { stationActions }
                }
        }
        .task(id: pendingNavigation) {
            guard let route = pendingNavigation, route.destination == destination else { return }
            await Task.yield()
            guard pendingNavigation == route, selection.wrappedValue == destination, !Task.isCancelled else { return }
            paths[destination] = [route]
            pendingNavigation = nil
        }
    }

    private var stationActions: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button { panel = .search } label: { Label("Search", systemImage: "magnifyingglass") }
                .keyboardShortcut("k", modifiers: .command)
                .accessibilityIdentifier("global-search")
            Button { panel = .settings } label: { Label("Settings", systemImage: "gearshape") }
                .accessibilityIdentifier("station-settings")
        }
    }

    @ViewBuilder private func root(_ destination: Destination) -> some View {
        switch destination {
        case .overview:
            OverviewScreen(scope: scope, projects: currentProjects, open: open)
        case .projects:
            ProjectsScreen(scopeName: scope?.title, projects: currentProjects)
        case .research:
            ResearchHome(workspace: scope, selectResearch: { switchTo(FixtureCatalog.research) },
                         researchAvailable: (try? catalog.workspace(FixtureCatalog.research)) != nil)
        case .workspaces:
            WorkspacesScreen(workspaces: catalog.workspaces, selected: scope?.id)
        }
    }

    private var currentProjects: [Project] {
        guard let scope else { return [] }
        return (try? catalog.projects(in: scope.id)) ?? []
    }

    @ViewBuilder private func detail(_ route: Route) -> some View {
        switch route {
        case let .project(id):
            if let scope, let project = try? catalog.project(id, in: scope.id) {
                ProjectScreen(project: project)
            } else {
                denied
            }
        case let .workspace(id):
            if let workspace = try? catalog.workspace(id) {
                let active = workspace.id == scope?.id
                WorkspaceScreen(workspace: workspace, active: active,
                                documents: active ? ((try? catalog.documents(in: id)) ?? []) : [],
                                select: { switchTo(id, openWorkspace: true) })
            } else {
                denied
            }
        case let .document(id):
            if let scope, let document = try? catalog.document(id, in: scope.id) {
                WorkspaceDocumentScreen(document: document, workspaceTitle: scope.title)
            } else {
                denied
            }
        case let .research(section):
            if scope?.id == FixtureCatalog.research {
                ResearchDetail(section: section)
            } else {
                denied
            }
        }
    }

    private var denied: some View {
        StationEmpty(title: "Workspace access required", symbol: "lock",
                     message: "Open a record from an available workspace.")
    }

    private func switchTo(_ id: Workspace.ID, openWorkspace: Bool = false) {
        guard (try? catalog.workspace(id)) != nil else { return }
        pendingNavigation = nil
        paths = openWorkspace ? [.workspaces: [.workspace(id)]] : [:]
        savedScope = id
    }

    private func open(_ route: Route) {
        let destination = route.destination
        if selection.wrappedValue == destination {
            paths[destination] = [route]
        } else {
            // Mount the destination before replacing its existing detail route.
            paths[destination] = []
            pendingNavigation = route
            selection.wrappedValue = destination
        }
    }

    private func openPendingSearchRoute() {
        guard let route = pendingSearchRoute else { return }
        pendingSearchRoute = nil
        open(route)
    }
}

private struct SearchPanel: View {
    let catalog: FixtureCatalog
    let scope: Workspace.ID?
    let open: (Route) -> Void
    let close: () -> Void
    @FocusState private var focused: Bool
    @State private var query = ""

    private var results: [SearchResult] {
        guard let scope else { return [] }
        return (try? catalog.search(query, in: scope)) ?? []
    }

    var body: some View {
        let matches = results
        NavigationStack {
            VStack(spacing: 12) {
                TextField("Search this workspace", text: $query)
                    .textFieldStyle(.roundedBorder)
                    .focused($focused)
                    .submitLabel(.search)
                    .autocorrectionDisabled()
                    .onSubmit {
                        guard results.count == 1, let result = results.first else { return }
                        open(result.route)
                    }
                    .accessibilityIdentifier("search-query")
                    .padding(.horizontal)
                if let scope, let workspace = try? catalog.workspace(scope) {
                    SourceLabel(title: workspace.title, symbol: "square.3.layers.3d")
                }
                if matches.isEmpty {
                    StationEmpty(title: query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                 ? "Search your examples" : "No matching records",
                                 symbol: "magnifyingglass", message: "Search is limited to the selected workspace.")
                } else {
                    List {
                        ForEach(SearchKind.allCases) { kind in
                            let sectionResults = matches.filter { $0.kind == kind }
                            if !sectionResults.isEmpty {
                                Section(kind.rawValue) {
                                    ForEach(sectionResults) { result in
                                        Button {
                                            open(result.route)
                                        } label: {
                                            StationRow(title: result.title, subtitle: kind.label, symbol: kind.symbol)
                                        }
                                        .buttonStyle(.plain)
                                        .keyboardShortcut(matches.count == 1 ? .defaultAction : nil)
                                        .accessibilityIdentifier("search-result-\(result.title)")
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(.vertical)
            .frame(idealWidth: 450, minHeight: 320)
            .navigationTitle("Search")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done", action: close)
                        .keyboardShortcut(.cancelAction)
                }
            }
            .onAppear { focused = true }
        }
    }
}
