import CoreGraphics

/// How a reference picture zooms (ADR 0331 D2): pinch between the resting size and `maximumScale`, and a
/// double tap that goes in at the spot tapped, or back out to the whole picture.
///
/// Pure and free of UIKit, so the arithmetic a double tap depends on is unit-tested; the scroll view
/// that does the zooming is `ZoomableImageView`.
enum ImageZoom {

    /// How far a pinch can go. Past the picture's own pixels it softens, but a stored picture is capped
    /// at 2048 px (`ReferenceAttachmentStore.maxPixelSize`) and some arrive smaller, so the limit is
    /// about reading a fret number off a page, not about staying sharp.
    static let maximumScale: CGFloat = 4

    /// Where a double tap takes you: close enough to read one line of a tab page across a phone.
    static let doubleTapScale: CGFloat = 2.5

    /// Whether a double tap at `currentScale` zooms in. At rest it does; anywhere else it goes back out,
    /// so a second double tap always undoes the first.
    static func doubleTapZoomsIn(currentScale: CGFloat, minimumScale: CGFloat) -> Bool {
        currentScale <= minimumScale + 0.01
    }

    /// The part of the picture to fill the view with so that `point` sits in the middle at `scale`.
    /// `point` and `size` are in the picture view's own, unzoomed coordinates. Near an edge the rect is
    /// pushed back inside rather than showing past the picture.
    static func rect(centredOn point: CGPoint, scale: CGFloat, in size: CGSize) -> CGRect {
        let scale = max(scale, 1)
        let width = size.width / scale
        let height = size.height / scale
        let originX = min(max(0, point.x - width / 2), size.width - width)
        let originY = min(max(0, point.y - height / 2), size.height - height)
        return CGRect(x: originX, y: originY, width: width, height: height)
    }
}
