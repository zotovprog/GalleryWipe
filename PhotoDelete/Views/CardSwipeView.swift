import SwiftUI

// MARK: - Clamped Extension

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}

// MARK: - Card Swipe View

struct CardSwipeView: View {
    let photoAsset: PhotoAsset
    var isInteractive: Bool = true
    let onSwiped: (SwipeDirection) -> Void

    @State private var offset: CGSize = .zero
    @State private var hasTriggeredHaptic = false
    @State private var isDragging = false

    private let swipeThreshold: CGFloat = 120.0
    private let maxRotation: Double = 15.0

    private var swipeProgress: CGFloat {
        guard isInteractive else { return 0 }
        let halfWidth = UIScreen.main.bounds.width / 2
        return (offset.width / halfWidth).clamped(to: -1.0...1.0)
    }

    private var rotationAngle: Double {
        guard isInteractive else { return 0 }
        return Double(offset.width / 18.0).clamped(to: -maxRotation...maxRotation)
    }

    var body: some View {
        CardView(photoAsset: photoAsset, swipeProgress: swipeProgress)
            .frame(
                width: UIScreen.main.bounds.width - 40,
                height: UIScreen.main.bounds.height * 0.58
            )
            .offset(x: isInteractive ? offset.width : 0,
                    y: isInteractive ? offset.height * 0.2 : 0)
            .rotationEffect(.degrees(rotationAngle))
            .gesture(
                DragGesture()
                    .onChanged { gesture in
                        guard isInteractive else { return }
                        isDragging = true
                        offset = gesture.translation

                        let pastThreshold = abs(gesture.translation.width) > swipeThreshold
                        if pastThreshold && !hasTriggeredHaptic {
                            let generator = UIImpactFeedbackGenerator(style: .light)
                            generator.impactOccurred()
                            hasTriggeredHaptic = true
                        } else if !pastThreshold {
                            hasTriggeredHaptic = false
                        }
                    }
                    .onEnded { gesture in
                        guard isInteractive else { return }
                        isDragging = false
                        handleSwipeEnd(translation: gesture.translation,
                                       velocity: gesture.predictedEndTranslation)
                    }
            )
            .animation(isDragging ? nil : .interpolatingSpring(stiffness: 180, damping: 18), value: offset)
    }

    private func handleSwipeEnd(translation: CGSize, velocity: CGSize) {
        let velocityThreshold: CGFloat = 500
        let shouldSwipeLeft = translation.width < -swipeThreshold || velocity.width < -velocityThreshold
        let shouldSwipeRight = translation.width > swipeThreshold || velocity.width > velocityThreshold

        if shouldSwipeLeft {
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.warning)
            offset = CGSize(width: -1000, height: translation.height * 0.5)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                onSwiped(.left)
            }
        } else if shouldSwipeRight {
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
            offset = CGSize(width: 1000, height: translation.height * 0.5)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                onSwiped(.right)
            }
        } else {
            offset = .zero
            hasTriggeredHaptic = false
        }
    }
}
