import SwiftUI

struct MainView: View {
    @EnvironmentObject var photoManager: PhotoManager
    @EnvironmentObject var trashManager: TrashManager
    @State private var showTrash = false
    @State private var deleteButtonPressed = false
    @State private var keepButtonPressed = false
    @State private var undoButtonPressed = false
    @State private var showAlbumPicker = false
    @State private var showSettings = false
    @State private var showResetProgressAlert = false
    @State private var showReshuffleAlert = false

    var body: some View {
        NavigationStack {
            ZStack {
                // Gradient background
                LinearGradient(
                    colors: [
                        Color(.systemBackground),
                        Color(.systemGroupedBackground)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                switch photoManager.authorizationStatus {
                case .notDetermined:
                    VStack(spacing: 16) {
                        ProgressView()
                            .scaleEffect(1.5)
                        Text("Requesting access...")
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }

                case .authorized, .limited:
                    if photoManager.isLoading {
                        VStack(spacing: 16) {
                            ProgressView()
                                .scaleEffect(1.5)
                            Text("Loading photos...")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }
                    } else if photoManager.currentBatch.isEmpty {
                        emptyStateView
                    } else {
                        cardStackView
                    }

                case .denied, .restricted:
                    PermissionDeniedView()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    settingsButton
                }
                ToolbarItem(placement: .principal) {
                    Button {
                        photoManager.fetchAvailableAlbums()
                        showAlbumPicker = true
                    } label: {
                        HStack(spacing: 4) {
                            VStack(spacing: 1) {
                                Text("GalleryWipe")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .foregroundColor(.primary)
                                Text(photoManager.selectedAlbum.title)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            Image(systemName: "chevron.down")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(.secondary)
                        }
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    trashButton
                }
            }
            .sheet(isPresented: $showTrash) {
                TrashView()
            }
            .sheet(isPresented: $showAlbumPicker) {
                AlbumPickerView()
            }
            .sheet(isPresented: $showSettings) {
                settingsView
            }
            .alert("Reset Review Progress?", isPresented: $showResetProgressAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Reset", role: .destructive) {
                    photoManager.resetProgress()
                }
            } message: {
                Text("You will start reviewing the current album from the beginning.")
            }
            .alert("Reshuffle Random Order?", isPresented: $showReshuffleAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Reshuffle", role: .destructive) {
                    photoManager.reshuffle()
                }
            } message: {
                Text("This keeps Random mode and creates a new random order from the beginning.")
            }
            .onAppear {
                if photoManager.authorizationStatus == .notDetermined {
                    photoManager.requestAuthorization()
                }
            }
        }
    }

    // MARK: - Settings

    private var settingsButton: some View {
        Button {
            showSettings = true
        } label: {
            Image(systemName: "gearshape")
                .font(.system(size: 16, weight: .semibold))
        }
    }

    private var settingsView: some View {
        NavigationStack {
            List {
                Section("Photo Order") {
                    ForEach(PhotoReviewOrderMode.allCases) { mode in
                        Button {
                            photoManager.setReviewOrderMode(mode)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: mode.systemImage)
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(.accentColor)
                                    .frame(width: 28)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(mode.title)
                                        .font(.body)
                                        .foregroundColor(.primary)
                                    Text(mode.subtitle)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }

                                Spacer()

                                if photoManager.reviewOrderMode == mode {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundColor(.accentColor)
                                }
                            }
                        }
                    }
                }

                Section("Actions") {
                    if photoManager.reviewOrderMode == .random {
                        Button {
                            showReshuffleAlert = true
                        } label: {
                            Label("Reshuffle Random Order", systemImage: "shuffle")
                        }
                    }

                    Button(role: .destructive) {
                        showResetProgressAlert = true
                    } label: {
                        Label("Reset Review Progress", systemImage: "arrow.clockwise")
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        showSettings = false
                    }
                }
            }
        }
    }

    // MARK: - Trash Button with Badge

    private var trashButton: some View {
        Button {
            showTrash = true
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "trash")
                if trashManager.trashCount > 0 {
                    Text("\(trashManager.trashCount)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(Color.red)
                        )
                }
            }
        }
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(Color(.systemGray6))
                    .frame(width: 120, height: 120)
                Image(systemName: "photo.stack")
                    .font(.system(size: 48))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.purple, .blue],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }

            Text("All Done!")
                .font(.title)
                .fontWeight(.bold)

            Text("No more photos to review")
                .font(.body)
                .foregroundColor(.secondary)

            if trashManager.trashCount > 0 {
                VStack(spacing: 12) {
                    Text("\(trashManager.trashCount) photos in trash")
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    Button {
                        showTrash = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "trash")
                            Text("Review Trash")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [.red, .orange],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                        )
                    }
                }
                .padding(.top, 8)
            }

            // Undo in empty state
            if photoManager.canUndo {
                Button {
                    performUndo()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.uturn.backward")
                        Text("Undo Last")
                    }
                    .font(.subheadline)
                    .fontWeight(.medium)
                }
                .padding(.top, 4)
            }

            // Start over in empty state
            Button {
                photoManager.resetProgress()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.clockwise")
                    Text("Start Over")
                }
                .font(.headline)
                .foregroundColor(.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [.purple, .blue],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                )
            }
            .padding(.top, 8)
        }
    }

    // MARK: - Card Stack

    /// Visible cards: up to 3 from the batch
    private var visibleCards: [PhotoAsset] {
        Array(photoManager.currentBatch.prefix(3))
    }

    private var cardStackView: some View {
        VStack(spacing: 0) {
            // Progress bar
            VStack(spacing: 6) {
                HStack {
                    Text("\(photoManager.reviewedCount) reviewed")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(photoManager.totalCount) total")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color(.systemGray5))
                            .frame(height: 4)
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [.blue, .purple],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(
                                width: photoManager.totalCount > 0
                                    ? geo.size.width * CGFloat(photoManager.reviewedCount) / CGFloat(photoManager.totalCount)
                                    : 0,
                                height: 4
                            )
                            .animation(.easeInOut(duration: 0.3), value: photoManager.reviewedCount)
                    }
                }
                .frame(height: 4)
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)

            Spacer()

            // Card stack — unified ForEach for smooth queue transitions
            ZStack {
                ForEach(Array(visibleCards.enumerated().reversed()), id: \.element.stableID) { index, photoAsset in
                    let isTop = (index == 0)
                    let darkenAmount = isTop ? 0.0 : min(0.7, CGFloat(index) * 0.2 + 0.1)

                    CardSwipeView(
                        photoAsset: photoAsset,
                        isInteractive: isTop
                    ) { direction in
                        handleSwipe(photo: photoAsset, direction: direction)
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Color.black.opacity(darkenAmount))
                            .allowsHitTesting(false)
                    )
                    .scaleEffect(1.0 - CGFloat(index) * 0.04)
                    .offset(y: CGFloat(index) * 8)
                    .zIndex(Double(visibleCards.count - index))
                    .allowsHitTesting(isTop)
                }
            }
            .animation(.spring(response: 0.5, dampingFraction: 0.78), value: visibleCards.map(\.stableID))

            Spacer()

            // Action buttons — 3 buttons: Delete, Undo, Keep
            HStack(spacing: 20) {
                // Delete button
                ActionButton(
                    systemImage: "xmark",
                    gradient: [Color.red.opacity(0.8), Color.red],
                    shadowColor: .red,
                    size: 64,
                    isPressed: $deleteButtonPressed
                ) {
                    if let top = visibleCards.first {
                        let generator = UIImpactFeedbackGenerator(style: .medium)
                        generator.impactOccurred()
                        handleSwipe(photo: top, direction: .left)
                    }
                }

                // Undo button (smaller, center)
                ActionButton(
                    systemImage: "arrow.uturn.backward",
                    gradient: photoManager.canUndo
                        ? [Color.orange, Color.yellow]
                        : [Color.gray.opacity(0.4), Color.gray.opacity(0.3)],
                    shadowColor: photoManager.canUndo ? .orange : .clear,
                    size: 48,
                    isPressed: $undoButtonPressed
                ) {
                    if photoManager.canUndo {
                        let generator = UIImpactFeedbackGenerator(style: .light)
                        generator.impactOccurred()
                        performUndo()
                    }
                }
                .opacity(photoManager.canUndo ? 1.0 : 0.4)

                // Keep button
                ActionButton(
                    systemImage: "heart.fill",
                    gradient: [Color.green, Color.mint],
                    shadowColor: .green,
                    size: 64,
                    isPressed: $keepButtonPressed
                ) {
                    if let top = visibleCards.first {
                        let generator = UIImpactFeedbackGenerator(style: .medium)
                        generator.impactOccurred()
                        handleSwipe(photo: top, direction: .right)
                    }
                }
            }
            .padding(.bottom, 24)
        }
    }

    // MARK: - Actions

    private func handleSwipe(photo: PhotoAsset, direction: SwipeDirection) {
        // Push to undo stack before removing
        photoManager.pushUndo(record: SwipeRecord(photo: photo, direction: direction))

        if direction == .left {
            trashManager.moveToTrash(assetID: photo.id)
        }
        photoManager.removeFromBatch(assetID: photo.id)
        checkAndLoadMore()
    }

    private func performUndo() {
        guard let record = photoManager.popUndo() else { return }

        // If it was trashed, restore from trash
        if record.direction == .left {
            trashManager.restore(assetID: record.photo.id)
        }

        // Put photo back at front of batch
        photoManager.restoreToBatch(photo: record.photo)

        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    private func checkAndLoadMore() {
        if photoManager.currentBatch.count < 5 {
            photoManager.loadNextBatch()
        }
    }
}

// MARK: - Beautiful Action Button

struct ActionButton: View {
    let systemImage: String
    let gradient: [Color]
    let shadowColor: Color
    let size: CGFloat
    @Binding var isPressed: Bool
    let action: () -> Void

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.2, dampingFraction: 0.5)) {
                isPressed = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation(.spring(response: 0.2, dampingFraction: 0.5)) {
                    isPressed = false
                }
            }
            action()
        } label: {
            ZStack {
                // Outer glow
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [shadowColor.opacity(0.3), shadowColor.opacity(0)],
                            center: .center,
                            startRadius: size / 2 - 4,
                            endRadius: size / 2 + 12
                        )
                    )
                    .frame(width: size + 20, height: size + 20)

                // Main circle
                Circle()
                    .fill(
                        LinearGradient(
                            colors: gradient,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: size, height: size)
                    .shadow(color: shadowColor.opacity(0.4), radius: 8, y: 4)

                // Icon
                Image(systemName: systemImage)
                    .font(.system(size: size * 0.38, weight: .bold))
                    .foregroundColor(.white)
            }
            .scaleEffect(isPressed ? 0.85 : 1.0)
        }
        .buttonStyle(.plain)
    }
}
