import SwiftUI
import Photos

struct AlbumPickerView: View {
    @EnvironmentObject var photoManager: PhotoManager
    @Environment(\.dismiss) var dismiss

    @State private var albumToSwitchTo: AlbumInfo?
    @State private var showSwitchConfirmation = false

    var body: some View {
        NavigationStack {
            Group {
                if photoManager.availableAlbums.isEmpty {
                    VStack(spacing: 12) {
                        ProgressView()
                            .scaleEffect(1.2)
                        Text("Loading albums...")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                } else {
                    albumListView
                }
            }
            .navigationTitle("Select Album")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Text("Close")
                            .fontWeight(.medium)
                    }
                }
            }
            .alert("Switch Album?", isPresented: $showSwitchConfirmation) {
                Button("Cancel", role: .cancel) {
                    albumToSwitchTo = nil
                }
                Button("Switch", role: .destructive) {
                    if let album = albumToSwitchTo {
                        photoManager.selectAlbum(album)
                        dismiss()
                    }
                }
            } message: {
                Text("This will reset your current progress and start reviewing photos from \"\(albumToSwitchTo?.title ?? "")\".")
            }
            .onAppear {
                if photoManager.availableAlbums.isEmpty {
                    photoManager.fetchAvailableAlbums()
                }
            }
        }
    }

    // MARK: - Album List

    private var albumListView: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(photoManager.availableAlbums) { album in
                    AlbumRow(
                        album: album,
                        isSelected: album.id == photoManager.selectedAlbum.id,
                        photoManager: photoManager
                    )
                    .contentShape(Rectangle())
                    .onTapGesture {
                        handleAlbumTap(album)
                    }

                    Divider()
                        .padding(.leading, 80)
                }
            }
        }
    }

    // MARK: - Actions

    private func handleAlbumTap(_ album: AlbumInfo) {
        if album.id == photoManager.selectedAlbum.id {
            // Already selected — just close
            dismiss()
        } else {
            albumToSwitchTo = album
            showSwitchConfirmation = true
        }
    }
}

// MARK: - Album Row

struct AlbumRow: View {
    let album: AlbumInfo
    let isSelected: Bool
    let photoManager: PhotoManager

    @State private var coverImage: UIImage?

    var body: some View {
        HStack(spacing: 14) {
            // Cover thumbnail
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color(.systemGray5))
                    .frame(width: 60, height: 60)

                if let image = coverImage {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 60, height: 60)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                } else {
                    Image(systemName: albumIcon)
                        .font(.system(size: 22))
                        .foregroundColor(.secondary)
                }
            }

            // Title and count
            VStack(alignment: .leading, spacing: 3) {
                Text(album.title)
                    .font(.body)
                    .fontWeight(isSelected ? .semibold : .regular)
                    .foregroundColor(.primary)
                    .lineLimit(1)

                Text("\(album.photoCount) photos")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Checkmark if selected
            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 22))
                    .foregroundColor(.purple)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(isSelected ? Color(.systemGray6) : Color.clear)
        .onAppear {
            loadCover()
        }
    }

    /// System icon based on album type
    private var albumIcon: String {
        if album.isAllPhotos {
            return "photo.on.rectangle.angled"
        }
        switch album.collectionSubtype {
        case .smartAlbumFavorites:
            return "heart.fill"
        case .smartAlbumScreenshots:
            return "camera.viewfinder"
        case .smartAlbumSelfPortraits:
            return "person.crop.circle"
        case .smartAlbumPanoramas:
            return "pano"
        case .smartAlbumLivePhotos:
            return "livephoto"
        case .smartAlbumBursts:
            return "square.stack.3d.down.right"
        default:
            return "rectangle.stack"
        }
    }

    private func loadCover() {
        guard coverImage == nil else { return }

        DispatchQueue.global(qos: .userInitiated).async {
            let fetchOptions = PHFetchOptions()
            fetchOptions.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
            fetchOptions.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)
            fetchOptions.fetchLimit = 1

            let assets: PHFetchResult<PHAsset>

            if album.isAllPhotos {
                assets = PHAsset.fetchAssets(with: fetchOptions)
            } else {
                let collections = PHAssetCollection.fetchAssetCollections(
                    withLocalIdentifiers: [album.id], options: nil
                )
                guard let collection = collections.firstObject else { return }
                assets = PHAsset.fetchAssets(in: collection, options: fetchOptions)
            }

            guard let firstAsset = assets.firstObject else { return }

            let targetSize = CGSize(width: 180, height: 180)
            photoManager.loadThumbnail(for: firstAsset, targetSize: targetSize) { image in
                DispatchQueue.main.async {
                    self.coverImage = image
                }
            }
        }
    }
}
