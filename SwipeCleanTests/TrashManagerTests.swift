import XCTest
@testable import SwipeClean

final class TrashManagerTests: XCTestCase {

    private var trashManager: TrashManager!
    private let testSuiteKey = "trashedAssetIDs"

    override func setUp() {
        super.setUp()
        // Clear any leftover test data
        UserDefaults.standard.removeObject(forKey: testSuiteKey)
        trashManager = TrashManager()
    }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: testSuiteKey)
        trashManager = nil
        super.tearDown()
    }

    // MARK: - Initial State

    func testInitialTrashIsEmpty() {
        XCTAssertEqual(trashManager.trashCount, 0)
        XCTAssertTrue(trashManager.trashedAssetIDs.isEmpty)
    }

    // MARK: - Move to Trash

    func testMoveToTrashAddsAsset() {
        trashManager.moveToTrash(assetID: "photo-1")
        XCTAssertEqual(trashManager.trashCount, 1)
        XCTAssertTrue(trashManager.trashedAssetIDs.contains("photo-1"))
    }

    func testMoveToTrashMultipleAssets() {
        trashManager.moveToTrash(assetID: "photo-1")
        trashManager.moveToTrash(assetID: "photo-2")
        trashManager.moveToTrash(assetID: "photo-3")
        XCTAssertEqual(trashManager.trashCount, 3)
    }

    func testMoveToTrashIgnoresDuplicates() {
        trashManager.moveToTrash(assetID: "photo-1")
        trashManager.moveToTrash(assetID: "photo-1")
        XCTAssertEqual(trashManager.trashCount, 1, "Duplicate should not be added")
    }

    // MARK: - Restore

    func testRestoreSingleAsset() {
        trashManager.moveToTrash(assetID: "photo-1")
        trashManager.moveToTrash(assetID: "photo-2")
        trashManager.restore(assetID: "photo-1")

        XCTAssertEqual(trashManager.trashCount, 1)
        XCTAssertFalse(trashManager.trashedAssetIDs.contains("photo-1"))
        XCTAssertTrue(trashManager.trashedAssetIDs.contains("photo-2"))
    }

    func testRestoreNonExistentAssetDoesNothing() {
        trashManager.moveToTrash(assetID: "photo-1")
        trashManager.restore(assetID: "nonexistent")
        XCTAssertEqual(trashManager.trashCount, 1)
    }

    func testRestoreAll() {
        trashManager.moveToTrash(assetID: "photo-1")
        trashManager.moveToTrash(assetID: "photo-2")
        trashManager.moveToTrash(assetID: "photo-3")
        trashManager.restoreAll()

        XCTAssertEqual(trashManager.trashCount, 0)
        XCTAssertTrue(trashManager.trashedAssetIDs.isEmpty)
    }

    // MARK: - Clear Trash

    func testClearTrash() {
        trashManager.moveToTrash(assetID: "photo-1")
        trashManager.moveToTrash(assetID: "photo-2")
        trashManager.clearTrash()

        XCTAssertEqual(trashManager.trashCount, 0)
    }

    // MARK: - Persistence

    func testPersistenceAfterMoveToTrash() {
        trashManager.moveToTrash(assetID: "photo-1")
        trashManager.moveToTrash(assetID: "photo-2")

        // Simulate re-creating the manager (like app restart)
        let newManager = TrashManager()
        XCTAssertEqual(newManager.trashCount, 2)
        XCTAssertTrue(newManager.trashedAssetIDs.contains("photo-1"))
        XCTAssertTrue(newManager.trashedAssetIDs.contains("photo-2"))
    }

    func testPersistenceAfterRestore() {
        trashManager.moveToTrash(assetID: "photo-1")
        trashManager.moveToTrash(assetID: "photo-2")
        trashManager.restore(assetID: "photo-1")

        let newManager = TrashManager()
        XCTAssertEqual(newManager.trashCount, 1)
        XCTAssertFalse(newManager.trashedAssetIDs.contains("photo-1"))
    }

    func testPersistenceAfterClearTrash() {
        trashManager.moveToTrash(assetID: "photo-1")
        trashManager.clearTrash()

        let newManager = TrashManager()
        XCTAssertEqual(newManager.trashCount, 0)
    }

    // MARK: - Edge Cases

    func testMoveToTrashWithEmptyString() {
        trashManager.moveToTrash(assetID: "")
        XCTAssertEqual(trashManager.trashCount, 1, "Empty string is still a valid ID")
    }

    func testRestoreFromEmptyTrash() {
        trashManager.restore(assetID: "photo-1")
        XCTAssertEqual(trashManager.trashCount, 0, "Should not crash on empty trash restore")
    }

    func testRestoreAllFromEmptyTrash() {
        trashManager.restoreAll()
        XCTAssertEqual(trashManager.trashCount, 0, "Should not crash")
    }

    func testClearEmptyTrash() {
        trashManager.clearTrash()
        XCTAssertEqual(trashManager.trashCount, 0, "Should not crash")
    }

    func testMoveRestoreMoveSequence() {
        trashManager.moveToTrash(assetID: "photo-1")
        XCTAssertEqual(trashManager.trashCount, 1)

        trashManager.restore(assetID: "photo-1")
        XCTAssertEqual(trashManager.trashCount, 0)

        trashManager.moveToTrash(assetID: "photo-1")
        XCTAssertEqual(trashManager.trashCount, 1, "Should be re-added after restore")
    }

    // MARK: - Large Data

    func testLargeNumberOfAssets() {
        for i in 0..<500 {
            trashManager.moveToTrash(assetID: "photo-\(i)")
        }
        XCTAssertEqual(trashManager.trashCount, 500)

        trashManager.restore(assetID: "photo-250")
        XCTAssertEqual(trashManager.trashCount, 499)

        trashManager.clearTrash()
        XCTAssertEqual(trashManager.trashCount, 0)
    }
}
