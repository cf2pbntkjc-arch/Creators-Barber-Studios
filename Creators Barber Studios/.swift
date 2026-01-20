//
//  CashRegisterEntryView 2.swift
//  Creators Barber Studios
//
//  Created by Garrett Donaldson on 12/20/25.
//


import SwiftUI
import SwiftData

struct CashRegisterEntryView: View {
    @Environment(\.modelContext) private var context

    let user: UserAccount

    @State private var cashText: String = ""
    @State private var cardText: String = ""
    @State private var message: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                // Header
                HStack {
                    Text("Cash & Card Totals")
                        .font(.headline)
                        .foregroundColor(.white)

                    Spacer()

                    Text(user.name)
                        .font(.subheadline)
                        .foregroundColor(.appAccent)
                }

                // CASH FIELD
                VStack(alignment: .leading, spacing: 6) {
                    Text("Cash Total")
                        .foregroundColor(.white.opacity(0.8))

                    TextField("Enter cash amount", text: $cashText)
                        .keyboardType(.decimalPad)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.appSurface)
                        )
                        .foregroundColor(.white)
                }

                // CARD FIELD
                VStack(alignment: .leading, spacing: 6) {
                    Text("Card Total")
                        .foregroundColor(.white.opacity(0.8))

                    TextField("Enter card amount", text: $cardText)
                        .keyboardType(.decimalPad)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.appSurface)
                        )
                        .foregroundColor(.white)
                }

                // SAVE BUTTON
                Button(action: saveEntry) {
                    Text("Save Entry")
                        .font(.headline)
                        .foregroundColor(.black)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.appAccent)
                        .cornerRadius(12)
                        .shadow(color: Color.appAccent.opacity(0.6),
                                radius: 10, x: 0, y: 6)
                }

                // MESSAGE
                if let message {
                    Text(message)
                        .foregroundColor(.appAccent)
                        .padding(.top, 10)
                }

                Spacer()
            }
            .padding()
        }
        .background(Color.appBackground.ignoresSafeArea())
        .navigationTitle("Cash Register")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Logic

    private func saveEntry() {
        message = nil

        guard let cash = Double(cashText),
              let card = Double(cardText) else {
            message = "Enter valid numbers for cash and card."
            return
        }

        let entry = CashRegisterEntry(
            cashAmount: cash,
            cardAmount: card,
            createdByName: user.name
        )

        context.insert(entry)

        do {
            try context.save()
            message = "Saved for \(user.name) at \(formattedNow())."
            cashText = ""
            cardText = ""
        } catch {
            message = "Could not save entry."
            print("Save error:", error)
        }
    }

    private func formattedNow() -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter.string(from: Date())
    }
}