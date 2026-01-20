//
//  PayrollPDFExporter.swift
//  Creators Barber Studios
//
//  Created by Garrett Donaldson on 12/30/25.
//

import UIKit
import PDFKit

struct PayrollPDFExporter {

    static func export(entries: [RemotePayrollEntry], title: String) {
        let pdfMetaData = [
            kCGPDFContextCreator: "Creators Barber Studios",
            kCGPDFContextAuthor: "Creators App",
            kCGPDFContextTitle: title
        ]

        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = pdfMetaData as [String: Any]

        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792) // US Letter
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)

        let data = renderer.pdfData { context in
            context.beginPage()
            var y: CGFloat = 40

            func draw(_ string: String, bold: Bool = false) {
                let font = bold ? UIFont.boldSystemFont(ofSize: 14) : UIFont.systemFont(ofSize: 12)
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .foregroundColor: UIColor.black    // ✅ black text so it’s readable
                ]
                let attributed = NSAttributedString(string: string, attributes: attrs)
                attributed.draw(at: CGPoint(x: 32, y: y))
                y += 18
            }

            draw(title, bold: true)
            y += 10

            let formatter = NumberFormatter()
            formatter.numberStyle = .currency
            formatter.currencyCode = "USD"

            let dateFormatter = DateFormatter()
            dateFormatter.dateStyle = .medium

            for entry in entries {
                if y > pageRect.height - 80 {
                    context.beginPage()
                    y = 40
                }

                draw("Employee: \(entry.employeeName)", bold: true)
                draw("Period: \(dateFormatter.string(from: entry.periodStart)) - \(dateFormatter.string(from: entry.periodEnd))")
                let payString = formatter.string(from: entry.payAfterCommission as NSNumber) ?? "\(entry.payAfterCommission)"
                let tipsString = formatter.string(from: entry.tips as NSNumber) ?? "\(entry.tips)"
                draw("Pay: \(payString)")
                draw("Tips: \(tipsString)")
                draw("Entered by: \(entry.enteredBy)")
                y += 12
            }
        }

        // Save to Files / share sheet
        let tmpURL = FileManager.default.temporaryDirectory.appendingPathComponent("Payroll-\(UUID().uuidString.prefix(6)).pdf")
        do {
            try data.write(to: tmpURL)
            let activityVC = UIActivityViewController(activityItems: [tmpURL], applicationActivities: nil)
            UIApplication.shared.windows.first?.rootViewController?.present(activityVC, animated: true)
        } catch {
            print("🔥 Failed to write payroll PDF:", error)
        }
    }
}
