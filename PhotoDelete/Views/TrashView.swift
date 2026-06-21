import SwiftUI
import Photos

struct TrashView: View {
    @EnvironmentObject var trashManager: TrashManager
    @EnvironmentObject var photoManager: PhotoManager
    @Environment(\.dismiss) var dismiss

    @State private var trashedPhotos: [PhotoAsset] = []
    @State private var isDeleting = false
    @State private var showDeleteConfirmation = false
    @State private var showRestoreConfirmation = false
    @State private var showDeleteSelectedConfirmation = false
    @State private var isLoadingPhotos = true
    @State private var isSelecting = false
    @State private var selectedPhotoIDs: Set<String> = []

    private let columns = [
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                if isLoadingPhotos && !trashManager.trashedAssetIDs.isEmpty {
                    VStack(spacing: 12) {
                        ProgressView()
                            .scaleEffect(1.2)
                        Text("Loading photos...")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                } else if trashedPhotos.isEmpty {
                    emptyTrashView
                } else {
                    photoGridView
                }
            }
            .navigationTitle(isSelecting ? "\(selectedPhotoIDs.count) Selected" : "Trash (\(trashedPhotos.count))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        if isSelecting {
                            exitSelectionMode()
                        } else {
                            dismiss()
                        }
                    } label: {
                        Text(isSelecting ? "Cancel" : "Close")
                            .fontWeight(.medium)
                    }
                }

                ToolbarItemGroup(placement: .bottomBar) {
                    Button {
                        if isSelecting {
                            restoreSelected()
                        } else {
                            showRestoreConfirmation = true
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.uturn.backward")
                            Text(isSelecting ? "Restore Selected" : "Restore All")
                        }
                        .font(.subheadline)
                        .fontWeight(.medium)
                    }
                    .disabled(isSelecting ? selectedPhotoIDs.isEmpty : trashedPhotos.isEmpty)

                    Spacer()

                    Button {
                        if isSelecting {
                            showDeleteSelectedConfirmation = true
                        } else {
                            showDeleteConfirmation = true
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "trash.fill")
                            Text(isSelecting ? "Delete Selected" : "Delete All")
                        }
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.red)
                    }
                    .disabled(isSelecting ? selectedPhotoIDs.isEmpty || isDeleting : trashedPhotos.isEmpty || isDeleting)
                }
            }
            .alert("Restore All Photos?", isPresented: $showRestoreConfirmation) {
                Button("Restore", role: .none) { restoreAll() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("All \(trashedPhotos.count) photos will be removed from trash and kept in your library.")
            }
            .alert("Delete All Photos?", isPresented: $showDeleteConfirmation) {
                Button("Delete Permanently", role: .destructive) { deleteAll() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will permanently delete \(trashedPhotos.count) photos from your device. This action cannot be undone.")
            }
            .alert("Delete Selected Photos?", isPresented: $showDeleteSelectedConfirmation) {
                Button("Delete Permanently", role: .destructive) { deleteSelected() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will permanently delete \(selectedPhotoIDs.count) selected photos from your device. This action cannot be undone.")
            }
            .overlay {
                if isDeleting {
                    ZStack {
                        Color.black.opacity(0.4)
                            .ignoresSafeArea()
                        VStack(spacing: 16) {
                            ProgressView()
                                .scaleEffect(1.5)
                                .tint(.white)
                            Text("Deleting...")
                                .font(.headline)
                                .foregroundColor(.white)
                        }
                        .padding(32)
                        .background(.ultraThinMaterial)
                        .cornerRadius(20)
                    }
                }
            }
            .onAppear { loadTrashedPhotos() }
        }
    }

    // MARK: - Empty Trash

    private var emptyTrashView: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color(.systemGray6))
                    .frame(width: 100, height: 100)
                Image(systemName: "trash.slash")
                    .font(.system(size: 40))
                    .foregroundColor(.secondary)
            }
            Text("Trash is empty")
                .font(.title3)
                .fontWeight(.medium)
                .foregroundColor(.secondary)
            Text("Photos you swipe left will appear here")
                .font(.subheadline)
                .foregroundStyle(.tertiary)
        }
    }

    // MARK: - Photo Grid

    private var photoGridView: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 2) {
                ForEach(trashedPhotos) { photo in
                    TrashPhotoCell(
                        photo: photo,
                        photoManager: photoManager,
                        isSelecting: isSelecting,
                        isSelected: selectedPhotoIDs.contains(photo.id),
                        onToggleSelection: {
                            toggleSelection(for: photo.id)
                        },
                        onRestore: {
                            restore(photo)
                        },
                        onSelect: {
                            enterSelectionMode(selecting: photo.id)
                        }
                    )
                }
            }
            .padding(.horizontal, 1)
        }
    }

    // MARK: - Load Trashed Photos

    private func loadTrashedPhotos() {
        let identifiers = trashManager.trashedAssetIDs
        guard !identifiers.isEmpty else {
            trashedPhotos = []
            exitSelectionMode()
            isLoadingPhotos = false
            return
        }

        isLoadingPhotos = true

        DispatchQueue.global(qos: .userInitiated).async {
            let options = PHFetchOptions()
            options.includeHiddenAssets = false
            options.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)

            let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: identifiers, options: options)
            var photos: [PhotoAsset] = []
            fetchResult.enumerateObjects { asset, _, _ in
                photos.append(PhotoAsset(id: asset.localIdentifier, asset: asset))
            }

            DispatchQueue.main.async {
                self.trashedPhotos = photos
                self.selectedPhotoIDs = self.selectedPhotoIDs.intersection(Set(photos.map(\.id)))
                if self.selectedPhotoIDs.isEmpty {
                    self.isSelecting = false
                }
                self.isLoadingPhotos = false
                self.loadThumbnails(for: photos)
            }
        }
    }

    private func loadThumbnails(for photos: [PhotoAsset]) {
        let targetSize = CGSize(width: 300, height: 300)
        for photo in photos {
            photoManager.loadThumbnail(for: photo.asset, targetSize: targetSize) { image in
                DispatchQueue.main.async {
                    if let idx = self.trashedPhotos.firstIndex(where: { $0.id == photo.id }) {
                        self.trashedPhotos[idx].thumbnail = image
                    }
                }
            }
        }
    }

    // MARK: - Actions

    private func restoreAll() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            trashManager.restoreAll()
            trashedPhotos.removeAll()
            exitSelectionMode()
        }
    }

    private func restore(_ photo: PhotoAsset) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            trashManager.restore(assetID: photo.id)
            trashedPhotos.removeAll { $0.id == photo.id }
            selectedPhotoIDs.remove(photo.id)
            if selectedPhotoIDs.isEmpty {
                isSelecting = false
            }
        }
    }

    private func restoreSelected() {
        let ids = selectedPhotoIDs
        guard !ids.isEmpty else { return }

        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            for id in ids {
                trashManager.restore(assetID: id)
            }
            trashedPhotos.removeAll { ids.contains($0.id) }
            exitSelectionMode()
        }
    }

    private func deleteAll() {
        isDeleting = true
        let identifiers = trashManager.trashedAssetIDs
        photoManager.deleteAssets(withIdentifiers: identifiers) { success, _ in
            isDeleting = false
            if success {
                photoManager.clearUndoRecords(forAssetIDs: Set(identifiers))
                withAnimation {
                    trashManager.clearTrash()
                    trashedPhotos.removeAll()
                    exitSelectionMode()
                }
            }
        }
    }

    private func deleteSelected() {
        isDeleting = true
        let identifiers = Array(selectedPhotoIDs)
        let identifierSet = Set(identifiers)

        photoManager.deleteAssets(withIdentifiers: identifiers) { success, _ in
            isDeleting = false
            if success {
                photoManager.clearUndoRecords(forAssetIDs: identifierSet)
                withAnimation {
                    for id in identifiers {
                        trashManager.restore(assetID: id)
                    }
                    trashedPhotos.removeAll { identifierSet.contains($0.id) }
                    exitSelectionMode()
                }
            }
        }
    }

    private func enterSelectionMode(selecting id: String) {
        isSelecting = true
        selectedPhotoIDs.insert(id)
    }

    private func toggleSelection(for id: String) {
        guard isSelecting else {
            enterSelectionMode(selecting: id)
            return
        }

        if selectedPhotoIDs.contains(id) {
            selectedPhotoIDs.remove(id)
        } else {
            selectedPhotoIDs.insert(id)
        }

        if selectedPhotoIDs.isEmpty {
            isSelecting = false
        }
    }

    private func exitSelectionMode() {
        isSelecting = false
        selectedPhotoIDs.removeAll()
    }
}

