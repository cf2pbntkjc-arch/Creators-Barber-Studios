//
//  CashRegisterEntry.swift
//  Creators Barber Studios
//
//  Created by Garrett Donaldson on 12/18/25.
//

import SwiftData
import Foundation

@Model
final class CashRegisterEntry {
    var createdAt: Date
    var cashAmount: Double
    var cardAmount: Double
    var createdByName: String

    var total: Double {
        cashAmount + cardAmount
    }

    init(cashAmount: Double, cardAmount: Double, createdByName: String) {
        self.createdAt = Date()
        self.cashAmount = cashAmount
        self.cardAmount = cardAmount
        self.createdByName = createdByName
    }
}
