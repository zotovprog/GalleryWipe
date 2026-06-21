import Photos
import UIKit

struct PhotoAsset: Identifiable, Equatable {
    let id: String
    let asset: PHAsset
    var thumbnail: UIImage?

    /// Unique view instance ID — changes on undo/restore so SwiftUI
    /// creates a fresh CardSwipeView and resets @State (offset, etc.)
    var viewID: UUID = UUID()

    /// Identity for ForEach: combines asset ID + view instance
    var stableID: String {
        "\(id)-\(viewID.uuidString)"
    }

    static func == (lhs: PhotoAsset, rhs: PhotoAsset) -> Bool {
        lhs.id == rhs.id && lhs.thumbnail === rhs.thumbnail && lhs.viewID == rhs.viewID
    }
}
