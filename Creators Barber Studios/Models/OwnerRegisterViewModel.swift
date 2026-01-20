//
//  OwnerRegisterViewModel.swift
//  Creators Barber Studios
//

import SwiftUI
import FirebaseFirestore
import Combine

final class OwnerRegisterViewModel: ObservableObject {

    // All register rows from Firestore
    @Published var entries: [RemoteRegisterEntry] = []

    private var listener: ListenerRegistration?

    init() {
        startListening()
    }

    deinit {
        listener?.remove()
    }

    // MARK: - Firestore Listening

    private func startListening() {
        listener = FirestoreService.shared.listenAllRegisterEntries { [weak self] entries in
            DispatchQueue.main.async {
                self?.entries = entries
            }
        }
    }

    // MARK: - Actions

    func delete(entry: RemoteRegisterEntry) {
        FirestoreService.shared.deleteRegisterEntry(id: entry.id)
    }

    func update(entry: RemoteRegisterEntry,
                cashAmount: Double,
                cardAmount: Double,
                notes: String?) {
        FirestoreService.shared.updateRegisterEntry(
            id: entry.id,
            cashAmount: cashAmount,
            cardAmount: cardAmount,
            notes: notes
        )
    }

    // MARK: - Totals

    var totalCash: Double {
        entries.reduce(0) { $0 + $1.cashAmount }
    }

    var totalCard: Double {
        entries.reduce(0) { $0 + $1.cardAmount }
    }

    var totalBoth: Double {
        totalCash + totalCard
    }
}
