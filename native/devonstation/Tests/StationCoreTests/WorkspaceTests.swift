import XCTest
@testable import StationCore

final class WorkspaceTests: XCTestCase {
    func testStableProjectAndSearchRoutesInAvailableScope() throws {
        let catalog = FixtureCatalog.demo
        let scope = FixtureCatalog.research
        XCTAssertEqual(try catalog.projects(in: scope).map(\.id), ["lattice-study"])
        XCTAssertEqual(try catalog.search("  lattÍCe notebook ", in: scope).map(\.route), [.research(.notebook)])
        XCTAssertEqual(try catalog.search("horizon project", in: scope).map(\.route), [.project("lattice-study")])
        XCTAssertEqual(try catalog.search("  ", in: scope).count, 0)
        XCTAssertTrue(try catalog.search("studio brief", in: scope).isEmpty)
    }

    func testWorkspaceGrantAndRecordScopeAreEnforcedIndependently() throws {
        let catalog = FixtureCatalog(grants: [FixtureCatalog.research])
        XCTAssertEqual(catalog.workspaces.map(\.id), [FixtureCatalog.research])
        XCTAssertThrowsError(try catalog.workspace(FixtureCatalog.client)) {
            XCTAssertEqual($0 as? WorkspaceAccessError, .denied)
        }
        XCTAssertThrowsError(try catalog.search("studio", in: FixtureCatalog.client))
        XCTAssertThrowsError(try catalog.projects(in: FixtureCatalog.client))
        XCTAssertThrowsError(try FixtureCatalog.demo.project("studio-brief", in: FixtureCatalog.research))
        XCTAssertEqual(try FixtureCatalog.demo.project("studio-brief", in: FixtureCatalog.client).title, "Studio review")
    }

    func testEmptyGrantAndUnknownIDsFailClosed() {
        XCTAssertTrue(FixtureCatalog(grants: []).workspaces.isEmpty)
        XCTAssertThrowsError(try FixtureCatalog.demo.workspace("unknown"))
        XCTAssertThrowsError(try FixtureCatalog.demo.project("unknown", in: FixtureCatalog.research))
    }
}
