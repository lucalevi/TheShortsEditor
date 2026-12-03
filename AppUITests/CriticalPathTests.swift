import AppKit
import XCTest

/// The paths a user must always be able to take, driven through the real app (F18): add a video,
/// edit it, undo and redo, export; a Short whose media went missing; an edit surviving a forced
/// quit; and an accessibility audit of both windows.
///
/// Each test runs the app with a library of its own (`SHORTS_TEST_RUN`, see `AppEnvironment`), so
/// the user's Shorts and settings are never touched. Run with `make uitest` (macOS asks once for
/// Automation Mode; see STATUS.md).
@MainActor
final class CriticalPathTests: XCTestCase {
    private var app: XCUIApplication!
    private let run = "ui-\(UUID().uuidString.prefix(8))"
    private let bundleID = "com.lucalevi.TheShortsEditor"

    /// Called first by every test: the app is quit at the end. (Its test run's folder, the
    /// videos included, is removed by the next fresh run a day later; see `AppEnvironment`.)
    private func begin() throws {
        continueAfterFailure = false
        addTeardownBlock { @MainActor [weak self] in self?.app?.terminate() }
    }

    // MARK: The paths

    func testAddEditUndoRedoAndExport() throws {
        try begin()
        launch(fresh: true, videoSeconds: 3)
        let clips = timelineClips
        XCTAssertTrue(clips.firstMatch.waitForExistence(timeout: 30), "The video never reached the timeline")
        XCTAssertEqual(clips.count, 1)

        // A second in (30 frames), then split.
        app.activate()
        for _ in 0..<30 { press(.rightArrow) }
        menu("Split at Playhead")
        XCTAssertTrue(waitFor { clips.count == 2 }, "Split at Playhead didn't make two clips")

        menu("Undo Split Clip")
        XCTAssertTrue(waitFor { clips.count == 1 }, "Undo didn't put the clip back together")
        menu("Redo Split Clip")
        XCTAssertTrue(waitFor { clips.count == 2 }, "Redo didn't split it again")

        // Export. Under UI tests the app skips the save panel (a system service the tests can't
        // reach) and writes into its test run's own folder; the file itself is checked by
        // ExportTests (AppTests) and ExporterTests.
        menu("Export Short…")
        let chooseFile = app.buttons["Export…"]
        XCTAssertTrue(chooseFile.waitForExistence(timeout: 30), "The export checks never finished")
        chooseFile.click()
        let done = app.buttons["Done"]
        if !done.waitForExistence(timeout: 120) {
            print("SCREEN AFTER EXPORT:\n\(app.debugDescription)")
            XCTFail("The export never finished")
        }
        done.click()
        XCTAssertFalse(app.sheets.firstMatch.exists, "The export sheet stayed open")
    }

    func testAnEditSurvivesAForcedQuit() throws {
        try begin()
        launch(fresh: true, videoSeconds: 3)
        XCTAssertTrue(timelineClips.firstMatch.waitForExistence(timeout: 30))
        app.activate()
        for _ in 0..<30 { press(.rightArrow) }
        menu("Split at Playhead")
        XCTAssertTrue(waitFor { self.timelineClips.count == 2 })
        // Autosave comes a second after the edit.
        Thread.sleep(forTimeInterval: 3)
        forceQuit()

        // The app reopens where it was (F27 state restoration): the Short, with its split.
        launch(fresh: false)
        XCTAssertTrue(waitFor { self.timelineClips.count == 2 }, "The split was lost in the forced quit, or the Short didn't reopen")
    }

