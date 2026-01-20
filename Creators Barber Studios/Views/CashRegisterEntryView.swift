// File: CashRegisterEntryView.swift
// Creators Barber Studios

import SwiftUI
import SwiftData

struct CashRegisterEntryView: View {

    @Environment(\.modelContext) private var context

    let user: UserAccount   // assumes name, pin, isOwner

    @State private var cashText: String = ""
    @State private var cardText: String = ""
    @State private var message: String = ""

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()

            VStack(spacing: 18) {

                // HEADER
                VStack(spacing: 4) {
                    Text("Cash Register Entry")
                        .font(.app(28))
                        .foregroundColor(.white)

                    Text("Enter your totals below")
                        .font(.app(16))
                        .foregroundColor(.appAccent)
                }

                // FORM CARD
                VStack(alignment: .leading, spacing: 14) {
                    Text("Employee: \(user.name)")
                        .font(.app(16))
                        .foregroundColor(.gray)

                    TextField("Cash Amount", text: $cashText)
                        .keyboardType(.decimalPad)
                        .padding()
                        .background(Color.appSurface)
                        .cornerRadius(10)

                    TextField("Card Amount", text: $cardText)
                        .keyboardType(.decimalPad)
                        .padding()
                        .background(Color.appSurface)
                        .cornerRadius(10)

                    Button(action: saveEntry) {
                        Text("Save Entry")
                            .font(.app(18))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.appAccent)
                            .cornerRadius(12)
                    }
                }
                .padding()
                .background(Color.appSurface)
                .cornerRadius(18)
                .shadow(color: .black.opacity(0.6), radius: 12, x: 0, y: 6)

                if !message.isEmpty {
                    Text(message)
                        .font(.app(14))
                        .foregroundColor(.white)
                }

                Spacer()
            }
            .padding(.horizontal, 18)
        }
        .navigationTitle("Register Entry")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - SAVE ENTRY
    private func saveEntry() {
        guard
            let cash = Double(cashText),
            let card = Double(cardText)
        else {
            message = "Enter valid numbers"
            return
        }

        // 1️⃣ SAVE LOCALLY (SwiftData)
        let entry = CashRegisterEntry(
            cashAmount: cash,
            cardAmount: card,
            createdByName: user.name
        )

        context.insert(entry)

        do {
            try context.save()
            message = "Saved for \(user.name)."
            cashText = ""
            cardText = ""
        } catch {
            message = "Could not save entry locally."
            print("Save error:", error)
        }

        // 2️⃣ ALSO SEND TO FIRESTORE
        FirestoreService.shared.saveRegisterEntry(
            employeeName: user.name,
            employeePin: user.pin,     // ← make sure UserAccount has `pin`
            createdAt: Date(),
            cashAmount: cash,
            cardAmount: card,
            notes: nil
        )
    }
}
