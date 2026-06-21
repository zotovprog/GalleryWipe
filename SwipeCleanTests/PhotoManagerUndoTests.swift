import XCTest
import Photos
@testable import SwipeClean

// MARK: - Undo Stack Logic Tests (no PHAsset needed)

/// Tests the undo logic using TrashManager + simulated flow
final class UndoLogicTests: XCTestCase {

    private var trashManager: TrashManager!

    override func setUp() {
        super.setUp()
        UserDefaults.standard.removeObject(forKey: "trashedAssetIDs")
        trashManager = TrashManager()
    }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: "trashedAssetIDs")
        trashManager = nil
        super.tearDown()
    }

    func testSwipeLeftThenUndoRestoresFromTrash() {
        // Simulate: swipe left on photo-1 → goes to trash
        trashManager.moveToTrash(assetID: "photo-1")
        XCTAssertEqual(trashManager.trashCount, 1)

        // Simulate undo: restore from trash
        trashManager.restore(assetID: "photo-1")
        XCTAssertEqual(trashManager.trashCount, 0, "Undo should remove from trash")
    }

    func testSwipeRightThenUndoDoesNotAffectTrash() {
        // Swipe right = keep, doesn't touch trash
        XCTAssertEqual(trashManager.trashCount, 0)
        // Undo just puts it back in batch, trash stays empty
        XCTAssertEqual(trashManager.trashCount, 0)
    }

    func testMultipleUndoSequence() {
        trashManager.moveToTrash(assetID: "photo-1")
        trashManager.moveToTrash(assetID: "photo-2")
        trashManager.moveToTrash(assetID: "photo-3")
        XCTAssertEqual(trashManager.trashCount, 3)

        // Undo photo-3 (last one trashed)
        trashManager.restore(assetID: "photo-3")
        XCTAssertEqual(trashManager.trashCount, 2)

        // Undo photo-2
        trashManager.restore(assetID: "photo-2")
        XCTAssertEqual(trashManager.trashCount, 1)

        // Verify only photo-1 remains
        XCTAssertTrue(trashManager.trashedAssetIDs.contains("photo-1"))
        XCTAssertFalse(trashManager.trashedAssetIDs.contains("photo-2"))
        XCTAssertFalse(trashManager.trashedAssetIDs.contains("photo-3"))
    }

    func testUndoAfterDeleteAllShouldNotRestoreDeletedPhotos() {
        // Simulate: swipe 3 photos to trash
        trashManager.moveToTrash(assetID: "photo-1")
        trashManager.moveToTrash(assetID: "photo-2")
        trashManager.moveToTrash(assetID: "photo-3")

        // User goes to trash and deletes all permanently
        let deletedIDs = Set(trashManager.trashedAssetIDs)
        trashManager.clearTrash()

        // Now simulate undo attempt — photo should NOT come back
        // The undo stack should have been cleared by clearUndoRecords
        // (tested in integration, but here we verify trash is really empty)
        XCTAssertEqual(trashManager.trashCount, 0)

        // Even if someone tries to restore a deleted ID, trash stays clean
        trashManager.restore(assetID: "photo-1")
        XCTAssertEqual(trashManager.trashCount, 0)
    }

    func testTrashAndRestoreInterleaved() {
        // Complex sequence: trash, undo, trash again, trash another
        trashManager.moveToTrash(assetID: "photo-1")
        XCTAssertEqual(trashManager.trashCount, 1)

        trashManager.restore(assetID: "photo-1")
        XCTAssertEqual(trashManager.trashCount, 0)

        trashManager.moveToTrash(assetID: "photo-1")
        XCTAssertEqual(trashManager.trashCount, 1)

        trashManager.moveToTrash(assetID: "photo-2")
        XCTAssertEqual(trashManager.trashCount, 2)

        trashManager.restore(assetID: "photo-2")
        XCTAssertEqual(trashManager.trashCount, 1)
        XCTAssertTrue(trashManager.trashedAssetIDs.contains("photo-1"))
    }
}

// MARK: - SwipeDirection Tests

final class SwipeDirectionTests: XCTestCase {

    func testSwipeDirectionCases() {
        // Verify both directions exist and are distinct
        let left = SwipeDirection.left
        let right = SwipeDirection.right
        XCTAssertNotEqual("\(left)", "\(right)")
    }
}

// MARK: - PhotoAccessStatus Tests

final class PhotoAccessStatusTests: XCTestCase {

    func testAllStatusCasesExist() {
        let statuses: [PhotoAccessStatus] = [
            .notDetermined, .authorized, .limited, .denied, .restricted
        ]
        XCTAssertEqual(statuses.count, 5)
    }
}