    /// The voice-over task (usability pass 2): the microphone under the viewer, a take, a retake
    /// that replaces it, and throwing it away. It really records, so it needs the microphone
    /// allowed for the app (skipped when the app says it is off).
    func testRecordRetakeAndDeleteAVoiceOver() throws {
        try begin()
        launch(fresh: true, videoSeconds: 8)
        XCTAssertTrue(timelineClips.firstMatch.waitForExistence(timeout: 30))
        front()
        app.buttons["Record Voice-Over"].firstMatch.click()
        if app.staticTexts["The microphone is off for Shorts Editor"].waitForExistence(timeout: 3) {
            throw XCTSkip("The microphone isn't allowed for Shorts Editor on this Mac")
        }
        let stop = app.buttons["Stop"]
        XCTAssertTrue(stop.waitForExistence(timeout: 10), "Recording never started (no recording bar)")
        Thread.sleep(forTimeInterval: 1.5)
        stop.click()
        let retake = app.buttons["Retake"]
        XCTAssertTrue(retake.waitForExistence(timeout: 10), "No Listen / Retake / Delete / Keep after recording")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "value BEGINSWITH 'Voice-over 1,' OR label BEGINSWITH 'Voice-over 1,'")).firstMatch.exists)

        retake.click()
        XCTAssertTrue(stop.waitForExistence(timeout: 10), "The retake never started recording")
        Thread.sleep(forTimeInterval: 1.5)
        stop.click()
        XCTAssertTrue(retake.waitForExistence(timeout: 10))
        XCTAssertTrue(app.menuItems["Undo Retake Voice-Over"].waitForExistence(timeout: 10), "A retake isn't one undo step")

        app.buttons["Delete Take"].click()
        XCTAssertTrue(waitFor { !retake.exists }, "Delete didn't end the review")
        XCTAssertTrue(app.menuItems["Undo Delete Voice-Over"].waitForExistence(timeout: 10))
    }

    /// The "several things at once" task (usability pass 2): select every clip, give them one
    /// volume and a speed, then delete them, each one undo step.
    func testChangeSeveralClipsAtOnce() throws {
        try begin()
        launch(fresh: true, videoSeconds: 6)
        let clips = timelineClips
        XCTAssertTrue(clips.firstMatch.waitForExistence(timeout: 30))
        front()
        for _ in 0..<2 {
            for _ in 0..<45 { press(.rightArrow) }
            menu("Split at Playhead")
        }
        XCTAssertTrue(waitFor { clips.count == 3 }, "Two splits didn't make three clips")

        menu("Select All")
        let volume = app.sliders["Volume of all selected"]
        XCTAssertTrue(volume.waitForExistence(timeout: 10), "No shared volume for several clips")
        volume.adjust(toNormalizedSliderPosition: 0.25)
        XCTAssertTrue(app.menuItems["Undo Change Volume"].waitForExistence(timeout: 10), "The shared volume wasn't one undo step")

        front()
        let clipMenu = app.menuBars.menuBarItems["Clip"]
        clipMenu.click()
        let speed = clipMenu.menus.menuItems["Speed"]
        speed.hover()
        speed.menus.menuItems["2×"].click()
        XCTAssertTrue(app.menuItems["Undo Change Speed"].waitForExistence(timeout: 10))

        app.buttons["Delete All Selected"].click()
        XCTAssertTrue(waitFor { clips.count == 0 }, "Delete All Selected left clips")
    }

    /// The "reordering clips" task (usability pass 2): drag the last clip to the very start (it
    /// landed second before, as its middle decided), then move it back with Clip ▸ Move Clip Later.
    func testDragTheLastClipToTheStart() throws {
        try begin()
        launch(fresh: true, videoSeconds: 6)
        let clips = timelineClips
        XCTAssertTrue(clips.firstMatch.waitForExistence(timeout: 30))
        front()
        for _ in 0..<2 {
            for _ in 0..<45 { press(.rightArrow) }
            menu("Split at Playhead")
        }
        XCTAssertTrue(waitFor { clips.count == 3 }, "Two splits didn't make three clips")
        // The clips are 1.5 s, 1.5 s and 3 s long: the last one is told apart by its length.
        let length = { (clip: XCUIElement) in (clip.value as? String)?.components(separatedBy: " long").first ?? "" }
        let last = clips.element(boundBy: 2)
        let lastLength = length(last)
        XCTAssertNotEqual(lastLength, length(clips.element(boundBy: 0)))

        front()
        let start = last.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.3))
        let target = clips.element(boundBy: 0).coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.3))
        // `press(forDuration:thenDragTo:)` sends no drag on macOS; `click(forDuration:thenDragTo:)` does.
        start.click(forDuration: 0.2, thenDragTo: target, withVelocity: .slow, thenHoldForDuration: 0.3)
        XCTAssertTrue(app.menuItems["Undo Move Clip"].waitForExistence(timeout: 10), "The drag didn't move the clip")
        XCTAssertTrue(waitFor { length(clips.element(boundBy: 0)) == lastLength }, "The clip didn't land first")

        menu("Move Clip Later")
        XCTAssertTrue(waitFor { length(clips.element(boundBy: 1)) == lastLength }, "Move Clip Later didn't move it one place")
    }

    /// The "captions" task (usability pass 2): fix a misheard word right on the picture, as with
    /// titles (before, only the Captions list could). Return at the end saves; it isn't a split.
    func testFixACaptionWordOnThePicture() throws {
        try begin()
        launch(fresh: true, videoSeconds: 4, captionWords: "si vendono le")
        XCTAssertTrue(timelineClips.firstMatch.waitForExistence(timeout: 30))
        let caption = app.descendants(matching: .any)["Captions on screen"]
        XCTAssertTrue(caption.waitForExistence(timeout: 20), "No caption on the picture")
        front()
        caption.doubleClick()
        let field = app.descendants(matching: .any)["Caption words"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "Double-clicking the caption didn't open its words")
        app.typeKey("a", modifierFlags: .command)
        app.typeText("si vedono le\r")
        XCTAssertTrue(app.menuItems["Undo Edit Caption"].waitForExistence(timeout: 10), "The fixed word wasn't saved as Edit Caption")
        XCTAssertTrue(waitFor { !field.exists }, "The words box stayed open after Return")

        // The looks have a tab of their own, so the words get the whole panel.
        let labelled = { [app] (label: String) in app!.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch }
        labelled("Captions").click()
        XCTAssertTrue(labelled("Words").waitForExistence(timeout: 10), "The Captions tab has no Words tab")
        labelled("Look").click()
        XCTAssertTrue(app.buttons["Bold Pop"].waitForExistence(timeout: 10), "The Look tab doesn't show the caption looks")
        app.buttons["Karaoke"].click()
        XCTAssertTrue(app.menuItems["Undo Change Caption Style"].waitForExistence(timeout: 10))
    }

    /// The "transitions and sounds" task (third audit): click a transition, remove it with ⌫ from
    /// its pop-up, then find the sound effects (they were below the fold) and drag one on.
    func testAddATransitionAndDragASound() throws {
        try begin()
        launch(fresh: true, videoSeconds: 6, windowSize: "1280x770")
        let clips = timelineClips
        XCTAssertTrue(clips.firstMatch.waitForExistence(timeout: 30))
        front()
        for _ in 0..<45 { press(.rightArrow) }
        menu("Split at Playhead")
        XCTAssertTrue(waitFor { clips.count == 2 })
        let labelled = { [app] (label: String) in app!.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch }

        labelled("Transitions").click()
        app.buttons["Dissolve"].firstMatch.click()
        let badge = app.buttons["Transition: Dissolve"]
        XCTAssertTrue(badge.waitForExistence(timeout: 10), "The transition isn't on the cut")
        badge.click()
        XCTAssertTrue(app.buttons["Play It"].waitForExistence(timeout: 10), "The transition's pop-up didn't open")
        press(.delete)
        XCTAssertTrue(app.menuItems["Undo Remove Transition"].waitForExistence(timeout: 10), "⌫ didn't remove the transition")
        XCTAssertEqual(clips.count, 2, "⌫ removed a clip instead")

        labelled("Audio").click()
        labelled("Sound Effects").click()
        let whoosh = app.staticTexts["Whoosh"].firstMatch
        XCTAssertTrue(whoosh.waitForExistence(timeout: 10) && whoosh.isHittable, "The sound effects aren't in sight")
        // By coordinates: dragging the element itself fails, as XCTest can't scroll its list.
        let grab = whoosh.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let target = clips.element(boundBy: 1).coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5))
        grab.click(forDuration: 0.3, thenDragTo: target, withVelocity: .slow, thenHoldForDuration: 0.5)
        XCTAssertTrue(app.menuItems["Undo Add Whoosh"].waitForExistence(timeout: 10), "Dragging a sound onto the timeline didn't add it")
    }

    /// The "Magic Short" task (usability pass 2): the sheet finds the language by itself (it was
    /// English for everyone, so Italian speech came out as nonsense), makes the Short, says what
    /// it did, and one Undo puts everything back.
    func testMagicShortAndOneUndo() throws {
        try begin()
        launch(fresh: true, videoSeconds: 6, captionWords: "here is my best trick for you today.")
        let clips = timelineClips
        XCTAssertTrue(clips.firstMatch.waitForExistence(timeout: 30))
        XCTAssertTrue(app.menuItems["Undo Make Captions"].waitForExistence(timeout: 20))
        front()
        app.buttons["Magic…"].click()
        let make = app.buttons["Make My Short"]
        XCTAssertTrue(make.waitForExistence(timeout: 10), "The Magic Short sheet didn't open")
        XCTAssertEqual(app.popUpButtons["Language"].value as? String, "Find automatically", "The language should be found by listening")
        make.click()
        let done = app.buttons["Done"]
        XCTAssertTrue(done.waitForExistence(timeout: 120), "Magic Short never finished")
        done.click()
        XCTAssertTrue(app.menuItems["Undo Magic Short"].waitForExistence(timeout: 10))
        menu("Undo Magic Short")
        XCTAssertTrue(waitFor { clips.count == 1 }, "Undo didn't put the one clip back")
        XCTAssertTrue(app.menuItems["Redo Magic Short"].waitForExistence(timeout: 10))
    }

    func testAShortWithMissingMediaOpensAndSaysSo() throws {
        try begin()
        launch(fresh: true, videoSeconds: 2)
        XCTAssertTrue(timelineClips.firstMatch.waitForExistence(timeout: 30))
        app.activate()
        menu("All Shorts")
        app.terminate()

        launch(fresh: false, removeMedia: true)
        openFirstShort()
        XCTAssertTrue(app.staticTexts["A file can't be found"].waitForExistence(timeout: 20), "No word about the missing file")
        XCTAssertEqual(timelineClips.count, 1, "The clip of the missing file should stay on the timeline")
        XCTAssertTrue(app.buttons["Find Missing Files…"].exists)
    }

    /// On a 13" MacBook Air the timeline is as tall as its lanes, so the viewer gets the rest;
    /// dragging the divider makes it taller and double-clicking it fits it again.
    func testTheTimelineFitsA13InchScreen() throws {
        try begin()
        launch(fresh: true, videoSeconds: 2, windowSize: "1280x770")
        XCTAssertTrue(timelineClips.firstMatch.waitForExistence(timeout: 30))
        let window = app.windows.firstMatch.frame
        XCTAssertEqual(window.height, 770, accuracy: 1, "The window isn't 13\" sized")
        let divider = app.descendants(matching: .any)["timelineDivider"]
        XCTAssertTrue(divider.waitForExistence(timeout: 10))
        let fitted = divider.frame.midY
        // Every lane shows without scrolling: Add Music, the last one, is inside the window…
        let addMusic = app.menuButtons["Add Music"]
        XCTAssertTrue(addMusic.waitForExistence(timeout: 10))
        XCTAssertLessThanOrEqual(addMusic.frame.maxY, window.maxY)
        // …and the timeline takes well under half of it (a split view gave it ~360 of 718 pt).
        XCTAssertLessThan(window.maxY - fitted, 300, "The timeline is taller than its lanes")

        front()
        divider.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .click(
                forDuration: 0.2, thenDragTo: divider.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: -80)), withVelocity: .slow,
                thenHoldForDuration: 0.2)
        XCTAssertTrue(waitFor { divider.frame.midY < fitted - 40 }, "Dragging the divider didn't make the timeline taller")
        divider.doubleClick()
        XCTAssertTrue(waitFor { abs(divider.frame.midY - fitted) < 2 }, "Double-clicking the divider didn't fit the timeline again")
    }

    /// File ▸ New Window opens a second window with All Shorts, its own editor (F27).
    func testANewWindowOpensBesideTheFirst() throws {
        try begin()
        launch(fresh: true, videoSeconds: 2)
        XCTAssertTrue(timelineClips.firstMatch.waitForExistence(timeout: 30))
        menu("New Window")
        XCTAssertTrue(waitFor { self.app.windows.count >= 2 }, "No second window")
        // The first window still has its Short.
        XCTAssertEqual(timelineClips.count, 1)
    }

    /// Needs Screen Recording for the test runner (the audit looks at screenshots), so it runs only
    /// when asked: `TEST_RUNNER_SHORTS_UI_AUDIT=1 make uitest`.
    func testAccessibilityAudit() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["SHORTS_UI_AUDIT"] == "1", "Set TEST_RUNNER_SHORTS_UI_AUDIT=1 (needs Screen Recording)")
        try begin()
        launch(fresh: true)
        // Contrast is judged from screenshots, which need Screen Recording for the test runner:
        // left to Phase 7 (F25), with the B&W check by eye.
        let audits = XCUIAccessibilityAuditType.all.subtracting(.contrast)
        try app.performAccessibilityAudit(for: audits)
        app.terminate()
        launch(fresh: true, videoSeconds: 2)
        XCTAssertTrue(timelineClips.firstMatch.waitForExistence(timeout: 30))
        try app.performAccessibilityAudit(for: audits)
    }

    // MARK: Helpers

    /// Brings the app back in front if something else took it (keys and menus reach only the
    /// app in front; a Terminal coming forward made runs fail).
    private func front() {
        if app.state != .runningForeground { app.activate() }
    }

    private func press(_ key: XCUIKeyboardKey) {
        front()
        app.typeKey(key, modifierFlags: [])
    }

    private func menu(_ title: String) {
        front()
        app.menuItems[title].click()
    }

    private var timelineClips: XCUIElementQuery {
        app.descendants(matching: .any).matching(identifier: "timeline.clip")
    }

    /// Launches the copy under test. `videoSeconds`: a video that long is added at launch, as if
    /// opened from Finder; `removeMedia`: the videos added so far are deleted first. The app makes
    /// and removes them itself (`UITestMedia`): the runner can't hand it a file, and
    /// `XCUIApplication.open` started a second copy of the app with the user's own library.
    private func launch(fresh: Bool, videoSeconds: Int? = nil, removeMedia: Bool = false, windowSize: String? = nil, captionWords: String? = nil) {
        app = XCUIApplication()
        app.launchEnvironment["SHORTS_TEST_RUN"] = run
        app.launchEnvironment["SHORTS_TEST_FRESH"] = fresh ? "1" : "0"
        if let videoSeconds { app.launchEnvironment["SHORTS_TEST_IMPORT"] = String(videoSeconds) }
        if removeMedia { app.launchEnvironment["SHORTS_TEST_REMOVE_MEDIA"] = "1" }
        if let windowSize { app.launchEnvironment["SHORTS_TEST_WINDOW"] = windowSize }
        if let captionWords { app.launchEnvironment["SHORTS_TEST_CAPTIONS"] = captionWords }
        app.launch()
        // Keys and menus reach only the app in front.
        app.activate()
        XCTAssertTrue(app.windows.firstMatch.waitForExistence(timeout: 20))
    }

    /// Kills the app as a crash or a power cut would: no chance to save.
    private func forceQuit() {
        for running in NSRunningApplication.runningApplications(withBundleIdentifier: bundleID) { running.forceTerminate() }
        let gone = waitFor(seconds: 10) { NSRunningApplication.runningApplications(withBundleIdentifier: self.bundleID).isEmpty }
        XCTAssertTrue(gone, "The app didn't quit")
    }

    /// Opens the newest Short from All Shorts (the home window).
    private func openFirstShort() {
        let tile = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'My Short'")).firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 20), "The Short isn't in All Shorts")
        app.activate()
        tile.doubleClick()
    }

    private func waitFor(seconds: TimeInterval = 15, _ condition: @escaping () -> Bool) -> Bool {
        let deadline = Date.now.addingTimeInterval(seconds)
        while Date.now < deadline {
            if condition() { return true }
            RunLoop.current.run(until: Date.now.addingTimeInterval(0.1))
        }
        return condition()
    }
}
