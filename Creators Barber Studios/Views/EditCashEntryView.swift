//
//  EditCashEntryView.swift
//  Creators Barber Studios
//  Created by Garrett Donaldson on 12/18/25.
//

import SwiftUI
import SwiftData

struct EditCashEntryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @Bindable var entry: CashRegisterEntry

    @State private var cashText: String = ""
    @State private var cardText: String = ""
    @State private var errorMessage: String?

    init(entry: CashRegisterEntry) {
        self.entry = entry
        _cashText = State(initialValue: String(format: "%.2f", entry.cashAmount))
        _cardText = State(initialValue: String(format: "%.2f", entry.cardAmount))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Edit Entry")
                        .font(.headline)
                        .foregroundColor(.white)
                        .listRowBackground(Color.clear)
                }

                Section("Amounts") {
                    TextField("Cash total", text: $cashText)
                        .keyboardType(.decimalPad)
                        .padding(8)
                        .background(Color.appGray)
                        .cornerRadius(8)
                        .foregroundColor(.white)

                    TextField("Card total", text: $cardText)
                        .keyboardType(.decimalPad)
                        .padding(8)
                        .background(Color.appGray)
                        .cornerRadius(8)
                        .foregroundColor(.white)
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundColor(.red)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Edit Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.appAccent)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveChanges()
                    }
                    .foregroundColor(.appAccent)
                }
            }
        }
    }

    private func saveChanges() {
        errorMessage = nil

        guard let cash = Double(cashText),
              let card = Double(cardText) else {
            errorMessage = "Please enter valid numbers."
            return
        }

        entry.cashAmount = cash
        entry.cardAmount = card

        do {
            try context.save()
            dismiss()
        } catch {
            errorMessage = "Failed to save changes."
            print("Edit save error:", error)
        }
    }
}
