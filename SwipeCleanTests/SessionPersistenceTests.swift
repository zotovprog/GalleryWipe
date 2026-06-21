import XCTest
@testable import SwipeClean

/// Tests for session persistence logic (UserDefaults keys and data integrity)
final class SessionPersistenceTests: XCTestCase {

    private let kShuffledIndices = "photoManager_shuffledIndices"
    private let kCurrentIndex = "photoManager_currentIndex"
    private let kSessionPhotoCount = "photoManager_sessionPhotoCount"
    private let kSelectedAlbumID = "photoManager_selectedAlbumID"

    override func setUp() {
        super.setUp()
        clearSessionData()
    }

    override func tearDown() {
        clearSessionData()
        super.tearDown()
    }

    private func clearSessionData() {
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: kShuffledIndices)
        defaults.removeObject(forKey: kCurrentIndex)
        defaults.removeObject(forKey: kSessionPhotoCount)
        defaults.removeObject(forKey: kSelectedAlbumID)
    }

    // MARK: - Session Data Format

    func testSessionDataCanBeStoredAndRetrieved() {
        let defaults = UserDefaults.standard
        let indices = [5, 2, 8, 1, 9, 3, 7, 0, 4, 6]

        defaults.set(indices, forKey: kShuffledIndices)
        defaults.set(4, forKey: kCurrentIndex)
        defaults.set(10, forKey: kSessionPhotoCount)

        let savedIndices = defaults.array(forKey: kShuffledIndices) as? [Int]
        let savedIndex = defaults.integer(forKey: kCurrentIndex)
        let savedCount = defaults.integer(forKey: kSessionPhotoCount)

        XCTAssertEqual(savedIndices, indices)
        XCTAssertEqual(savedIndex, 4)
        XCTAssertEqual(savedCount, 10)
    }

    func testEmptySessionReturnsNil() {
        let savedIndices = UserDefaults.standard.array(forKey: kShuffledIndices) as? [Int]
        XCTAssertNil(savedIndices, "Empty session should return nil")
    }

    func testSessionClearRemovesAllData() {
        let defaults = UserDefaults.standard
        defaults.set([1, 2, 3], forKey: kShuffledIndices)
        defaults.set(2, forKey: kCurrentIndex)
        defaults.set(3, forKey: kSessionPhotoCount)

        clearSessionData()

        XCTAssertNil(defaults.array(forKey: kShuffledIndices))
        XCTAssertEqual(defaults.integer(forKey: kCurrentIndex), 0) // default for missing int
        XCTAssertEqual(defaults.integer(forKey: kSessionPhotoCount), 0)
    }

    // MARK: - Resume Index Calculation

    func testResumeIndexCalculation() {
        // currentIndex = 20 (next batch starts here)
        // currentBatch.count = 15 (15 unreviewed cards loaded)
        // resumeIndex should be 20 - 15 = 5
        let currentIndex = 20
        let batchCount = 15
        let resumeIndex = max(0, currentIndex - batchCount)
        XCTAssertEqual(resumeIndex, 5)
    }

    func testResumeIndexDoesNotGoNegative() {
        // Edge case: more cards in batch than currentIndex
        // (shouldn't happen but safety check)
        let currentIndex = 3
        let batchCount = 10
        let resumeIndex = max(0, currentIndex - batchCount)
        XCTAssertEqual(resumeIndex, 0, "Resume index should clamp to 0")
    }

    func testResumeIndexWithEmptyBatch() {
        let currentIndex = 20
        let batchCount = 0
        let resumeIndex = max(0, currentIndex - batchCount)
        XCTAssertEqual(resumeIndex, 20, "With empty batch, resume from currentIndex")
    }

    // MARK: - Index Validation

    func testFilterInvalidIndices() {
        // Simulate: saved session has indices for 100 photos, but now only 80 exist
        let savedIndices = Array(0..<100).shuffled()
        let currentPhotoCount = 80

        let validIndices = savedIndices.filter { $0 < currentPhotoCount }
        XCTAssertEqual(validIndices.count, 80)
        XCTAssertTrue(validIndices.allSatisfy { $0 < currentPhotoCount })
    }

    func testSessionStalenessCheck() {
        // If >50% of indices are invalid, session is stale
        let savedIndices = Array(0..<100).shuffled()
        let currentPhotoCount = 30 // Only 30 of 100 survive

        let validIndices = savedIndices.filter { $0 < currentPhotoCount }
        let isStale = validIndices.count <= savedIndices.count / 2

        XCTAssertTrue(isStale, "Session should be considered stale when >50% invalid")
    }

    func testSessionNotStaleWhenMostIndicesValid() {
        let savedIndices = Array(0..<100).shuffled()
        let currentPhotoCount = 95

        let validIndices = savedIndices.filter { $0 < currentPhotoCount }
        let isStale = validIndices.count <= savedIndices.count / 2

        XCTAssertFalse(isStale, "Session should be valid when most indices still exist")
    }

    // MARK: - Clamp Current Index

    func testClampCurrentIndex() {
        let shuffledCount = 50
        var currentIndex = 60 // Out of bounds

        currentIndex = min(currentIndex, shuffledCount)
        XCTAssertEqual(currentIndex, 50, "Should clamp to shuffled count")
    }

    func testClampCurrentIndexWhenValid() {
        let shuffledCount = 50
        var currentIndex = 30

        currentIndex = min(currentIndex, shuffledCount)
        XCTAssertEqual(currentIndex, 30, "Should not change when within bounds")
    }

    // MARK: - Large Session Data

    func testLargeSessionPersistence() {
        let defaults = UserDefaults.standard
        // Simulate a library with 10,000 photos
        let indices = Array(0..<10000).shuffled()

        defaults.set(indices, forKey: kShuffledIndices)
        defaults.set(500, forKey: kCurrentIndex)
        defaults.set(10000, forKey: kSessionPhotoCount)

        let savedIndices = defaults.array(forKey: kShuffledIndices) as? [Int]
        XCTAssertEqual(savedIndices?.count, 10000)
        XCTAssertEqual(defaults.integer(forKey: kCurrentIndex), 500)
    }

    // MARK: - Album ID Persistence

    func testAlbumIDCanBeStoredAndRetrieved() {
        let defaults = UserDefaults.standard
        let albumID = "ABC123-ALBUM-ID"

        defaults.set(albumID, forKey: kSelectedAlbumID)

        let savedID = defaults.string(forKey: kSelectedAlbumID)
        XCTAssertEqual(savedID, albumID)
    }

    func testDefaultAlbumIDIsNil() {
        let savedID = UserDefaults.standard.string(forKey: kSelectedAlbumID)
        XCTAssertNil(savedID, "No album should be saved by default")
    }

    func testAlbumIDClearedOnClear() {
        let defaults = UserDefaults.standard
        defaults.set("some-album-id", forKey: kSelectedAlbumID)

        clearSessionData()

        XCTAssertNil(defaults.string(forKey: kSelectedAlbumID))
    }

    func testAlbumMismatchInvalidatesSession() {
        // Simulate: session saved with Album A, but now Album B is selected
        let savedAlbumID = "album-A"
        let currentAlbumID = "album-B"

        // This is the logic from restoreSession()
        let shouldInvalidate = savedAlbumID != currentAlbumID
        XCTAssertTrue(shouldInvalidate, "Session should be invalidated when album doesn't match")
    }

    func testAlbumMatchPreservesSession() {
        let savedAlbumID = "album-A"
        let currentAlbumID = "album-A"

        let shouldInvalidate = savedAlbumID != currentAlbumID
        XCTAssertFalse(shouldInvalidate, "Session should be preserved when album matches")
    }

    func testAllPhotosAlbumIDIsSentinel() {
        let allPhotos = AlbumInfo.allPhotos
        XCTAssertEqual(allPhotos.id, "com.swipeclean.allPhotos")
        XCTAssertTrue(allPhotos.isAllPhotos)
        XCTAssertEqual(allPhotos.title, "All Photos")
    }

    func testCustomAlbumIsNotAllPhotos() {
        let custom = AlbumInfo(
            id: "some-real-album-id",
            title: "My Vacation",
            photoCount: 42,
            collectionType: .album,
            collectionSubtype: .any
        )
        XCTAssertFalse(custom.isAllPhotos)
        XCTAssertEqual(custom.photoCount, 42)
    }

    func testAlbumInfoHashable() {
        let album1 = AlbumInfo(
            id: "album-1", title: "A", photoCount: 10,
            collectionType: .album, collectionSubtype: .any
        )
        let album2 = AlbumInfo(
            id: "album-1", title: "A", photoCount: 10,
            collectionType: .album, collectionSubtype: .any
        )
        let album3 = AlbumInfo(
            id: "album-2", title: "B", photoCount: 5,
            collectionType: .album, collectionSubtype: .any
        )

        XCTAssertEqual(album1, album2, "Same ID should be equal")
        XCTAssertNotEqual(album1, album3, "Different ID should not be equal")

        // Hashable: can be used in Set
        let set: Set<AlbumInfo> = [album1, album2, album3]
        XCTAssertEqual(set.count, 2, "Set should deduplicate by hash")
    }

    func testSessionWithAlbumIDFullCycle() {
        let defaults = UserDefaults.standard

        // Save a session with album
        let albumID = "my-favorites-album"
        let indices = [3, 1, 4, 1, 5]
        defaults.set(indices, forKey: kShuffledIndices)
        defaults.set(2, forKey: kCurrentIndex)
        defaults.set(6, forKey: kSessionPhotoCount)
        defaults.set(albumID, forKey: kSelectedAlbumID)

        // Retrieve and verify
        XCTAssertEqual(defaults.string(forKey: kSelectedAlbumID), albumID)
        XCTAssertEqual(defaults.array(forKey: kShuffledIndices) as? [Int], indices)
        XCTAssertEqual(defaults.integer(forKey: kCurrentIndex), 2)

        // Clear and verify
        clearSessionData()
        XCTAssertNil(defaults.string(forKey: kSelectedAlbumID))
        XCTAssertNil(defaults.array(forKey: kShuffledIndices))
    }
}
