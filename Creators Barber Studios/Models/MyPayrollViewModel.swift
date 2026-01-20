//
//  MyPayrollViewModel.swift
//  Creators Barber Studios
//
//  Created by Garrett Donaldson on 12/28/25.
//

import Foundation
import Combine
import FirebaseFirestore

final class MyPayrollViewModel: ObservableObject {

    @Published var entries: [RemotePayrollEntry] = []

    private var listener: ListenerRegistration?

    init(employeePin: String) {
        startListening(pin: employeePin)
    }

    deinit {
        listener?.remove()
    }

    private func startListening(pin: String) {
        listener = FirestoreService.shared.listenPayrollEntries(pin: pin) { [weak self] entries in
            DispatchQueue.main.async {
                self?.entries = entries
            }
        }
    }

    var totalThisYear: Double {
        let calendar = Calendar.current
        let year = calendar.component(.year, from: Date())

        return entries.reduce(0) { partial, entry in
            let entryYear = calendar.component(.year, from: entry.periodEnd)
            if entryYear == year {
                return partial + entry.payAfterCommission + entry.tips
            } else {
                return partial
            }
        }
    }
}
