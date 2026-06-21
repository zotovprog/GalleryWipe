import Photos

struct AlbumInfo: Identifiable, Hashable {
    let id: String
    let title: String
    let photoCount: Int
    let collectionType: PHAssetCollectionType
    let collectionSubtype: PHAssetCollectionSubtype

    /// Sentinel representing "All Photos" (no album filter)
    static let allPhotos = AlbumInfo(
        id: "com.gallerywipe.allPhotos",
        title: "All Photos",
        photoCount: 0,
        collectionType: .smartAlbum,
        collectionSubtype: .smartAlbumUserLibrary
    )

    var isAllPhotos: Bool {
        id == AlbumInfo.allPhotos.id
    }
}