// MARK: - Trash Photo Cell

struct TrashPhotoCell: View {
    let photo: PhotoAsset
    let photoManager: PhotoManager
    let isSelecting: Bool
    let isSelected: Bool
    let onToggleSelection: () -> Void
    let onRestore: () -> Void
    let onSelect: () -> Void

    @State private var thumbnail: UIImage?

    private var cellSize: CGFloat {
        UIScreen.main.bounds.width / 3 - 2
    }

    var body: some View {
        ZStack {
            if let image = photo.thumbnail ?? thumbnail {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: cellSize, height: cellSize)
                    .clipped()
            } else {
                Rectangle()
                    .fill(Color(.systemGray5))
                    .frame(width: cellSize, height: cellSize)
                    .overlay(
                        ProgressView()
                            .scaleEffect(0.8)
                    )
            }

            if isSelecting {
                Color.black.opacity(isSelected ? 0.28 : 0.0)

                VStack {
                    HStack {
                        Spacer()
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(isSelected ? Color.accentColor : Color.white)
                            .shadow(color: .black.opacity(0.45), radius: 3)
                            .padding(6)
                    }
                    Spacer()
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if isSelecting {
                onToggleSelection()
            }
        }
        .contextMenu {
            Button {
                onRestore()
            } label: {
                Label("Restore", systemImage: "arrow.uturn.backward")
            }

            Button {
                onSelect()
            } label: {
                Label("Select", systemImage: "checkmark.circle")
            }
        }
        .onAppear {
            if photo.thumbnail == nil && thumbnail == nil {
                loadThumbnail()
            }
        }
    }

    private func loadThumbnail() {
        let targetSize = CGSize(width: 300, height: 300)
        photoManager.loadThumbnail(for: photo.asset, targetSize: targetSize) { image in
            DispatchQueue.main.async {
                self.thumbnail = image
            }
        }
    }
}
