import SwiftUI
import UIKit   // needed for PDF rendering

struct OwnerCashRegisterView: View {

    @StateObject private var viewModel = OwnerRegisterViewModel()

    @State private var entryToEdit: RemoteRegisterEntry?
    @State private var editCashText: String = ""
    @State private var editCardText: String = ""

    // PDF export state
    @State private var exportURL: URL?
    @State private var isShowingShareSheet: Bool = false

    var body: some View {
        ZStack {
            Color.appBackground
                .ignoresSafeArea()

            VStack(spacing: 18) {

                // HEADER
                VStack(spacing: 4) {
                    Text("Register Data")
                        .font(.app(28))
                        .foregroundColor(.white)

                    Text("All staff entries (cloud)")
                        .font(.app(16))
                        .foregroundColor(.appAccent)
                }
                .padding(.top, 10)

                // TOTALS CARD
                totalsCard

                // LIST OF ENTRIES
                if viewModel.entries.isEmpty {
                    Spacer()
                    Text("No register entries yet.")
                        .font(.app(16))
                        .foregroundColor(.gray)
                    Spacer()
                } else {
                    List {
                        ForEach(viewModel.entries) { entry in
                            Button {
                                // prepare sheet values when tapped
                                entryToEdit = entry
                                editCashText = String(format: "%.2f", entry.cashAmount)
                                editCardText = String(format: "%.2f", entry.cardAmount)
                            } label: {
                                entryRow(entry)
                            }
                            .buttonStyle(.plain)
                            .listRowBackground(Color.appSurface)
                            .swipeActions {
                                Button(role: .destructive) {
                                    deleteEntry(entry)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .background(Color.appBackground)
                }
            }
            .padding(.horizontal, 16)
        }
        .navigationTitle("Register Data")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $entryToEdit) { entry in
            EditRegisterEntrySheet(
                entry: entry,
                cashText: $editCashText,
                cardText: $editCardText
            ) { newCash, newCard in
                viewModel.update(entry: entry,
                                 cashAmount: newCash,
                                 cardAmount: newCard,
                                 notes: nil)
            }
        }
        .sheet(isPresented: $isShowingShareSheet) {
            if let exportURL {
                ActivityView(activityItems: [exportURL])
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    exportRegisterPDF()
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.appAccent)
                }
                .accessibilityLabel("Export register PDF")
            }
        }
    }

    // MARK: - Subviews

    private var totalsCard: some View {
        let totalBoth = viewModel.totalCash + viewModel.totalCard

        return VStack(alignment: .leading, spacing: 8) {
            Text("Totals")
                .font(.app(20))
                .foregroundColor(.white)

            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Total Cash")
                        .font(.app(14))
                        .foregroundColor(.gray)
                    Text(viewModel.totalCash, format: .currency(code: "USD"))
                        .font(.app(18))
                        .foregroundColor(.white)
                }

                Spacer()

                VStack(alignment: .leading, spacing: 4) {
                    Text("Total Card")
                        .font(.app(14))
                        .foregroundColor(.gray)
                    Text(viewModel.totalCard, format: .currency(code: "USD"))
                        .font(.app(18))
                        .foregroundColor(.white)
                }

                Spacer()

                VStack(alignment: .leading, spacing: 4) {
                    Text("Total Both")
                        .font(.app(14))
                        .foregroundColor(.gray)
                    Text(totalBoth, format: .currency(code: "USD"))
                        .font(.app(18))
                        .foregroundColor(.appAccent)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color.appSurface)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.6), radius: 12, x: 0, y: 6)
    }

    private func entryRow(_ entry: RemoteRegisterEntry) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(entry.employeeName.isEmpty ? "Unknown" : entry.employeeName)
                    .font(.app(18))
                    .foregroundColor(.white)

                Spacer()

                Text(entry.createdAt, style: .date)
                    .font(.app(12))
                    .foregroundColor(.gray)
            }

            HStack(spacing: 16) {
                Text("Cash: \(entry.cashAmount, format: .currency(code: "USD"))")
                    .font(.app(14))
                    .foregroundColor(.white)

                Text("Card: \(entry.cardAmount, format: .currency(code: "USD"))")
                    .font(.app(14))
                    .foregroundColor(.white)

                Spacer()

                Text((entry.cashAmount + entry.cardAmount), format: .currency(code: "USD"))
                    .font(.app(16))
                    .foregroundColor(.appAccent)
            }
        }
        .padding(.vertical, 6)
    }

    // MARK: - Delete

    private func deleteEntry(_ entry: RemoteRegisterEntry) {
        FirestoreService.shared.deleteRegisterEntry(id: entry.id)
        // No manual removal needed – Firestore listener in the view model
        // will update `viewModel.entries` when the document is deleted.
    }

    // MARK: - PDF Export

    private func exportRegisterPDF() {
        guard !viewModel.entries.isEmpty else { return }

        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792) // US Letter
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)

        let data = renderer.pdfData { context in
            context.beginPage()
            var cursorY: CGFloat = 40

            func draw(
                _ text: String,
                font: UIFont,
                color: UIColor = .white,
                x: CGFloat = 40,
                y: inout CGFloat
            ) {
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .foregroundColor: color
                ]
                let att = NSAttributedString(string: text, attributes: attrs)
                let size = att.size()
                att.draw(at: CGPoint(x: x, y: y))
                y += size.height + 6
            }

            // TITLE
            draw("Creators Barber Studios", font: .boldSystemFont(ofSize: 20), y: &cursorY)
            draw("Register Data (All Staff)", font: .systemFont(ofSize: 14), color: .lightGray, y: &cursorY)

            cursorY += 8

            // DATE RANGE
            if let first = viewModel.entries.first?.createdAt,
               let last = viewModel.entries.last?.createdAt {
                let df = DateFormatter()
                df.dateStyle = .medium
                let range = "\(df.string(from: first)) – \(df.string(from: last))"
                draw("Range: \(range)", font: .systemFont(ofSize: 12), color: .lightGray, y: &cursorY)
            }

            cursorY += 16

            // TOTALS
            draw("TOTAL CASH: \(formatCurrency(viewModel.totalCash))",
                 font: .boldSystemFont(ofSize: 14),
                 y: &cursorY)
            draw("TOTAL CARD: \(formatCurrency(viewModel.totalCard))",
                 font: .boldSystemFont(ofSize: 14),
                 y: &cursorY)

            let totalBoth = viewModel.totalCash + viewModel.totalCard
            draw("TOTAL BOTH: \(formatCurrency(totalBoth))",
                 font: .boldSystemFont(ofSize: 14),
                 color: UIColor.systemTeal,
                 y: &cursorY)

            cursorY += 16
            draw("ENTRIES", font: .boldSystemFont(ofSize: 15), y: &cursorY)
            cursorY += 4

            let lineColor = UIColor(white: 1.0, alpha: 0.25)

            func drawDivider() {
                let path = UIBezierPath()
                path.move(to: CGPoint(x: 40, y: cursorY))
                path.addLine(to: CGPoint(x: pageRect.width - 40, y: cursorY))
                path.lineWidth = 0.5
                lineColor.setStroke()
                path.stroke()
                cursorY += 8
            }

            drawDivider()

            let df = DateFormatter()
            df.dateStyle = .medium

            for entry in viewModel.entries {
                if cursorY > pageRect.height - 80 {
                    context.beginPage()
                    cursorY = 40
                }

                let name = entry.employeeName.isEmpty ? "Unknown" : entry.employeeName
                let total = entry.cashAmount + entry.cardAmount

                draw("\(name)",
                     font: .boldSystemFont(ofSize: 13),
                     y: &cursorY)

                draw("Date: \(df.string(from: entry.createdAt))",
                     font: .systemFont(ofSize: 11),
                     color: .lightGray,
                     y: &cursorY)

                draw("Cash: \(formatCurrency(entry.cashAmount))   Card: \(formatCurrency(entry.cardAmount))   Total: \(formatCurrency(total))",
                     font: .systemFont(ofSize: 11),
                     color: .white,
                     y: &cursorY)

                cursorY += 4
                drawDivider()
            }
        }

        let filename = "Register-\(Int(Date().timeIntervalSince1970)).pdf"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)

        do {
            try data.write(to: url)
            exportURL = url
            isShowingShareSheet = true
        } catch {
            print("❌ Failed to write register PDF:", error)
        }
    }

    private func formatCurrency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        return formatter.string(from: NSNumber(value: value)) ?? "$0.00"
    }
}

// MARK: - Edit Sheet

struct EditRegisterEntrySheet: View {
    let entry: RemoteRegisterEntry
    @Binding var cashText: String
    @Binding var cardText: String
    let onSave: (Double, Double) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Edit totals for \(entry.employeeName)") {
                    TextField("Cash amount", text: $cashText)
                        .keyboardType(.decimalPad)

                    TextField("Card amount", text: $cardText)
                        .keyboardType(.decimalPad)
                }
            }
            .navigationTitle("Edit Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard
                            let cash = Double(cashText),
                            let card = Double(cardText)
                        else {
                            return
                        }
                        onSave(cash, card)
                        dismiss()
                    }
                }
            }
        }
    }
}
