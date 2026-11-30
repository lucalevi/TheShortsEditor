import AppKit
import EditorCore
import RenderEngine
import SwiftUI

/// A box around the caption on screen: drag it up or down to move all the captions (they stay
/// clear of the areas YouTube covers), click it to find it in the Captions list, double-click it
/// to fix its words right there.
struct CaptionHandle: View {
    let model: EditorModel
    @State private var dy: CGFloat?
    @State private var isHovered = false
    /// The caption whose words are being typed on the picture.
    @State private var editing: CaptionPage.ID?

    var body: some View {
        GeometryReader { geometry in
            let scale = geometry.size.width / Project.canvasSize.width
            if model.project.captions.isVisible, let page = model.currentCaption,
                let frame = CaptionPreview.frame(in: model.project, at: model.playback.currentTime)
            {
                let rect = frame.offsetBy(dx: 0, dy: (dy ?? 0) / scale)
                let box = CGRect(x: rect.minX * scale, y: rect.minY * scale, width: rect.width * scale, height: rect.height * scale)
                RoundedRectangle(cornerRadius: 4)
                    .strokeBorder(style: StrokeStyle(lineWidth: editing == page.id ? 2 : 1, dash: editing == page.id ? [] : [4, 3]))
                    .foregroundStyle(editing == page.id ? Color.yellow : Color.white.opacity(isHovered || dy != nil ? 0.9 : 0))
                    .contentShape(Rectangle())
                    .frame(width: box.width, height: box.height)
                    .offset(x: box.minX, y: box.minY)
                    .onHover { isHovered = $0 }
                    .pointerStyle(.frameResize(position: .top, directions: [.inward, .outward]))
                    .onTapGesture(count: 2) {
                        model.playback.pause()
                        model.captioning.focusedID = page.id
                        editing = page.id
                    }
                    .onTapGesture { model.captioning.focusedID = page.id }
                    .gesture(
                        DragGesture(minimumDistance: 2).onChanged { value in
                            model.playback.pause()
                            dy = value.translation.height
                        }.onEnded { value in
                            dy = nil
                            let middle = frame.midY + value.translation.height / scale
                            model.setCaptionPositionByDragging(Double(middle / Project.canvasSize.height))
                        }
                    )
                    .help("Double-click to fix the words. Drag up or down to move the captions.")
                    .captionBoxAccessibility(middle: Double(frame.midY / Project.canvasSize.height), model: model)
                if editing == page.id {
                    ViewerCaptionEditor(model: model, page: page, box: box, viewer: geometry.size) { editing = nil }
                }
            }
        }
        // Another caption came on screen (the playhead moved, or the edit made new ones).
        .onChange(of: model.currentCaption?.id) { _, id in
            if editing != id { editing = nil }
        }
    }
}

/// Typing a caption's words on the picture: a box just under the caption (above it near the
/// bottom), so the caption stays in sight. Return saves; Escape puts the words back.
private struct ViewerCaptionEditor: View {
    let model: EditorModel
    let page: CaptionPage
    /// The caption's box in the viewer, in points.
    let box: CGRect
    /// The viewer's size, in points.
    let viewer: CGSize
    let onEnd: () -> Void
    @State private var typing: String?

    var body: some View {
        let width = min(max(box.width, 220), viewer.width - 16)
        let height: CGFloat = 44
        let below = box.maxY + 6 + height <= viewer.height
        CaptionTextField(
            text: page.text,
            startsEditing: true,
            onCommit: { typed in
                let text = typed.trimmingCharacters(in: .whitespacesAndNewlines)
                if text != page.text { model.editCaption(page, text: text) }
            },
            onSplit: { text, offset in model.splitCaption(page, text: text, at: offset) },
            onMerge: { text in model.mergeCaptionWithPrevious(page, text: text) },
            cursor: page.text.count,
            onTextChange: { typing = $0 },
            editingText: typing,
            onEnd: onEnd,
            font: .systemFont(ofSize: NSFont.preferredFont(forTextStyle: .title3).pointSize, weight: .semibold)
        )
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(width: width)
        .background(.black.opacity(0.8), in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.yellow, lineWidth: 2))
        .help("Fix the caption's words. Return when done, Escape to put them back.")
        .accessibilityLabel("Caption words")
        .offset(
            x: min(max(box.midX - width / 2, 8), viewer.width - width - 8),
            y: below ? box.maxY + 6 : max(box.minY - height - 6, 0))
    }
}
