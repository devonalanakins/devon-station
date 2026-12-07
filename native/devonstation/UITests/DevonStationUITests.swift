import XCTest

final class DevonStationUITests: XCTestCase {
    @MainActor
    func testNavigationLatticeAndWorkspaceIsolation() {
        let app = XCUIApplication()
        app.launch()

        if !app.buttons["open-lattice"].waitForExistence(timeout: 5) {
            select("Overview", in: app)
        }
        if app.buttons["open-lattice"].exists == false {
            select("Workspaces", in: app)
            app.descendants(matching: .any)["workspace-research"].firstMatch.tap()
            app.buttons["select-workspace"].tap()
            select("Overview", in: app)
        }
        XCTAssertTrue(app.buttons["open-lattice"].waitForExistence(timeout: 5))
        app.buttons["open-lattice"].tap()
        XCTAssertTrue(app.staticTexts["Lattice visualizer"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.sliders["lattice-rotation"].exists)

        select("Projects", in: app)
        app.descendants(matching: .any)["project-lattice-study"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Evidence"].waitForExistence(timeout: 5))

        select("Workspaces", in: app)
        app.descendants(matching: .any)["workspace-example-studio"].firstMatch.tap()
        let deliverable = app.descendants(matching: .any)["document-studio-handoff"].firstMatch
        let selectWorkspace = app.buttons["select-workspace"]
        XCTAssertTrue(selectWorkspace.waitForExistence(timeout: 5))
        XCTAssertFalse(deliverable.exists)
        selectWorkspace.tap()
        XCTAssertTrue(deliverable.waitForExistence(timeout: 5))
        deliverable.tap()
        XCTAssertTrue(app.staticTexts["Fictional client deliverable"].waitForExistence(timeout: 5))
        select("Projects", in: app)
        XCTAssertTrue(app.descendants(matching: .any)["project-studio-brief"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["project-lattice-study"].firstMatch.exists)

        app.buttons["global-search"].tap()
        let search = app.textFields["search-query"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("Long Horizon")
        XCTAssertTrue(app.staticTexts["No matching records"].waitForExistence(timeout: 5))
        app.buttons["Done"].tap()

        app.buttons["global-search"].tap()
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("review brief")
        let documentResult = app.buttons["search-result-Example review brief"]
        XCTAssertTrue(documentResult.waitForExistence(timeout: 5))
        documentResult.tap()
        XCTAssertTrue(app.staticTexts["Fictional client deliverable"].waitForExistence(timeout: 5))

        select("Research", in: app)
        XCTAssertTrue(app.staticTexts["Lab workspace required"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func select(_ title: String, in app: XCUIApplication) {
        let sidebar = app.descendants(matching: .any)["destination-\(title)"].firstMatch
        #if os(iOS)
        let tab = app.tabBars.buttons[title]
        if tab.exists {
            tab.tap()
            return
        }
        #endif
        if !sidebar.exists {
            let sidebarToggle = app.buttons.matching(NSPredicate(format: "label IN %@", ["Show Sidebar", "Toggle Sidebar"])).firstMatch
            if sidebarToggle.exists { sidebarToggle.tap() }
        }
        guard sidebar.waitForExistence(timeout: 5) else {
            XCTFail("Missing sidebar destination \(title). Accessibility tree: \(app.debugDescription)")
            return
        }
        sidebar.tap()
    }
}
