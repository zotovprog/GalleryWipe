import SwiftUI

@main
struct GalleryWipeApp: App {
    @StateObject private var photoManager = PhotoManager()
    @StateObject private var trashManager = TrashManager()
    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                MainView()
                    .environmentObject(photoManager)
                    .environmentObject(trashManager)

                if showSplash {
                    SplashView()
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                    withAnimation(.easeOut(duration: 0.4)) {
                        showSplash = false
                    }
                }
            }
        }
    }
}
