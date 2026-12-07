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
        let angle = app.staticTexts["lattice-angle-readout"]
        XCTAssertEqual(angle.label, "Rotation 35°")
        tapLatticeControl("lattice-rotate-right", in: app)
        XCTAssertEqual(angle.label, "Rotation 50°")
        tapLatticeControl("lattice-rotate-left", in: app)
        XCTAssertEqual(angle.label, "Rotation 35°")
        tapLatticeControl("lattice-rotate-left", in: app)
        tapLatticeControl("lattice-reset", in: app)
        XCTAssertEqual(angle.label, "Rotation 35°")

        select("Projects", in: app)
        app.descendants(matching: .any)["project-lattice-study"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Evidence"].waitForExistence(timeout: 5))

        let search = app.textFields["search-query"]
        app.buttons["global-search"].tap()
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("lattice")
        XCTAssertTrue(app.buttons["search-result-Lattice notebook"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["search-result-Integer lattice visualizer"].exists)
        submitSearch(search, in: app)
        XCTAssertTrue(search.exists, "Multiple matches should keep the search open.")
        XCTAssertTrue(app.buttons["search-result-Integer lattice visualizer"].exists)
        search.tap()
        search.typeText(" notebook")
        XCTAssertTrue(app.buttons["search-result-Lattice notebook"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["search-result-Integer lattice visualizer"].exists)
        submitSearch(search, in: app)
        guard app.staticTexts["Basis and bounds"].waitForExistence(timeout: 8) else {
            XCTFail("A single search result did not open. Accessibility tree: \(app.debugDescription)")
            return
        }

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
    private func submitSearch(_ field: XCUIElement, in app: XCUIApplication) {
        #if os(iOS)
        let searchKey = app.keyboards.buttons["Search"].firstMatch
        if searchKey.isHittable {
            searchKey.tap()
            return
        }
        #endif
        field.typeText("\n")
    }

    @MainActor
    private func tapLatticeControl(_ identifier: String, in app: XCUIApplication) {
        let button = app.buttons[identifier]
        #if os(iOS)
        if !button.isHittable { app.swipeUp(velocity: .slow) }
        #endif
        XCTAssertTrue(button.isHittable, "Missing lattice control \(identifier)")
        button.tap()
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
