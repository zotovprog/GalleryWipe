import Photos
import UIKit
import SwiftUI

enum PhotoAccessStatus {
    case notDetermined
    case authorized
    case limited
    case denied
    case restricted
}

/// Direction of a card swipe action
enum SwipeDirection {
    case left, right
}

enum PhotoReviewOrderMode: String, CaseIterable, Identifiable {
    case newestFirst
    case oldestFirst
    case random

    var id: String { rawValue }

    var title: String {
        switch self {
        case .newestFirst:
            return "Newest First"
        case .oldestFirst:
            return "Oldest First"
        case .random:
            return "Random"
        }
    }

    var subtitle: String {
        switch self {
        case .newestFirst:
            return "Review recent photos before older ones"
        case .oldestFirst:
            return "Review older photos before recent ones"
        case .random:
            return "Review photos in a shuffled order"
        }
    }

    var systemImage: String {
        switch self {
        case .newestFirst:
            return "arrow.down.to.line"
        case .oldestFirst:
            return "arrow.up.to.line"
        case .random:
            return "shuffle"
        }
    }
}

/// Stores info about a swiped card for undo
struct SwipeRecord {
    let photo: PhotoAsset
    let direction: SwipeDirection
}

class PhotoManager: ObservableObject {
    @Published var authorizationStatus: PhotoAccessStatus = .notDetermined
    @Published var isLoading: Bool = false
    @Published var currentBatch: [PhotoAsset] = []

    /// Undo history stack
    @Published var undoStack: [SwipeRecord] = []

    /// Currently selected album
    @Published var selectedAlbum: AlbumInfo = .allPhotos

    /// Available albums for the picker
    @Published var availableAlbums: [AlbumInfo] = []

    /// Current order used when reviewing photos
    @Published var reviewOrderMode: PhotoReviewOrderMode = .random

    private let imageManager = PHCachingImageManager()
    private let fetchBatchSize = 20
    private(set) var currentIndex = 0
    private var shuffledIndices: [Int] = []
    private var fetchResult: PHFetchResult<PHAsset>?

    private let maxUndoHistory = 20

    // UserDefaults keys for session persistence
    private let kShuffledIndices = "photoManager_shuffledIndices"
    private let kCurrentIndex = "photoManager_currentIndex"
    private let kSessionPhotoCount = "photoManager_sessionPhotoCount"
    private let kSelectedAlbumID = "photoManager_selectedAlbumID"
    private let kReviewOrderMode = "photoManager_reviewOrderMode"

    var totalCount: Int {
        fetchResult?.count ?? 0
    }

    var reviewedCount: Int {
        max(0, currentIndex - currentBatch.count)
    }

    var canUndo: Bool {
        !undoStack.isEmpty
    }

