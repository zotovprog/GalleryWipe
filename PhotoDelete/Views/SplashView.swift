import SwiftUI

struct SplashView: View {
    @State private var iconScale: CGFloat = 0.5
    @State private var iconOpacity: Double = 0
    @State private var textOpacity: Double = 0
    @State private var spinnerOpacity: Double = 0

    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()

            RadialGradient(
                colors: [
                    Color.cyan.opacity(0.28),
                    Color.clear
                ],
                center: UnitPoint(x: 0.52, y: 0.38),
                startRadius: 0,
                endRadius: 320
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [
                    Color.green.opacity(0.18),
                    Color.clear
                ],
                center: UnitPoint(x: 0.78, y: 0.67),
                startRadius: 0,
                endRadius: 180
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [
                    Color.red.opacity(0.14),
                    Color.clear
                ],
                center: UnitPoint(x: 0.24, y: 0.68),
                startRadius: 0,
                endRadius: 180
            )
            .ignoresSafeArea()

            VStack(spacing: 28) {
                Image("GalleryWipeIcon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 156, height: 156)
                    .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
                    .shadow(color: .cyan.opacity(0.55), radius: 28)
                    .shadow(color: .green.opacity(0.22), radius: 48)
                    .scaleEffect(iconScale)
                    .opacity(iconOpacity)

                Text("GalleryWipe")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .shadow(color: .cyan.opacity(0.7), radius: 12)
                    .opacity(textOpacity)

                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(1.2)
                    .shadow(color: .cyan.opacity(0.7), radius: 10)
                    .opacity(spinnerOpacity)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                iconScale = 1.0
                iconOpacity = 1.0
            }
            withAnimation(.easeOut(duration: 0.5).delay(0.3)) {
                textOpacity = 1.0
            }
            withAnimation(.easeOut(duration: 0.4).delay(0.6)) {
                spinnerOpacity = 1.0
            }
        }
    }
}
