import SwiftUI

struct CardView: View {
    let photoAsset: PhotoAsset
    let swipeProgress: CGFloat

    /// Consider image "low quality" if either dimension is under 200px
    private var isLowQuality: Bool {
        guard let thumb = photoAsset.thumbnail else { return false }
        return thumb.size.width < 200 || thumb.size.height < 200
    }

    var body: some View {
        ZStack {
            // Photo
            if let thumbnail = photoAsset.thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .blur(radius: isLowQuality ? 12 : 0)

                // Loading overlay on top of blurred low-quality preview
                if isLowQuality {
                    ZStack {
                        Color.black.opacity(0.15)
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(1.3)
                    }
                }
            } else {
                // No image at all — placeholder
                ZStack {
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [Color(.systemGray5), Color(.systemGray4)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    VStack(spacing: 12) {
                        Image(systemName: "photo")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary)
                        ProgressView()
                    }
                }
            }

            // Color tint overlay based on swipe direction
            if swipeProgress > 0 {
                Color.green.opacity(Double(swipeProgress) * 0.25)
            } else if swipeProgress < 0 {
                Color.red.opacity(Double(-swipeProgress) * 0.25)
            }

            // Swipe indicators overlay
            VStack {
                HStack {
                    // KEEP indicator (shows when swiping right)
                    SwipeIndicator(text: "KEEP", color: .green,
                                   systemImage: "heart.fill")
                        .opacity(Double(max(0, swipeProgress)) * 2.5)
                        .scaleEffect(0.8 + Double(max(0, swipeProgress)) * 0.4)
                        .rotationEffect(.degrees(-12))
                        .padding(.leading, 24)

                    Spacer()

                    // DELETE indicator (shows when swiping left)
                    SwipeIndicator(text: "DELETE", color: .red,
                                   systemImage: "xmark")
                        .opacity(Double(max(0, -swipeProgress)) * 2.5)
                        .scaleEffect(0.8 + Double(max(0, -swipeProgress)) * 0.4)
                        .rotationEffect(.degrees(12))
                        .padding(.trailing, 24)
                }
                .padding(.top, 40)

                Spacer()

                // Photo info at bottom (only show for HQ images)
                if let thumbnail = photoAsset.thumbnail, !isLowQuality {
                    HStack {
                        Spacer()
                        Text("\(Int(thumbnail.size.width))x\(Int(thumbnail.size.height))")
                            .font(.caption2)
                            .fontWeight(.medium)
                            .foregroundColor(.white.opacity(0.8))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(
                                Capsule()
                                    .fill(Color.black.opacity(0.4))
                            )
                    }
                    .padding(.trailing, 16)
                    .padding(.bottom, 16)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.15), radius: 12, x: 0, y: 6)
    }
}

// MARK: - Swipe Indicator Badge

struct SwipeIndicator: View {
    let text: String
    let color: Color
    let systemImage: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.title2)
                .fontWeight(.bold)
            Text(text)
                .font(.title3)
                .fontWeight(.heavy)
                .tracking(1)
        }
        .foregroundColor(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            Capsule()
                .fill(color.opacity(0.9))
                .shadow(color: color.opacity(0.5), radius: 8)
        )
    }
}
