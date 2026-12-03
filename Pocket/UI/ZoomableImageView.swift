import SwiftUI
import UIKit

/// A reference picture you can pinch and double-tap to zoom (ADR 0331 D2), the way the PDF viewer
/// already zooms. ADR 0167 had pictures shown at card size with no zoom; a photo of a tab page could
/// not be read on a phone, so that decision was reversed.
///
/// `UIScrollView` does the zooming, because it already has what a picture reader needs and SwiftUI's
/// gestures would have to rebuild: zoom about the fingers, a bounce at either limit, panning once
/// zoomed, and momentum. The arithmetic for a double tap is `ImageZoom`, which is unit-tested.
struct ZoomableImageView: UIViewRepresentable {
    let image: UIImage
    /// What VoiceOver reads for the picture: its title (ADR 0167 phase 2 decision 4).
    let accessibilityLabel: String

    func makeUIView(context: Context) -> ZoomingImageScrollView {
        ZoomingImageScrollView(image: image, label: accessibilityLabel)
    }

    func updateUIView(_ view: ZoomingImageScrollView, context: Context) {
        view.show(image, label: accessibilityLabel)
    }
}

/// The scroll view behind `ZoomableImageView`. At rest the picture fills it, fitted whole; zoomed, the
/// scroll view's own transform does the rest.
final class ZoomingImageScrollView: UIScrollView, UIScrollViewDelegate {
    private let imageView = UIImageView()

    init(image: UIImage, label: String) {
        super.init(frame: .zero)
        delegate = self
        minimumZoomScale = 1
        maximumZoomScale = ImageZoom.maximumScale
        showsVerticalScrollIndicator = false
        showsHorizontalScrollIndicator = false
        decelerationRate = .fast
        contentInsetAdjustmentBehavior = .never

        imageView.contentMode = .scaleAspectFit
        imageView.isAccessibilityElement = true
        imageView.accessibilityTraits = .image
        addSubview(imageView)

        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(doubleTapped(_:)))
        doubleTap.numberOfTapsRequired = 2
        addGestureRecognizer(doubleTap)

        show(image, label: label)
    }

    required init?(coder: NSCoder) {
        return nil
    }

    /// A different picture starts unzoomed; the same one keeps where the player had got to.
    func show(_ image: UIImage, label: String) {
        if imageView.image !== image {
            imageView.image = image
            setZoomScale(minimumZoomScale, animated: false)
        }
        imageView.accessibilityLabel = label
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // Only at rest: while zoomed, the frame carries the zoom transform and resetting it would jump.
        guard zoomScale <= minimumZoomScale, imageView.bounds.size != bounds.size else { return }
        imageView.frame = CGRect(origin: .zero, size: bounds.size)
        contentSize = bounds.size
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        imageView
    }

    @objc private func doubleTapped(_ tap: UITapGestureRecognizer) {
        if ImageZoom.doubleTapZoomsIn(currentScale: zoomScale, minimumScale: minimumZoomScale) {
            let target = ImageZoom.rect(centredOn: tap.location(in: imageView),
                                        scale: ImageZoom.doubleTapScale, in: imageView.bounds.size)
            zoom(to: target, animated: true)
        } else {
            setZoomScale(minimumZoomScale, animated: true)
        }
    }
}
