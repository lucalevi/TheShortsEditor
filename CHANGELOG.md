# Changelog

What was built, session by session, with what was checked and what was found on the way. Newest
first within each part. The current state, what's next and the open questions are in `STATUS.md`;
the decisions that shape the code are in `docs/adr/`.

Moved here from `STATUS.md` on 2026-11-18 (F31); the text is as it was written at the time, so
"next" in an entry means next *then*.

## 2026-12-03: Usability pass 3: B-roll, transitions and sounds

Task, at 1280×770 with the sample clips: show a product shot over two talking clips, move and trim
it, put a transition between the clips, and add a whoosh. Moving and trimming B-roll, the
transition pop-up and the sound's details were fine. Found and fixed:
- **The sound effects were out of sight**: the Audio tab had Music, then Voice-over, and the list
  of sounds began below the edge of a 13" window. It is now Music · Sound Effects · Voice-Over
  (`Sidebar.soundEffects`, `.voiceOver`), with six sounds in view.
- **Sound effects can be dragged onto the timeline** (`BrowserDrop.sound`); before, only Add.
- **Nothing showed where a drag would land**, except files over the main clips. Now the B-roll and
  sounds lanes show a bar with the time, and browser tiles show their cut, clip or start
  (`TimelineDrops.swift`; `EditorModel.draggedTile`, as a drag's contents can't be read before the drop).
- **An added transition plays at once**, from a click, a drop or ⌥T (`showTransition`); the viewer
  stayed where it was, so it wasn't seen. Only the pop-up did this.
- **⌫ with a transition's pop-up open removes it**, as in iMovie (it did nothing).
- **Files opened from Finder into a Short with clips go into Media** (`openFiles`), as Import does;
  they were added to the end of the timeline, out of sight. Files dropped on the viewer still go to the end.
- Tests: `BrowserTests` (sound dropped, transition played, opened files), UI test
  `testAddATransitionAndDragASound`. Help updated.
