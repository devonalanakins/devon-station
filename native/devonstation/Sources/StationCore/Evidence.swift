import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct Evidence: Equatable, Sendable {
    public let source: URL
    public let revision: String
    public let observedAt: Date
}

public enum EvidenceFailure: Error, Equatable, Sendable {
    case offline, denied, unavailable, invalidResponse
}

public enum EvidenceState: Equatable, Sendable {
    case idle, loading, observed(Evidence), stale(Evidence, EvidenceFailure), failed(EvidenceFailure)

    public var previousReceipt: Evidence? {
        switch self {
        case let .observed(receipt), let .stale(receipt, _): receipt
        default: nil
        }
    }
}

public protocol ProjectEvidenceReading: Sendable {
    func latest(in scope: Workspace.ID, project: Project.ID) async throws -> Evidence
}

public protocol KnowledgeReading: Sendable {
    func evidence(reference: String, in scope: Workspace.ID) async throws -> Evidence
}

public protocol LongHorizonReading: Sendable {
    func evidence(reference: String, in scope: Workspace.ID) async throws -> Evidence
}

public struct UnconnectedResearchSources: KnowledgeReading, LongHorizonReading {
    public init() {}

    public func evidence(reference: String, in scope: Workspace.ID) async throws -> Evidence {
        throw EvidenceFailure.denied
    }
}

/// An opt-in, read-only observation of exactly one public branch. Never takes a URL or credential from a record.
public struct GitHubPublicEvidence: ProjectEvidenceReading {
    private static let endpoint = URL(string: "https://api.github.com/repos/devonalanakins/devon-station/branches/main")!
    private let transport: @Sendable (URLRequest) async throws -> (Data, URLResponse)
    private let clock: @Sendable () -> Date

    public init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false
        configuration.httpCookieStorage = nil
        configuration.urlCredentialStorage = nil
        configuration.urlCache = nil
        configuration.timeoutIntervalForRequest = 12
        let session = URLSession(configuration: configuration, delegate: RejectRedirects(), delegateQueue: nil)
        transport = { try await session.data(for: $0) }
        clock = { Date() }
    }

    init(transport: @escaping @Sendable (URLRequest) async throws -> (Data, URLResponse),
         clock: @escaping @Sendable () -> Date) {
        self.transport = transport
        self.clock = clock
    }

    public func latest(in scope: Workspace.ID, project: Project.ID) async throws -> Evidence {
        guard scope == FixtureCatalog.software, project == "native-replacement" else { throw EvidenceFailure.denied }
        var request = URLRequest(url: Self.endpoint)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("DevonStation", forHTTPHeaderField: "User-Agent")
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await transport(request)
            try Task.checkCancellation()
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError {
            switch error.code {
            case .cancelled: throw CancellationError()
            case .notConnectedToInternet, .networkConnectionLost: throw EvidenceFailure.offline
            default: throw EvidenceFailure.unavailable
            }
        } catch {
            throw EvidenceFailure.unavailable
        }
        guard let http = response as? HTTPURLResponse, http.url == Self.endpoint else {
            throw EvidenceFailure.invalidResponse
        }
        switch http.statusCode {
        case 200: break
        case 401: throw EvidenceFailure.denied
        case 403 where http.value(forHTTPHeaderField: "X-RateLimit-Remaining") != "0":
            throw EvidenceFailure.denied
        default: throw EvidenceFailure.unavailable
        }
        guard data.count <= 128_000,
              let record = try? JSONDecoder().decode(Branch.self, from: data),
              record.name == "main",
              record.commit.sha.utf8.count == 40,
              record.commit.sha.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) }),
              let source = URL(string: "https://github.com/devonalanakins/devon-station/commit/\(record.commit.sha)") else {
            throw EvidenceFailure.invalidResponse
        }
        return Evidence(source: source, revision: record.commit.sha, observedAt: clock())
    }

    private struct Branch: Decodable {
        let name: String
        let commit: Commit
        struct Commit: Decodable { let sha: String }
    }
}

private final class RejectRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}