    private static func makeImageFetchOptions(sortByCreationDate: Bool = false) -> PHFetchOptions {
        let options = PHFetchOptions()
        options.includeHiddenAssets = false
        options.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)
        if sortByCreationDate {
            options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        }
        return options
    }

    // MARK: - Authorization

    func requestAuthorization() {
        let currentStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        if currentStatus == .notDetermined {
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { [weak self] status in
                DispatchQueue.main.async {
                    self?.mapAuthorizationStatus(status)
                    if status == .authorized || status == .limited {
                        self?.restoreReviewOrderMode()
                        self?.restoreSelectedAlbum()
                        self?.fetchPhotos()
                    }
                }
            }
        } else {
            mapAuthorizationStatus(currentStatus)
            if currentStatus == .authorized || currentStatus == .limited {
                restoreReviewOrderMode()
                restoreSelectedAlbum()
                fetchPhotos()
            }
        }
    }

    private func mapAuthorizationStatus(_ status: PHAuthorizationStatus) {
        switch status {
        case .notDetermined:
            authorizationStatus = .notDetermined
        case .restricted:
            authorizationStatus = .restricted
        case .denied:
            authorizationStatus = .denied
        case .authorized:
            authorizationStatus = .authorized
        case .limited:
            authorizationStatus = .limited
        @unknown default:
            authorizationStatus = .denied
        }
    }

    // MARK: - Review Order

    func restoreReviewOrderMode() {
        guard let rawValue = UserDefaults.standard.string(forKey: kReviewOrderMode),
              let savedMode = PhotoReviewOrderMode(rawValue: rawValue) else {
            reviewOrderMode = .random
            return
        }

        reviewOrderMode = savedMode
    }

    func setReviewOrderMode(_ mode: PhotoReviewOrderMode) {
        guard mode != reviewOrderMode else { return }
        reviewOrderMode = mode
        UserDefaults.standard.set(mode.rawValue, forKey: kReviewOrderMode)
        resetProgress()
    }

    // MARK: - Album Selection

    /// Restore the previously selected album from UserDefaults
    func restoreSelectedAlbum() {
        guard let savedID = UserDefaults.standard.string(forKey: kSelectedAlbumID),
              savedID != AlbumInfo.allPhotos.id else {
            selectedAlbum = .allPhotos
            return
        }

        // Verify the album still exists
        let collections = PHAssetCollection.fetchAssetCollections(
            withLocalIdentifiers: [savedID], options: nil
        )
        if let collection = collections.firstObject {
            let count = PHAsset.fetchAssets(in: collection, options: Self.makeImageFetchOptions()).count
            selectedAlbum = AlbumInfo(
                id: collection.localIdentifier,
                title: collection.localizedTitle ?? "Untitled",
                photoCount: count,
                collectionType: collection.assetCollectionType,
                collectionSubtype: collection.assetCollectionSubtype
            )
        } else {
            // Album was deleted externally — fallback
            selectedAlbum = .allPhotos
            UserDefaults.standard.removeObject(forKey: kSelectedAlbumID)
        }
    }

    private func saveSelectedAlbum() {
        UserDefaults.standard.set(selectedAlbum.id, forKey: kSelectedAlbumID)
    }

    /// Switch to a different album — resets all progress
    func selectAlbum(_ album: AlbumInfo) {
        guard album.id != selectedAlbum.id else { return }
        selectedAlbum = album

        // Reset everything (like reshuffle but also changes data source)
        currentBatch.removeAll()
        undoStack.removeAll()
        clearSession()
        saveSelectedAlbum()

        // Re-fetch from the new album
        fetchPhotos()
    }

    /// Fetch all available albums for the picker
    func fetchAvailableAlbums() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            var albums: [AlbumInfo] = []

            let imageFilter = Self.makeImageFetchOptions()

            // 1. "All Photos" — always first
            let allCount = PHAsset.fetchAssets(with: imageFilter).count
            let allPhotos = AlbumInfo(
                id: AlbumInfo.allPhotos.id,
                title: "All Photos",
                photoCount: allCount,
                collectionType: .smartAlbum,
                collectionSubtype: .smartAlbumUserLibrary
            )
            albums.append(allPhotos)

            // 2. Smart albums (Favorites, Screenshots, Selfies, etc.)
            let smartAlbumSubtypes: [PHAssetCollectionSubtype] = [
                .smartAlbumFavorites,
                .smartAlbumScreenshots,
                .smartAlbumSelfPortraits,
                .smartAlbumPanoramas,
                .smartAlbumLivePhotos,
                .smartAlbumBursts
            ]

            for subtype in smartAlbumSubtypes {
                let collections = PHAssetCollection.fetchAssetCollections(
                    with: .smartAlbum, subtype: subtype, options: nil
                )
                collections.enumerateObjects { collection, _, _ in
                    let count = PHAsset.fetchAssets(in: collection, options: imageFilter).count
                    if count > 0 {
                        albums.append(AlbumInfo(
                            id: collection.localIdentifier,
                            title: collection.localizedTitle ?? "Untitled",
                            photoCount: count,
                            collectionType: collection.assetCollectionType,
                            collectionSubtype: collection.assetCollectionSubtype
                        ))
                    }
                }
            }

            // 3. User-created albums
            let userAlbums = PHAssetCollection.fetchAssetCollections(
                with: .album, subtype: .any, options: nil
            )
            userAlbums.enumerateObjects { collection, _, _ in
                let count = PHAsset.fetchAssets(in: collection, options: imageFilter).count
                if count > 0 {
                    albums.append(AlbumInfo(
                        id: collection.localIdentifier,
                        title: collection.localizedTitle ?? "Untitled",
                        photoCount: count,
                        collectionType: collection.assetCollectionType,
                        collectionSubtype: collection.assetCollectionSubtype
                    ))
                }
            }

            DispatchQueue.main.async {
                self?.availableAlbums = albums
            }
        }
    }

    // MARK: - Fetch Photos

    func fetchPhotos() {
        isLoading = true
        let album = selectedAlbum

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let options = Self.makeImageFetchOptions(sortByCreationDate: true)

            let result: PHFetchResult<PHAsset>

            if album.isAllPhotos {
                result = PHAsset.fetchAssets(with: options)
            } else {
                // Fetch from specific album
                let collections = PHAssetCollection.fetchAssetCollections(
                    withLocalIdentifiers: [album.id], options: nil
                )
                if let collection = collections.firstObject {
                    result = PHAsset.fetchAssets(in: collection, options: options)
                } else {
                    // Album deleted externally — fallback to All Photos
                    DispatchQueue.main.async {
                        self?.selectedAlbum = .allPhotos
                        self?.saveSelectedAlbum()
                    }
                    result = PHAsset.fetchAssets(with: options)
                }
            }

            DispatchQueue.main.async {
                self?.fetchResult = result
                if self?.restoreSession() == true {
                    // Session restored successfully
                } else {
                    self?.prepareOrder()
                }
                self?.loadNextBatch()
                self?.isLoading = false
            }
        }
    }

    // MARK: - Order and Batch

    private func prepareOrder() {
        guard let fetchResult = fetchResult else { return }
        switch reviewOrderMode {
        case .newestFirst:
            shuffledIndices = Array(0..<fetchResult.count)
        case .oldestFirst:
            shuffledIndices = Array(0..<fetchResult.count).reversed()
        case .random:
            shuffledIndices = Array(0..<fetchResult.count).shuffled()
        }
        currentIndex = 0
        saveSession()
    }

    // MARK: - Session Persistence

    private func saveSession() {
        let defaults = UserDefaults.standard
        defaults.set(shuffledIndices, forKey: kShuffledIndices)
        let resumeIndex = max(0, currentIndex - currentBatch.count)
        defaults.set(resumeIndex, forKey: kCurrentIndex)
        defaults.set(fetchResult?.count ?? 0, forKey: kSessionPhotoCount)
        defaults.set(selectedAlbum.id, forKey: kSelectedAlbumID)
        defaults.set(reviewOrderMode.rawValue, forKey: kReviewOrderMode)
    }

    /// Returns true if session was restored successfully
    private func restoreSession() -> Bool {
        let defaults = UserDefaults.standard

        // Check that saved album matches current selection
        let savedAlbumID = defaults.string(forKey: kSelectedAlbumID) ?? AlbumInfo.allPhotos.id
        guard savedAlbumID == selectedAlbum.id else {
            clearSession()
            return false
        }

        let savedModeRawValue = defaults.string(forKey: kReviewOrderMode) ?? PhotoReviewOrderMode.random.rawValue
        guard savedModeRawValue == reviewOrderMode.rawValue else {
            clearSession()
            return false
        }

        guard let savedIndices = defaults.array(forKey: kShuffledIndices) as? [Int],
              !savedIndices.isEmpty,
              let fetchResult = fetchResult else {
            return false
        }

        let photoCount = fetchResult.count

        // Filter out any indices that are now out of bounds
        let validIndices = savedIndices.filter { $0 < photoCount }

        // If too many indices became invalid, session is stale — start fresh
        guard validIndices.count > savedIndices.count / 2 else {
            clearSession()
            return false
        }

        shuffledIndices = validIndices
        currentIndex = defaults.integer(forKey: kCurrentIndex)

        // Clamp currentIndex
        currentIndex = min(currentIndex, shuffledIndices.count)

        // Save corrected session if indices were filtered
        if validIndices.count != savedIndices.count {
            saveSession()
        }

        return true
    }

    private func clearSession() {
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: kShuffledIndices)
        defaults.removeObject(forKey: kCurrentIndex)
        defaults.removeObject(forKey: kSessionPhotoCount)
    }

    func loadNextBatch() {
        guard let fetchResult = fetchResult else { return }
        let endIndex = min(currentIndex + fetchBatchSize, shuffledIndices.count)
        guard currentIndex < endIndex else { return }

        var batch: [PhotoAsset] = []
        for i in currentIndex..<endIndex {
            let assetIndex = shuffledIndices[i]
            let asset = fetchResult.object(at: assetIndex)
            batch.append(PhotoAsset(id: asset.localIdentifier, asset: asset))
        }
        currentIndex = endIndex
        saveSession()

        let batchCopy = batch

        DispatchQueue.main.async { [weak self] in
            self?.currentBatch.append(contentsOf: batch)
        }

        // High quality thumbnails — scale for Retina display
        let scale = UIScreen.main.scale
        let cardWidth: CGFloat = UIScreen.main.bounds.width - 40
        let cardHeight: CGFloat = UIScreen.main.bounds.height * 0.58
        let targetSize = CGSize(width: cardWidth * scale, height: cardHeight * scale)

        for photo in batchCopy {
            loadThumbnail(for: photo.asset, targetSize: targetSize) { [weak self] image in
                DispatchQueue.main.async {
                    if let idx = self?.currentBatch.firstIndex(where: { $0.id == photo.id }) {
                        self?.currentBatch[idx].thumbnail = image
                    }
                }
            }
        }
    }

    // MARK: - Thumbnail Loading

    func loadThumbnail(for asset: PHAsset, targetSize: CGSize,
                       completion: @escaping (UIImage?) -> Void) {
        // Step 1: Fast low-quality thumbnail for instant display
        let fastOptions = PHImageRequestOptions()
        fastOptions.deliveryMode = .fastFormat
        fastOptions.resizeMode = .fast
        fastOptions.isNetworkAccessAllowed = false
        fastOptions.isSynchronous = false

        imageManager.requestImage(
            for: asset,
            targetSize: targetSize,
            contentMode: .aspectFill,
            options: fastOptions
        ) { image, _ in
            if let image = image {
                completion(image)
            }
        }

        // Step 2: High-quality version replaces the fast one
        let hqOptions = PHImageRequestOptions()
        hqOptions.deliveryMode = .highQualityFormat
        hqOptions.resizeMode = .exact
        hqOptions.isNetworkAccessAllowed = true
        hqOptions.isSynchronous = false

        imageManager.requestImage(
            for: asset,
            targetSize: targetSize,
            contentMode: .aspectFill,
            options: hqOptions
        ) { image, _ in
            if let image = image {
                completion(image)
            }
        }
    }

    // MARK: - Delete Assets

    func deleteAssets(withIdentifiers identifiers: [String],
                      completion: @escaping (Bool, Error?) -> Void) {
        let assetsToDelete = PHAsset.fetchAssets(
            withLocalIdentifiers: identifiers,
            options: Self.makeImageFetchOptions()
        )
        guard assetsToDelete.count > 0 else {
            completion(false, nil)
            return
        }

        PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.deleteAssets(assetsToDelete)
        }) { success, error in
            DispatchQueue.main.async {
                completion(success, error)
            }
        }
    }

    // MARK: - Reset Progress

    /// Resets progress and rebuilds the order for the current mode.
    func resetProgress() {
        guard fetchResult != nil else { return }

        // Clear everything
        currentBatch.removeAll()
        undoStack.removeAll()
        clearSession()

        prepareOrder()
        loadNextBatch()
    }

    /// Completely re-randomizes the photo order and resets all progress
    func reshuffle() {
        reviewOrderMode = .random
        UserDefaults.standard.set(reviewOrderMode.rawValue, forKey: kReviewOrderMode)
        resetProgress()
    }

    // MARK: - Swipe & Undo

    func removeFromBatch(assetID: String) {
        currentBatch.removeAll { $0.id == assetID }
        // Persist progress after each swipe
        saveSession()
    }

    func pushUndo(record: SwipeRecord) {
        undoStack.append(record)
        if undoStack.count > maxUndoHistory {
            undoStack.removeFirst()
        }
    }

    func popUndo() -> SwipeRecord? {
        guard !undoStack.isEmpty else { return nil }
        return undoStack.removeLast()
    }

    func restoreToBatch(photo: PhotoAsset) {
        // Remove any duplicate (safety check)
        currentBatch.removeAll { $0.id == photo.id }

        // Create a copy with a new viewID so SwiftUI creates a fresh CardSwipeView
        // and resets @State (offset was stuck at -1000 from the swipe animation)
        var restored = photo
        restored.viewID = UUID()

        currentBatch.insert(restored, at: 0)
        saveSession()

        // If thumbnail was lost, reload it
        if photo.thumbnail == nil {
            let scale = UIScreen.main.scale
            let cardWidth: CGFloat = UIScreen.main.bounds.width - 40
            let cardHeight: CGFloat = UIScreen.main.bounds.height * 0.58
            let targetSize = CGSize(width: cardWidth * scale, height: cardHeight * scale)

            loadThumbnail(for: photo.asset, targetSize: targetSize) { [weak self] image in
                DispatchQueue.main.async {
                    if let idx = self?.currentBatch.firstIndex(where: { $0.id == photo.id }) {
                        self?.currentBatch[idx].thumbnail = image
                    }
                }
            }
        }
    }

    /// Remove undo records for permanently deleted assets
    func clearUndoRecords(forAssetIDs ids: Set<String>) {
        undoStack.removeAll { ids.contains($0.photo.id) }
    }
}