- `make check` hung for 24 minutes on a stuck `say` (it speaks the transcription tests' sound): it now
  has 30 s, a second try, then a clear failure (`TranscriberTests`, `aStuckToolIsStopped`).
- Not done: transition tiles are icons, with no preview on hover; music is heard only once added;
  a drop on a lane doesn't snap to cuts.

## 2026-11-30: Usability pass 2: Magic Short

Task, with the user's three Italian iPhone clips (58 s): the Magic Short tile, pick the clips,
make a Short with the defaults, then again at "About 30 seconds"; read the report; Undo; export.
It is fast (under 5 s after listening) and the sheet and report are clear. Found and fixed:
- **The language was preset to the Mac's (English)**, with no "Find automatically": Italian
  speech would have come out as nonsense, and no pause or filler cut. The sheet now starts on
  **Find automatically** (or the captions' language if the Short has some) and listens first; the
  report says "Captions in Italian". A language picked by hand is checked as in Captions.
- **Pause cutting cut a word** ("là", said quietly) and left a 5-frame scrap. Clip ▸ Remove
  Pauses and Magic Short now never cut where the captions heard a word being said. The speech model
  leaves no gaps between words (a pause is counted in the word before: "camera," lasted 0.9 s), so
  only a word's start is protected, as long as saying its letters takes (0.1 s + 0.07 s a letter,
  at least 0.2 s; `SilencePlan.spokenFrames`). With captions, sound under 10 frames with no word
  in it goes with the pauses around it (`withoutScraps`). 16 cuts / 6.0 s before, 13 / 3.8 s now,
  no word lost.
- **"là la cosa" was cut as a repeated word**: repeats are now compared with accents (là/la,
  è/e, où/ou are different words).
- **"About 30 seconds" made a 10 s Short**: Apple Intelligence picked 2 of 7 sentences. Too few
  picks are topped up with the liveliest other sentences while they fit (`MomentPicker.tidy`).
  Sentences no longer run from one recording into the next (a clip ended without a full stop),
  and a long run without full stops is split at its last comma, not at word 40 (which left "mi
  serve più." as a sentence, then picked to open the Short). Leftover pieces of talking clips
  under 10 frames go (`dropScraps`). The ending never runs into the next word said ("…online. E").
  Now 23 s of whole sentences.
- **The report said "Cut 13 pauses, 47.9 s in all"** when most of that was sentences left out:
  it now gives what fillers and pauses took (`MagicReport.cleanedTime`).
- Hook: "Ecco qua" is one lead-in ("Un filmatino della mia camera…", was "Qua un filmatino…"),
  and a shortened hook ends at a comma rather than on the word after it.
- Checked: one Undo puts the three clips back; the export is 23.1 s, −14.2 LUFS, −1.3 dBTP, Italian
  captions, punch-ins. Tests: `SilenceTests` (quiet word kept, pause in the word before still cut,
  scraps), `ScriptTests` (accents), `TemplateTests` (top-up, new recording, comma split),
  `OneClickTests` (hook, ending, scraps, report), `MagicShortSheetTests` (AppTests), UI test
  `testMagicShortAndOneUndo`.

## 2026-11-30: Usability pass 2: captions (second part)

Task: the user's Italian clips captioned with **English picked by hand**. Found: nonsense
("Ecuong", "mia cavena", "primatos, cosimo"), most of the speech missing, and no sign of why;
the language picker was at the very bottom of the settings, out of sight on a 13" window (and
said "Find automatically" even with captions in English). The words list had ~4 rows under the looks.
- **"This sounds like Italian, not English."** After making captions in a language picked by
  hand, the app listens to the first file in the likely languages (`Transcriber.detectLanguage`,
  as for "Find automatically") and, if another wins, shows a bar above the words: **Make Them in
  Italian** (one undo step, replacing them) or **Keep English** (`CaptionsModel.languageSuggestion`,
  `LanguageSuggestionBar`). Checked on screen: shown for the user's clips, Make Them in Italian
  gave the right captions. `TranscriberTests.italianSpeechIsFoundWhenEnglishWasPicked` (`say -v
  Alice`), `CaptionEditingTests`.
- **Captions ▸ Words · Look · Script.** Words: Show captions, the spoken language (the captions'
  own, never "Find automatically" once made) with **Make in Italian** when another is picked, or
  **Update** for new clips, the ⋯ menu, then the list (8 rows at 1280×770, was 4). Look: the looks,
  position, second language and design (`CaptionLookView`, `CaptionWordsHeader`,
  `Sidebar.captionLook`). UI test `testFixACaptionWordOnThePicture` now also picks a look there.
- Language names inside sentences are in English ("Make in Italian"; `CaptionLanguage.englishName`);
  the pickers keep each language's own name.
- Help ▸ Captions updated. `CaptionLanguage`, its choice and `CaptionPlacement` moved to
  `CaptionChoices.swift`, bringing `Captions.swift` under the length limit (its baseline entry dropped).

## 2026-11-30: A limiter, so quiet phone speech reaches YouTube's level

The user's own clips exported at −18.7 LUFS instead of −14: phone speech is quiet (~−33 LUFS)
with short peaks (−16 to −18 dBFS), and the loudness gain stopped where the peak reached −1 dB.
- **`PeakLimiter`** (`EditorCore/Limiter.swift`): looks 5 ms ahead, eases back over 100 ms,
  averages the gain over 5 ms; stereo-linked; ceiling −1.5 dBFS (0.5 dB under the meter's, for
  AAC). Sound under the ceiling passes through bit for bit. `LimiterTests`: untouched below the
  ceiling, peaks held across chunk boundaries and with tiny chunks, gain recovers, not clipped flat.
- **The export counts on it for up to 6 dB** (`PeakLimiter.maximumReduction`,
  `normalizingGain(limiting:)`); the exporter's sound pump holds each buffer back by one so the
  limiter can see ahead, with the timestamps unchanged. Only with "Even out the loudness".
- Checked with the user's Short: **−14.5 LUFS, true peak −1.1 dBTP**, nothing clipped (ffmpeg).
  `AudioMixTests.quietSpeechWithPeaksStillReachesYouTubesLevel` (a tone at −33 LUFS with
  −16 dBFS clicks; `Fixture.sound(clicks:clickLevel:)`). Not judged by ear.

## 2026-11-30: Usability pass 2: captions (first part)

Task, with the user's own footage (three iPhone clips, Italian, HDR HLG, 15/17/26 s, one filmed
with the phone the other way round; kept in `videos/`, ignored by git): put them in a Short, add
captions, fix a misheard word, export. Found: Make Captions took ~10 s for 58 s and found Italian
by itself; the words were mostly right ("si vendono" for "si vedono", "altri licone" for "altre
icone", "scaffaratura"); the export (HDR to standard, captions, upright clips) looked right.
- **Double-click a caption on the picture to fix its words there**, in a box under it, as with
  titles (`CaptionHandle`, `ViewerCaptionEditor`, the same `CaptionTextField` as the list:
  ↩ splits at the cursor, ⌫ at the start joins, Escape puts the words back). A single click finds
  it in the Captions list. Before, the words could only be fixed in the list.
- **The Captions list keeps the caption on screen in sight** after any jump, not only while
  playing (on a 13" window the list shows ~4 rows and the current one was cut off).
- **Bug: "un po'" came out as "po''"**: the recognizer sent the apostrophe again on its own and
  stand-alone punctuation was added to the word before. Punctuation the word already ends with is
  no longer added (`Transcriber.heardWords`, `TranscriberTests`).
- **Bug: ↩ at the end of a caption was saved as "Split Caption"** (and with nothing changed added
  an empty undo step): there is nothing to split at either end, so editing just ends ("Edit
  Caption"). `CaptionEditingTests` (AppTests); UI test `testFixACaptionWordOnThePicture`
  (`SHORTS_TEST_CAPTIONS` gives the UI test's silent video typed captions).
- Found: the export of this footage measured **−18.7 LUFS**, not −14 (fixed the same day: a
  limiter, above).

## 2026-11-20: Usability pass 2: the 13" window

Task: edit a Short on a 13" MacBook Air (this Mac's own screen is 1280×800: window 1280×770), and
at the window's minimum, 1000×680. Found: everything fits across (toolbar, three columns, export
sheet, All Shorts), but the editor's split view gave the timeline **half the height whatever was
on it** (~360 of 718 pt, ~80 pt of it empty under Add Music), so the viewer's picture was ~290 pt
tall and the clip details showed about six rows. Empty lanes also kept their full height (the
captions lane with no captions, the music lane with no song).
- **The timeline is as tall as its lanes** (`EditorSplit`, replacing `VSplitView`): it reports
  the height that shows every lane (`TimelineView.fittingHeight`), takes that up to half the
  window (then scrolls), and the viewer and details get the rest; it grows when a row is added
  (B-roll, titles, sounds). At 13" the viewer's picture went from ~290 to ~400 pt tall.
- **Dragging the divider** sets the timeline's height (kept across launches, `timelineHeight`
  setting); **double-clicking it** fits it again. The viewer keeps 280 pt, the timeline 170 pt.
  The divider is 9 pt tall to the pointer and 1 pt in the layout, adjustable with VoiceOver.
- **Empty lanes shrink**: the captions lane takes no room until there are captions; the music
  lane is only as tall as Add Music until there is a song.
- Tests: `SplitLayoutTests`; UI test `testTheTimelineFitsA13InchScreen` (launched at 1280×770
  with the new `SHORTS_TEST_WINDOW`: every lane shows, the timeline is under 300 pt, drag and
  double-click). A preference key didn't carry the timeline's height out of the split view's
  child, so it is passed back through a binding.
- Still tight at 13": the details panel scrolls for Colour (filters first, sliders below) and
  Effects; acceptable, as everything is reachable.

## 2026-11-19: Usability pass 2: reordering clips

Task: three clips; move the last (and longest) one to the start by dragging. Found: dropped with
its left edge at the very start, it landed **second**: the drop place was decided by the dragged
clip's middle, so a long clip had to travel far past where the pointer was. While dragging, the
clip covered the others and most of the yellow line that marked the drop point; nothing moved
aside. Only one clip could be dragged at a time, and there was no menu or key to move a clip.
- **The pointer decides** where clips land (`Timeline.dropIndex`: after every other clip whose
  middle is before the pointer, on the timeline as it is).
- **The other clips slide aside live** (animated) to open a gap, shown as a **dashed yellow slot**
  behind the dragged clip, which is slightly see-through; "Goes at 0:06.0" as before.
- **Several selected clips move together** when one of them is dragged, in their order
  (`Timeline.move(_: Set, to:)`, "Move Clips").
- **Escape cancels** the drag. Key presses don't reach the app while the mouse button is down
  (SwiftUI's drag tracking keeps them), so Escape is read with `CGEventSource.keyState` from the
  loop that also **scrolls the timeline** when the pointer is near its left or right edge.
- **Clip ▸ Move Clip Earlier / Later** (⌥⌘← / ⌥⌘→) and the same in the right-click menu
  (`Timeline.stepDestination`; clips spread apart are first gathered where the first one is).
- Tests: `TimelineTests` (moving several, drop index, step), `ReorderingTests` (one undo step,
  what a drag moves, Move Earlier/Later), UI test `testDragTheLastClipToTheStart`. In XCUITest on
  macOS, `press(forDuration:thenDragTo:)` sends no drag; `click(forDuration:thenDragTo:)` does.
- **Found on the way (older bug):** after an edit made by a task rather than a click (a
  voice-over retake placed once recording stops), Edit ▸ Undo kept the previous name until the
  next mouse or key event: the undo group closes only then. It had been hidden by chance: other
  menus were rebuilt at the same moment, and moving the Playback menu out of the menu bar's body
  made the voice-over UI test fail. Every edit now asks the Undo menu to look again once the
  current work is done (`UndoMenu.refreshSoon`, coalesced: refreshing on each undo checkpoint
  instead kept the main thread busy).
- To keep within the size limits: `EditorModel+Reorder.swift`, the Playback menu as
  `EditorCommands.playbackMenu`, `WindowCommands` in its own file.

## 2026-11-19: Usability pass 2 (task-based): voice-over, several things at once

Each area was done first as a newcomer would in the real app, then fixed, then turned into an
`AppUITests` test.

**Voice-over** (task: record over the second half of a clip, listen, redo it). Found: Record was
only in the Audio tab, half below the fold; while recording nothing showed the level or the time;
after stopping there was no way to listen or redo (a retake meant deleting and finding the start
again); a silent take was added without a word; takes were named by date and time.
- A **microphone button** in the bar under the viewer (⌥⌘R as before).
- While recording, a bar under the picture: **elapsed time, a live microphone level** and Stop; a
  red block grows on the sounds lane.
- After a take, while it is selected: **Listen · Retake · Delete · Keep** (as iMovie on iPhone).
  Retake records again from the same start; the old take stays until the new one exists and is
  then replaced in one undo step ("Retake Voice-Over"), keeping its name. Delete also takes the
  file out of Media (`Project.removeTake`). Clicking anything else keeps the take.
- "**Almost nothing was heard**" on the bar when even the loudest moments are under −45 dBFS
  (`AudioLevels.isNearlySilent`).
- Takes are named **Voice-over 1, 2…** (`Project.nextVoiceOverName`); Media says "Voice-over" or
  "Sound" for a sound file instead of always "Music".

**Several things at once** (task: three clips quieter, faster, warmer, then delete two). Already
there: framing, punch-in, background, mute, Enhance/Filter/Steady, speed, Delete. Missing:
- **One volume** for every selected clip and sound (`setClipsVolume`, "Mixed" until they match).
- **Light, Colour and Warmth** sliders for several clips, shown live while dragged
  (`previewColor`).
- An **Effects** pointer: the Effects tab's tiles already go onto every selected clip; now the
  inspector says so, with a button to open the tab.
- Selected **sounds and voice-overs** are counted in the summary and get the volume.

**Bugs found on the way:**
- **File ▸ All Shorts crashed the app** (index out of range in `Timeline.startTime(ofClipAt:)`):
  SwiftUI drew a clip once more with its old position while the timeline emptied. The start of a
  position past the end is now the end.
- **Files opened from Finder were often lost when they launched the app** (about half the time):
  SwiftUI makes the window, takes its content down and makes it again; the editor was let go
  while its window stayed, and a throwaway second window came and went, so the files had no
  editor to go to. A window coming to the front now takes its editor back (`AppState.didFocus`),
  and files that arrive with no editor wait and go to the window in front.
- **A clip of 286 frames at 2× played black**: its sound ended a third of a nanosecond after its
  picture (nanosecond maths of the speed), which stalls AVPlayer. Sound that reaches the end of
  its clip now ends exactly with the picture (`Clip.soundLength`), for main clips, B-roll and
  sounds.
- The time under the viewer could show a moment past the end after clips were deleted under the
  pointer (a stale skimming time).

Tests: `VoiceOverTests`, `SeveralAtOnceTests`, `WindowsTests.aWindowWhoseContentCameBackIsKnownAgain`
(app); `SoundTests` (names, removing a take, silence), `TimelineTests.startOfAClipPastTheEndIsTheEnd`,
`SpeedAndSoundRenderTests.aFastClipsSoundEndsExactlyWithItsPicture` (fails without the fix);
UI tests `testRecordRetakeAndDeleteAVoiceOver` (really records; skipped when the microphone is
off) and `testChangeSeveralClipsAtOnce`. `EditorModel.swift` got back under SwiftLint's limits
(titles and captions moved to their extension files), and its two baseline entries were dropped.

## 2026-11-18: Usability, step 5 (polish)

- **Single-letter shortcuts by letter** (U5): J K L B Q W S R X M E are matched by what the key
  types (`EditorKeys.letterKeys`), so they work on French and German keyboards too. **Fixed on
  the way:** with ⇧ held the plain key still acted, so ⇧S (Audio Skimming) toggled snapping.
- **⇧Z Zoom to Fit** (View menu), as in iMovie.
- **Tips** (U19): one line in the timeline's header (the whole text on hover) instead of a banner
  over the lanes, and at most one every 10 minutes (`EditorTip.quietTime`).
- **Home** (U20): each start tile says what it makes; the + button is a menu with the same four.
- **Importing** (U21): one rule: files go into Media, and onto the timeline too while the Short
  has no clips yet.
- U6 needed nothing: selecting on the timeline already clears the Media selection, so Delete
  never removes a file by surprise.

## 2026-11-18: Usability, step 4 (one place for each kind of thing)

The user chose the full layout from a sketch.
- **Toolbar** (U14): only actions, each with its name: Import, Split, Delete, Remove Pauses and
  Export (prominent). "YouTube Overlay Areas" moved to the bar under the viewer.
- **Browser on the left** (U15): a tab for each kind of thing, icon and name (`BrowserTab`):
  Media (Your Media / Photos Library), Audio (music moods, a song from a file, voice-over, sound
  effects), Text (every title style, ready-made texts, stickers), Transitions (also on every cut,
  or none), Effects (effects and filters, shown as colour swatches) and Captions (Captions /
  Script). A tile is added with a click (at the playhead, or on the selected clip) or dragged
  onto the timeline (`BrowserDrop`, plain text; `EditorModel.dropBrowserItem`): a title starts
  where it lands, a transition goes on the nearest cut, an effect or filter on the clip under it.
  The sticker pop-up is now the Text tab (View ▸ … ▸ Show All Stickers opens it).
  `addTitle(style:)` adds a styled title in one undo step.
- **Clip details in tabs** (U16, `ClipDetailsTab`): Picture, Colour, Speed, Sound, Effects, for
  main clips and B-roll, remembered per window; the name, length and the Split/Delete/settings
  buttons stay on every tab.
- **Timeline** (U17, U18): the divider above it goes much further (the viewer keeps at least
  280 pt), the ruler stays at the top while scrolling down, empty B-roll and sound lanes are a
  thin line with their hint.
- Help: "Where things are". `BrowserTests` (app). `FilterChoice.apply` is public (swatches).

## 2026-11-18: Usability, step 3 (text on the picture)

- **Typing on the picture** (U10): ⌘T, a double-click on a title in the viewer, or Return with a
  title selected (the Finder's rename key) opens a text box just under the title (above it near
  the bottom), so the title stays in sight and changes as it is typed; Return, Escape or a click
  elsewhere finishes. `ViewerTitleEditor` and the inspector share one field (`TitleTextField`).
  The title being typed stays in the viewer even when the pointer skims away.
- **Nothing lost while typing** (U13): the words are saved 0.8 s after each pause and when editing
  ends; the whole round of typing is one "Edit Title" undo step (`apply(_:registersUndo:_:)`).
- **Style tiles show whole words** (U12, `TitleStyleSample`: up to 12 characters of the first
  line) and are drawn again when the words change.
- `TitleTextTests` (app), `TitleStyleSampleTests`.

## 2026-11-18: Usability, step 2 (see the sound)

- **The music has its sound wave** (U7): drawn under the volume line, pass by pass where the song
  plays (starting later in the song, looping); measured when first shown, so music made by the
  app gets one too. The music lane is taller (44 pt).
- **Clip Size** (U8), as in iMovie: View ▸ Clip Size and a menu in the timeline's header, Small,
  Medium (default) or Large, remembered; clips 56/76/112 pt tall with waves of 20/30/48 pt
  (before: 72 and 24).
- **The clip trimmer shows the file's sound wave** under its pictures (U9).

## 2026-11-18: Usability, step 1 (Mac habits)

- **Usability audit** (`research/usability-audit.md`): a Short made by hand, the code read where
  the screen raised a question, web research (NN/g, Apple HIG, Nielsen's heuristics, reviews of
  iMovie and CapCut). 21 findings, U1–U21.
- **Cut, Copy, Paste, Duplicate** of anything on the timeline (U1, U2): `TimelineClipboard`
  (`EditorCore/Clipboard.swift`: `Project.copy`, `paste(_:at:)`, `duplicate`) keeps every
  setting; pasted items get new ids, groups keep their layout, main clips go in at the playhead
  (splitting the clip there), detached sounds stay with their clip or become ordinary sounds, and
  files missing from another Short come along (matched by place on disk). Shared by every window
  (`TimelineClipboardStore` in `AppState`). Edit ▸ Cut/Copy/Paste act on text while typing and on
  the timeline otherwise; Edit ▸ Duplicate ⌘D; Cut, Copy, Paste at Playhead, Duplicate at the top
  of every right-click menu; ⌥-drag of a title, B-roll or sound drops a copy. A pasted title is
  shown fully on screen, like a new one. `ClipboardTests` (EditorCore and app).
- **Escape** lets go of the selection (after colour picking, the trimmer and ranges) (U3).
- **Pinch to zoom** the timeline around the fingers (U4).
- **Fixed (U11):** after dragging a title on the timeline its box in the viewer vanished: skimming
  stopped during the drag but its time stayed, so the boxes were placed for that moment while the
  rebuilt player showed the playhead. Skimming ends when a drag starts, and a rebuilt player shows
  the skimmed moment while skimming.
- Lint: `EditorKeys.handle`, `EditorModel`, `EditorCommands` and `TimelineView` got smaller
  (Escape in one helper, music methods to `EditorModel+Sound`, the Edit menu to an extension, the
  drag types and menu buttons to `TimelineClipMenu.swift`); the baseline only shrank.

## 2026-11-18: Phase 8 (ship), the shareable release (F32)

- **New app icon** (asked by the user): red, a brighter red circle in a white ring and a rounded
  white play sign, on the Mac's rounded-square body; a circle, not YouTube's wide rounded
  rectangle. Drawn by `Tools/icon/make-icon.swift` (a folder as argument writes a test set and a
  1024-pixel `preview.png` there). Checked at 16 px and as the running app's icon (macOS 26 adds
  its glass finish). The `.dmg` isn't remade yet.
- **Decided by the user:** no paid Developer ID (ADR 0011); the app is shared as an ad hoc signed
  `.dmg` on GitHub Releases with first-launch instructions. Report a Problem… (F21's second half)
  skipped: a one-person project can't take bug reports as they come.
- `make release` (`Tools/release/release.sh`): the Release app (arm64, warnings as errors, build
  number = commit count, no `get-task-allow`), checked (version, signature, sandbox), in an APFS
  `.dmg` with an Applications link and "How to open.txt" (`Tools/release/how-to-open.txt`), plus
  its SHA-256, in `build/dist`. `make publish` also tags `v<version>` and makes the GitHub
  Release with `docs/releases/<version>.md` (only from a clean, pushed `main`).
- **Shorts Editor ▸ Check for Updates…** (`App/UpdateChecker.swift`): asks GitHub's API for the
  newest release only when chosen, compares semantic versions (`Version`), offers the download
  page; no release yet (404) counts as up to date. New `network.client` entitlement, `Log.updates`.
  `UpdateTests`.
- README: what the app is, Download, opening it the first time (Open Anyway / `xattr`).
- Checked: the `.dmg` mounted read-only holds the app, the link and the note; the app is
  `adhoc,runtime`, sandboxed, arm64, build 58 also in its Quick Look extension; a copy marked as
  downloaded is rejected by Gatekeeper (`spctl`: the warning people will see) and runs after
  `xattr -dr com.apple.quarantine`; in it, Check for Updates… said "Shorts Editor is up to date,
  Version 0.1.0 is the newest" (GitHub: no release yet). **Found and fixed:** the first build
  allowed debuggers to attach (`get-task-allow`, Xcode adds it outside archives) and the `.dmg`'s
  top folder was readable by its owner only.

## 2026-11-18: Phase 8 (ship), first part

- F24 **Delete Generated Files…** per Short (All Shorts ▸ a Short's ⋯ or right-click menu), like
  Final Cut's: deletes the copies the app made for that Short alone (cleaned voices, processed
  sound, smooth slow motion, cut-outs, shake measurements), after saying how much room they take.
  Copies another Short also uses are kept; an open Short can't (it would make them again at once).
  Settings ▸ Storage lists what each Short's own copies take, with Delete… on each.
  `StorageCleaner.generatedFiles`, `ProjectStore.generatedFilesByShort`; `StorageCleanerTests`,
  `StorageTests` (app).
  Checked on screen: Settings ▸ Storage listed My Short 17 (2.3 MB), 11 (815 KB), 12 (4 KB);
  My Short 12's ⋯ ▸ Delete Generated Files… asked "Delete 4 KB of generated files for “My Short
  12”?", deleted it, and asking again said it has none; it left the Settings list. Settings'
  Delete… on My Short 11 asked for 815 KB (cancelled).
- **Found on screen, fixed:** Settings was 1171 pt tall and didn't scroll, so on a laptop's screen
  Storage (at the bottom) was out of reach. It now opens 640 pt tall and scrolls.
- F31 `STATUS.md` cut down to the current state; its history moved here; decisions written as
  ADRs in `docs/adr/`; DocC catalogs for EditorCore and RenderEngine (`make docs`).

## Sessions, newest first


Stages 1–7 are done, tested on screen, committed and pushed to https://github.com/lucalevi/TheShortsEditor (public, branch `main`):

| Stage | What | Session |
|---|---|---|
| 1 | Foundation: import, viewer, magnetic timeline, framing, playback, undo | 2026-11-07 |
| 2 | Auto-captions | 2026-11-08 |
| 3 | Export to a YouTube-ready MP4, with pre-export checks | 2026-11-08 |
| 4 | Remove Pauses (silence removal) | 2026-11-08 |
| 5 | Titles (text overlay for the hook) | 2026-11-09 |
| 6 | Audio: clip volume, music with ducking, loudness on export | 2026-11-09 |
| 7 | Save/open projects, autosave, missing media | 2026-11-09 |

**Pick up here (2026-11-17, latest): Phase 7 (platform fit) done except F26 (Italian), which the user postponed** (see the Phase 7 checklist). Errors offer what helps (Try Again, Free Up Space…, Find Missing Files…, System Settings); the timeline, playhead, volume lines and viewer handles work with VoiceOver; selection never shows by colour alone; app icon, Help window, every preference in Settings, the app reopens where it was, Finder thumbnails for saved Shorts, several Shorts in several windows. `make uitest`: 4 passed; the accessibility audit needs Screen Recording for the test runner (not granted yet). **Next: F26 (Italian) when the user wants it, then Phase 8 (ship).**

Before that, the same day: **Phase 6 (responsiveness) done** (see its checklist): performance budgets fail the tests when something gets slower; they found the app freezing 5.3 s while measuring a long Short's loudness (fixed), and slow listing of big libraries (fixed); every reading loop is off Swift's shared threads; MetricKit hang reports; undo limited to 200; incremental rebuilds measured as not needed. And the UI tests' open problem is fixed (two copies of the app; see the Phase 5 checklist).

**Before that (2026-11-16): Phase 5 (tests for the app).** New: `AppTests` (39 tests hosted in the app: editing/undo through `EditorModel`, saving, damaged files, missing media, Revert To, the library, playback, `BackgroundTasks`, export), `AppUITests` (XCUITest: add → split → undo/redo → export, an edit surviving a forced quit, missing media; accessibility audit opt-in), `SnapshotTests` (5 typical Shorts compared with saved pictures), `CancellationStressTests`, coverage floors in `make check` (package 87.6 %, app 11.5 %), `make bench` keeping numbers in `Tools/bench/history.csv`, `make nightly` and `.github/workflows/nightly.yml`. Tests never touch the user's Shorts or settings: `AppEnvironment` gives test runs their own folder and preferences. **Bugs found by the new tests, fixed:** (1) the app could hang: several rebuilds of a Short with a transition held on a still decoded the same frame side by side and took every Swift shared thread (`FrameStills` now reads one picture at a time on its own queue, `BlockingWork`); (2) after an edit the playhead went to 0 for a moment (the player's old time arrived while the seek landed; `PlaybackController.seeksUnderWay`); (3) files still being read when going back to All Shorts were added to the empty project there and lost (dropped now: they belonged to a Short no longer open). Details in the Phase 5 checklist. Committed and pushed (9b50e04). **Phase 6 (responsiveness) done** (see its checklist): performance budgets fail the tests when something gets slower; they found the app freezing 5.3 s while measuring a long Short's loudness (fixed), and slow listing of big libraries (fixed); every reading loop is off Swift's shared threads; MetricKit hang reports; undo limited to 200; incremental rebuilds measured as not needed. **Next: Phase 7 (platform fit).** Before that, the same day: **the UI tests' open problem is fixed** (two copies of the app; see the Phase 5 checklist): `make uitest` passes with one copy of the app only.

**Before that (2026-11-15): Phase 4 (architecture) done, `make check` green, checked on screen, committed and pushed.** `EditorModel` is split: `PlaybackController`, `BackgroundTasks` (one `Job` type for every long job, Window ▸ Background Tasks ⌘9 with Stop), `LibraryModel`, `CaptionsModel`; they are in the SwiftUI environment. No process-wide mutable state: `LivePreview` is per editor and reaches only the player's composition; the sound-level and shake caches are a `MediaAnalysis` instance owned by the app; bookmarks and security-scoped access are a per-Short `MediaAccess` (every start has its stop). The "Batch2"/"SecondBatch" files are split by feature. `EditorCore`'s access levels were set by the compiler: 962 `public` (was 1,291 effectively public), 118 `package`, the rest internal. Found on the way: `URL.resourceValues` are cached per URL, so a file changed in place kept its old identity (copies and measurements named after size and date could be stale); fixed in `FileIdentity`, shared by every copy name (names unchanged). Details in the Phase 4 checklist. **Next: Phase 5 (tests for the app).**

**Before that (2026-11-14): Phase 3 (correct pictures) done, checked on screen, committed and pushed.** Colour is now managed from file to export in one place (`RenderEngine/ColorPipeline.swift`): HDR iPhone footage (HLG, Dolby Vision 8.4) and HDR10 (PQ) look the same in the viewer, thumbnails, freeze frames and export; ordinary video passes through unchanged; photos (sRGB, Display P3), titles and picked colours are converted properly; the app's copies (backwards, smooth slow motion, cut-outs) keep their source's colours; Export offers **Keep HDR** (10-bit HEVC, HLG) when the Short has HDR clips. Bugs found and fixed on the way: PQ frames were shown unconverted in the viewer and thumbnails but converted on export; every picked text colour was drawn lighter than picked (Generic RGB instead of sRGB); copies of HDR clips lost their colour tags. A media matrix of 16 kinds of file + a 10-minute file + untagged SD footage is in the tests. Details in the Phase 3 checklist. **On-screen check done:** a Short of `horizontal-sample.mp4` + `Tools/uitest/.samples/hlg-sample.mov` (HLG, made with ffmpeg/libx265): the HLG clip shows full colours in the viewer and on the home poster; Export shows **Keep HDR** (off) only for this Short; the standard export is H.264 High, Rec. 709, 30 fps, 10.0 s, AAC 48 kHz stereo; the HDR export is HEVC Main 10, 10-bit, bt2020/arib-std-b67. Found: ordinary clips in an HDR export look darker on SDR screens (see Phase 3), so the checkbox's text now says so. The test Short ("My Short", 2026-11-14 18:02) is still in the library. Committed and pushed. **Next: Phase 4 (architecture).**

**Before that (2026-11-14): Phase 2 (never lose work) done, committed and pushed.** Model decoders are strict (no `try?`): a file with a value this version doesn't know, or a damaged part, refuses to open with a clear message and the exact place logged, and is never saved over. Rolling backups per Short with File ▸ Revert To (undoable). Saving runs on one background queue (snapshot on the main actor, atomic writes, waited for at quit); the home window reads a small summary off the main thread; deleting Shorts is undoable. All checked on screen with the user's library (backed up first; left exactly as it was). Details in the Phase 2 checklist below. **Next: Phase 3 (correct pictures)**, starting with F10 (the HDR / 10-bit / VFR / frame-rate fixture matrix), then F8.

**Before that (2026-11-14): Phase 1 (safety net) done, committed and pushed (d3253bb content, 7bcd18f formatting, 02d0b07 blame-ignore).** `make check` (format, lint against a baseline, tests and both builds with warnings as errors) runs before every push through `Tools/hooks/pre-push`; logging through `Log`; golden project files for format versions 1–8 and an every-field saving test; 9 build warnings fixed (one a real Release-only bug in `CaptionTextField`); first Thread Sanitizer run clean. Details and what's left for the user (self-hosted runner) in the Phase 1 checklist below. Commit plan: the content first, then the formatting-only commit (its hash goes in `.git-blame-ignore-revs`). **Next: Phase 2 (never lose work), starting with F1** (the 27 `try? c.decode` in model decoders; SwiftLint already flags them as errors in the baseline).

**Before that (2026-11-14): engineering excellence research.** The user wants the software raised from "works well" to professional, Final Cut Pro-level engineering before more features. I audited the code and wrote `research/engineering-excellence.md`: what "outstanding" means (trust, responsiveness, correctness, platform fit, maintainability, shipping), what is already strong, **32 findings (F1–F32)** with file/line evidence and priorities (P0 = can lose work or ship wrong pictures), a benchmark against Final Cut Pro, an **8-phase roadmap** and a **definition of done** for every future change. Baseline then: `make test` = 436 tests in 74 suites, all pass (~80 s).
- P0 findings: **F1** model decoders use `try?`, so a field that fails to decode silently resets and autosave overwrites the good file; **F3** no golden files of old format versions (format is v8); **F8** no colour management (Core Image contexts with `NSNull` colour spaces, 8-bit BGRA) and HDR iPhone footage (HLG/Dolby Vision) isn't handled deliberately (suspected washed-out/clipped exports, **not yet verified** with a real HDR clip).
- Then Phase 1 (safety net), now done; phases 2–8 in order. The checklist is in "Engineering excellence: phases 1–8" below; tick items there as they are done. On-screen dogfooding (item 19 of "What's next") is paused until the user says otherwise.

**Before that (2026-11-13): "Not yet verified on screen" items, pass 1 (committed and pushed, 8870268).** Made "My Short 31" through the UI (menus by name via System Events, clicks with `ui.sh`) with almost every kind of layer, exported it twice from the app and checked the MP4s (H.264 High, no B-frames, 1080×1920, 30 fps, −14.0/−14.5 LUFS with −1.0 dB peak, sound and picture the same length, frames sampled at each feature). Verified now:
- Export with: a look (Film) + effect (Glitch) on a main clip, a speed curve (Hero: 6.0 → 4.5 s) + Spin entrance, a green-screen key (black behind), a dissolve on every cut (Clip ▸ Transition ▸ Same on Every Cut), app music lowered under speech (Upbeat), an emoji sticker, the Subscribe ready-made text (pill + bell), B-roll with a Heart shape, Difference blend, Zoom Pulse and a Slide Up entrance, a freeze frame of the keyed clip (keeps the key).
- Markers: M twice, Playback ▸ Next/Previous Marker (0:05.2 → 0:10.2 → 0:05.2). Beats by hand: Sound ▸ Show Beats, Add Beat at Playhead (app music's tempo beats are written out, 362 + 1), Remove Beat at Playhead (back to 362). Effect timing on B-roll (Whole clip / At the start / At the end, Length appears). Mask Size slider dragged: the viewer follows while dragging. Blend pop-up (Difference).
- Fixed: **"Around it" said Blurred on a cut-out clip** while black is drawn; the picker now shows Black and offers only Black and Colour for a see-through clip (`PictureInspector.shownBackground`). **The selected title's box stayed on the viewer while skimming elsewhere** (it followed the playhead, not the frame shown); it now uses `skimTime ?? currentTime`.
- **Open bug, not fixed (cosmetic):** in the B-roll inspector the whole page sometimes shifts ~7 pt left (the right edge clipped, the Effects grid gets a 4th column) after a layout change, e.g. choosing a shape or switching an effect between Whole clip and At the start/end; selecting the item again lays it out correctly. Seen with a landscape B-roll (`broll-sample`). Tried and dropped: pinning the scroll content's width (`containerRelativeFrame`, a measured width), letting the cut-out/effect sliders shrink, drawing tile pictures as overlays. Next idea: find which row reports ~306 pt (temporary `onGeometryChange` logging per section).
- Notes: adding an effect plays its part (intended). The Save panel remembers the folder of the last Open panel (Add Over Clips), so an export can land in an unexpected folder; macOS behaviour. The export sheet's size estimate is high (35 MB estimated, 26.5 MB written for 21 s).

Next: the rest of the "Not yet verified on screen" items (Stage C length slider/freeze buttons/right-click menus, Stage E trimmer and slow-motion switch, Stage F Use Selected and dropping on a shot, Library Save a Copy…/Open…, deleting several media files), then golden export tests.

**Before that (2026-11-13): export edit-lists check done (committed and pushed, 269b48d).** Exported the same Short with and without B-frames (`AVVideoAllowFrameReorderingKey`) from a moving 1080×1920 test pattern and from `talking-sample.mp4`, and read the MP4 boxes:
- **With B-frames (before)**: the video's edit list skipped 2 frames of decoding delay (media time 40/600), so a tool that ignores edit lists showed the picture 67 ms late (`ffprobe -ignore_editlist 1`: video start 0.067). GOPs were uneven: 29 frames first, then 13.
- **Without (now)**: the video's edit list starts at 0 and covers the track as it is (AVAssetWriter always writes one), no `ctts`, a key frame exactly every 15 frames. Ignoring edit lists changes nothing.
- Both: every key frame is IDR (NAL type 5), so the GOPs are closed. The sound keeps its edit list dropping AAC's 2112 priming samples, as every AAC file does; removing it would need our own muxer and would put 44 ms of priming at the start.
- Quality: the same at 12 Mbps (SSIM 0.9744 vs 0.9742 against the source; the two talk exports are 51 dB PSNR apart). Same file size (fixed bitrate).
- `Exporter.videoSettings` now has `AVVideoAllowFrameReorderingKey: false`; `ExporterTests.videoHasNoReorderingAndEvenKeyFrames` reads the boxes (no `ctts`, edit list media time 0, key frames 1, 16, 31, 46) and fails with B-frames on (checked). 575 tests pass. Not done: an export through the app's UI (same `Exporter`), uploading to YouTube.

Next (then): the "Not yet verified on screen" items in each stage, then whole-Short "golden" export tests in the package.

**Before that (2026-11-13): automated dogfooding, pass 1 (committed and pushed, 576d8d9).** The user doesn't want to test by hand yet, so I made three typical Shorts through the app with `Tools/uitest` (synthetic clips) and checked each exported MP4 with ffprobe/ffmpeg (codec, size, 30 fps, AAC, −14 LUFS, peak, fast start, frames sampled every second, sound and picture the same length):
1. **Voice-over Short** ("My Short 25"): two talking clips, Remove Pauses (21.1 → 15.9 s), captions, hook title, B-roll at 0:05, a song lowered under speech, export. All correct (−14.0 LUFS, peak −1.9 dB).
2. **Magic Short** ("My Short 26"): the 44 s talk to ~30 s (18.4 s, 5 of 18 sentences by Apple Intelligence), cover with new text, **Save Cover…** (1080×1920 JPEG, checked), cover shown in All Shorts, export. Correct.
3. **Template** ("My Short 27"): Travel Diary from 3 clips (6 shots of 4 beats at 84 bpm = 17.1 s), shot 3 swapped with **Replace…** (same length and transition kept), export. Correct.

Found and fixed (574 tests pass; each checked on screen):
- **Add Music offered only files**: the app's own music was reachable only through a style. Sound ▸ Add Music (Change Music once there is music), the toolbar ♪ and the empty music lane are now menus: the six moods, then From a File…; the Music inspector's "Change Song…" became a "Change Music" menu. `Project.setMoodMusic(_:mood:)` (fits to a bar, old app-made music leaves Media, a style later replaces it); `EditorModel.addMoodMusic`. Undo says "Add Focus Music".
- **Hook titles**: "Okay, did you know that…" became "Did you know that most people…": lead-in words (okay, so, well, allora, also, alors…) are skipped, a shortened title keeps 6 words and doesn't end on a little word (that, the, to, di, der, de…). `MagicShort.leadIns`/`weakEndings`.
- **Order of chosen clips** (templates, Magic Short): an Open panel returns files in its own order, not the click order, so "in the order they should play" was untrue. Files are now put in the order they were filmed (file creation date, then name; `EditorModel.inFilmingOrder`) and the texts say so.
- **Export/cover file names** came from the first clip ("talking-sample Short.mp4"); now the Short's name ("My Short 25.mp4"), like Save Frame and the subtitle file.
- A narrow clip's length wrapped onto a second line on the timeline; now one line, cut off.
- View ▸ Show Tab Bar / Show All Tabs (and the Window menu's tab items) are gone (`NSWindow.allowsAutomaticWindowTabbing = false`).

Noticed, not changed: sliders use the Mac's decimal comma ("0,5 s") while times use a dot ("0:05.2"); the template chooser sheet sits slightly off-centre; Vlog-style titles are small. Test Shorts "My Short 25"–"My Short 30" are from these checks (safe to delete); exports are in the session scratchpad only.

Next (the plan agreed with the user, in order): ~~check the edit-lists question on export~~ (done, see above), then the "Not yet verified on screen" items in each stage below, then whole-Short "golden" export tests in the package.

**Before that (2026-11-13): known gaps fixed, committed and pushed (1757bcc).** Next: the user dogfooding real Shorts. The user asked to fix the "known gaps" first (before dogfooding). Several notes in "Known limitations" turned out to be stale (B-roll does follow its clip, sound files can be sounds, titles have fonts, colours, rows and snapping); those were corrected. What was done:
- **First import undoable**: opening several files from Finder makes SwiftUI create extra hidden windows, which reported themselves to `EditorModel.window`, so the import's undo went to a hidden window's undo manager. `EditorModel.undoManager` now prefers a visible window, and `ContentView`'s `WindowReader` ignores hidden ones. Reproduced before (Undo disabled after `open -a … three files`) and checked after on screen.
- **Titles update while typing**: `LivePreview.setTitleText` (drawn by `ShortsCompositor.titleImage`) and `EditorModel.typedTitle` (the viewer's box follows the wrapped text); saved on Return as before. Checked on screen. Quitting while typing still loses the typed text.
- **Extra songs lowered under speech**: `SoundClip.lowersUnderSpeech` (on by default for sound files ≥ 20 s, `SoundClip.songLength`; never for voice-overs or detached clip sound), "Lower while people talk" in the sound inspector (titled "Song"), `AudioMix.loweredFactor`/`lowered(_:startingAt:speech:)` shared with the music, used in `CompositionBuilder`. Media's menu says "Add as Extra Song at Playhead" for long files. Tested in the model and on the built audio mix; checked on screen (not by ear).
- **Captions translated a sentence at a time**: `CaptionSentences.groups` (ends at . ! ? …, a 1 s pause, another source, or 8 captions) and `distribute` (the translation shared out by each caption's length; by characters for languages without spaces); `Project.sentencesNeedingTranslation`/`setTranslation(_:of:)`. Model-tested; **not tried with the Translation framework on screen**.
- **Split screen**: `OverlayLayout` gained Left Half, Right Half, Top Third, Bottom Third. Each split B-roll takes its edge (top/bottom strips full width, left/right between them), the main clip the rest, so a top and a bottom third leave it the middle; a clash goes to the topmost. Inspector: Over | Split Screen, then a grid of six. Checked on screen (Top Half, Left Half, Top Third).
- **Remove Pauses**: "Shortest pause to cut" slider (0.2–2 s, default 0.5 s). It is now the length of the quiet, not of the cut; a short pause keeps less room around words so it is still cut (≥ 3 frames). "Listen to the voice only" separates the voice with `VoiceCleaner` (cached like Clean Up Voice) and measures pauses on it, so music or noise behind the voice no longer hides them (`EditorModel.voiceLevels`). Checked on screen with `talk-with-music-sample.mp4` (new in `make-samples.sh`): no pauses without it, 4 with it. Tried first and dropped: going by the captions' words, because Apple's `SpeechTranscriber` times words back to back with no gaps.

Tests: 435 model + 135 render + 3 transcription = 573, all pass. Test Shorts "My Short 20"–"My Short 24" were made by these checks (safe to delete).

**Before that (2026-11-13): hardening pass, committed and pushed (9e79f25).** After the CapCut list, the user chose "the hardening pass, all of it" over more features. What was done:
- **Undo names**: Edit ▸ Undo/Redo say what they undo ("Undo Split Clip"). SwiftUI's own items read the scene's undo manager, which edits never use; `App/UndoMenu.swift` replaces them, reading the key window's undo manager and refreshing on `NSUndoManager` notifications; the items send `undo:`/`redo:` along the responder chain so text fields still undo typing first. Checked on screen.
- **Sound crossfades under transitions**: `Project.soundCrossfades` (`SoundShaping.swift`) and `AudioMix.storylineEnvelope(_:crossfades:)`: the old clip fades to half by the cut, the new one rises from half after it; the borrowed halves (new clip from before its start, old clip from after its end) play on one extra audio track in `CompositionBuilder`. Tested in the model and by measuring the mixed sound; played through on screen without stalls. **Not judged by ear yet.**
- **Disk clean-up**: `RenderEngine/StorageCleaner.swift` works out every made copy the library's Shorts use. At launch (`restoreLastSession`, before a Short opens, so no undo needs them) copies in Caches unused for a week and older music versions are deleted. Settings ▸ Storage (`App/Storage.swift`) shows the sizes and moves unused recordings/spoken text/backwards copies/Photos copies to the Trash, only from All Shorts and after a confirmation (they can't always be made again). Checked on screen; the Trash button itself wasn't pressed (one unused recording of the user's is listed).
- **Performance measured**: `Tests/RenderEngineTests/PerformanceTests.swift` (run with `SHORTS_BENCH=1 swift test --filter PerformanceTests`). On this M1: plain Short 2.3 ms a frame, heavy Short (transition, look, effect, 2 B-roll videos, karaoke captions, title, overall filter) 8.6 ms from 1080p and 11 ms from 4K sources; a rebuild after an edit 4 ms. Real time needs < 33 ms, so nothing was optimised. Signposts ("Frame", "Build") show in Instruments ▸ Points of Interest.
- **Smaller files**: `TimelineView.swift` (846 lines) + `TimelineLanes.swift` (B-roll, titles, sounds, captions/music rows) + `TimelineBlocks.swift` (blocks, filmstrips, waveforms); `EditorModel.swift` (889) + `EditorModel+Export.swift` + `EditorModel+Library.swift`. Members the moved code needs lost `private`; `project` keeps its private setter (`load` stayed in the main file).
- **Accessibility**: the captions ⋯ menu got a VoiceOver label (the other icon-only controls already had one); the home tiles don't grow on hover and the caption list doesn't animate its scrolling with Reduce Motion on.
- **CI**: removed on 2026-11-13 (GitHub's runner only has Xcode 26, whose stricter compiler rejected code Xcode 27 accepts). Run `make test` locally before each commit.
- Noticed, not fixed: the very first import of a launch (files opened from Finder) isn't undoable, probably because the window isn't known yet when it is applied.

**Before that (2026-11-13):** Stage L (templates and finding moments) is built, tested, checked on screen, committed and pushed. With it, the whole CapCut list (G–L) is done; next: ask the user. Test Shorts "My Short 18" (Top 5 template from the samples, cover "My top apps") and "My Short 19" (Magic Short of `long-talk-sample.mp4` to 30 s: 5 of 18 sentences picked by Apple Intelligence) are in the library (safe to delete). `Tools/uitest/.samples/long-talk-sample.mp4` (44 s of talk) was added, also in `make-samples.sh`.

**Before that (2026-11-13):** Stage K (cut-outs) is built, tested, checked on screen, committed and pushed (9261f84). "My Short 17" now also has `greenscreen-sample` as its last main clip (Main subject removed, heart shape, yellow behind) and as B-roll at 0:07.8 (green screen, Lighten). `Tools/uitest/.samples/greenscreen-sample.mp4` was added (also in `make-samples.sh`).

**Before that (2026-11-13):** Stage J (effects) is built, tested, checked on screen, committed and pushed (2098287). "My Short 17" now also has a Glitch effect on its first clip.

**Before that (2026-11-13):** Stage H (text, stickers and voice) is built, tested, checked on screen, committed and pushed (2609751). "My Short 17" now also has a Subscribe template (pill title + bell sticker following), and a spoken "Subscribe" voice-over.

**Before that (2026-11-13):** Stage I (rhythm) is built, tested, checked on screen, committed and pushed (bd5ef08). Test Short "My Short 17" (Hero and Bullet curves, a Spin entrance, music moved to 0:02 with beats shown, cut to the bar) is in the library (safe to delete).

**Before that (2026-11-13):** Stage G (captions the CapCut way) is built, tested, checked on screen, committed and pushed. Test Short "My Short 16" (Italian voice-over captions, a German second line, an imported SRT) is in the library (safe to delete); spoken test files `voiceover-sample.m4a` (English) and `italiano-sample.m4a` were made with `say` into `Tools/uitest/.samples`, with `My Short 16.srt` exported there.

**Before that (2026-11-12):** CapCut was researched (`research/capcut/README.md`); next is Stage G (captions), see "CapCut list: stages G–L" below. **Before that (2026-11-11):** Stage F of the iMovie list ("One-click Shorts", `research/imovie/imovie-reverse-engineering.md`) is built, tested, checked on screen and committed. With it, every stage of the iMovie list (A–F) is done. Stage E is committed (5e708e6); its Photos tab is still unchecked on screen. Next: ask the user (see "What's next"). Test footage and a closed scratch iMovie library are in `~/Movies/ShortsEditorResearch` (safe to delete). Test Shorts "My Short 5"–"My Short 12" are in the library (safe to delete); "My Short 12" has a look, Stabilize, two markers and a slid clip from the on-screen checks.

#### Stage L: templates and finding moments (2026-11-13): done, committed

Model in `EditorCore/Templates.swift`, `Moments.swift`, `Cover.swift`; `Shot` gained `transition`/`entrance`/`fitsExactly` and `Storyboard` a `template` (all optional in the file); `MagicShort.swift` split into `cleanUpForMagic` + the rest, with `MagicOptions.findsBestMoments/keptSentences`; `Project.cover` (`TemplateTests`, `CoverTests`: 15). `Transcription.WordModel.bestMoments`; `ProjectPoster.cover` and the poster uses the cover (`CoverRenderTests`: 1). App: `App/EditorModel+Templates.swift`, `App/Views/TemplateViews.swift`; Home tile **Template**, File ▸ New Short from Template…, File ▸ Cover…, "Make a Cover…" in the Export sheet, Magic Short toggle and report line.
1. **Templates** (Home ▸ Template, File ▸ New Short from Template…): Quick Montage, Top 5, Before and After, Travel Diary, Recipe, Product Reveal. The chooser lists each shot with its length, text and whether it comes in with a transition. **Choose Clips…** (up to one per shot, fewer are used again from a different part when long enough) makes a new Short in one step: every shot exactly a whole number of beats of the style's music (cuts within half a frame of the beat, the whole a number of bars so app music ends on a bar), its text for the whole shot, transitions, an entrance on the first shot, the style and its music. A clip too short for its shot is slowed down to fill it (to 0.25× at most). It is a storyboard, so the Shots panel ("Shot List: Top 5") swaps any shot and the new clip takes the same length and transition.
2. **Magic Short finds the best moments**: with "About 30 seconds"/"About 1 minute" and speech, "Keep the best moments, not just the start" (on by default) splits what is said into sentences (after fillers and pauses are cut), asks Apple's on-device model for the sentences that make the best Short (read in ~900-word pieces), tidies the answer (in order, fits the length) and cuts the rest, sentence by sentence. Without Apple Intelligence, the liveliest run of sentences that fits (questions, exclamations, numbers, long words, pace). The report says "Kept the best 5 of 18 sentences, picked by Apple Intelligence".
3. **Cover** (File ▸ Cover…, or "Make a Cover…" in the Export sheet): pick the moment (slider or Use Playhead), big text in the Short's style (starts with the hook title), its place, captions on or off; live preview. **Keep** stores it with the Short (the All Shorts picture becomes the cover), **Save Cover…** writes a 1080×1920 JPEG.
4. Fixes found on screen: the Shots panel header said the storyboard kind ("Story Time") for templates; the Top 5 hint was cut off; the montage text said "15 seconds" for a 16 s Short.

Tests: 422 model + 131 render + 3 transcription = 556, all pass.
Verified on screen: the Template tile and chooser, Top 5 filled from 7 sample files (24.4 s, #5…#1 titles, Bold, Upbeat music, Shot List: Top 5), the cover sheet (Use Playhead, typing text, live preview, Keep) and the cover as the All Shorts picture, Magic Short of a 44 s talk to 30 s (greeting, set-up chatter, weather and lunch dropped; 18.4 s), "Make a Cover…" from the Export sheet.
Not yet verified on screen: hearing the cuts land on the beat while playing (tested in the model), the other five templates, swapping a template shot in the Shots panel (tested in the model), Save Cover… writing the JPEG through the save panel, Magic Short without Apple Intelligence (the rules; tested in the model), a long talk read in several pieces.

#### Stage K: cut-outs (2026-11-13): done, committed (9261f84)

Model in `EditorCore/Cutouts.swift` (`CutoutSubject`, `ColorKey`, `ClipMask`, `BlendMode`, `ClipCutout` on `Clip.cutout`) plus `ClipBackground.color`/`Clip.backgroundColor`; settings kind `.cutout` ("Cut-out") for Copy/Paste/Reset Settings (`CutoutTests`: 9). `RenderEngine/CutoutRenderer.swift` (key, masks, blends) used in `ShortsCompositor`; `RenderEngine/CutoutMaker.swift` (`CutoutMaker`, `CutoutCache`) (`CutoutRenderTests`: 9). App: `App/EditorModel+Cutouts.swift`, `App/Views/CutoutViews.swift`, Picture section (Colour), Clip menu, timeline badges. New fields are optional in the file (no version bump).
1. **Remove Background** (clip and B-roll inspector ▸ Cut-out; Clip ▸ Remove Background): Off / People (Vision person segmentation, accurate) / Main subject (Vision subject lifting). A see-through copy of the file is made once, in the background with a progress bar (≈0.1 s a frame: a 30 s clip takes about a minute), and kept in `Caches/Shorts Editor/Cut-outs` (HEVC with transparency, same frame times, at most 1920 px; a PNG for pictures). Until it is made the clip shows its whole picture. Edges are smoothed a little from frame to frame. A cut-out main clip shows black or its colour behind it; cut-out B-roll shows the clips under it.
2. **Green screen** (Cut-out ▸ Green screen; Clip ▸ Green Screen): turning it on finds the screen's colour in the clip (the most common strong colour, else green); **Pick from Video** reads the colour where you click in the viewer (with the key off). Strength, Soft edge, Clean tint (takes the green glow off edges, keeps brightness). Drawn as a `CIColorCube` with alpha after the clip's colours.
3. **Shapes (masks)**: None, Line (keeps the top), Band, Circle, Rectangle (round corners), Heart, Star, drawn on the clip's frame in the grid; Across, Up/down, Size, Stretch, Turn, Soft edge, Corners, "Hide the shape instead". The shape sits on the picture, so it moves and scales with it. Sliders show live while dragged (`LivePreview.setCutout`).
4. **Blend modes for B-roll** ("Mix with the clips under it"): Normal, Darken (multiply), Lighten (screen), Overlay, Soft Light, Hard Light, Add, Difference, Darker Only, Lighter Only, Burn, Dodge.
5. **Colour behind a picture**: Around it ▸ Colour, with the swatches and any other colour.
6. Fixes found on screen: Add used `CIAdditionCompositing`, whose alpha went past 1 and took the clip below away again (now `CILinearDodgeBlendMode`); the inspector grew sideways (segmented picker with a two-line label, an unwrapped hint, the colour row plus well, a lazy grid) — all fixed.

Tests: 409 model + 129 render + 3 transcription = 541, all pass.
Verified on screen: green screen found automatically on a main clip and on B-roll, Pick from Video, the shape grid on the clip's frame, Heart (soft edge, badge), Main subject removal with progress, the copy used (backdrop gone), Colour behind (white, yellow), Lighten on B-roll, all kept after quitting and reopening.
Not yet verified on screen: People on real footage with a person (no such sample; Vision ran on test patterns only), dragging the key slider (live preview; the mask Size slider done 2026-11-13), ~~other shapes and blend modes~~ (Heart, Star, Difference done), the Clip menu items, ~~export with cut-outs, a freeze frame of a cut-out clip~~ (done 2026-11-13).

#### Stage J: effects (2026-11-13): done, committed (2098287)

Model in `EditorCore/Effects.swift` (`EffectKind`, `EffectPart`, `ClipEffect`, `Clip.effects`, `activeEffects`) (`EffectTests`: 5); `RenderEngine/EffectRenderer.swift` (Core Image), applied in `ShortsCompositor.draw` before the clip's animation; 12 new synthesized sounds in `SoundLibrary` (`EffectRenderTests`: 8); app in `App/EditorModel+Effects.swift`, `App/Views/EffectViews.swift`. `Clip.effects` is optional in the file (no version bump).
1. **12 effects attached to a clip** (clip and B-roll inspector ▸ Effects; Clip ▸ Add Effect): Shake, Flash, Zoom Pulse, Glitch, Colour Split, Old Tape (VHS), Film Grain, Light Leak, Blur, Dark Edges (vignette pulse), Mirror, Colour Pop (black and white except strong colours). The grid is drawn on the clip's own frame (like the filters); click adds (the clip's part plays), click again takes it off (a tick and frame show which are on). Each added effect has **Plays**: Whole clip / At the start / At the end (start fades it out, end fades it in: Blur at the start = Blur In, at the end = Blur Out), **Strength**, **Length** (0.2–3 s), Play and Remove. One of each kind per clip. Effects follow their clip: a split keeps start effects on the first part and end effects on the second; they are copied/reset with the clip's Look (Copy/Paste/Reset Settings). Random-looking effects (shake, glitch, tape, grain) are worked out from the frame number, so preview and export match. The timeline shows a wand badge with the count.
2. **12 more sound effects** (46 now): Bass Drop, Glitch (Hits); Drum Roll, Reverse Swell, Countdown (Risers); Sparkle, Cash Register, Phone Buzz, Doorbell (Taps and alerts); Record Scratch, Ta-da, Bubble (Cartoon). Synthesized like the others.
3. Fix found on screen: the colour split (used by Glitch, Colour Split, Old Tape) added three solid layers, so their opacity added up and Glitch bands came out black; channels are now combined with "maximum" (`aColourSplitStaysAsSolidAsThePicture`).

Tests: 400 model + 120 render + 3 transcription = 523, all pass.
Verified on screen: the Effects grid on the clip's frame, adding Glitch (badge on the clip, bands jumping with their colours), the new sounds in the Sounds panel.
Not yet verified on screen: every effect while playing (all pixel-tested), ~~start/end timing and the sliders, effects on B-roll~~ (done 2026-11-13), listening to the new sounds by ear, ~~export with effects~~ (done).

#### Stage H: text, stickers and voice (2026-11-13): done, committed (2609751)

Model in `EditorCore/Stickers.swift` (stickers, `TitleLoop`, exits, `TrackPoint`, `PatchTracker`, `TextTemplate`), new looks in `TextLook.swift`/`Titles.swift` (`StickerTests`: 14 tests); `RenderEngine/StickerRenderer.swift`, `SubjectTracker.swift`, `SpeechMaker.swift`, title motion in `TitleRenderer`/`ShortsCompositor.titleImage` (`StickerRenderTests`: 7); app in `App/EditorModel+Stickers.swift`, `App/Views/StickerViews.swift`, `TitleInspector` reorganised. New fields are optional in the file (`TextOverlay.exit/loop/rotation/sticker/track`, `TextLook.glowColor/popShadowColor/letterSpacing`, `SavedTextStyle.exit/loop`); file version stays 8.
1. **Title looks grid**: 13 looks (Bold, Label, Marker, Dark Box, Simple + Neon (glow), Hollow (outline only), Pop Shadow (solid offset copy), Comic, Pill, Typewriter (American Typewriter on paper strips), Cinema (Futura, spaced capitals), Handwritten (Marker Felt)). The grid previews each look with the title's own first words.
2. **Animation for titles and stickers** (inspector "Animation"): Comes in (the old entrances), **While on** (Pulse, Float, Wiggle, Swing, Blink, Spin, Heartbeat), **Goes out** (the clip animations of Stage I: Fade, Pop, Zoom, Slides, Spin, Blur; 0.4 s), and **Turn** (−180…180°). Choosing one plays it. Saved styles keep exit and loop.
3. **Ready-made texts** (toolbar smiley ▸ picker, Text ▸ Add Ready-Made Text): Hook, Subscribe (pill + yellow bell wiggling), Part 2, Top 3 Number (#3 + label), Question (+ 🤔 swinging), Link in Description (+ arrow floating). Added at the playhead (earlier near the end), the text selected for typing.
4. **Stickers** (toolbar smiley, Text ▸ Add Sticker): 24 emoji (drawn in colour with Apple Color Emoji) and 24 SF Symbols in Arrows / Shapes / Signs (drawn as shapes in a chosen colour with a soft shadow). A sticker is a `TextOverlay` with `sticker` set: same lane, selection, viewer dragging, timing, follow-the-clip and animations as titles; inspector shows size (80–900 px) and colour instead of text and design. A Short's style never restyles stickers.
5. **Follow something in the video** (inspector, Text ▸ Follow Something in the Video): put the title/sticker on the subject at its first moment, click Follow. The Short is rendered without titles/captions at 270×480, 15 pictures a second, and a patch of 18% of the width around it is found again in each picture (`PatchTracker`: normalized cross-correlation, coarse then fine search, the patch slowly updated; lost below 0.5). The path is stored relative to the item's start, so moving it later keeps the motion. Stop Following / Follow Again from Here. Apple's `VNTrackObjectRequest` was tried first and lagged then lost even a plainly moving square, so it isn't used.
6. **Text to speech** (title inspector "Read It Aloud…", Text ▸ Speak Text… (uses words picked in the Script panel)): a sheet with the text, language (the captions' language), voice (Personal Voice first when allowed, then better-quality voices), speed 0.6–1.5×, Listen, Add Voice-Over. `AVSpeechSynthesizer.write` makes a `.caf` in `Application Support/Shorts Editor/Voices` named after the words; it goes in as a voice-over at the title's start (or the playhead) and is captioned when the Short has captions.

Tests: 395 model + 112 render + 3 transcription = 510, all pass.
Verified on screen: sticker picker, Subscribe template (pill + bell), look grid with the title's words, the reorganised title/sticker inspector, Read It Aloud → Ava (Premium) voice-over placed and marked voice-over, Follow on the bell sticker (finished; nothing moved under it in that footage).
Not yet verified on screen: following a real moving subject (only the test's moving square), loops/exits while playing (pixel-tested for fade and tracking), Personal Voice, Speak Text from the Script panel, the new looks over real footage, ~~export with stickers~~ (done 2026-11-13).

#### Stage I: rhythm (2026-11-13): done, committed (bd5ef08)

Model in `EditorCore/Rhythm.swift` (beats, `BeatFinder`, music placement and passes, Cut to the Beat), `SpeedCurves.swift`, `ClipAnimation.swift` (`RhythmTests`: 26 tests); `RenderEngine/BeatDetector.swift`, `FrameInterpolator.swift`, curves/looping in `CompositionBuilder`, animations in `ShortsCompositor.draw` (`RhythmRenderTests`: 6); app in `App/EditorModel+Rhythm.swift`, `App/Views/RhythmViews.swift`, the music lane in `TimelineView`. Project files are now **version 8** (`Clip.speedCurve`, `smoothSlowMotion`, `animationIn/Out`; `BackgroundMusic.start`, `loops`, `beats`, `showsBeats`).
1. **Beats** (Music inspector ▸ Beats, Sound ▸ Show Beats): the app's own music knows its beats (tempo, 4 a bar, from 0); any other song is listened to on device (`BeatDetector`: spectral flux with Accelerate, `BeatFinder`: tempo by autocorrelation 70–180 bpm preferring ~120, grid fitted to the onsets by a straight line, bars where the low notes are strongest; a fixed 35 ms latency corrected, checked with a click track). Shown as ticks on the music lane (taller on bars); while shown, every dragged edge snaps to them. Add Beat / Remove Beat at the playhead, Find Again. Beats are stored in the song's time, so they follow its start, a later start and loops.
2. **Cut to the Beat** (Clip menu, Music inspector): Every Beat / Every Other Beat / Every Bar. Each cut (and the end of the Short) moves to the nearest chosen beat within one beat gap, as far as the clip's footage allows, never under the shortest clip; finds the beats first if needed.
3. **Speed curves** (Speed ▸ Speed curve, Clip ▸ Speed Curve): Montage, Hero, Bullet, Jump Cut, Flash In, Flash Out, drawn as tiles. Main clips only. The shape multiplies the clip's speed and plays as 3-frame steps; the clip keeps its footage, so its length changes. All source ↔ timeline mapping goes through the steps (captions, keyframes, waveform at the average speed); a split gives each half its part of the shape. Gradual speed between clips is off next to a curve. Sound follows in stretches of at least 0.2 s.
4. **Smooth slow motion** (checkbox under Speed when a clip plays slower than its file has pictures for): a copy with made-up pictures in between (`VTFrameProcessor` frame-rate conversion, optical flow on this Mac; blends where unsupported), 2–8× as many pictures, whole file up to 60 s else the clip ± 2 s, kept in Caches, made in the background with progress, then used by the composition. No sound in the copy (the clip's sound comes from the original).
5. **Clip animations** ("Comes in and goes out" in the clip and B-roll inspectors; Clip ▸ Comes In / Goes Out): Fade, Pop, Zoom, Slide Up/Down/Left/Right, Spin, Blur, 0.2–2 s each (shared out on a short clip); choosing one plays it. The layer (with its blurred background) is drawn alone, then moved/turned/blurred/faded as one picture. `MotionAnimation` is meant to be reused by titles and stickers in Stage H.
6. **Music later or looped**: "Starts on the timeline at" slider, Start at Playhead, or drag the music on the timeline (snaps); fades and ducking follow. "Loop the song" (files only, not the app's music) plays it again from its start until the Short ends. App music that starts later still ends on a bar.
7. Fix found on screen: curved sound made AVPlayer show no pictures at all (offline rendering was fine). Causes: nanosecond slivers/gaps between scaled sound pieces and sound ending a hair after the picture. Steps are now joined to ≥ 0.2 s, placed on the previous piece's end, end exactly on their frame, and the clips' sound is trimmed to the picture (`curvedSoundHasNoSliversAndNeverOutlastsThePicture`).

Tests: 381 model + 105 render + 3 transcription = 489, all pass.
Verified on screen: beats found on music-sample and drawn on the lane; Cut to the Beat ▸ Every Bar (cuts on the bar ticks); Hero and Bullet tiles (clip lengths change, labels on the clips, playback through both); Spin entrance drawn mid-turn; music dragged to 0:02 (fade and ticks moved); smooth slow motion made a 150 fps copy (~40 s for a 5 s 1080p file) and played it; reopening the Short.
Not yet verified on screen: beats of a real song by ear, Loop the song with a short song, ~~Add/Remove Beat by hand, animations on B-roll~~ (done 2026-11-13), exporting a Short with looped music (curves/animations done), a curve on a talking clip (how the stepped sound sounds).

#### Stage G: captions the CapCut way (2026-11-13): done, committed

Model in `EditorCore/Captions.swift` (word fields, sources, looks, page rules) and `EditorCore/CaptionEditing.swift` (split/merge, edges, SRT, translations, smart-word picks, `LanguageGuess`) (`CaptionEditingTests`: 33 tests); `RenderEngine/CaptionRenderer.swift` rewritten around `CaptionDrawing` (`CaptionLookTests`: 18 incl. one per look); `Transcription/WordModel.swift` (Foundation Models) and language detection in `Transcriber`; app in `App/EditorModel+Captions.swift`, `App/Views/CaptionTextField.swift` (AppKit field), `CaptionsView`, the captions lane in `TimelineView`, Script panel. New `Word` fields (`captionBreak`, `lineBreakAfter`, `endsExactly`, `translation`), `Transcript.isTyped`, `CaptionSettings.translationLanguage`: all optional in the file, so old projects open unchanged (no file version bump needed).
1. **Captions from every voice**: voice-overs, other sound items and B-roll with its sound on are transcribed and captioned (`CaptionLayout.timelineWords`). Where two talk at once: voice-over > other sounds > main clips > B-roll. **Muted clips no longer have captions** (captions are what you hear), unless their captions were typed/imported. Detached sound carries its clip's captions. Built-in sound effects are never transcribed. Recording a voice-over in a Short that has captions transcribes it right away (`makeCaptions(quietly:)`). Words of voice-overs and B-roll show in the Script panel under their own heading and can be highlighted, but only main-clip words can be cut.
2. **Looks** (was "Style"; Text ▸ Caption Look): Bold Pop, Box, One Word, **Phrase** (2–4 words, big, normal case), **Karaoke** (fills as spoken, 8 steps per word), **Glow**, **Bounce** (spoken word jumps for 0.3 s), **Typewriter** (words appear as spoken; the box grows), **Outline** (hollow; spoken word filled), Subtitles, Simple. The grid draws each look over a frame of this Short (without its captions/titles), caught mid-word. Emoji typed in a caption are drawn in colour (also under outlines); animations hide/move words by clipping, never by recolouring, so emoji behave.
3. **Edit like text** (AppKit `CaptionTextField`): ↩ splits at the cursor (inside a word splits the word) and starts editing the new caption; ⌘↩ (or ⌥↩) adds a line break (caught in `EditorKeys`, because the List never passes key equivalents to the field); ⌫ at the very start joins it to the caption before (same clip only), cursor at the join; Escape undoes the typing; a click anywhere else ends editing and saves. Splits and joins pin the caption's start and the next caption's start (`CaptionBreak`), so hand-made captions keep their shape in every look. Captions ⋯ ▸ "Undo My Splits and Joins" lets them flow again. **Timing**: drag a caption's left/right edge on the captions lane (moves its first word's start / last word's end, clamped to the neighbouring words; a moved end ends exactly there, no 0.5 s linger).
4. **Smarter words with Apple Intelligence** (`WordModel`, guided generation, chunks of 120 numbered words, answers validated in `SmartWords.picks`): Pick Key Words, Suggest Emoji (Captions ▸ Design) and Script ▸ "Find More" (fillers like "like", "tipo", "allora", only when the Short has main-clip words). Falls back to the old rules when the model isn't available or answers nothing. Buttons show the Apple Intelligence symbol when it's used.
5. **SRT**: File ▸ Import/Export Subtitle File (.srt)… (also in the Captions ⋯ menu and on the empty Captions panel). Export writes the captions as shown (line breaks kept, translation not included). Import replaces the captions: each cue becomes one caption, its words spread by length and stored on what is heard at that moment (voice-over first, else the main clip), marked typed. macOS has no registered type for .srt, so panels use the extension's dynamic type.
6. **Second language**: Captions ▸ Second language (17 languages): Apple's Translation framework on device (`translationTask` on `EditorView`; it asks to download a language once), shown smaller under each caption. A translation is kept per caption with the text it was made from, so edited captions hide theirs; "Translate N Captions" redoes them.
7. **Languages**: Spanish and Portuguese added (on-device speech models exist for both). The language picker's default is **Find automatically**: the Short's existing caption language, else it listens to the first 15 s of the first heard file in each likely language (the Mac's languages, installed speech models; up to 4) and keeps the one the speech model is surest of (`LanguageGuess`).

Tests: 355 model + 99 render + 3 transcription = 457, all pass.
Verified on screen: Italian found automatically from a voice-over sound; voice-over captions on the lane (mic mark) and in the list (mic icon); look grid over the Short's frame; split with ↩ (focus moves to the new caption), join with ⌫, ⌘↩ line break shown on two lines in the viewer, saving by clicking away; dragging a caption's end on the lane; Karaoke filling word by word; German second line in the list and the viewer; Apple Intelligence key words and emoji (👋 Ciao, 💅 trucco); Script panel listing voice-over words; SRT export (with line breaks) and import onto the voice-over.
Not yet verified on screen: recording a real voice-over and its captions appearing by themselves (needs the microphone), Find More fillers on a talking main clip, B-roll with sound on, Glow/Bounce/Typewriter/Outline/Phrase in the viewer while playing (they are pixel-tested), the translation download prompt for a language not yet on the Mac, export with the new looks.

#### Stage F: one-click Shorts (2026-11-11): done, committed

Model in `EditorCore/ShortStyles.swift`, `MagicShort.swift`, `Storyboards.swift` (`OneClickTests`: 25 tests); `RenderEngine/MusicLibrary.swift` (`MusicLibraryTests`, 3); app in `App/EditorModel+OneClick.swift`, `App/Views/OneClickViews.swift`. Project files are now version 7 (`Project.style`, `Project.storyboard`, `BackgroundMusic.mood`, `Clip.styledMotion`).
1. **Styles** (like iMovie's themes): Clean, Bold, Pop, Cinematic, Explainer, Vlog, each a bundle of title look and entrance, caption style and accent, transition, motion (none / punch-ins on every other cut / slow zoom / zoom in and out in turn), a filter for the whole Short and a music mood. Picked from cards with a "Hook" sample in "Your Short" (nothing selected), or File ▸ Style; None takes it away. One undoable step. Every title takes the look (font kept); new titles (⌘T, storyboard titles) too; ⌥T uses the style's transition. Transitions go only on cuts to another recording (a change of place); cuts inside one recording stay plain, where punch-ins hide the jump. Kept: the user's own song, a filter they chose, and pictures they moved or animated (a style's motion changed by hand becomes theirs, `claimHandMadeMotion`).
2. **Music made by the app** (`MusicLibrary`): six moods (Upbeat, Chill, Dramatic, Playful, Calm, Focus) synthesized like the sound effects, so nothing to license or be claimed: a 2-bar intro, then a 16-bar loop (chords, bass, drums; an arpeggio in its second half) to 3:04, AAC. Made once per Mac (~5 s per mood in a Debug build; made ahead while choosing in the Magic sheet and storyboards). The style's music always ends on a bar line (`fitMoodMusic()`, after every edit) with no fades, so the Short ends on the beat and loops back cleanly. Switching styles replaces it and removes the old file from Media. A missing file (another Mac, cleared folder) is remade and relinked without an undo step.
3. **Magic Short** (home tile, File ▸ New Magic Short… ⌥⌘N for new clips; File ▸ Magic Short… or "Magic…" in "Your Short" for the clips already there): a sheet with style cards, length (Keep it all / About 1 minute / About 30 seconds), language and switches for each part. It listens (on-device), measures the sound, makes the music, then in one undoable step: cuts filler words and repeats, cuts pauses (only in clips where someone talks), cuts clips nobody talks in to their middle 4 s, fits the length (ending after the last whole sentence that fits; quiet footage gives up the same share per clip), applies the style, shows captions (key words and emoji when the style uses them), adds a hook title from the first sentence (up to 7 words, else 5 and "…"; "Your hook here", selected for typing, when nobody talks), and ends 0.2 s after the last word. The sheet then lists what it did, with Play It.
4. **Storyboards** (home tile, File ▸ New Short from Storyboard… / Storyboard…): How-To, Review, Before and After, Top 3, Day in the Life, Story Time; each a shot list (Hook first, 2 s) with what to film and how long, and a suggested style. The chooser shows the list. The Short opens with "Shot List: …" above the left panel's tabs: each shot with its direction, planned length, Choose… / Use Selected (from Media) / drop a file; filled shots show a picture, the clip's length, Show / Replace… / Remove. Clips go in shot order whatever order they are filled in; talking shots keep the whole clip, others are cut to their length from the middle; shots like "Step 1", "#3", "Before" add a 2 s title over their clip. The first clip brings the style's music. The empty viewer says what the first shot is. "Done" closes the shot list (clips stay). A storyboard Short is kept in the library even before it has clips.

Tests: 323 model + 91 render + 3 transcription = 417, all pass.
Verified on screen: the two home tiles, the storyboard chooser, a Top 3 storyboard (empty viewer text, shot list row, filling "Number 3" through Choose… → clip, "#3" title in Bold, Upbeat music), the Short kept and reopened, its deleted music file remade and relinked, switching to Pop (spinner on the card while Playful was made, pink title box, Playful music, Vivid), Magic Short on three samples in Bold (4 pauses cut, captions, hook "Hey everyone", music, punch-ins) and a single ⌘Z putting it all back, Magic Short from the home tile in Vlog (hook "Hi there", typewriter dark box, Chill music, drift motion) in under 5 s once the music exists, Calm made in 6 s.
Not yet verified on screen: listening to the six moods by ear (they are synthesized and only measured: level, stereo, exact loop; the user should judge them), Magic Short on a long real recording with About 30 seconds, filler-word cutting on real speech, dropping a file on a shot, Use Selected, Cinematic/Explainer on several recordings (transitions on scene changes), exporting a styled Short.

#### Stage E: media and finishing (2026-11-10): done, committed (5e708e6)

Model in `EditorCore/Finishing.swift` (`FinishingTests`: 15 tests); `RenderEngine/FrameExport.swift` (`FinishingRenderTests`, 2); app in `App/EditorModel+Finishing.swift`, `App/PhotosLibrary.swift`, `App/Views/FinishingViews.swift`. Project files are now version 6 (`Project.markers`).
1. **Photos tab** in the left panel (Media, **Photos**, Captions, Script, Sounds; the tabs are small so five fit): asks for Photos access once ("Show My Photos"; when refused, a button to the Privacy settings), then a grid of the newest 600 Videos / Photos / All (remembered), with length and a Slo-mo mark. Click selects (⌘-click adds, ⇧-click a run), double-click adds to the end; buttons and right-click: Add to End, Over Clips (B-roll at the playhead), To Media. An item is copied once into `Application Support/Shorts Editor/From Photos/<id>/<original name>` (the edited version when edited in Photos, copied again if edited later), downloaded from iCloud when needed with a percentage on its tile, then imported like a file. Sandbox entitlement `personal-information.photos-library` and `NSPhotoLibraryUsageDescription` added in `project.yml`.
2. **Clip trimmer** (⌘\, Clip ▸ Show Clip Trimmer; Done or Escape closes; it follows the selection to another clip): a panel over the bottom of the timeline with stills along the whole file, the used part bright in a yellow frame, the rest dimmed, "Shows 0:02.7–0:04.5 of 0:06.0 · on the timeline 0:03.7". Drag an end to trim (as far as the file and the timeline allow), or drag the bright part to **slide** it (`Project.slipClip`: same length and place, another stretch of the file; motion and volume points move with the footage). While dragging, the viewer shows the frame at the dragged edge (the start while sliding). Main clips and B-roll; not pictures or freeze frames.
3. **Save Frame as Picture…** (File menu, ⇧⌘E): the playhead's frame as the viewer shows it (titles, captions, looks) at 1080 × 1920, as JPEG (quality 0.92), or PNG when the name ends in .png; Finder shows the file. The **export sheet** shows the file size (`ExportEstimate`: the exporter's 12 Mbit/s video + 320 kbit/s sound, "about 50 MB").
4. **Markers** (M, Playback ▸ Add Marker; where the pointer is skimming, else at the playhead): a purple flag with its name on the ruler and a faint line through the lanes. Click goes there, drag moves it (snapping), double-click or right-click ▸ Rename… opens a name field (Delete there too); ⌃; / ⌃' (Playback ▸ Previous/Next Marker) jump between them; Rename/Delete Marker at Playhead in the menu. Markers follow their clip like titles (`followClips`), are snap targets for every dragged edge, and are stops for ; and '. Named "Marker 1", "Marker 2"…
5. **Settings** (⌘,): picture length (0.5–10 s, default 3), picture placement (Automatic / Fill screen / Show all / Slow zoom: fills and slowly zooms in), transition length for new transitions (the key ⌥T already used), slow down slow-motion footage automatically. New clips read them through `NewClipSettings.current`, a task-local value `EditorModel.apply` sets around every edit (tests use the defaults or `withValue`).
6. Fix on the way: an item (title, B-roll, sound, marker) on a **freeze frame** jumped to another clip of the same file when the timeline changed, because a freeze frame's footage has no length. It now stays the same distance into the same freeze frame.

Tests: 300 model + 88 render + 3 transcription = 391, all pass.
Verified on screen: M twice (two flags, tip), double-click rename to "Hook ends", the clip trimmer (whole file, bright part), sliding it (viewer showed 0:02.7 while dragging; then 2.7–4.5 at the same length), which found the freeze-frame bug (fixed and unit tested), Save Frame as Picture to a PNG (1080 × 1920), the export sheet's size, the Settings window, picture length 5 s → a photo opened from Finder added 5.0 s, the Photos tab's access screen, five tabs fitting.
Not yet verified on screen: **the Photos library itself** (granting access is the user's decision: click "Show My Photos" in the Photos tab, then try Add to End on a video and on an iCloud-only item), trimming by dragging an end in the trimmer, marker dragging (~~⌃; ⌃'~~ done 2026-11-13 via the menu), Slow zoom and Show all placements, the transition length setting, the slow-motion switch with a real Slo-mo clip.

#### Stage B: look (2026-11-10): done, committed

Model in `EditorCore/Look.swift` and `EditorCore/Stabilization.swift` (`LookTests`: 31 tests); `RenderEngine/LookRenderer.swift`, `Stabilizer.swift` (with `ShakeCache`) and the compositor (`LookRenderTests`, 10); app in `App/EditorModel+Look.swift` and `App/Views/LookViews.swift`. Project files are now version 5 (`Clip.look`, `Clip.steadiness`, `Project.look`).
1. **How colour is drawn**: a clip's look (`ClipLook`: `ColorAdjustments` sliders, then a `FilterChoice`) is a pure function on colours in `EditorCore`, sampled into a 32³ lookup table (`CIColorCube`, cached per look) that the compositor applies to the clip's own picture before placing it (so the blurred background, transitions, freeze frames, thumbnails, posters and export all get it). Vignette and glow are drawn on top. Values are video values as stored (no colour management), like the rest of the compositor.
2. **Enhance** (⌥E, Clip menu, Look section, "Enhance All" for several clips): measures a small copy of the clip's frame (at the playhead, or its middle) (`FrameStats`) and sets the sliders (`ColorAdjustments.auto`): half of a colour cast taken out, middle brightness toward 0.45, more contrast for flat pictures, highlights/shadows brought in where clipped, a little colour where dull. A good picture is left nearly alone.
3. **Colour sliders** in a "Colour" disclosure: Light, Contrast, Brights, Darks, Colour, Warmth, Tint (−100…+100, stick to 0), shown live while dragged (`LivePreview.setLook`), saved when let go. **Pick White** / **Pick Skin**: the viewer waits for a click (crosshair, prompt with Cancel, Escape stops); the spot is read from the Short drawn without that clip's look, and warmth and tint are set so it becomes neutral or a natural skin colour (`ColorAdjustments.balanced`). A spot with nothing to balance (black, blown out, one pure colour) says so.
4. **Match Color of…** (menu of the other clips): gives the clip the reference clip's average colour, brightness, spread of light and dark and colourfulness as it looks now (`ColorAdjustments.matching`, refined over six measure-and-correct passes on the clip's pixels).
5. **Filters**: Vivid, Bright, Warm, Cool, Teal & Orange, Film, Faded, Vintage, Dreamy (glow), Moody, Black & White, Noir; vignette on Vintage, Moody, Noir, Film. A grid of tiles drawn from the clip's own frame (with its sliders), None first; Strength slider (live); "Use … on Every Clip"; Clip ▸ Filter for the selection. **Look of the whole Short** in "Your Short" (nothing selected): the same grid and strength, drawn over every clip and B-roll but under titles and captions (`ShortsInstruction.look`).
6. **Compare with Original** (⌥C, Clip menu, "Original" button in the Look sections): everything drawn without looks while on (`LivePreview.showsOriginal`), with an "Original" badge in the viewer.
7. **Stabilize** ("Steady shaky video" + Amount in the inspector, Clip ▸ Steady Shaky Video; main clips and B-roll, not pictures or freeze frames): `Stabilizer` reads every frame (at most 30 a second) at 320 px and measures how the picture moves with Vision's translational registration; the path is cached per file in `Caches/Shorts Editor/Steady` (`ShakeCache`), measured in the background after a rebuild like processed sounds (progress in the inspector). Each frame is moved by the difference between the path and a Gaussian-smoothed copy (0.15–1 s wide by Amount), with one zoom per clip just big enough to hide the edges (at most 125%; leftover shake is clamped so no edge shows).
8. Copy/Paste Settings ▸ **Look** and Reset include colour, filter and Stabilize. Badges on clips: filter, colour changed, steadied. A one-time tip after the first filter or Enhance.
9. Fix on the way: `redrawCurrentFrame` (live previews while dragging) now alternates its seek by a millisecond, because a paused player sometimes kept the old frame for a seek to the same time. This could also have affected live placement drags.

Tests: 285 model + 86 render + 3 transcription = 374, all pass.
Verified on screen: whole-Short filter grid with real previews, Black & White over the whole Short (kept after quit + relaunch), Compare with Original (badge, original colours), Enhance on a clip (sliders set, badge, Reset enabled, tip), clip filter grid, Teal & Orange then Black & White, Strength slider live while dragging, Light slider live and saved, Pick White (prompt + Cancel, a pure yellow spot refused with the message, the pink-white checker gave Warmth +7 / Tint −100), Stabilize on (file measured in a few seconds, cache file written, badge).
Not yet verified on screen: Match Color (SwiftUI pop-up menus don't take synthetic keys; maths unit tested, uses the same frame reading as Enhance), Pick Skin on a real face, Stabilize on real shaky footage by eye (render-tested with a shaking fixture: content held still), the Clip ▸ Filter menu on a multiple selection, "Use on Every Clip", Paste Settings ▸ Look, an export with looks (export goes through the same compositor).

#### Stage C: transitions and time (2026-11-10): done, committed (a9b98a9)

Model in `EditorCore/Transitions.swift` and `EditorCore/TimeEffects.swift` (`TransitionsAndTimeTests`, 28 tests); `RenderEngine/TransitionMixer.swift`, `FrameStills.swift`, `Reverser.swift` and the builder/compositor (`TransitionsAndTimeRenderTests`, 14); app in `App/EditorModel+Time.swift` and `App/Views/TimeViews.swift`. Project files are now version 4.
1. **Transitions** between main clips: Dissolve, Through Black, Flash (through white), Slide, Slide Up, Zoom, Whip, Wipe. Kept on the clip before the cut (`Clip.transitionOut`, a `ClipTransition`: SwiftUI already has a `Transition`), so a split keeps it at the cut. **The Short keeps its length**: the transition plays over the half before the cut and the half after (`Timeline.transitionSpans`); it takes at most half of each neighbouring clip, so a short clip makes it shorter. In its first half the next clip shows early, in its second the old clip runs on: more of their files where there is more (on a second video track), else held on their first/last picture. Default 0.5 s (14 frames, always an even number), 0.2–2 s.
   - Add: toolbar **Transition** button (adds on the cut nearest the playhead and opens the picker), **⌥T** (Clip ▸ Transition ▸ Add … at Nearest Cut, the last kind used), the clip inspector's **Into the next clip** grid, or the clip's right-click menu. With one clip selected, the nearer of its two cuts is used.
   - A white square on the cut marks it; click it for the picker (kinds, None, Length, Play It, Use on Every Cut, Remove All Transitions). Choosing a kind plays it once. Skimming over the cut shows it too.
2. **Freeze frame** (⌥F, Clip menu, clip inspector, right-click): the clip is cut at the playhead and a 3 s silent clip of that one picture goes in between (`Clip.isFrozen`), with the same framing; motion stops at that moment. Any length (drag its edges, or 1/2/3/5 s in the inspector). At the very end it holds the last picture. Read with `FrameStills` the way the player reads frames, so the held picture looks exactly like the moving one.
3. **Instant Replay** (Clip menu, clip and range inspectors, right-click): the range, the selected clips or the clip under the playhead plays once more straight after itself at half speed.
4. **Play backwards** (Speed section toggle, Clip menu, right-click; main clips and B-roll): `Reverser` writes a backwards copy of the file (picture and sound; whole files up to 1 minute, else the clip's part ± 3 s) into `Application Support/Shorts Editor/Backwards`, with progress on the clip; the copy is an ordinary media file marked `MediaAsset.reversedFrom`, and the clip points at it (`Project.flipDirection`), so trim, split, speed and motion just work. Turning back is instant.
5. **Speed changes gradually** (`Clip.smoothSpeed`, on by default; "Change speed gradually" in the Speed section): where a clip carries on from the same recording at another speed (e.g. speed set on a range), the picture goes through up to 5 steps of speed on each side of the cut over half a second (`Timeline.speedSegments`). Both clips together still show exactly the same footage in the same time, so nothing else moves.
6. **Slow-motion footage**: `MediaProbe` reads the frame rate (`MediaAsset.frameRate`); files at 100 fps or more start at ¼ speed when added (`MediaAsset.defaultSpeed`), and the Speed section says how far slow motion stays smooth for 60 fps and up.
7. **See-through B-roll**: `Placement.opacity` ("Solid" slider, 0–100%; it is part of the placement, so keyframes animate it) and picture fades in/out up to 2 s (`Clip.pictureFadeIn/Out`), in a "See-through and fades" section for clips over the others. Copy/Paste Settings ▸ Picture and Reset include them.

Tests: 254 model + 76 render + 3 transcription = 333, all pass.
Verified on screen: toolbar Transition → picker pop-up, choosing Slide (plays it; the frame on the cut shows both clips), the marker staying on its cut through later edits, ⌥F at 0:02 (2.0 / 3.0 freeze / 4.0, "Freeze frame" on the clip), Instant Replay of the last clip (8.0 s at 0.5×), Play Backwards on the horizontal clip (copy made in a few seconds, "(backwards)" file in Media, badge on the clip), B-roll at 45% solid with a 0.8 s fade in (blend in the viewer, badge on the block), speed 0.5× on half of a split clip → "Change speed gradually" on, playing 14 s straight through freeze, speed change, transition and backwards clip, quit + relaunch keeps everything, ⌥F and ⌥T from the keyboard.
Not yet verified on screen: the other transition kinds by eye (render-tested), the Length slider, ~~Use on Every Cut~~ (done 2026-11-13) / Remove All, the right-click menus, the freeze length buttons, the Fade out slider, opacity keyframes, Play Forwards again, a real 120/240 fps clip, the backwards sound by ear, an export of such a Short from the app (transitions in an export are render-tested).

#### Stage D: sound like iMovie (2026-11-09): done, committed (99a303b)

Model in `EditorCore/SoundShaping.swift` (`SoundShapingTests`, 14 tests); `RenderEngine/SoundProcessor.swift` and the volume ramps in `CompositionBuilder` (`SoundShapingRenderTests`, 6); app in `App/EditorModel+Sound.swift`, `App/Views/VolumeLineEditor.swift`, `App/Views/SoundShapingViews.swift`.
1. **Volume line** on every main clip and every sound on the sound row (yellow, over the waveform; 100% is halfway up). Drag it up or down: 1% per point, in 5% steps, with a "Volume 80%" label. **⌥-click** adds a point (`Clip.volumeKeys`, in source time, so points survive split/trim; a point's level multiplies the clip's volume). The first point also pins the line at the clip's start and end, so dragging a point makes a dip or bump. ⌥-click a point to remove it; Remove Points in the inspector and the clip's right-click menu; Sound ▸ Add Volume Point at Playhead.
2. **Fades** (`Clip.fadeIn/fadeOut`, up to 5 s): white handles at the top corners of the selected clip's waveform (13 pt in from the edges, clear of the trim grips), or the Fades sliders in the inspector. Split, Remove Pauses and ranges keep the fade in on the first piece and the fade out on the last. A range's volume still fades over 0.2 s where it continues the same recording (`AudioMix.storylineEnvelope`).
3. **Too loud**: where the file's loudness × the clip's volume line goes over −6 dBFS (RMS per frame), the waveform bars are red and full height, the clip shows a warning triangle, and the inspector says how many seconds may crackle.
4. **Detach Sound** (⌥⌘B, Sound menu, inspector, clip right-click): the clip's sound becomes a "Sound of …" item on the sound row (`SoundClip.detachedFrom`) with its volume, fades, points and effect; the clip shows "Sound detached" and plays silent (`Clip.soundDetached`). Trim or move the item for **J/L cuts** (sound starting before the picture or carrying on after). Its sound still lowers the music. "Bring Sound Back" removes the item and unmutes the clip.
5. **Voice effects** (Robot, Chipmunk, Deep, Telephone, Radio, Echo, Megaphone, Underwater) and **Tone** presets (Clearer voice, Fuller music, Less bass), in the inspector and Sound ▸ Voice Effect. Made offline like voice clean-up: `SoundProcessor` renders a processed copy (AVAudioEngine: time-pitch, EQ, delay, reverb, plus ring modulation and overdrive by hand) into Caches, keyed by file + recipe, from the cleaned-up copy if the clip uses one. The change is applied once the copy is made (progress in the inspector). Missing copies (another Mac, cleared cache, voice clean-up switched later) are remade after each rebuild (`prepareMissingProcessedSounds`).
6. **Sound effects library**: 34 synthesized effects in six groups (Whooshes, Hits, Risers, Taps and alerts, Cartoon, Ambience), grouped in the Sounds panel and Sound ▸ Add Sound Effect. Ambience sounds are 12 s and quieter.
7. Copy/Paste Settings ▸ Sound and Reset include fades, points, effect and tone.

Tests: 226 model + 62 render + 3 transcription = 291, all pass. `Tools/uitest/ui.sh optclick X Y` added (⌥-click; `keydrag 58` didn't reliably hold ⌥).
Verified on screen: dragging the volume line (label, 150%, the warning disappearing below the limit, red bars at 200%), the fade-in handle (1.1 s, the clip's length unchanged), ⌥-click a point and dragging it into a dip, the inspector's sound section, Robot (copy made in Caches, icon on the clip), ⌥⌘B detach (sound row item with fade, points and effect; "Sound detached" on the clip; survives reopening), grouped Sounds panel, Rain added from the menu.
Not yet verified on screen: the effects and tone **by ear** (render-tested for length, level and bass removal only), trimming a detached sound beyond the picture (J/L cut, unit tested), the Tone picker, volume lines on B-roll (inspector fades only; no line drawn on B-roll blocks), fade-out handle, Bring Sound Back.

#### Stage A: iMovie's grammar (2026-11-09): done, committed (d46eb5e)

Model in `EditorCore/Grammar.swift` (`GrammarTests`, 28 tests), app in `App/EditorModel+Grammar.swift`; the volume fade is in `CompositionBuilder`.
1. **Skimming**: hovering over the timeline shows that moment in the viewer under a white line; the playhead stays put (seeks are "chased", so it stays smooth). Space while skimming plays from the pointer. Hovering over a file in Media shows its frames in the viewer (`MediaProbe.frame`), with a mark on the file's bar. View ▸ Skimming turns it off; View ▸ Audio Skimming (⇧S) plays a tenth of a second of sound at each stop (rough: it briefly runs the player).
2. **Live numbers while dragging**: a label under the ruler: "Length 0:05.0 −0:01.0" at a trimmed edge (clips, B-roll, titles, sounds), "Starts at …" when moving an item, "Goes at …" when reordering, "Range …". While a main clip's edge is dragged, the viewer shows the frame at that edge.
3. **Ranges**: hold **R** and drag across clips (or empty space in the clip row), or press **X** for the clip under the pointer/playhead. Yellow frame with its length; the inspector becomes **Range**: Delete This Part (⌫), Keep Only This Part (Clip ▸ Trim to Range, ⌥/), Play It (/), speed of the part, volume of the part (sound fades over 0.2 s at its edges where it continues the same recording: `Clip.continues`), Mute This Part. Escape clears. Also in the clip right-click menu. In **Media**, drag across the bar under a file to pick a part (yellow frame); E, W and drops use that part.
4. **Items follow their clip**: titles, B-roll and sounds are pinned to the main clip under their start (thin line from the item to the clip, yellow when selected). `Project.followClips(from:)` runs inside `EditorModel.apply` after every edit: each item keeps the same moment of the same recording (move, trim, speed, delete earlier clips, Remove Pauses, insert, split). Items the edit itself moved and items whose clip was deleted keep their time. Inspector switch "Move with the clip under it" (`followsClip`, saved; older files read as on).
5. **Drop on a clip**: files dragged over the clip row show a "Put in here" bar near a cut (drop inserts there) or a dashed frame around a clip ("Drop for options"); dropping on a clip opens a menu: Replace, Replace from Start, Replace from End, Insert, Over the Clip (B-roll), Split Screen, Picture in Picture. Songs and Short files dropped there do what they did before. One undo step with the import.
6. **Settings**: Edit ▸ Copy Settings (⌥⌘C), Paste Settings ▸ All (⌥⌘V) / Picture / Motion / Speed / Sound / Title Design, onto every selected clip (motion lands at the same offset from the clip's start). Also in clip and title right-click menus and a Settings row in the clip and B-roll inspectors. **Reset All** (inspector, Clip ▸ Reset All Settings) and Reset per section (Picture now resets framing and background too; Speed got a Reset; Sound had one).
7. **E / W from Media**: with a file selected in Media, **E** adds it (or the chosen part) to the end, **W** puts it in at the playhead (cutting the clip there; playhead goes after it). Without a Media selection W still trims the end. A **+** button appears on hover. Files used in the Short say **Used** and their bar marks the used parts in orange (`Project.usedParts`).
8. **Playback**: **Loop** (⌘L, button in the transport bar, remembered), **Play Selection** (/: the range or the selected item, looping when Loop is on), **Play from Start** (\), **Previous/Next Edit** (; and ': cuts and item edges, `Project.editPoints`), **Play Full Screen** (⇧⌘F, button in the transport bar): the window goes full screen and shows the Short in a phone with a sketch of YouTube's buttons (like column, channel, description, progress line); Space plays/pauses, Escape or Done leaves. Punctuation keys are matched by character, so they work on Italian and other layouts.
9. **Teach in place**: one-time tips at the bottom of the timeline (skimming, R ranges, E/W in Media, items follow their clip, drop on a clip), kept in UserDefaults `shownTips` (delete it to see them again); "Titles go here" hint in the empty titles lane.

Tests: 212 model + 56 render + 3 transcription = 271, all pass. `Tools/uitest/ui.sh` gained `move` (hover), `hold`/`release` (screenshot a drag under way), `keydrag 15 …` (drag with R held) and `rawkey` (a key press that works while a pop-up menu is open).
Verified on screen: skimming (viewer frame, white line, playhead unmoved), Space from the skimmer, R-drag range + 2× on it (clip split into 4.8 / 1.7 at 2× / 3.5), title following when the first clip was deleted (0:12.1 → 0:07.3, pin line), live length label at a trimmed edge with the edge frame in the viewer, drop from Media on a clip → menu → Insert, W at 0:03.2 and E, a part chosen on the Media bar added with E (+1.5 s), Punch In → Copy Settings → Paste onto the next clip, Reset All, Next Edit, Loop + / (still looping inside the clip after 13 s), full screen in and out, X + ⌫ + undo, Media hover skimming, tips.
Not yet verified on screen: audio skimming by ear, Replace / Replace from Start/End, Split Screen and Picture in Picture from the drop menu, the "Put in here" bar (drop on a cut), dropping files from Finder on a clip, Paste Motion, the follow switch turned off, Remove Pauses carrying a title (unit tested), the volume fade by ear (render-tested), ; and \ on screen.

Earlier: the P0 list from the research is complete. On 2026-11-09 CapCut was analysed (`research/capcut/capcut-bundle-analysis.md`) and creator tool usage researched (`research/shorts-creator-tools-research.md`, with a gap table in §5), then distilled into the build list `research/feature-roadmap.md` (12 features, stages 8–16).

#### Delete media from the media panel (2026-11-09): done
Select a file in the Media panel and press ⌫, or right-click ▸ Delete. It also removes the file's clips, B-roll, sounds, music and captions; one undo restores everything (`Project.removeAsset`, `EditorModel.removeAssets`). Checked on screen (key, right-click, undo). Not checked: deleting several files at once.

#### Home window with every Short (2026-11-09): done, committed (44c6838)

Like iMovie's Projects browser. The app opens on **Shorts**, a grid of every Short (9:16 poster = a frame 1 s in, rendered by `ProjectPoster` through the compositor; length badge; name; last change), grouped Today / Yesterday / Previous 7 Days / month, newest first, with a **New Short** tile, a + button and **Search Shorts**. Click a Short to edit it. "…" button or right-click: Edit, Rename (inline, also by double-clicking the name), Duplicate ("… copy"), Delete… (asks; moves the file to the Trash, media untouched). Dropping videos on the home window starts a new Short with them.
- Editor toolbar: **‹ All Shorts** (⇧⌘0, File ▸ All Shorts) saves and goes back; next to it the Short's name, click to rename (Return keeps, Escape cancels). New Shorts are "My Short", "My Short 2"…; a Short left with no media isn't kept.
- Every Short lives in the library: `Application Support/Shorts Editor/Shorts/<UUID>.shortsproject` (+ `<UUID>.jpg` poster, remade when older than the file). `ProjectFile` gained optional `name` and `created` (still version 3; old files read fine). Autosave a second after each change, as before.
- File menu: New Short ⌘N, Open… ⌘O (a `.shortsproject` file from anywhere is **copied into the library** and opened; same when opened from Finder), All Shorts ⇧⌘0, Save ⌘S (saves now), **Save a Copy…** ⇧⌘S (writes a file anywhere, e.g. a backup). Open Recent, Save As… and the "Do you want to save" prompt are gone.
- First launch after the update moves the old unnamed Short (`Untitled.shortsproject`) and the projects in Open Recent into the library (once; `MovedIntoLibrary` default). On this Mac that gave "Untitled", which has 8 media files but no clips on its timeline. The move reads and rewrites the same data, so it shouldn't drop clips, but the original file was removed after the move and can't be checked.
- Tests: `ShortsLibraryTests` (names, copies, tidying typed names, search, date sections, name/date saved) and `ProjectPosterTests`. 182 model + 55 render + 3 transcription, all pass.
- Verified on screen: launch on home, New Short tile, videos opened from Finder go into it, rename in the toolbar, split then All Shorts (home shows the new name and time, poster), empty New Short (⌘N then back) not kept, Duplicate from the "…" menu, rename by double-click, search, Delete… with the confirmation, a Short opened from Finder on the home window, ⌘Q in the editor then relaunch (Short kept with poster).
- Not yet verified on screen: Open… with a `.shortsproject` from elsewhere, Save a Copy…, dropping videos on the home window, a library with Shorts from earlier months, many Shorts (no lazy poster loading limit beyond one at a time).

#### Batch "features 6–12" (2026-11-09): done, committed (ca0fc32)

Features 1–5 are committed (`b764acb`). The user then asked for 6–12 in one go; a usage limit interrupted it once, then it was finished. All seven are built, tested and checked on screen. **Not committed yet** (the user commits each batch).

| # | Feature | Model + tests | Rendering + tests | UI | On screen |
|---|---|---|---|---|---|
| 6 | Speed | ✅ | ✅ | ✅ | ✅ |
| 7 | Text design | ✅ | ✅ | ✅ | ✅ |
| 8 | Captions that pop | ✅ | ✅ | ✅ | ✅ |
| 9 | Edit by text | ✅ | — | ✅ | ✅ |
| 10 | Sound layer | ✅ | ✅ | ✅ | ✅ |
| 11 | Auto reframe | ✅ | ✅ | ✅ | ✅ |
| 12 | Layouts | ✅ | ✅ | ✅ | ✅ |

Tests: 175 model + 54 render + 3 transcription = 232, all pass (`make test`).

What 6–12 added:
- **Speed** (Clip ▸ Speed, inspector Speed section with 0.5/1/1.25/1.5/2× and a slider 0.25–4×; also for B-roll and several selected clips): `Clip.speed`, `duration` stays the timeline length and the source covers `duration × speed`; voices keep their pitch (spectral pitch algorithm in the player, export and loudness meter). Captions, pauses, keyframes, trimming and splitting all follow the speed. Clips show "2×".
- **Text design** (title inspector Design section): font (installed families, plus Add Fonts… which copies font files into the app's folder and registers them for the app at each launch), Bold, all capitals, size 40–220, colours for letters / outline / box (a palette of 11 named colours plus None), a box per line, shadow, Reset to the style. Titles can be dragged anywhere in the viewer (sticks to the centre across; "Centre Across" button). New entrances: Type (typewriter), Slide Up, Zoom. **My Styles**: Save Style… keeps the look and entrance for every Short (UserDefaults), apply or delete from the menu. Choosing a style replaces the look but keeps the font.
- **Captions that pop** (Captions panel ▸ Design, key words & emoji, which scrolls inside the settings area): font, size 60–160%, letters and accent colours ("None" = the style's), Pick Key Words (numbers, names, long words, about one in seven; heuristic, 4 languages), Suggest Emoji (a dictionary of ~45 concepts in EN/IT/DE/FR, at most one per caption, drawn above it), show/hide toggles. The spoken word is a little bigger in Bold/Highlight. Captions can be dragged up/down in the viewer (kept clear of YouTube's areas).
- **Script panel** (new sidebar tab): the transcript as words, one paragraph per clip; click goes there, ⇧-click selects a range, ⌘-click toggles; ⌫ or Cut removes the words and the pause after each from the video (as a `SilencePlan`, like Remove Pauses); Highlight marks key words; an emoji menu for a single word; Remove N Filler Words cuts "um/eh/äh/euh…" and words said twice (dotted underline). Needs captions to exist.
- **Sounds** (new sidebar tab, sounds row under the captions, Sound menu): 7 built-in effects (Whoosh, Swipe, Pop, Click, Ding, Riser, Boom) synthesized by the app the first time (`SoundEffect`, no licensing), listen/add at playhead; sound files from Media (right-click ▸ Add as Sound Effect) or dropped on the sounds row. Drag, trim, split, delete like B-roll; overlapping ones stack. **Record Voice-Over** (⌥⌘R or the panel): microphone permission, 3-2-1 countdown, the Short plays silently from the playhead, stop with Space/Escape/the button or at the end; becomes a voice-over sound (pink, mic icon), and the music is lowered under voice-overs. Recordings go to Application Support/Shorts Editor/Voice-overs.
- **Clean up voice** (clip/B-roll/voice-over inspector toggle, Sound ▸ Clean Up Voice): Apple's voice isolation (AUSoundIsolation) renders a lossless cleaned copy of the file once (Caches/Shorts Editor/Clean Voice, keyed by path+size+date), used in playback and export. Progress shown in the inspector.
- **Follow the Subject** (Picture section on horizontal clips, Clip menu): Vision faces (biggest) or attention saliency, every 0.25 s, smoothed over ±0.8 s, keyframes every 0.5 s with redundant ones dropped; sets Fill screen. A still subject gives one fixed crop.
- **Layouts** (B-roll inspector Layout): Over / Top Half / Bottom Half (split screen: each clip fills its half, `Project.regions(at:)`), and Top Left/Top Right/Bottom Left/Bottom Right picture-in-picture placed clear of YouTube's covered areas. Viewer handles work inside the halves.

Verified on screen (2026-11-09, test Short): Whoosh added from the Sounds tab at the playhead (sounds row with waveform, inspector); 2× speed from the Clip menu (3.5 → 1.8 s, badge); Top Half split screen; Top Right corner; title added, letters made yellow, dragged left/down, Reset appears; captions made from the Script tab; caption settings scroll (fixed a layout bug where they pushed the window); cutting "Hey everyone," from the Script (talking clip 11.8 → 11.0 s, captions follow); Pick Key Words + Suggest Emoji (bold/underlined key words and 👀 in the Script); Follow the Subject on the horizontal clip; Clean Up Voice (cleaned in seconds, badge on clip); voice-over: countdown, recording, auto-stop at the end, voice-over on the sounds row; relaunch keeps everything (file version 3).
Not yet verified on screen (6–12): the font menu and Add Fonts… (NSMenu pop-ups block `ui.sh`; press Escape after), My Styles, Type/Slide Up/Zoom entrances watched during playback, dragging captions in the viewer, key-word colour on a caption that isn't being spoken (render test checks it), emoji above a caption in the viewer (render test), Remove Filler Words on real speech (the synthetic voices have none), split screen in an export, a voice-over with real speech and ducking heard.

#### Batch "features 1–5" (2026-11-09): done and committed

The user asked for the first five of the twelve roadmap features in one go, then to **stop and ask** before going on (next would be 6 speed, 7 text design, 8 captions that pop, 9 edit by text, 10 sound layer, 11 auto reframe, 12 layouts). All five are built, tested and checked on screen; **not committed yet** (the user commits each stage).

| # | Feature | Model + tests | Rendering + tests | UI | On screen |
|---|---|---|---|---|---|
| 1 | Hands-on timeline: drag to reorder, drag edges to trim, snapping, Q/W, filmstrip + waveform | ✅ | ✅ | ✅ | ✅ |
| 2 | Second video track (B-roll / picture-in-picture) | ✅ | ✅ | ✅ | ✅ |
| 3 | Pictures as clips | ✅ | ✅ | ✅ | ✅ |
| 4 | Framing in the viewer: move/resize/turn, blurred background, punch-in, punch-in on alternate cuts | ✅ | ✅ | ✅ | ✅ |
| 5 | Zoom and move over time: keyframes + one-click motions | ✅ | ✅ | ✅ | ✅ |

Design: every clip (main or B-roll) has a `Placement` (offset, scale, rotation) on top of its framing, plus optional keyframes stored in the source file's own time, so motion follows splits, trims and Remove Pauses like captions do. B-roll is `Project.overlays` (timed on the timeline like titles). The compositor draws layers: main clip (over a blurred copy of itself or black) → overlays → titles → captions. Project files are now version 2 (version 1 files still open; old clips keep black backgrounds).

What works today:
- **Dark look** like Final Cut Pro / iMovie: the app always runs in Dark Mode (`AppDelegate`), with flat greys from `App/Views/Theme.swift` (near-black viewer, dark timeline, mid-grey panels, lighter header strips). Not yet seen on screen: Captions panel with captions, Export sheet, Remove Pauses panel.
- Import videos, **pictures** (JPEG, PNG, HEIC, AVIF, WebP… anything ImageIO reads) and sound files (music) by drag-and-drop (Media list, viewer, timeline), with **Import…** / **Choose Videos…**, or from Finder (Open With / Dock icon). Files go onto the timeline in order, and the same file is never imported twice.
- **Pictures** are clips of 3 s (any length up to an hour by trimming), shown "Picture" in Media. Decoded once at up to 2600 px, the right way up (`StillImages`). Horizontal pictures default to Show all with the blurred background.
- **Hands-on timeline** (stage 8 of the roadmap):
  - Drag a clip to move it in the storyline (a yellow bar shows where it lands). Drag either edge to trim it; the clips after it close up on release. Q / W trim the clip under the playhead to the playhead (start / end); on selected B-roll under the playhead they trim that instead. Also in Clip menu and the clip's right-click menu.
  - **Snapping** (S, View ▸ Snapping, button in the timeline header; remembered): dragged edges of clips, titles and B-roll stick within 8 points to cuts, other items' edges, the start/end and the playhead; a yellow line shows where.
  - Clips show a **filmstrip** (a still per second, up to 120 per file) and a **waveform** (from the per-frame levels already measured for Remove Pauses), plus icons for zoom and motion, and keyframe diamonds.
  - Titles that overlap get their own rows now (`LanePacking`), and titles snap when moved or lengthened.
- **B-roll / picture-in-picture** (`Project.overlays`): videos or pictures over the main clips, on rows above them (overlapping ones on separate rows, each its own composition track). Add with the toolbar **B-roll** button or Clip ▸ Add Over Clips at Playhead… (both start at the playhead), Media right-click ▸ Add Over Clips at Playhead, or by dropping files on the B-roll row (at the drop time). Starts full screen, 4 s (pictures 3 s), **without its own sound** (switch "Play its own sound" in its inspector). Drag to move, drag edges to trim, B splits it when selected, ⌫ deletes. Its inspector has Picture, Motion, Sound. Not tied to the clips under it: it stays at its time when they change.
- **Placing the picture** (selected clip or B-roll, when it is under the playhead):
  - In the viewer: a yellow box with corner squares and a round knob. Drag inside to move (sticks to the middle, with yellow guides), drag a corner or pinch to resize, drag the knob to turn (sticks to straight angles). Clicking the video selects the picture under the pointer (B-roll first). The frame updates live while dragging (`LivePreview`, no rebuild), then becomes one undoable edit.
  - Inspector **Picture** section: Fill screen / Show all, **Around it: Blurred / Black** (main clips; new clips default to Blurred), Size 25–300%, Angle, **Punch In** (120%, toggles) and Reset.
  - **Punch In on Every Other Cut** (Clip menu; multiple-selection inspector): every other clip of the same recording is zoomed 120%, so jump cuts look like a camera change. Applies to the selected clips (2+) or all; clips that move are left alone.
- **Motion** (inspector Motion section, Clip ▸ Motion): one click for Slow Zoom In / Slow Zoom Out (to 115%), Glide Left / Right, Zoom In at Playhead (to 130% in 8 frames, then stays). **Add Keyframe** remembers the picture at the playhead; once a clip moves, any change at another time (viewer or sliders) adds a keyframe there. Keyframes list (go to, delete), Remove Motion. Easing: smooth by default, linear for slow zooms/glides.
- 9:16 viewer (1080×1920, 30 fps) with a toggle for the dimmed areas YouTube's interface covers (`SafeZone`).
- **Playhead follows any click** on the timeline (2026-11-09): a plain click anywhere (ruler, empty space in any lane, clips, B-roll, titles, sounds, music) moves the playhead there; ⌘/⇧-clicks only change the selection; dragging empty space still draws the selection rectangle; clicking a caption line still jumps to that caption. The B-roll and sound lanes' drop targets used to swallow clicks. Checked on screen at 8 spots.
- Magnetic timeline: click a clip to select it and move the playhead there, drag the ruler to scrub, split (**B**), delete with the gap closing (**⌫**), move earlier/later (right-click), zoom.
- **Selecting several items** on the timeline (`TimelineSelection` in EditorCore): ⌘-click adds/removes, ⇧-click adds the clips in between, drag across empty space draws a selection rectangle (⌘/⇧ adds), click empty space or ⇧⌘A deselects, ⌘A selects all (outside text fields, in `EditorKeys`). Delete removes them all in one undo step; the inspector shows "N Selected" with framing and mute for all selected clips. Not yet seen on screen: music in a group, the right-click "Delete N Selected Items", the group framing/mute buttons, Deselect All. Dragging a title moves only that title; the rectangle doesn't auto-scroll.
- Per-clip framing: **Fill screen** / **Show all**. Vertical footage defaults to fill, horizontal to show all.
- Playback: Space, J/K/L, ←/→ frame step, Home/End. Undo/redo for every edit (⌘Z).
- Length against the 3:00 Shorts limit (inspector + red marker on the timeline).
- **Auto-captions** (Captions tab in the left panel, toolbar button, Captions menu):
  - On-device transcription with word timings (`SpeechAnalyzer`), English/Italian/German/French. Downloads the language model the first time, with progress and Cancel.
  - Transcripts are stored per source file, so captions follow split/delete/move automatically. "Update Captions" appears when clips have no captions in the chosen language yet.
  - 5 styles: Bold (current word yellow), Highlight (box behind the current word), One Word, Subtitles (dark box), Simple (shadow). The punchy styles pop in and stay on one line (shrinking a little if needed). Position: Top / Middle / Bottom, always clear of YouTube's overlay areas.
  - Editable list of caption lines (click the words, Return to save). A captions lane under the clips on the timeline; click a caption to jump there.
  - Drawn by a custom video compositor (`ShortsCompositor`), the same path for preview and export.
- **Export** (toolbar button, File ▸ Export Short… ⌘E): a sheet runs checks first, then a save panel, progress with Stop (removes the partial file), and "Show in Finder".
  - One preset: MP4, H.264 High 1080×1920 30 fps ~12 Mbps, key frame at least every 0.5 s, BT.709, AAC-LC 48 kHz stereo 320 kbps (Apple's AAC maximum; YouTube suggests 384), fast start. Verified with `ffprobe`.
  - Checks (warn, never block): over 3:00, silent first second (measured from the audio), no sound, no captions, captions hidden.
  - Written with `AVAssetReader` + `AVAssetWriter` from the same compositor as the preview, so captions are in the file.
- **Remove Pauses** (toolbar button, Clip ▸ Remove Pauses…): measures each file's loudness per frame, suggests what counts as quiet from the sound itself, and marks the parts to cut in red on the timeline. Two sliders ("What counts as a pause", "Room around words"), a summary ("Cuts 0:05.2 in 4 places, new length…"), "Play Without Pauses" (playback skips the cuts), then one undoable edit. Quiet at the very start/end of a clip is cut completely. Captions follow the cuts.
- **Titles** (toolbar **Title**, Text ▸ Add Title ⌘T): text over the video, e.g. the hook.
  - Added at the playhead for 3 s (starts earlier near the end), selected, with its text ready to type. Return saves.
  - 5 styles: Bold (white, black outline), Label (black on white line boxes), Marker (black on yellow), Dark Box, Simple (shadow). Appears with Pop (grows in with a little bounce), Fade (in and out), or None. Long text wraps by itself.
  - Position: Top / Middle / Bottom, or drag it up and down in the viewer (click selects, double-click edits the words). It may go anywhere on the canvas; the inspector and the export checks warn when part of it is where YouTube covers the video.
  - A titles lane above the clips: click to select, drag to move, drag the right edge to change the length; right-click for Start at Playhead / Delete. ⌫ deletes the selected title.
  - Titles belong to the timeline, not to a file: they stay at their time when clips change. Past the end of the Short they are cut or not shown (dimmed in the lane, with an export tip).
  - Drawn by `ShortsCompositor` under the captions (`TitleRenderer`), so they're in the export.
- The old Captions menu is now **Text** (Add Title + the caption items).
- **Sound** (Sound menu, toolbar **Music**, the clip inspector):
  - Clip volume 0–200% with a mute switch (inspector), shown on the clip ("160%", or a crossed-out speaker). Kept through split and Remove Pauses.
  - **Music**: one song per Short. Add it with the toolbar button, Sound ▸ Add Music…, "Add Music…" in the empty music lane, by dropping a sound file on the timeline/viewer, or by opening one from Finder. Sound files show in Media as Music (double-click uses it). A video's sound can also be used as music (right-click in Media).
  - The music starts with the Short and stops with it (or when the song ends: the inspector says so). Settings: volume (default 50%), "Start the song at" (skip an intro), fade in (1 s) / fade out (2 s).
  - **Lower while people talk** (on by default): the music drops to 20% of its volume (about −14 dB) wherever the clips have speech, found from the per-frame loudness of the files (gaps under 0.5 s are bridged; muted clips don't count). It goes down 0.25 s before speech and comes back up over 0.6 s. The music lane draws the volume line, so the dips are visible.
  - **Even out the loudness** (Export sheet, on by default): the mixed sound is measured with an EBU R128 / BS.1770 meter and brought to −14 LUFS, keeping peaks at −1 dBFS or lower and boosting by 20 dB at most. Checked with ffmpeg's `ebur128` on an export: −14.0 LUFS, peak −1.1 dBFS.
  - Export check: **music on a Short over 1:00** (warning: Content ID claims block those Shorts).
- **Saving** (superseded by the home window above; kept for history): every change is saved about a second later, so quitting never loses work.
  - An unnamed Short ("Untitled Short", subtitle "Kept on this Mac · ⌘S to name it") lives in the app's container (`Application Support/Shorts Editor/Untitled.shortsproject`) and comes back at the next launch.
  - ⌘S names it the first time (save panel); after that it saves in place. Save As… ⌘⇧S switches to a new file. The window shows the name and the file's proxy icon.
  - New Short ⌘N, Open… ⌘O, Open Recent (8, with Clear Menu). Leaving an unnamed Short with something in it asks Save… / Don't Save / Cancel. The last open Short reopens at launch. `.shortsproject` files open from Finder; dropping one on the window opens it.
  - Format: JSON (`ProjectFile`, version 1; a newer version is refused with a clear message). Each media file is saved with a security-scoped (app-scope) bookmark, so the sandboxed app can open it again after a restart, and follows files moved or renamed on the same disk.
  - **Missing media**: clips whose file can't be found play black and silent for their full length (a black placeholder video is stretched over them); missing music is left out. An orange bar over the viewer, "Can't be found" in Media, and an export warning. **Find Missing Files…** (bar, File menu, Media right-click) takes the file or its folder; files with the same names are checked for kind and length (±0.5 s) before being used. Undoable.
- 186 automated tests (`make test`, about a minute; 41 added for features 1–5 in `EditingTests.swift`, `LayerTests.swift` and an export test with a picture and B-roll with sound): timeline, caption, pause and export-check logic; framing math; rendering checked pixel by pixel (orientation, every caption style); export checked for codec, size, AAC and fast start; per-frame sound levels; and a real transcription of speech made with `say`.

Verified on screen: import, Finder open (launch and while running), select, framing switch, split, delete, undo (fixed 2026-11-08, see below), Space play/pause, ruler scrub, closing the window quits. Captions: make, style and position switches, editing a line, jumping from the timeline lane, split/delete with captions following, undo of all of these. Export: checks sheet, save panel, progress, finished state, output checked with ffprobe. Remove Pauses: detection on a sample with known pauses, sliders, preview playback, apply, undo. Saving: unnamed Short survives ⌘Q and relaunch (media readable through bookmarks, also after a rebuild), ⌘S into a folder, autosave in place after a split, file moved + original deleted → missing bar/black frames/Media marker, Find Missing Files… with the folder → relinked and still relinked after relaunch, New Short, Open Recent, Don't Save prompt (autosave removed), opening a project file through Launch Services. Sound: song opened from Finder becomes the music, ducking curve on a clip with pauses, lowering off/on (inspector and Sound menu), mute (music stays up under the muted clip), volume slider to 160%, export with loudness evened out (ffmpeg: −14.0 LUFS). Titles: add (⌘T) with text ready to type, typing + Return, style switch, undo/redo, drag in the viewer into the covered area (warning in inspector and export sheet), Top preset, move and lengthen on the timeline, ⌫ delete.
Features 1–5 (2026-11-09, on the test Short): picture opened from Finder (3 s clip, blurred background), B-roll added through Clip ▸ Add Over Clips at Playhead…, resized into picture-in-picture by a corner, moved by dragging, undo, clip reordered by dragging, background switched to Blurred, Slow Zoom In (107% halfway, 115% at the end, keyframe list), edge trim (6.0 → 5.0 s, rest closed up), Q, W, B-roll moved and snapped to a cut at exactly 0:05.0, B-roll start trimmed, splits + Punch In on Every Other Cut (only the middle piece zoomed), turning with the knob on a moving clip (adds a keyframe), S toggles snapping, quit + relaunch keeps everything (file version 2).
**Not yet verified on screen (features 1–5):** dropping files from Finder onto the B-roll row, Media right-click ▸ Add Over Clips, a picture as B-roll, pinch to resize, Glide and Zoom In at Playhead watched during playback, B-roll with its own sound turned on (checked in the export test), the Size/Angle sliders' live preview, export of a Short with B-roll from the app (checked in tests).
**Not yet verified on screen:** Save As…, Open… panel, the "Save…" branch of the leave-unnamed prompt, a project whose media is on another disk, a newer-version file. The music volume and "Start the song at" sliders, Change Song…, dropping a sound file on the timeline, listening to the result (checks so far are visual and measured, not by ear). J/K/L reverse and fast playback, the clip right-click menu, the title right-click menu, the title length stepper, timeline zoom, drag-and-drop from Finder. The Pop and Fade animations are checked by render tests, not by eye during playback.


## The early plan, as it was followed

The P0 list from `research/shorts-editor-research.md` §5. Each stage ends with tests and an on-screen check.

1. ~~Auto-captions~~ (done)
2. ~~Export~~ (done), with all the checks from the research except "low-volume audio" (made unnecessary by evening out the loudness).
3. ~~Remove silences~~ (done, as "Remove Pauses").
4. ~~Text overlay~~ (done, as "Titles", stage 5), with the "text where YouTube covers it" export check.
5. ~~Audio~~ (done, stage 6): clip volume, music with fades and ducking, loudness on export.
6. ~~Save/open projects~~ (done, stage 7).
7. **Roadmap features 1–5 done** (2026-11-09, `research/feature-roadmap.md`): timeline you can touch, B-roll, pictures, framing in the viewer, motion.
8. **Roadmap features 6–12 done** (2026-11-09): speed, text design, captions that pop, edit by text, sound layer, auto reframe, layouts.
9. **iMovie list stages A–F done** (2026-11-09 … 11-11, `research/imovie/imovie-reverse-engineering.md`). This covered most of the roadmap's "next 20%" (markers, filters, transitions, copy/paste settings, templates as storyboards and styles, long video → Short as Magic Short).
10. **CapCut research done (2026-11-12, `research/capcut/`)**: the user wants **iMovie's look and feel with CapCut's features**. Stages G–L with checklists: **"CapCut list: stages G–L"** below (details in `research/capcut/capcut-reverse-engineering.md` §7).
11. ~~Stage G, captions the CapCut way~~ (done 2026-11-13, all of it, committed).
12. ~~Stage I, rhythm~~ (done 2026-11-13, all of it, committed).
13. ~~Stage H, text, stickers and voice~~ (done 2026-11-13, all of it, committed).
14. ~~Stage J, effects~~ (done 2026-11-13, all of it, committed).
15. ~~Stage K, cut-outs~~ (done 2026-11-13, all of it, committed).
16. ~~Stage L, templates and finding moments~~ (done 2026-11-13, all of it, committed).
17. ~~Hardening pass~~ (done 2026-11-13, committed 9e79f25): undo names, sound crossfades, disk clean-up, performance measured, big files split, accessibility, CI.
18. ~~Known gaps~~ (done 2026-11-13, committed 1757bcc): first import undoable, titles while typing, extra songs lowered under speech, sentence translation, more split layouts, pause length and voice-only pauses.
19. **Automated dogfooding** (2026-11-13, user's choice: I drive the app, the user doesn't test by hand yet): pass 1 done (three Shorts made and exported, six fixes); export edit-lists check done (B-frames off); unverified on-screen items pass 1 done (two fixes, one open layout bug); then the rest of the unverified on-screen items, golden export tests.
20. **Later:** the user making real Shorts in the app (dogfooding), then features chosen from what is missing. Ask the user (see "Not yet verified on screen" in each stage, and the "Later" items in `research/capcut/capcut-reverse-engineering.md` §5).
21. **Engineering excellence (decided 2026-11-14, now the current work):** phases 1–8 from `research/engineering-excellence.md` §6, checklist in "Engineering excellence: phases 1–8" below. Every change from now on meets the definition of done (research §7).


## Engineering excellence: phases 1–7, checklists

**Source:** `research/engineering-excellence.md` (F-numbers refer to its findings, with file/line evidence and the reasoning). **Rule:** each phase is a few sessions; each ends with `make test` green, an on-screen check where the UI changed, a summary, and a commit only when the user says so. Tick items here as they are done.

| Phase | What | State |
|---|---|---|
| 1 | Safety net: CI, format/lint, logging, golden files | **done** 2026-11-14, committed (d3253bb, 7bcd18f) |
| 2 | Never lose work | **done** 2026-11-14, committed |
| 3 | Correct pictures (colour, HDR, media matrix) | **done** 2026-11-14, committed |
| 4 | Architecture (split `EditorModel`, no global state) | **done** 2026-11-15, committed |
| 5 | Tests for the app (unit, UI, snapshots, coverage) | **next** |
| 6 | Responsiveness (budgets, incremental rebuilds) | to do |
| 7 | Platform fit (accessibility, localization, Mac conventions) | to do |
| 8 | Ship (Developer ID, notarization, updates, diagnostics) | to do |

##### Phase 1: safety net (done 2026-11-14, committed and pushed: d3253bb, 7bcd18f, 02d0b07)
- [x] F28 CI: `make check` (format-check, lint, package tests with warnings as errors, Debug + Release app builds with warnings as errors) and `Tools/hooks/pre-push` running it (`make hooks` once per clone; installed here). `.github/workflows/check.yml` for a **self-hosted runner** on this Mac, off until the repo variable `SELF_HOSTED_RUNNER` is `true`; push/manual only, never pull requests (public repo). Setting up the runner needs the user (GitHub token, a background service): steps in `Tools/ci/README.md`.
- [x] F29 swift-format (`.swift-format`: 4 spaces, 160 columns, keeps line breaks) and SwiftLint (`.swiftlint.yml`: no `print`, no `try? c.decode`, UserDefaults keys, length/complexity limits). The 149 existing violations are in `.swiftlint-baseline.json`; only new ones fail. The whole codebase was formatted once (156 files, layout only), as its own commit listed in `.git-blame-ignore-revs`.
- [x] F21 (first half) `EditorCore/Log.swift`: `Log.file/media/render/export/audio/captions/storage` (`os.Logger`, paths and messages private), `Logger.failure(_:_:)` and `attempt("…") { try … }` instead of `try?`. The `print` is gone; failures are logged in the library/bookmark code, saving, import, captions, playback build, export, fonts, Magic Short listening, speech files, the shake cache, disk clean-up and the 25 app `catch` blocks that only showed an alert. (Optional thumbnails/frames keep `try?`.)
- [x] F3 golden files `Tests/EditorCoreTests/Golden/v1…v8.shortsproject`, written by the app's own code at the last commit of each format version (`Tools/golden/make-golden.sh` + `GoldenWriter.swift`, `#if GOLDEN_V<n>` blocks); `GoldenFileTests` checks every version's content field by field, and that the current version has a file. `SavingEveryFieldTests` builds Clip, Project, TextOverlay, TextLook, MediaAsset, Word, BackgroundMusic, CaptionSettings, Shot, Storyboard, ClipCutout, ClipMask, ColorKey, Placement, Keyframe with **every** field off its default (checked with `Mirror`, so a new field fails until it is added there) and round-trips them. It found `Shot.fitsExactly` on its first run.
- [x] F30 `project.yml` `SWIFT_VERSION: "6"` (it was the language mode all along; the research's "mismatch" was wrong and is corrected there). Fixed the 9 Release warnings, including a real bug: `CaptionTextField` cast the field editor's delegate with a cast the compiler said "always fails" (⌘↩ new line and click-outside could break in an optimised build); now cast through `AnyObject`. `make tsan`/`asan`/`analyze`. **First Thread Sanitizer run: no data races**; the only failures were time limits of whole-export tests under the 5–10× slowdown, so `make tsan` skips those (`SLOW_TESTS`).

#### Phase 2: never lose work (done 2026-11-14, committed)
- [x] F1 no `try?` in model decoders (27 removed; SwiftLint now forbids them). Checked first against all 8 golden versions **and all 31 Shorts in the real library** (`make check-library`, read-only): every one opens and saves back unchanged, so the leniency protected nothing. **Decision (instead of `.unknown(raw)` cases):** a value this version doesn't know makes the file refuse to open with a clear message; a file that never opens is never saved over, so nothing is lost, and no `switch` in the app had to change. Same as Final Cut Pro with newer libraries.
- [x] F2 `ProjectFile.ReadError`: `.unknownValue(detail:)` ("made with a newer version… update the app; the file wasn't changed"), `.damaged(detail:)` ("part of the file is damaged… wasn't changed"), with the exact place (e.g. `project.timeline.clips.0.transitionOut.kind`) logged. Tests edit saved JSON to prove both, deep inside a clip too.
- [x] F4 rolling backups: `Application Support/Shorts Editor/Backups/<id>/<UTC time>.shortsproject` (project file only). Made before a save when the newest is ≥ 15 min old, on opening a Short if it changed since its newest backup, and before reverting. Kept: newest 10 + newest of each of the last 7 days (`EditorCore/Backups.swift` `BackupPolicy`, tested); backups of Shorts no longer in the library go a month later (at launch). **File ▸ Revert To ▸ "Today at 08:44"…**: one undoable step ("Undo Revert to …"); checked on screen (revert, backup of the state before, undo, all saved).
- [x] F5 no more non-atomic fallback: library files are written atomically; Save a Copy uses `ProjectStore.safelyWrite` (atomic, else the system's item-replacement folder + `replaceItemAt`; a new file, with nothing to lose, directly).
- [x] F6 saving off the main thread: `ProjectStore.save` snapshots the project on the main actor and writes on one serial queue (backup, compact JSON, atomic write), in order; removing an empty Short goes through the same queue, so a late save can't bring it back; `ProjectStore.finishSaving()` waits at quit (checked: an edit made just before ⌘Q is saved), before rename/duplicate/delete. Files now carry a `summary` (length, clip count): the home window reads name/dates/summary only (`ProjectFile.readListing`), off the main thread after pending saves (`ProjectStore.loadLibrary()`); old files without one are read in full once. Library files are compact JSON (Save a Copy stays indented).
- [x] F7 deleting Shorts on the home window is undoable (Edit ▸ Undo/Redo Delete Short; the file and poster kept in memory). Found on screen: registered straight after the "Delete?" alert, Undo stayed disabled (the alert's modal run loop left the automatic undo group open); now registered on the next main-run-loop turn. Checked: delete → 30, undo → 31, redo → 30, undo → 31.
- Left for later: `ProjectStore.withLibraryProjects` (launch clean-up) still reads every Short fully on the main thread (Phase 6); Settings ▸ Storage doesn't count backups yet. SwiftLint's size entries for `EditorModel`/`EditorCommands` include line counts, so they change with every edit of those files (rebaseline with `make lint-baseline`) until Phase 4 splits them.

#### Phase 3: correct pictures (done 2026-11-14, checked on screen, committed and pushed)
- [x] F10 media matrix (`Tests/RenderEngineTests/MediaFixture.swift` writes the files: bands of exact Y′CbCr code values, a per-frame marker cycling through 8 levels, HDR10 metadata for PQ, Dolby Vision metadata from `VTHDRPerFrameMetadataGenerationSession` — `ffprobe` confirms real DV profile 8.4, as iPhones write). `MediaMatrixTests` probes, plays through the composition (checking which source frame is shown at several moments) and exports each of: HLG, Dolby Vision 8.4, HDR10 (PQ), 10-bit SDR HEVC, a variable frame rate like a screen recording, 25, 29.97, 23.976, 60 and 120 fps, a turned clip whose size isn't a multiple of 16, turned 4K HEVC, sound at 44.1 kHz, mono sound, no sound track, an MP4 at 44.1 kHz mono; plus a clip from minute 9 of a 10-minute file, and an untagged SD file (looks as in QuickTime). Everything worked; notes: 120 fps footage starts slowed down (the slow-motion default, deliberate); an AVComposition holds frame times in 1/600 s, so 29.97/23.976 frames can move by under a millisecond (the test models it); AVAssetWriter can't write odd sizes. `ColorPipelineTests` and `MediaMatrixTests` run one test at a time (in parallel they starved the other export tests of the video encoders).
- [x] F8 colour management, `RenderEngine/ColorPipeline.swift`:
  - **Measured first** (fixtures of known values; viewer = `AVPlayerItemVideoOutput`, thumbnails = `AVAssetImageGenerator`, export = the file): HLG and Dolby Vision were already tone-mapped by AVFoundation, the same in all three (not washed out, as the research feared). **HDR10 (PQ) was a real bug**: AVFoundation relabelled PQ frames as Rec. 709 without converting them in the viewer and thumbnails, but converted them on export, so preview and file differed. Cause: AVFoundation conforms sources to the composition's colour space unless the compositor says `canConformColorOfSourceFrames`.
  - Now: the video composition says Rec. 709 explicitly; the compositor declares `supportsHDRSourceFrames`, `supportsWideColorSourceFrames` and `canConformColorOfSourceFrames`, so frames arrive untouched in every path, and for a standard Short `HDRConversion` tone-maps HDR frames with VideoToolbox's `VTPixelTransferSession` (measured identical to AVFoundation's own conversion and to its export path). Freeze frames and transition holds (`FrameStills`) are read as stored (10-bit) and go through the same conversion.
  - Core Image works in **extended sRGB (non-linear), 16-bit float** (`ColorPipeline.makeContext`). **Decision: not linear light.** The looks, effects, blurs, dissolves and blends were tuned on non-linear values; a linear working space would change all of them (e.g. `CIColorControls` brightness −0.08 would crush shadows in the blurred background). Non-linear keeps every Short looking as before, and every input is still converted into it properly. Per-filter linear processing can be added later where it matters.
  - Ordinary Rec. 709 video passes through unchanged (tested to within 2 levels of 255, 8- and 10-bit). Photos keep their colours in sRGB and Display P3 (tested against ColorSync). Titles, captions and stickers are drawn in sRGB and converted. Picked colours (`Clip.backgroundColor`) are `CIColor`s in sRGB. **Bug fixed:** `CGColor(red:green:blue:)` is Generic RGB (gamma 1.8) on macOS, so every picked text/box colour was drawn lighter than picked (picked 128 → 147); now `CGColor(srgbRed:…)` in TitleRenderer, CaptionRenderer, StickerRenderer.
  - Our colour maths (looks, colour pop, green screen) acts on sRGB values, the same values Enhance and Match Color measure (`LookRenderer.pixels`); the inspector's look/effect previews are colour-managed too. Media thumbnails and filmstrips ask for SDR (`dynamicRangePolicy = .forceSDR`).
  - Untagged files: the decoder's guess is used (Rec. 601 / SD primaries for small sizes, as QuickTime does). Test fixtures (`Fixture.video`) are now tagged Rec. 709 so their pure colours stay pure.
  - **Copies keep their source's colours** (`ColorPipeline.CopyColor`): backwards copies (10-bit HEVC for 10-bit/HDR sources, else H.264, same tags), smooth slow motion (same; copies renamed `v2` so old ones are remade and the stale ones cleaned) and cut-outs (tagged like the file). Bug fixed: they were untagged, so an HDR clip's copy played as Rec. 709 (washed out), and RGB frames handed to the encoder untagged lost saturation.
  - **HDR export** (the "later" part): `Exporter.export(…, range: .high)` writes HEVC Main 10, Rec. 2020 HLG (`HDRShortsCompositor`, 16-bit float frames); ordinary clips and titles sit at HLG's reference white (75%). Export sheet: **Keep HDR** checkbox, shown only when a clip of the Short is HDR (`ColorPipeline.isHDR`), off by default. Preview stays SDR. Limitations: a cut-out copy is 8-bit (HEVC with alpha); ordinary clips sit at HLG's reference white (BT.2408), which Apple's HDR→SDR conversion shows at ~60% white, so on an SDR screen they look darker than in a standard export (the checkbox's text says so; found in the on-screen check).
  - Tests (`ColorPipelineTests`): pass-through; HLG/DV/PQ the same in viewer, thumbnail and export and equal to VideoToolbox's reference; HLG neither washed out nor clipped; freeze frame of an HDR clip = the moving clip; photos (sRGB, P3); picked colours (background, title box); backwards / smooth / cut-out copies of HDR; HDR export (codec, tags, `containsHDRVideo`, 10-bit codes of the HLG bands unchanged, ordinary white at 0.75 HLG).
- [x] F9 measured (`SHORTS_BENCH=1 swift test -c release --filter PerformanceTests`, ms per frame, second run): before 1080p plain 2.7 / heavy 9.1, 4K 5.5 / 11.1. Now (native 8/10-bit Y′CbCr sources read by Core Image, 16-bit float intermediates, 8-bit output for a standard Short) 3.9 / 9.2 and 5.9 / 10.1. Alternatives measured: 8-bit intermediates 3.9 / 8.9, 5.9 / 9.8 (saves nothing worth the banding); BGRA sources 3.8 / 9.4, 6.5 / 11.8; `64RGBAHalf` sources 3.6 / 10.6, 9.6 / 15.7 (half-float buffers cost 50% at 4K). So the working buffers are float inside Core Image, and the frames in and out stay compact. All far under the 33 ms budget; rebuild still 3 ms.
- Tests: 601 (149 render, 449 core, 3 transcription), all pass; the render suite takes ~115 s (was ~68 s) because of the matrix. SwiftLint baseline refreshed: same 122 entries, 5 of them now smaller.

#### Phase 4: architecture (done 2026-11-15, checked on screen, committed and pushed)
- [x] F14 `EditorModel` split (965 → 775 lines; its state and work moved out, step by step, no rewrite). Each part is `@Observable`, owned by `EditorModel` and put in the SwiftUI environment by `ContentView` (sheets included), so a view can take just what it uses (the transport bar takes only `PlaybackController`, the home window `LibraryModel`, the tasks window `BackgroundTasks`):
  - `BackgroundTasks` (`App/BackgroundTasks.swift`): one `Job` (typed `Key`, title, progress, detail, Stop) for every long job: voice clean-up, processed sound, backwards copies, reframing, steadying, cut-outs, Enhance/Match analysis, beats, tracking, text to speech, smooth slow motion, Photos copies, style music, importing, captions, voice separation, Apple Intelligence, export. It replaced 14 progress dictionaries and flags plus 4 "don't retry" sets (`failed` keys; `mayStart` for work the app starts by itself, forgotten when another Short opens). `start` lists a job at once (a second click finds it running), `run` awaits it; stopping cancels the operation (every renderer already honoured cancellation). **Window ▸ Background Tasks (⌘9)**: running jobs with progress and Stop, then "Stopped or failed" with the reason. Keys typed in that window don't reach the editor (`EditorKeys`).
  - `PlaybackController` (`App/PlaybackController.swift`): the player, playhead, play/pause, J/K/L, stepping, seeking (now clamped with `clamped`, not `CMTimeClampToRange`), playing a stretch, loop, timeline skimming and its sound blips; `EditorModel` hears playhead moves (`onPlayheadMove`: voice-over end, previewing removed pauses). `EditorModel.currentTime` stays as a read-only shortcut for edits at the playhead.
  - `LibraryModel` (`App/LibraryModel.swift`): the Shorts list, posters, rename/duplicate/delete with undo.
  - `CaptionsModel` (`App/CaptionsModel.swift`, `model.captioning`): spoken language, making captions, the laid-out pages, translation, Apple Intelligence picks; edits through `editor.apply`. The template for further feature models (Magic Short, templates: later, as they get touched).
- [x] F15 no process-wide mutable state: `LivePreview` is an instance per editor, carried by the player's composition instructions (`CompositionBuilder.build(…, live:)`); exports, thumbnails, posters and Save Frame never see a drag in progress (before: a slider dragged during an export, or before/after, leaked into it). `LevelCache` and `ShakeCache`'s memory became `MediaAnalysis` (RenderEngine), owned by the app and passed to every build/export/poster; keyed by `FileIdentity`. `ProjectStore.bookmarks` moved into `MediaAccess`. What is left is pure memoisation keyed by value (colour tables, drawn stickers/titles, stills). Tests: `LookRenderTests` (a live look shows only in its own composition; before/after doesn't reach an export), `LayerTests`, `MediaAnalysisTests` (new: once per file, again when it changes, nothing shared between instances); the shake test no longer needs to forget global state.
- [x] F23 security-scoped access balanced: `MediaAccess` (`App/MediaAccess.swift`, `model.media`) opens each file once (import, Find Missing Files, bookmarks resolved when a Short opens or for posters/clean-up) and closes all when the Short closes (`isolated deinit` too). Every other start (fonts, project files, Save a Copy) has its `defer` stop. `ProjectStore.read/readFile/write/file(for:)` take the `MediaAccess`; `save` takes the `ProjectFile`.
- [x] F16 history names gone: `EditorModel+Batch2` → `+Voice`, `+Layouts`, `+Script`, `+TextStyles` (speed into `+Time`, sounds into `+Sound`, caption looks into `+Captions`); `Batch2Inspectors` → `SpeedInspector`, `SoundInspector` (`ClipSoundPublic` → `LiveVolumeSlider`), `LayoutViews`, `InspectorControls`, `RangeInspector`; `SecondBatchTests` → `SpeedTests`, `TitleLookTests`, `CaptionExtrasTests`, `ScriptTests`, `SoundTests`, `LayoutTests`; `SecondBatchRenderTests` → `SpeedAndSoundRenderTests`, `TextRenderTests`, `LayoutRenderTests`, `MusicLibraryTests`. Test counts unchanged.
- [x] F17 `EditorCore` access levels set by the compiler, not by guessing (name matching was tried: it kept 1,030 public because the app uses words like `start` everywhere). Everything was made `package`, the app built, and exactly what its errors named was made `public` (plus every initializer of a public type, and protocol witnesses), then the rest made internal and `package` restored where RenderEngine, Transcription and their tests need it. Result: 962 `public`, 118 `package`, 1,356 internal (`public extension` blocks were expanded so each member has its own level). Only modifiers changed (checked by diff). Rule added to CLAUDE.md. RenderEngine/Transcription (208 public) were left as they are: the app uses most of them.
- Bug found: `URL.resourceValues` is cached per URL value, so a file changed in place kept the size and date first read; copies and measurements named after them could be stale within a session. `FileIdentity.key(of:extra:)` clears the cache and is now used by every copy name (voice clean-up, processed sound, cut-out, smooth slow motion, shake paths); the names are exactly as before, so existing copies stay valid.
- Lint baseline 122 → 113 (UserDefaults keys of playback are `SettingsKey` constants; long lines split; `ProjectStore.save` has 3 parameters; a redundant initializer removed). Size entries of `EditorModel`/`EditorKeys`/`EditorCommands`/`CompositionBuilder` remain (smaller or equal).
- **On-screen check (2026-11-15):** home window with 32 Shorts and posters; "My Short" opened with media found; skimming, Space play/pause (pause/play button, playhead); Play Backwards (copy made, ◀◀ on the clip); Window ▸ Background Tasks and ⌘9; Clean Up Voice on a fresh 44 s clip; Steady Shaky Video showed "Measuring the shake of “p4-talk”" with progress, Stop moved it to "Stopped", no alert, not restarted after the rebuild; quit and reopen kept every edit and found the imported file through its bookmark. Found: the Window menu listed Background Tasks twice (SwiftUI's own item for a `Window` scene), now `.commandsRemoved()`. The test Short was reverted to yesterday's backup afterwards; its made copies (backwards, cleaned voice) are left for the usual clean-up.

#### Phase 5: tests for the app (2026-11-16)
- [x] F18 **App tests** (`AppTests`, Swift Testing, hosted in the app; `make app-test`, part of `make check`): 39 tests in `EditingTests` (import, a file that can't be used, split/undo/redo with action names, delete several, no-op edits, titles following clips, removing media, quick edits ending on the last one), `ExportTests` (the MP4 written through the editor, stopping, editing during an export), `SavingTests` (autosave and reopening, empty Shorts not kept, a damaged file refused and never saved over, missing media reported and still playing, Revert To as one undo step, renaming, going home while files are read), `LibraryTests`, `PlaybackTests`, `BackgroundTasksTests`. The editor runs with a real `AVPlayer` and the library in the test run's own folder (`AppEnvironment`: the app's folder and preferences are a test run's own whenever XCTest hosts it or `SHORTS_TEST_RUN` is set; the launch clean-up of Caches is skipped then, as Caches are shared with the real app). `EditorModel.ownUndoManager` and `waitUntilBuilt()` exist for the tests.
- [x] F18 **UI tests** (`AppUITests`, XCUITest; `make uitest`, not in `make check`: they take over the mouse and keyboard): add a video (opened with the app, as from Finder) → split at playhead → Undo/Redo by their menu names → Export; an edit survives a forced quit (`forceTerminate`) and relaunch; a Short whose file was deleted opens with "A file can't be found" and keeps its clip. Under UI tests Export writes into the run's own folder instead of showing the save panel (it is drawn by a system service, `com.apple.appkit.xpc.openAndSavePanelService`, which XCUITest can't see). Automation Mode didn't need a password on this Mac. **Status (2026-11-16):** forced quit and missing media passed at 09:31; the full add → split → undo/redo → export test passed once (10:08). After that, three runs with the user away failed with "not foreground", the same test passing one run and failing the next. Accessibility audit (`performAccessibilityAudit`, without contrast) is opt-in, `TEST_RUNNER_SHORTS_UI_AUDIT=1 make uitest`: it needs Screen Recording for the test runner, which wasn't given (the user's decision; F25 in Phase 7).
- [x] **UI tests: two copies of the app (fixed 2026-11-17).** The system log showed two Shorts Editor processes taking turns at the front during each test. Cause: both the app and the test runner are sandboxed (the runner may read anywhere but write only in its own container), so the only way the tests could hand the app a video was `XCUIApplication.open`, which goes through Launch Services and started a second copy of the app, without `SHORTS_TEST_RUN`, so with the user's real library (checked: untouched). Fix: no `app.open` in the UI tests. The copy under test makes the video itself in its test run's folder and imports it as a file opened from Finder (`App/UITestMedia.swift`: `SHORTS_TEST_IMPORT=<seconds>`, `SHORTS_TEST_REMOVE_MEDIA=1` for the missing-media test; both ignored outside a UI test run; `UITestMediaTests` checks the video). `make uitest` with nobody at the Mac: 3 passed, the audit skipped (opt-in), and a once-a-second process list showed never more than one copy (5 launches, one after another). `front()` in `CriticalPathTests` (bring the app forward before keys and menus) is kept as a cheap guard.
- [x] F18 **Snapshot tests** (`SnapshotTests`, `Tests/RenderEngineTests/Snapshots/*.png`, a quarter of full size): wide clip over its blur (grey-block pattern), title + karaoke captions, look + effect + whole-Short filter, mid-dissolve, turned B-roll. Compared by mean difference (> 1.5 levels fails) and share of pixels changed by more than 24 levels (> 1 % fails); a failure writes actual/expected/difference PNGs to the temporary folder. Record after an intended change: `SHORTS_RECORD_SNAPSHOTS=1 swift test --filter SnapshotTests`, look, commit.
- [x] F18 **Coverage floor** (`Tools/coverage/check.py`, `floor-package.txt` 87.62 %, `floor-app.txt` 11.53 %): `make check` runs the package tests with coverage (all three test binaries exported together with `llvm-cov`; SwiftPM's own JSON covers only the first) and the app tests with Xcode's coverage, and fails below the floor; `make coverage-raise` moves it up. By library: EditorCore 88.6 %, RenderEngine 88.9 %, Transcription 39.9 % (speech needs real recordings), app 11.5 % (mostly views; the UI tests aren't counted).
- [x] F19 `make bench` adds each measure (rebuild, plain and heavy frames at 1080p/4K) to `Tools/bench/history.csv` with the date, commit and Mac model, and `Tools/bench/compare.py` shows the change from the run before (warns above +20 %). First numbers (M1 Air): heavy frame 10.5 ms, plain 4.0/5.5 ms, rebuild 3.8 ms. `make nightly` (bench, TSan, ASan) and `.github/workflows/nightly.yml` (02:30 every night, history kept between nights; off until `SELF_HOSTED_RUNNER` is true, like `check.yml`).
- [x] F20 `CancellationStressTests` (RenderEngine): 60 rebuilds each cancelling the one before at random moments; 6 exports stopped at random (no half-written file left); build + loudness + levels + export of the same Short at once. `BackgroundTasksTests.manyJobsStoppedAtRandomAllEnd`: 200 jobs, progress from background threads, random stops and failures. **Found a hang** (see Pick up here): fixed with `BlockingWork` and one-at-a-time stills. Other `AVAssetReader` loops (Stabilizer, CutoutMaker, Reverser, FrameInterpolator, BeatDetector, Transcriber, `AudioProbe.levels`) still block a shared thread each; they run one per job, so they can't take them all, but they belong on `BlockingWork` too (Phase 6). `AudioProbe.readMix` (loudness, pre-export peak) runs on the main thread: a long Short stalls the UI while it is measured (Phase 6). `make tsan` (2026-11-16): every test, the stress tests included, passes with no data race reported.
- Test-harness lesson (in CLAUDE.md): with `groupsByEvent` off, registering undo with no group open raises an Objective-C exception; thrown through Swift async code it left the concurrency runtime broken, and the app crashed much later in unrelated SwiftUI code (`swift_task_isCurrentExecutor`). Every edit in AppTests goes through `TestEditor.step`.
- Lint: the UserDefaults-keys rule also covers `AppEnvironment.defaults`; importing moved to `EditorModel+Import.swift` (the baseline's `EditorModel` size entries shrank: 775 → 683 lines, body 556 → 477).

#### Phase 6: responsiveness
Done 2026-11-17. Measured on the M1 Air; Debug unless said.
- [x] F12 **Budgets as failing tests**, run by `make test`/`make check` (off under TSan/ASan: `SHORTS_NO_BUDGETS`), best of several runs so a busy Mac doesn't fail them, numbers kept by `make bench`. `RenderBudgetTests` run as a step of their own in `make check` (`SHORTS_BUDGETS_ALONE`): with every test running at once, other main-actor tests paused the main thread for 18 s and the rebuild took 88 ms. The "big Short": 3:00 in 60 clips, 30 minutes of transcript (4,500 words) or real small files, karaoke captions, 10 B-roll, 5 titles, music (`Tests/BenchSupport`: `BigShort`, `Bench`, shared by the test targets). `BudgetTests` (EditorCore): save 30 ms (< 80), open 30 ms (< 80), listing 200 such Shorts 0.82 s (< 1.6 s), caption pages 10 ms (< 25), an edit 0.6 ms (< 5). `RenderBudgetTests`: rebuild 60 ms (< 100; Release 16 ms), a 1080×1920 frame with everything 8.5 ms (< 33), main thread free while a 3-minute Short's loudness is measured (longest pause 45 ms, < 250). App (`LibraryListingTests`, `ResponsivenessTests`): 200 heavy Shorts listed, listed again much faster, a changed one read again; an edit on the big Short until the viewer has it 55 ms (< 150).
- [x] **Found and fixed by the budgets:** (1) measuring loudness (before export) and the peak (export checks) decoded the whole mix **on the main thread: the app froze 5.3 s** for a 3-minute Short; the loop now runs on `BlockingWork` (stopping cancels the reader). (2) Opening and listing a Short parsed its file twice (once for the version); now once (listing 1.6 s → 0.8 s for 200). (3) The home window re-read every Short each time it was shown; `ProjectStore.libraryEntries` keeps what it read per file (path, size, date) and reads only changed files.
- [x] Every other `AVAssetReader` loop is off Swift's shared threads: `BlockingWork` moved to EditorCore (`package`) with a throwing variant whose `Stop` replaces `Task.checkCancellation` there; Stabilizer, `AudioProbe.levels`, Reverser (pictures and sound), BeatDetector run their loops on it; CutoutMaker, FrameInterpolator and Transcriber await between frames, so they read each sample with `nextSample()` (one hop per sample). The Exporter already read on its own queues.
- [x] MetricKit: `App/HangReports.swift` logs hangs and crashes macOS reports (`Log.performance`, new) and keeps the newest 20 reports in `Diagnostics/` in the app's folder (for Help ▸ Report a Problem, Phase 8). Not under tests.
- [x] F11 **decided by measuring: not needed.** Rebuilding from scratch after every edit takes 16 ms (Release) for the biggest Short allowed, 55 ms (Debug) from the edit to the new player item. Rebuilds are already cancelled by the next edit. Revisit only if a budget fails.
- [x] F13 undo limited to 200 steps (`EditorModel.undoLevels`, set on whichever undo manager is used); `onlyTheLast200EditsCanBeUndone`. Memory after 300 edits on the big Short: +50–80 MB (< 300). Whether it stops growing past the limit is too small to see in the process's memory (±20 MB noise), so the limit itself is what's tested.

#### Phase 7: platform fit
Done 2026-11-17, except F26 (postponed by the user).
- [x] F22 **Errors with a way out** (`App/Problems.swift`): `ProblemKind` sorts an error (also when wrapped in `NSUnderlyingErrorKey`): disk full, file missing, no permission, privacy (microphone, Photos), other. `AlertMessage(title, error:, retry:)` shows the error, its own recovery suggestion (or one for its kind) and buttons: Free Up Space… (Settings), Find Missing Files…, Open System Settings, Try Again (not for missing files or refusals). Try Again on: playback, captions, following in video, speech, saving, steadying, cut-outs, smooth slow motion, following a subject, voice clean-up, sound effects, style music; jobs the app starts by itself forget their failure first (`BackgroundTasks.forgetFailure`). A failed export (`ExportFailure`) offers Try Again to the same file. `ProblemTests`.
- [x] F25 **Accessibility** (`Views/TimelineAccessibility.swift`): every clip, B-roll, title, sticker, sound and the music is one element: label ("Clip 3 of 12, talk"), value (length in words, start, the badges in words), default action Select (and playhead to its start), actions Split at Playhead, Trim Start/End to Playhead, Move Earlier/Later (clips), Start at Playhead (others), Delete. The ruler is the playhead: value "0:12.4 of 1:03.0", adjustable a second at a time, Next/Previous Frame, Go to Start/End. Volume line: adjustable 10 % steps, Silent, Normal Volume; fade handles adjustable by 0.5 s. Viewer: the picture box (move, bigger/smaller, turn, put in the middle; corner and turn knobs hidden), title boxes (select, change the words, move, centre), captions box (adjustable). Not only by colour: selected timeline items have a 3 pt border (4 pt with Differentiate Without Color), solid borders with Increase Contrast (`TimelineBorder`), selected markers thicker with a bigger dot, a warning sign when the Short is over 3:00, the current caption's time in bold. Every animation already respected Reduce Motion. `TimeFormat.spoken` ("4.2 seconds", "4,2 secondi"). `AccessibilityTests`. **Open:** the audit UI test (`TEST_RUNNER_SHORTS_UI_AUDIT=1 make uitest`) fails before auditing because the test runner has no Screen Recording permission (System Settings ▸ Privacy & Security ▸ Screen Recording, for Xcode's test runner): the user has to grant it.
- [ ] F26 String Catalog and Italian: **postponed by the user** (2026-11-17). Sized: ~650 interface strings in the app, ~48 sets of display names in EditorCore, action names and job titles built as `String`, hand-made plurals. Plan: `Localizable.xcstrings` with `SWIFT_EMIT_LOC_STRINGS`/`LOCALIZATION_PREFERS_STRING_CATALOGS` and `developmentLanguage: en` in project.yml; `String.LocalizationValue` for `apply`/`AlertMessage`/job titles; EditorCore display names through `String(localized:)` (main bundle) with their keys added to the app's catalog; plural variations; then the Italian.
- [x] F27 **Mac conventions.** App icon (`App/Assets.xcassets`, drawn by `Tools/icon/make-icon.swift`: a 9:16 frame with a play sign over a timeline strip; not red, so it isn't YouTube's). Help ▸ Shorts Editor Help (⌘?, `Views/HelpView.swift`, 12 topics and the shortcuts, checked against the menus). Settings has every preference: new Playback and timeline section (loop, skimming, audio skimming, snapping); **bug fixed:** Settings' `@AppStorage` wrote to the standard preferences, not `AppEnvironment.defaults` (a UI test run would have changed the user's own settings): `.defaultAppStorage` on both scenes. State restoration (`EditorModel+Session.swift`): the open Short, playhead, zoom and side panel are remembered at each save and at quit, forgotten on All Shorts; files opened from Finder at launch still start a new Short; **bug found on screen:** ⌘Q closed the windows first (sending each to All Shorts), so nothing was remembered: `applicationShouldTerminate` saves every window before they close (`AppState.prepareToQuit`). Quick Look thumbnails (`Extensions/Thumbnail`, target `ShortsThumbnail`, embedded): a 9:16 card with the Short's name, length and clip count from the file's summary (the poster is in the app's container, out of Finder's reach); checked with `qlmanage -t -x`. **Several Shorts in several windows** (`App/AppState.swift`): one `EditorModel` per window (its own player, undo, jobs), sharing the library and `MediaAnalysis`; menus act on the window in front (`@FocusedValue(\.editor)`); File ▸ New Window (⇧⌘N), Open in New Window in All Shorts; a Short open in one window is brought forward instead of opened again, renamed through its window, and can't be deleted from another; quitting saves every window, the front one last (it is the one reopened). Background Tasks shows the front window's jobs. **Bug found by the UI tests:** each window must keep its editor in `@State` (its content is built many times, and looking the editor up by the window's value each time made a second editor while the video went into the first). `WindowsTests`, `SessionRestorationTests`, UI test `testANewWindowOpensBesideTheFirst`; the forced-quit UI test now checks the Short reopens by itself.
- Lint: code moved out of `EditorModel`, `EditorCommands` (`WindowCommands`), `TimelineView` (`TimelineClipMenu.swift`, `ShortLengthLabel`) and `ViewerView` (`CaptionHandle.swift`) so every baselined size shrank; ViewerView is under the limit now (baseline 113 → 112 entries).
- Seen, not ours: AppTests print `mdb_txn_commit error: MDB_MAP_FULL` from a system framework's cache.


## CapCut list: stages G–L, checklists

**The rule for all of them: CapCut's features, iMovie's look and feel.** Native SwiftUI, the existing inspector sections and menus, plain words, a short curated set made by the app (no store of hundreds of tiles), "None" first in every grid, previews drawn from the user's own frame, everything on device and free. Don't copy CapCut's look, names, assets or effects. Full reasoning, the ranked inventory and what CapCut does for each item: `research/capcut/capcut-reverse-engineering.md` §5–8; panel-by-panel details: `research/capcut/capcut-reference.md`.

**Order: G → I → H → J → K → L.** Same routine as stages A–F: model + tests in `EditorCore`, drawing in `ShortsCompositor`, UI + `EditorModel` method, on-screen check, summary, commit only when the user says so.

| Stage | What | State |
|---|---|---|
| G | Captions, the CapCut way | **done** 2026-11-13, committed |
| I | Rhythm: beats and speed curves | **done** 2026-11-13, committed |
| H | Text, stickers and voice | **done** 2026-11-13, committed |
| J | Effects | **done** 2026-11-13, committed |
| K | Cut-outs | **done** 2026-11-13, committed |
| L | Templates and finding moments | **done** 2026-11-13, committed |

#### Stage G: captions, the CapCut way
Why first: the user asked for it, and their real CapCut Short ("Studiare per la vita", 14 s) is a voice-over with 14 captions typed by hand (CapCut's auto captions are Pro). We already have free on-device captions; G adds what's missing.
- [x] Captions from **voice-overs** and **B-roll** sound (transcripts stored per file, like now)
- [x] **Phrase** style: 2–4 words a page, big, centred, the caption font; emoji typed in a caption drawn in colour
- [x] Edit like text: ↩ splits a caption at the cursor, ⌘↩ new line, ⌫ at the start merges with the one before; nudge timing by dragging its edges on the captions lane
- [x] **Caption looks** grid (8–12, word animations: pop, karaoke fill, glow, bounce, typewriter, box, outline, subtitles), drawn live from the Short's frame
- [x] Smarter key words, emoji and real filler words ("like", "tipo", "allora") with Apple **Foundation Models**, falling back to today's rules
- [x] **SRT** import/export (File menu)
- [x] Later in G: translated second line (Translation framework), more languages with auto-detect

#### Stage I: rhythm
- [x] Beat markers on the music (the app's own music knows its beats; files by onset detection)
- [x] Snap to beats; **Cut to the Beat** (clips trimmed so cuts land on beats)
- [x] **Speed curve presets**: Montage, Hero, Bullet, Jump Cut, Flash In, Flash Out (named shapes of our gradual speed)
- [x] Smooth slow motion (frame interpolation, `VTFrameProcessor`)
- [x] Clip In/Out animations (shared with text)
- [x] Music that starts later or loops

#### Stage H: text, stickers and voice
- [x] Title looks grid (~12 presets); exits and loop animations
- [x] 4–6 text templates: Hook, Subscribe, Part 2, Top 3 number, Question, "Link in description"
- [x] Stickers: emoji, arrows, shapes (SF Symbols), with the same animations
- [x] Titles and stickers **follow a subject** (Vision tracking)
- [x] **Text to speech** from a title or script line (system voices / Personal Voice), placed as a voice-over and captioned by G

#### Stage J: effects
- [x] ~12 effects attached to a clip and following it: Shake, Flash, Zoom Pulse, Glitch, RGB Split, VHS, Film Grain, Light Leak, Blur In/Out, Vignette Pulse, Mirror, Black & White Pop; strength + length
- [x] ~12 more sound effects

#### Stage K: cut-outs
- [x] Remove background (Vision person/foreground mask, offline per file, cached like Stabilize)
- [x] Chroma key (picker, strength, edge softness, spill)
- [x] Masks: line, circle, rectangle (feather, invert); canvas colour; blend modes for overlays (plus band, heart, star)

#### Stage L: templates and finding moments
- [x] Templates = storyboards with fixed timings, text and transitions, cut on the beat ("Fill a template")
- [x] Magic Short picks the best 30/60 s from the transcript (Foundation Models) instead of keeping the start
- [x] Cover picker on export (frame + title, 1080×1920 JPEG)

**Not taking** (decided): generative AI (video, images, avatars, lip sync, eye contact, relight, retouch, AI expand/remove), cloud agent, a store of trending assets, accounts/cloud, extra ratios/resolutions/codecs, several timelines, compound clips.
