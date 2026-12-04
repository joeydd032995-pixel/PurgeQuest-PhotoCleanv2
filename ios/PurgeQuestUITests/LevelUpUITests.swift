import XCTest

/// "Level up your look" (sub-plan 1.5a): the Hero tab opens the sheet, a typed name and Done save onto the hero,
/// and the sheet closes. It runs against the in-memory store the DEBUG tour mode uses (see UITestSupport), so it
/// never touches real data; the tour launch also clears the offer's saved flag, so every run starts the same.
final class LevelUpUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testANameTypedInTheSheetLandsOnTheHero() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-UITestTour", "-UITestPhase", "main"]
        app.launch()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 25), "tab bar did not appear")
        dismissPhotoPrompt()

        let heroTab = app.tabBars.buttons["Hero"]
        XCTAssertTrue(heroTab.waitForExistence(timeout: 5), "Hero tab not found")
        heroTab.tap()

        let levelUp = app.buttons["hero.levelup"]
        XCTAssertTrue(levelUp.waitForExistence(timeout: 10), "the Level up your look button is missing from the Hero tab")
        levelUp.tap()

        // The sheet opens on an empty field for a hero still called "Hero", so typing is the whole edit.
        let name = app.textFields["levelup.name"]
        XCTAssertTrue(name.waitForExistence(timeout: 10), "the Level up your look sheet did not open")
        name.tap()
        name.typeText("Mira")
        attachScreenshot("1-sheet-with-a-name")

        let done = app.buttons["levelup.done"]
        XCTAssertTrue(done.waitForExistence(timeout: 5), "Done is missing from the sheet")
        done.tap()

        // Done saves and closes the sheet; the Hero tab behind it shows the new name.
        let closed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: name)
        XCTAssertEqual(XCTWaiter().wait(for: [closed], timeout: 10), .completed, "the sheet did not close after Done")
        XCTAssertTrue(app.staticTexts["Mira"].waitForExistence(timeout: 10), "the Hero tab does not show the new name. Texts on screen: \(visibleTexts(app))")
        attachScreenshot("2-hero-tab-renamed")
    }

    // MARK: - Helpers

    /// Taps through the system Photos prompt if it is covering the app (CI pre-grants
    /// access, so this is only a fallback on a fresh simulator).
    @MainActor
    private func dismissPhotoPrompt() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for label in ["Allow Full Access", "Allow Access to All Photos", "OK"] {
            let button = springboard.buttons[label]
            if button.waitForExistence(timeout: 2) {
                button.tap()
                return
            }
        }
    }

    @MainActor
    private func visibleTexts(_ app: XCUIApplication) -> [String] {
        app.staticTexts.allElementsBoundByIndex.prefix(40).map(\.label)
    }

    /// Attaches the screen to the test result and, when SNAPSHOT_DIR is set (CI), saves it for
    /// the `ui-snapshots` artifact.
    @MainActor
    private func attachScreenshot(_ name: String) {
        let png = XCUIScreen.main.screenshot().pngRepresentation
        if let directory = ProcessInfo.processInfo.environment["SNAPSHOT_DIR"], !directory.isEmpty {
            try? FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
            try? png.write(to: URL(fileURLWithPath: directory).appendingPathComponent("regression-levelup-\(name).png"))
        }
        let attachment = XCTAttachment(data: png, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
