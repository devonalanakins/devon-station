import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import XCTest
@testable import StationCore

final class EvidenceTests: XCTestCase {
    private let revision = String(repeating: "ab", count: 20)
    private let instant = Date(timeIntervalSince1970: 1_700_000_000)

    func testParsesExactPublicCommitAndIgnoresRemoteLink() async throws {
        let adapter = makeAdapter(status: 200, sha: revision)
        let receipt = try await read(adapter)
        XCTAssertEqual(receipt.revision, revision)
        XCTAssertEqual(receipt.observedAt, instant)
        XCTAssertEqual(receipt.source.absoluteString, "https://github.com/devonalanakins/devon-station/commit/\(revision)")
        XCTAssertEqual(EvidenceState.stale(receipt, .offline).previousReceipt, receipt)
    }

    func testWrongScopesAndProjectsDeniedBeforeTransport() async {
        let adapter = GitHubPublicEvidence(transport: { _ in
            XCTFail("Transport must stay unused for denied scopes and records.")
            throw URLError(.badServerResponse)
        }, clock: { Date() })
        for (scope, project) in [(FixtureCatalog.client, "native-replacement"), (FixtureCatalog.software, "other")] {
            do {
                _ = try await adapter.latest(in: scope, project: project)
                XCTFail("Expected denial")
            } catch {
                XCTAssertEqual(error as? EvidenceFailure, .denied)
            }
        }
    }

    func testDenialRateLimitAndMalformedResponses() async {
        await assertFailure(.denied, makeAdapter(status: 401, sha: revision))
        await assertFailure(.denied, makeAdapter(status: 403, sha: revision))
        await assertFailure(.unavailable, makeAdapter(status: 403, sha: revision, headers: ["X-RateLimit-Remaining": "0"]))
        await assertFailure(.unavailable, makeAdapter(status: 429, sha: revision))
        await assertFailure(.invalidResponse, makeAdapter(status: 200, sha: "unsafe/redirect"))
        await assertFailure(.invalidResponse, makeAdapter(status: 200, sha: revision, branch: "draft"))
        await assertFailure(.invalidResponse, makeAdapter(status: 200, sha: revision,
                                                           alternateURL: URL(string: "https://example.invalid/")!))
    }

    func testOfflineAndCancellationRemainDistinct() async {
        let offline = GitHubPublicEvidence(transport: { _ in throw URLError(.notConnectedToInternet) }, clock: { Date() })
        await assertFailure(.offline, offline)
        let cancelled = GitHubPublicEvidence(transport: { _ in throw URLError(.cancelled) }, clock: { Date() })
        do {
            _ = try await read(cancelled)
            XCTFail("Expected cancellation")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }
    }

    func testPrivateSourcesFailClosed() async {
        let source = UnconnectedResearchSources()
        for read in [readKnowledge(source), readResearch(source)] {
            do {
                _ = try await read()
                XCTFail("Expected denial")
            } catch {
                XCTAssertEqual(error as? EvidenceFailure, .denied)
            }
        }
    }

    private func readKnowledge(_ source: any KnowledgeReading) -> () async throws -> Evidence {
        { try await source.evidence(reference: "example", in: FixtureCatalog.research) }
    }

    private func readResearch(_ source: any LongHorizonReading) -> () async throws -> Evidence {
        { try await source.evidence(reference: "example", in: FixtureCatalog.research) }
    }

    private func read(_ adapter: GitHubPublicEvidence) async throws -> Evidence {
        try await adapter.latest(in: FixtureCatalog.software, project: "native-replacement")
    }

    private func assertFailure(_ expected: EvidenceFailure, _ adapter: GitHubPublicEvidence,
                               file: StaticString = #filePath, line: UInt = #line) async {
        do {
            _ = try await read(adapter)
            XCTFail("Expected \(expected)", file: file, line: line)
        } catch {
            XCTAssertEqual(error as? EvidenceFailure, expected, file: file, line: line)
        }
    }

    private func makeAdapter(status: Int, sha: String, branch: String = "main",
                             headers: [String: String] = [:], alternateURL: URL? = nil) -> GitHubPublicEvidence {
        let now = instant
        return GitHubPublicEvidence(transport: { request in
            let url = try XCTUnwrap(request.url)
            XCTAssertEqual(url.absoluteString, "https://api.github.com/repos/devonalanakins/devon-station/branches/main")
            XCTAssertEqual(request.httpMethod, "GET")
            XCTAssertNil(request.value(forHTTPHeaderField: "Authorization"))
            let body = try JSONSerialization.data(withJSONObject: [
                "name": branch, "commit": ["sha": sha, "html_url": "https://example.invalid/"]
            ])
            let response = try XCTUnwrap(HTTPURLResponse(url: alternateURL ?? url, statusCode: status,
                                                         httpVersion: nil, headerFields: headers))
            return (body, response)
        }, clock: { now })
    }
}
