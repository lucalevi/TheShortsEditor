import CoreMedia
import EditorCore
import SwiftUI
import UniformTypeIdentifiers

/// What is being dragged over the timeline, and where the pointer is.
enum TimelineDropHover: Equatable {
    case filesOnClips(x: CGFloat)
    case filesOverClips(x: CGFloat)
    case filesOnSounds(x: CGFloat)
    case tile(x: CGFloat)
}

/// Files and browser tiles dragged over the timeline: where they would land (shown while
/// dragging) and what dropping them does.
extension TimelineView {
    enum DropTarget: Equatable {
        /// Between clips (or at the end): put in there.
        case cut(CMTime)
        /// On a clip: ask what to do.
        case clip(Clip.ID, CMTime)
    }

    /// A drop near a cut goes in there; on a clip, it asks.
    func dropTarget(at x: CGFloat) -> DropTarget {
        var cuts: [CMTime] = [.zero]
        for clip in model.project.timeline.clips { cuts.append(cuts.last! + clip.duration) }
        if let near = cuts.min(by: { abs(self.x(for: $0) - x) < abs(self.x(for: $1) - x) }), abs(self.x(for: near) - x) <= 12 {
            return .cut(near)
        }
        let time = time(at: x)
        guard let (index, _) = model.project.timeline.locate(time) else { return .cut(model.duration) }
        return .clip(model.project.timeline.clips[index].id, time.snappedToFrame())
    }

    // MARK: Drop areas

    /// Files and browser tiles dropped on the main clips.
    var clipRowDrop: ClipRowDrop {
        ClipRowDrop(
            onUpdate: { x in
                model.dropHover = x.map { .filesOnClips(x: $0) }
                if x != nil { model.showTip(.dropOnClip) }
            },
            onDrop: drop, onTextUpdate: tileHover, onText: { dropBrowserTiles($0, at: $1) })
    }

    /// Videos and pictures dropped on the B-roll lane, browser tiles anywhere.
    var overlayLaneDrop: ClipRowDrop {
        ClipRowDrop(
            onUpdate: { x in model.dropHover = x.map { .filesOverClips(x: $0) } },
            onDrop: { urls, x in model.importFiles(urls, to: .overlay(at: time(at: x))) },
            onTextUpdate: tileHover, onText: { dropBrowserTiles($0, at: $1) })
    }

    /// Sound files dropped on the sounds lane, browser tiles anywhere.
    var soundLaneDrop: ClipRowDrop {
        ClipRowDrop(
            onUpdate: { x in model.dropHover = x.map { .filesOnSounds(x: $0) } },
            onDrop: { urls, x in model.importFiles(urls, to: .sound(at: time(at: x))) },
            onTextUpdate: tileHover, onText: { dropBrowserTiles($0, at: $1) })
    }

    /// Browser tiles dropped anywhere else on the timeline.
    var tileDrop: ClipRowDrop {
        ClipRowDrop(onUpdate: { _ in }, onDrop: { _, _ in }, onTextUpdate: tileHover, onText: { dropBrowserTiles($0, at: $1) })
    }

    private func tileHover(_ x: CGFloat?) { model.dropHover = x.map { .tile(x: $0) } }

    func dropBrowserTiles(_ texts: [String], at x: CGFloat) {
        for drop in texts.compactMap(BrowserDrop.init(text:)) { model.dropBrowserItem(drop, at: time(at: x)) }
    }

    private func drop(_ urls: [URL], at x: CGFloat) {
        guard !urls.isEmpty else { return }
        // Songs and Short files do what they always did (become the music, open the Short).
        let isPicture = { (url: URL) in
            let type = UTType(filenameExtension: url.pathExtension.lowercased())
            return type?.conforms(to: .movie) == true || type?.conforms(to: .image) == true
        }
        guard urls.contains(where: isPicture), !model.project.timeline.clips.isEmpty else {
            model.importFiles(urls, addToTimeline: true)
            return
        }
        switch dropTarget(at: x) {
        case .cut(let time): model.dropFiles(urls, insertingAt: time)
        case .clip(let id, let time): model.showDropMenu(for: urls, on: id, at: time)
        }
    }

