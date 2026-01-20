//
//  PhotosView.swift
//  Creators Barber Studios
//

import SwiftUI
import PhotosUI
import FirebaseFirestore
import UIKit
import Combine

struct PhotosView: View {

    let user: UserAccount

    @StateObject private var viewModel: PhotosViewModel
    @State private var selectedItem: PhotosPickerItem?

    // For share / download
    @State private var shareItems: [Any] = []
    @State private var isShowingShareSheet = false

    init(user: UserAccount) {
        self.user = user
        _viewModel = StateObject(wrappedValue: PhotosViewModel(currentUser: user))
    }

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()

            VStack(spacing: 16) {

                // HEADER
                VStack(spacing: 4) {
                    Text("Shop Photos")
                        .font(.app(28))
                        .foregroundColor(.white)

                    Text("Shared across all devices")
                        .font(.app(16))
                        .foregroundColor(.appAccent)
                }
                .padding(.top, 12)

                // UPLOAD BUTTON
                PhotosPicker(selection: $selectedItem,
                             matching: .images,
                             photoLibrary: .shared()) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text(viewModel.isUploading ? "Uploading..." : "Upload New Photo")
                    }
                    .font(.app(18))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(viewModel.isUploading ? Color.gray : Color.appAccent)
                    .foregroundColor(.black)
                    .cornerRadius(12)
                }
                .padding(.horizontal, 4)
                .disabled(viewModel.isUploading)

                if let message = viewModel.message {
                    Text(message)
                        .font(.app(12))
                        .foregroundColor(.appAccent)
                }

                // PHOTOS LIST
                if viewModel.photos.isEmpty {
                    Spacer()
                    Text("No photos uploaded yet.")
                        .font(.app(16))
                        .foregroundColor(.gray)
                    Spacer()
                } else {
                    List {
                        ForEach(viewModel.photos) { photo in
                            photoRow(photo)
                                .listRowBackground(Color.appSurface)
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .background(Color.appBackground)
                }
            }
            .padding(.horizontal, 16)
        }
        .navigationTitle("Photos")
        .navigationBarTitleDisplayMode(.inline)
        // iOS 17 onChange syntax
        .onChange(of: selectedItem) { oldItem, newItem in
            guard let newItem else { return }
            Task {
                await handlePickedItem(newItem)
            }
        }
        .sheet(isPresented: $isShowingShareSheet) {
            ActivityView(activityItems: shareItems)
        }
    }

    // MARK: - Row View

    @ViewBuilder
    private func photoRow(_ photo: RemotePhoto) -> some View {
        HStack(spacing: 12) {

            // Thumbnail
            AsyncImage(url: photo.downloadURL) { phase in
                switch phase {
                case .empty:
                    ProgressView()
                        .frame(width: 80, height: 80)
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                        .frame(width: 80, height: 80)
                        .clipped()
                        .cornerRadius(10)
                case .failure:
                    Color.gray
                        .frame(width: 80, height: 80)
                        .cornerRadius(10)
                @unknown default:
                    Color.gray
                        .frame(width: 80, height: 80)
                        .cornerRadius(10)
                }
            }

            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(photo.uploaderName)
                    .font(.app(16))
                    .foregroundColor(.white)

                Text(photo.createdAt, style: .date)
                    .font(.app(12))
                    .foregroundColor(.gray)
            }

            Spacer()

            // Download / share (HD)
            Button {
                Task {
                    await downloadAndShare(photo)
                }
            } label: {
                Image(systemName: "square.and.arrow.down")
                    .font(.title3)
                    .foregroundColor(.appAccent)
            }
            .buttonStyle(.plain)
            .padding(.trailing, 4)

            // Delete (Talia or uploader)
            if user.name == "Talia" || user.name == photo.uploaderName {
                Button {
                    viewModel.delete(photo)
                } label: {
                    Image(systemName: "trash")
                        .foregroundColor(.red)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }

    // MARK: - Handle Picker

    private func handlePickedItem(_ item: PhotosPickerItem) async {
        do {
            if let data = try await item.loadTransferable(type: Data.self),
               let image = UIImage(data: data) {
                await MainActor.run {
                    viewModel.upload(image: image)
                }
            } else {
                await MainActor.run {
                    viewModel.message = "Could not read image data."
                }
            }
        } catch {
            await MainActor.run {
                viewModel.message = "Failed to load image: \(error.localizedDescription)"
            }
        }
        selectedItem = nil
    }

    // MARK: - Download + Share HD

    private func downloadAndShare(_ photo: RemotePhoto) async {
        await MainActor.run {
            viewModel.message = "Downloading photo..."
        }

        do {
            let (data, _) = try await URLSession.shared.data(from: photo.downloadURL)
            guard let image = UIImage(data: data) else {
                await MainActor.run {
                    viewModel.message = "Could not decode image data."
                }
                return
            }

            await MainActor.run {
                self.shareItems = [image]          // full-res UIImage
                self.isShowingShareSheet = true
                self.viewModel.message = "Photo ready to share."
            }
        } catch {
            await MainActor.run {
                self.viewModel.message = "Download failed: \(error.localizedDescription)"
            }
        }
    }
}

// MARK: - ViewModel

final class PhotosViewModel: ObservableObject {

    @Published var photos: [RemotePhoto] = []
    @Published var isUploading: Bool = false
    @Published var message: String?

    private let currentUser: UserAccount
    private var listener: ListenerRegistration?

    init(currentUser: UserAccount) {
        self.currentUser = currentUser
        startListening()
    }

    deinit {
        listener?.remove()
    }

    private func startListening() {
        listener = PhotoCloudService.shared.listenToAllPhotos { [weak self] newPhotos in
            DispatchQueue.main.async {
                self?.photos = newPhotos
            }
        }
    }

    func upload(image: UIImage) {
        isUploading = true
        message = nil

        PhotoCloudService.shared.uploadPhoto(
            image: image,
            uploaderName: currentUser.name
        ) { [weak self] error in
            DispatchQueue.main.async {
                self?.isUploading = false
                if let error = error {
                    self?.message = "Upload failed: \(error.localizedDescription)"
                } else {
                    self?.message = "Photo uploaded."
                }
            }
        }
    }

    func delete(_ photo: RemotePhoto) {
        PhotoCloudService.shared.deletePhoto(photo)
    }
}
