import Foundation
import SwiftUI

class TrashManager: ObservableObject {
    @Published var trashedAssetIDs: [String] = []

    private let storageKey = "trashedAssetIDs"

    init() {
        loadFromStorage()
    }

    var trashCount: Int {
        trashedAssetIDs.count
    }

    func moveToTrash(assetID: String) {
        guard !trashedAssetIDs.contains(assetID) else { return }
        trashedAssetIDs.append(assetID)
        saveToStorage()
    }

    func restore(assetID: String) {
        trashedAssetIDs.removeAll { $0 == assetID }
        saveToStorage()
    }

    func restoreAll() {
        trashedAssetIDs.removeAll()
        saveToStorage()
    }

    func clearTrash() {
        trashedAssetIDs.removeAll()
        saveToStorage()
    }

    private func saveToStorage() {
        UserDefaults.standard.set(trashedAssetIDs, forKey: storageKey)
    }

    private func loadFromStorage() {
        trashedAssetIDs = UserDefaults.standard.stringArray(forKey: storageKey) ?? []
    }
}
