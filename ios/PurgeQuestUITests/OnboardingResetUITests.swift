import XCTest

/// Regression test for the Hero tab saying "No hero found." after the game is reset and onboarding is done again,
/// and for the first room opening from the end of onboarding (sub-plan 1.5b).
///
/// The hero and the achievement / cosmetic / quest seeds used to be created only at app launch.
/// "Reset all PurgeQuest data" deletes them and returns to onboarding, and finishing onboarding
/// did not create them again, so the main tabs opened on an empty store. This follows that exact
/// path (Settings > Reset > the two onboarding screens > the first room > Hero tab) against the in-memory store the
/// DEBUG tour mode uses (see UITestSupport), so it never touches real data.
final class OnboardingResetUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testResettingAndGoingThroughOnboardingAgainOpensTheFirstRoomAndLeavesAHero() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-UITestTour", "-UITestPhase", "main"]
        app.launch()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 25), "tab bar did not appear")
        dismissPhotoPrompt()

        // Settings > Reset all PurgeQuest data > Reset
        openSettings(in: app)
        let reset = app.buttons["Reset all PurgeQuest data"]
        scroll(to: reset, in: app)
        reset.tap()
        let alert = app.alerts["Reset all data?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5), "reset confirmation did not appear")
        alert.buttons["Reset"].tap()

        // Onboarding starts over, and it is two screens: the promise, then the permission screen.
        let next = app.buttons["Continue"].firstMatch
        XCTAssertTrue(next.waitForExistence(timeout: 15), "onboarding did not restart after the reset")
        attachScreenshot("1-promise")
        next.tap()

        // The tour reports photo access as granted, so the permission screen offers "Enter the Dungeon" at once. On a
        // new install "Allow photo access" and the system's own prompt come first, which CI cannot answer: that
        // count (three taps of the app's own) is pinned by OnboardingTapCountTests.
        let enter = app.buttons["Enter the Dungeon"].firstMatch
        XCTAssertTrue(enter.waitForExistence(timeout: 10), "the permission screen did not offer Enter the Dungeon")
        XCTAssertFalse(app.buttons["Allow photo access"].exists, "with access granted there is nothing left to allow")
        attachScreenshot("2-permission")
        enter.tap()

        // The first room opens by itself, with no Library button pressed. The scan: a plain sleep, because a scanning
        // app can stop answering accessibility queries and nothing asks it anything until it has finished (see
        // AppearanceTourUITests).
        Thread.sleep(forTimeInterval: 25)
        attachScreenshot("3-first-room")

        // Whatever the room has turned into (a card, a room to review, an empty library, an error), it is full screen
        // and has a way out. The Library has none of these buttons, so finding one means the room opened.
        let ways = ["Exit dungeon", "Return to Library", "Back to Library", "Cancel"]
        let wayOut = app.buttons.matching(NSPredicate(format: "label IN %@", ways)).firstMatch
        XCTAssertTrue(
            wayOut.waitForExistence(timeout: 30),
            "the first room did not open from the end of onboarding. Texts on screen: \(visibleTexts(app))"
        )
        wayOut.tap()
        // Leaving before any card is decided asks nothing; if a dialog does come up, take the way out it offers.
        let leave = app.buttons["Leave dive"]
        if leave.waitForExistence(timeout: 2) { leave.tap() }

        // The room needs a hero to deal cards, and the Hero tab must show the one that was just made.
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 20), "the Library did not come back after leaving the room")
        let heroTab = app.tabBars.buttons["Hero"]
        XCTAssertTrue(heroTab.waitForExistence(timeout: 5), "Hero tab not found")
        heroTab.tap()

        let summary = app.staticTexts["Valkyrie · Holy Paladin · LV 1"]
        let found = summary.waitForExistence(timeout: 10)
        attachScreenshot("4-hero-tab-after-reset")

        XCTAssertFalse(
            app.staticTexts["No hero found."].exists,
            "The Hero tab says \"No hero found.\" after resetting and going through onboarding again"
        )
        XCTAssertTrue(found, "The Hero tab does not show the new hero. Texts on screen: \(visibleTexts(app))")
    }

    /// A player who has said no to photo access can still see what a card is (sub-plan 1.5c): three bundled samples,
    /// nothing from their library, and the permission screen is back under them afterwards. This needs no scan, so
    /// the app answers every query throughout.
    @MainActor
    func testADeniedPlayerCanTryThreeSampleCardsAndComesBackToThePermissionScreen() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-UITestTour", "-UITestPhase", "onboarding", "-UITestPhotoAccess", "denied"]
        app.launch()

        let next = app.buttons["Continue"].firstMatch
        XCTAssertTrue(next.waitForExistence(timeout: 25), "onboarding did not appear")
        next.tap()

        // Access is off: Settings is the way to their own photos, and there is no plate that would open an empty room.
        XCTAssertTrue(app.buttons["Open Settings"].waitForExistence(timeout: 10), "the permission screen did not offer Open Settings")
        XCTAssertFalse(app.buttons["Enter the Dungeon"].exists, "a denied player must not be offered a room of their own library")
        let samples = app.buttons["Try three sample cards"]
        XCTAssertTrue(samples.waitForExistence(timeout: 5), "the sample cards were not offered")
        samples.tap()

        // Three cards: delete, delete, keep. Either button only moves on; nothing is stored.
        for (position, button) in ["Delete", "Delete", "Keep"].enumerated() {
            let decide = app.buttons[button].firstMatch
            XCTAssertTrue(decide.waitForExistence(timeout: 10), "the \(button) button is missing from sample card \(position + 1). Texts on screen: \(visibleTexts(app))")
            if position == 0 { attachScreenshot("5-sample-card") }
            decide.tap()
        }

        let back = app.buttons["Back to photo access"]
        XCTAssertTrue(back.waitForExistence(timeout: 10), "the sample room did not end after the third card. Texts on screen: \(visibleTexts(app))")
        attachScreenshot("6-samples-done")
        back.tap()

        XCTAssertTrue(app.buttons["Open Settings"].waitForExistence(timeout: 10), "the permission screen did not come back after the samples")
        XCTAssertFalse(app.buttons["Keep"].exists, "the sample room is still on screen")
    }

    // MARK: - Helpers

    /// Opens Settings, which iPhone folds under "More".
    @MainActor
    private func openSettings(in app: XCUIApplication) {
        let direct = app.tabBars.buttons["Settings"]
        if direct.exists {
            direct.tap()
            return
        }
        let more = app.tabBars.buttons["More"]
        XCTAssertTrue(more.waitForExistence(timeout: 5), "Settings tab not found")
        more.tap()
        let row = app.staticTexts["Settings"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Settings not found under More")
        row.tap()
    }

    /// Drags the page up from its left edge (clear of the pickers, toggles and cards in the
    /// middle) until the element can be tapped.
    @MainActor
    private func scroll(to element: XCUIElement, in app: XCUIApplication) {
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.7))
        let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.25))
        var attempts = 0
        while !(element.exists && element.isHittable) && attempts < 10 {
            from.press(forDuration: 0.05, thenDragTo: to)
            attempts += 1
        }
        XCTAssertTrue(element.exists && element.isHittable, "\(element) never became reachable by scrolling")
    }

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
            try? png.write(to: URL(fileURLWithPath: directory).appendingPathComponent("regression-\(name).png"))
        }
        let attachment = XCTAttachment(data: png, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
