import Foundation

public enum Destination: String, CaseIterable, Identifiable {
    case overview = "Overview", projects = "Projects", research = "Research", workspaces = "Workspaces"
    public var id: Self { self }
    public var symbol: String {
        switch self {
        case .overview: "square.grid.2x2"
        case .projects: "folder"
        case .research: "point.3.connected.trianglepath.dotted"
        case .workspaces: "square.3.layers.3d"
        }
    }
}

public struct Workspace: Identifiable, Equatable, Sendable {
    public enum Category: String, Sendable {
        case research = "Independent research", software = "Software", client = "Fictional client"
    }

    public let id: String
    public let title: String
    public let category: Category
    public let goal: String
    public let deliverable: String
    public let decision: String
}

public struct WorkspaceDocument: Identifiable, Equatable, Sendable {
    public let id: String
    public let scope: Workspace.ID
    public let title: String
    public let summary: String
    public let body: String
}

public struct Project: Identifiable, Equatable, Sendable {
    public let id: String
    public let scope: Workspace.ID
    public let title: String
    public let objective: String
    public let milestone: String
    public let nextAction: String
    public let exampleEvidence: String
}

public enum ResearchSection: String, CaseIterable, Identifiable, Sendable {
    case library = "Library", notebook = "Notebook", sandbox = "Sandbox"
    case proofs = "Proofs", compute = "Compute", results = "Results"
    public var id: Self { self }
    public var summary: String {
        switch self {
        case .library: "Definitions and references"
        case .notebook: "Question, basis and assumptions"
        case .sandbox: "Interactive lattice"
        case .proofs: "Formal proof status"
        case .compute: "Review a local experiment plan"
        case .results: "Finite enumeration evidence"
        }
    }
}

public enum Route: Hashable {
    case project(Project.ID)
    case workspace(Workspace.ID)
    case document(WorkspaceDocument.ID)
    case research(ResearchSection)

    public var destination: Destination {
        switch self {
        case .project: .projects
        case .workspace, .document: .workspaces
        case .research: .research
        }
    }
}

public enum SearchKind: String, CaseIterable, Identifiable {
    case project = "Projects", research = "Research", document = "Documents", workspace = "Workspaces"
    public var id: Self { self }

    public var label: String {
        switch self {
        case .project: "Project"
        case .research: "Research"
        case .document: "Document"
        case .workspace: "Workspace"
        }
    }

    public var symbol: String {
        switch self {
        case .project: "folder"
        case .research: "cube"
        case .document: "doc.text"
        case .workspace: "square.3.layers.3d"
        }
    }
}

public struct SearchResult: Identifiable {
    public let title: String
    public let kind: SearchKind
    public let route: Route
    public var id: Route { route }
}

public enum WorkspaceAccessError: Error, Equatable {
    case denied
}

public protocol WorkspaceReading: Sendable {
    func workspace(_ id: Workspace.ID) throws -> Workspace
    func projects(in scope: Workspace.ID) throws -> [Project]
    func documents(in scope: Workspace.ID) throws -> [WorkspaceDocument]
}

public struct FixtureCatalog: WorkspaceReading {
    public static let research = "research"
    public static let software = "software"
    public static let client = "example-studio"

    private let directory: [Workspace] = [
        .init(id: research, title: "Long Horizon Lab", category: .research,
              goal: "Define a bounded lattice example.", deliverable: "Lattice notebook",
              decision: "Use a finite enumeration and record its assumptions."),
        .init(id: software, title: "Software Studio", category: .software,
              goal: "Review the local DevonStation workspace.", deliverable: "Native app acceptance checklist",
              decision: "Start with synthetic data and preserve the production service."),
        .init(id: client, title: "Example Studio", category: .client,
              goal: "Prepare a fictional handoff for review.", deliverable: "Example review brief",
              decision: "Use synthetic documents throughout the review.")
    ]

    private let records: [Project] = [
        .init(id: "lattice-study", scope: research, title: "Long Horizon",
              objective: "Explore a finite subset of a three-dimensional integer lattice.",
              milestone: "Document the basis and coordinate bounds.",
              nextAction: "Inspect the lattice notebook",
              exampleEvidence: "The local example enumerates integer coordinates. It carries no proof receipt."),
        .init(id: "native-replacement", scope: software, title: "DevonStation",
              objective: "Build an adaptive workspace for professional projects.",
              milestone: "Exercise the four primary destinations.",
              nextAction: "Review project source evidence",
              exampleEvidence: "An example acceptance checklist describes the local review journey."),
        .init(id: "studio-brief", scope: client, title: "Studio review",
              objective: "Confirm the scope of a fictional delivery brief.",
              milestone: "Review the example handoff.",
              nextAction: "Read the review brief",
              exampleEvidence: "This document entry uses invented example data.")
    ]

    private let documents: [WorkspaceDocument] = [
        .init(id: "native-checklist", scope: software, title: "Native app acceptance checklist",
              summary: "Example verification checklist",
              body: "Open each primary destination. Check that the selected workspace owns each project and that its sample evidence is marked as an example. Verify device layouts before release."),
        .init(id: "studio-handoff", scope: client, title: "Example review brief",
              summary: "Fictional client deliverable",
              body: "Review the outline and the three proposed deliverables. Record feedback in the fictional studio review and confirm the agreed scope before preparing a handoff.")
    ]

    private let grants: Set<Workspace.ID>

    public init(grants: Set<Workspace.ID>) {
        self.grants = grants
    }

    public static let demo = Self(grants: [research, software, client])

    public var workspaces: [Workspace] { directory.filter { grants.contains($0.id) } }

    public func workspace(_ id: Workspace.ID) throws -> Workspace {
        guard let record = workspaces.first(where: { $0.id == id }) else { throw WorkspaceAccessError.denied }
        return record
    }

    public func projects(in scope: Workspace.ID) throws -> [Project] {
        _ = try workspace(scope)
        return records.filter { $0.scope == scope }
    }

    public func project(_ id: Project.ID, in scope: Workspace.ID) throws -> Project {
        guard let record = try projects(in: scope).first(where: { $0.id == id }) else {
            throw WorkspaceAccessError.denied
        }
        return record
    }

    public func documents(in scope: Workspace.ID) throws -> [WorkspaceDocument] {
        _ = try workspace(scope)
        return documents.filter { $0.scope == scope }
    }

    public func document(_ id: WorkspaceDocument.ID, in scope: Workspace.ID) throws -> WorkspaceDocument {
        guard let record = try documents(in: scope).first(where: { $0.id == id }) else {
            throw WorkspaceAccessError.denied
        }
        return record
    }

    public func search(_ query: String, in scope: Workspace.ID) throws -> [SearchResult] {
        let workspace = try workspace(scope)
        let terms = query.split(whereSeparator: \.isWhitespace)
        guard !terms.isEmpty else { return [] }
        let projects = try projects(in: scope).map {
            SearchResult(title: $0.title, kind: .project, route: .project($0.id))
        }
        let documents = try documents(in: scope).map {
            SearchResult(title: $0.title, kind: .document, route: .document($0.id))
        }
        var entries = projects + documents
        entries.append(SearchResult(title: workspace.title, kind: .workspace, route: .workspace(scope)))
        if scope == Self.research {
            entries += [
                .init(title: "Lattice notebook", kind: .document, route: .research(.notebook)),
                .init(title: "Integer lattice visualizer", kind: .research, route: .research(.sandbox))
            ]
        }
        return entries.filter { result in
            let index = "\(result.title) \(result.kind.label)"
            return terms.allSatisfy { index.localizedStandardContains(String($0)) }
        }
    }
}
