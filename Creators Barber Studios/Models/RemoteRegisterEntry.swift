//
//  RemoteRegisterEntry.swift
//  Creators Barber Studios
//
//  Created by Garrett Donaldson on 1/2/26.
//

// Models/RemoteRegisterEntry.swift
import Foundation
import FirebaseFirestore

struct RemoteRegisterEntry: Identifiable {
    let id: String
    let employeeName: String
    let employeePin: String
    let createdAt: Date
    let cashAmount: Double
    let cardAmount: Double
    let notes: String?

    init?(document: DocumentSnapshot) {
        let data = document.data() ?? [:]

        guard
            let employeeName = data["employeeName"] as? String,
            let employeePin  = data["employeePin"] as? String
        else { return nil }

        self.id = document.documentID
        self.employeeName = employeeName
        self.employeePin  = employeePin
        self.createdAt    = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        self.cashAmount   = data["cashAmount"] as? Double ?? 0
        self.cardAmount   = data["cardAmount"] as? Double ?? 0
        self.notes        = data["notes"] as? String
    }
}
