//
//  PhotoCloudService.swift
//  Creators Barber Studios
//

import Foundation
import UIKit
import FirebaseFirestore
import FirebaseStorage

// Model for a photo stored in the cloud
struct RemotePhoto: Identifiable, Hashable {
    let id: String
    let downloadURL: URL
    let uploaderName: String
    let createdAt: Date
}

final class PhotoCloudService {

    static let shared = PhotoCloudService()
    private init() {}

    private let db = Firestore.firestore()
    private let storage = Storage.storage()

    private var photosCollection: CollectionReference {
        db.collection("photos")
    }

    // MARK: - Upload Image (HD)

    func uploadPhoto(
        image: UIImage,
        uploaderName: String,
        completion: @escaping (Error?) -> Void
    ) {
        // Keep high quality jpeg (0.9)
        guard let data = image.jpegData(compressionQuality: 0.9) else {
            completion(NSError(domain: "PhotoCloudService",
                               code: 0,
                               userInfo: [NSLocalizedDescriptionKey: "Could not convert image to JPEG"]))
            return
        }

        let photoID = UUID().uuidString
        let fileName = "\(photoID).jpg"

        // Path in Firebase Storage
        let storageRef = storage.reference()
            .child("photos")
            .child(uploaderName)
            .child(fileName)

        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"

        storageRef.putData(data, metadata: metadata) { [weak self] _, error in
            if let error = error {
                print("❌ Storage upload error:", error)
                completion(error)
                return
            }

            // Get download URL for Firestore metadata
            storageRef.downloadURL { url, error in
                if let error = error {
                    print("❌ Storage downloadURL error:", error)
                    completion(error)
                    return
                }

                guard let url, let self = self else {
                    completion(NSError(domain: "PhotoCloudService",
                                       code: 0,
                                       userInfo: [NSLocalizedDescriptionKey: "Missing download URL"]))
                    return
                }

                self.savePhotoMetadata(
                    photoID: photoID,
                    downloadURL: url,
                    uploaderName: uploaderName,
                    completion: completion
                )
            }
        }
    }

    // MARK: - Save metadata in Firestore

    private func savePhotoMetadata(
        photoID: String,
        downloadURL: URL,
        uploaderName: String,
        completion: @escaping (Error?) -> Void
    ) {
        let doc = photosCollection.document(photoID)

        let data: [String: Any] = [
            "downloadURL": downloadURL.absoluteString,
            "uploaderName": uploaderName,
            "createdAt": Timestamp(date: Date())
        ]

        doc.setData(data) { error in
            if let error = error {
                print("❌ Firestore save photo metadata error:", error)
            } else {
                print("✅ Photo metadata saved for \(uploaderName)")
            }
            completion(error)
        }
    }

    // MARK: - Listen for all photos

    func listenToAllPhotos(
        onUpdate: @escaping ([RemotePhoto]) -> Void
    ) -> ListenerRegistration {

        return photosCollection
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { snapshot, error in

                if let error = error {
                    print("❌ Firestore listenToAllPhotos error:", error)
                    onUpdate([])
                    return
                }

                guard let docs = snapshot?.documents else {
                    onUpdate([])
                    return
                }

                let photos: [RemotePhoto] = docs.compactMap { doc in
                    let data = doc.data()

                    guard
                        let urlString = data["downloadURL"] as? String,
                        let url = URL(string: urlString),
                        let uploaderName = data["uploaderName"] as? String,
                        let createdTS = data["createdAt"] as? Timestamp
                    else {
                        return nil
                    }

                    return RemotePhoto(
                        id: doc.documentID,
                        downloadURL: url,
                        uploaderName: uploaderName,
                        createdAt: createdTS.dateValue()
                    )
                }

                onUpdate(photos)
            }
    }

    // MARK: - Delete photo (Storage + Firestore)

    func deletePhoto(_ photo: RemotePhoto) {
        // First delete from Storage (best effort)
        let storageRef = storage.reference().child("photos")
        let pathRef = storageRef.child(photo.uploaderName).child("\(photo.id).jpg")

        pathRef.delete { error in
            if let error = error {
                print("⚠️ Storage delete error (image still might exist):", error)
            } else {
                print("🗑️ Storage photo deleted")
            }
        }

        // Then delete Firestore metadata
        photosCollection.document(photo.id).delete { error in
            if let error = error {
                print("❌ Firestore photo metadata delete error:", error)
            } else {
                print("🗑️ Firestore photo doc deleted")
            }
        }
    }
}
