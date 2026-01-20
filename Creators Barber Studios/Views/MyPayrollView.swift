//
//  MyPayrollView.swift
//  Creators Barber Studios
//

import SwiftUI
import UIKit

struct MyPayrollView: View {
    let user: UserAccount

    @StateObject private var viewModel: MyPayrollViewModel

    @State private var message: String?

    init(user: UserAccount) {
        self.user = user
        _viewModel = StateObject(wrappedValue: MyPayrollViewModel(employeePin: user.pin))
    }

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()

            VStack(spacing: 16) {
                header

                totalsCard

                entriesList
            }
            .padding(.horizontal, 16)
        }
        .navigationTitle("My Payroll")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Export PDF") {
                    exportMyPayroll()
                }
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 4) {
            Text(user.name)
                .font(.app(24))
                .foregroundColor(.white)

            Text("PIN: \(user.pin)")
                .font(.app(14))
                .foregroundColor(.gray)

            if let message = message {
                Text(message)
                    .font(.app(14))
                    .foregroundColor(.appAccent)
                    .padding(.top, 4)
            }
        }
        .padding(.top, 10)
    }

    // MARK: - Totals

    private var totalsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Year-to-date total")
                .font(.app(16))
                .foregroundColor(.gray)

            Text(viewModel.totalThisYear, format: .currency(code: "USD"))
                .font(.app(24))
                .foregroundColor(.appAccent)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color.appSurface)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.6), radius: 12, x: 0, y: 6)
    }

    // MARK: - List

    private var entriesList: some View {
        Group {
            if viewModel.entries.isEmpty {
                Spacer()
                Text("No payroll entries yet.")
                    .font(.app(16))
                    .foregroundColor(.gray)
                Spacer()
            } else {
                List {
                    ForEach(viewModel.entries) { entry in
                        payrollRow(entry)
                            .listRowBackground(Color.appSurface)
                    }
                }
                .scrollContentBackground(.hidden)
                .background(Color.appBackground)
            }
        }
    }

    private func payrollRow(_ entry: RemotePayrollEntry) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("\(entry.periodStart, format: .dateTime.month().day()) – \(entry.periodEnd, format: .dateTime.month().day())")
                    .font(.app(14))
                    .foregroundColor(.gray)

                Spacer()

                Text(entry.createdAt, style: .date)
                    .font(.app(12))
                    .foregroundColor(.gray)
            }

            HStack(spacing: 16) {
                Text("Pay: \(entry.payAfterCommission, format: .currency(code: "USD"))")
                    .font(.app(14))
                    .foregroundColor(.white)

                Text("Tips: \(entry.tips, format: .currency(code: "USD"))")
                    .font(.app(14))
                    .foregroundColor(.white)

                Spacer()

                Text((entry.payAfterCommission + entry.tips), format: .currency(code: "USD"))
                    .font(.app(16))
                    .foregroundColor(.appAccent)
            }
        }
        .padding(.vertical, 6)
    }

    // MARK: - PDF Export

    private func exportMyPayroll() {
        let entries = viewModel.entries
        guard !entries.isEmpty else {
            message = "No payroll entries to export."
            return
        }

        let title = "Payroll - \(user.name)"
        guard let data = makePayrollPDF(entries: entries, title: title) else { return }

        let fileName = "Payroll-\(user.name.replacingOccurrences(of: " ", with: "_")).pdf"
        sharePDF(data: data, suggestedName: fileName)
    }

    private func makePayrollPDF(entries: [RemotePayrollEntry], title: String) -> Data? {
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792)
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)

        let data = renderer.pdfData { ctx in
            ctx.beginPage()
            let margin: CGFloat = 32
            var y: CGFloat = margin

            let titleAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 22),
                .foregroundColor: UIColor.black   // <-- black text so it shows
            ]
            let bodyAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 12),
                .foregroundColor: UIColor.black
            ]

            (title as NSString).draw(at: CGPoint(x: margin, y: y), withAttributes: titleAttributes)
            y += 30

            let formatter = NumberFormatter()
            formatter.numberStyle = .currency
            formatter.currencyCode = "USD"

            let df = DateFormatter()
            df.dateStyle = .short

            for entry in entries {
                if y > pageRect.height - 80 {
                    ctx.beginPage()
                    y = margin
                }

                let range = "\(df.string(from: entry.periodStart)) – \(df.string(from: entry.periodEnd))"
                let pay = formatter.string(from: entry.payAfterCommission as NSNumber) ?? ""
                let tips = formatter.string(from: entry.tips as NSNumber) ?? ""

                let line = "\(range) | Pay: \(pay) | Tips: \(tips)"
                (line as NSString).draw(at: CGPoint(x: margin, y: y), withAttributes: bodyAttributes)
                y += 18
            }
        }

        return data
    }

    private func sharePDF(data: Data, suggestedName: String) {
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(suggestedName)
        do {
            try data.write(to: tempURL)
        } catch {
            print("🔥 Failed to write temp PDF:", error)
            return
        }

        let activityVC = UIActivityViewController(activityItems: [tempURL], applicationActivities: nil)

        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let root = scene.windows.first?.rootViewController {
            root.present(activityVC, animated: true)
        }
    }
}