    // MARK: Where it would land

    /// A bar where something would start or go in, or a frame around the clip it would go on.
    @ViewBuilder
    var dropMarker: some View {
        if !model.project.timeline.clips.isEmpty {
            switch model.dropHover {
            case .filesOnClips(let x):
                switch dropTarget(at: x) {
                case .cut(let time): landingBar(at: time, y: clipsY, height: trackHeight, label: "Put in here")
                case .clip(let id, _): landingFrame(around: id, label: "Drop for options: replace, insert, over it")
                }
            case .filesOverClips(let x):
                startBar(at: x, y: overlaysY, height: overlaysHeight, label: "Over the clips")
            case .filesOnSounds(let x):
                startBar(at: x, y: soundsY, height: soundsHeight, label: "Sound")
            case .tile(let x):
                if let tile = model.draggedTile { tileMarker(tile, at: x) }
            case nil:
                EmptyView()
            }
        }
    }

    @ViewBuilder
    private func tileMarker(_ tile: BrowserDrop, at x: CGFloat) -> some View {
        switch tile {
        case .transition(let kind):
            if let cut = model.project.timeline.clipBeforeCut(nearest: time(at: x)), let range = model.project.timeline.range(of: cut) {
                landingBar(at: range.end, y: clipsY, height: trackHeight, label: "\(kind.displayName) here")
            }
        case .effect(let kind):
            if let id = clip(at: x) { landingFrame(around: id, label: "\(kind.displayName) on this clip") }
        case .filter(let filter):
            if let id = clip(at: x) { landingFrame(around: id, label: filter.map { "\($0.displayName) on this clip" } ?? "No filter on this clip") }
        case .title: startBar(at: x, y: titlesY, height: titlesHeight, label: "Title")
        case .sound(let effect): startBar(at: x, y: soundsY, height: soundsHeight, label: effect.displayName)
        case .music: landingBar(at: .zero, y: musicY, height: musicHeight, label: "Under your whole Short")
        }
    }

    private func clip(at x: CGFloat) -> Clip.ID? {
        let time = time(at: x).snappedToFrame().clamped(.zero, max(.zero, model.duration - .oneFrame))
        return model.project.timeline.locate(time).map { model.project.timeline.clips[$0.index].id }
    }

    /// The bar for something that starts where it is dropped, with the time.
    private func startBar(at x: CGFloat, y: CGFloat, height: CGFloat, label: String) -> some View {
        let time = time(at: x).snappedToFrame().clamped(.zero, max(.zero, model.duration - .oneFrame))
        return landingBar(at: time, y: y, height: height, label: "\(label) from \(TimeFormat.string(time))")
    }

    private func landingBar(at time: CMTime, y: CGFloat, height: CGFloat, label: String) -> some View {
        Capsule()
            .fill(Color.blue)
            .overlay(Capsule().strokeBorder(Color.white, lineWidth: 1))
            .frame(width: 6, height: height + 12)
            // Beside the bar on the side with room, so it is never cut off at the edge of the window.
            .overlay(alignment: x(for: time) > visibleRect.midX ? .topTrailing : .topLeading) { landingLabel(label) }
            .offset(x: x(for: time) - 3, y: y - 6)
            .allowsHitTesting(false)
    }

    @ViewBuilder
    private func landingFrame(around id: Clip.ID, label: String) -> some View {
        if let range = model.project.timeline.range(of: id) {
            RoundedRectangle(cornerRadius: 6)
                .strokeBorder(Color.blue, style: StrokeStyle(lineWidth: 3, dash: [6, 3]))
                .overlay(alignment: .top) { landingLabel(label) }
                .frame(width: width(of: range.duration), height: trackHeight)
                .offset(x: x(for: range.start), y: clipsY)
                .allowsHitTesting(false)
        }
    }

    private func landingLabel(_ text: String) -> some View {
        Text(text).font(.caption2.weight(.bold)).padding(.horizontal, 4)
            .background(Color.blue, in: Capsule()).foregroundStyle(.white).fixedSize().offset(y: -16)
    }
}
