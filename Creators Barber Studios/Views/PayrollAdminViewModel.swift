//
//  PayrollAdminViewModel.swift
//  Creators Barber Studios
//
//  Created by Garrett Donaldson on 1/1/26.
//


//
//  PayrollAdminView.swift
//  Creators Barber Studios
//

import SwiftUI
import FirebaseFirestore
import Combine

// MARK: - ViewModel

final class PayrollAdminViewModel: ObservableObject {
    @Published var entries: [RemotePayrollEntry] = []
    @Published var users: [RemoteUser] = []

    private var payrollListener: ListenerRegistration?
    private var usersListener: ListenerRegistration?

    init() {
        startListening()
    }

    deinit {
        payrollListener?.remove()
        usersListener?.remove()
    }

    private func startListening() {
        // All payroll entries for admin
        payrollListener = FirestoreService.shared.listenAllPayrollEntries { [weak self] entries in
            DispatchQueue.main.async {
                self?.entries = entries
            }
        }

        // All employees from Firestore
        usersListener = FirestoreService.shared.listenUsers { [weak self] users in
            DispatchQueue.main.async {
                self?.users = users
            }
        }
    }

    func delete(entry: RemotePayrollEntry) {
        FirestoreService.shared.deletePayrollEntry(id: entry.id)
    }

    func update(
        entry: RemotePayrollEntry,
        newPay: Double,
        newTips: Double,
        newStart: Date,
        newEnd: Date
    ) {
        FirestoreService.shared.updatePayrollEntry(
            id: entry.id,
            payAfterCommission: newPay,
            tips: newTips,
            periodStart: newStart,
            periodEnd: newEnd
        )
    }
}

// MARK: - Main View

struct PayrollAdminView: View {
    let currentUser: UserAccount   // You already have this type in your app

    @StateObject private var viewModel = PayrollAdminViewModel()

    // Add-payroll form
    @State private var selectedEmployeePin: String = ""
    @State private var payText: String = ""
    @State private var tipsText: String = ""
    @State private var periodStart: Date = Date()
    @State private var periodEnd: Date = Date()

    // Editing sheet
    @State private var entryToEdit: RemotePayrollEntry?
    @State private var editPayText: String = ""
    @State private var editTipsText: String = ""
    @State private var editStartDate: Date = Date()
    @State private var editEndDate: Date = Date()

    // Filter + message
    @State private var filterPin: String = "ALL"
    @State private var message: String?

    // All employees sorted by name
    private var employees: [RemoteUser] {
        viewModel.users.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    // Entries filtered by selected employee
    private var filteredEntries: [RemotePayrollEntry] {
        if filterPin == "ALL" {
            return viewModel.entries
        } else {
            return viewModel.entries.filter { $0.employeePin == filterPin }
        }
    }

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()

            VStack(spacing: 16) {
                header

                if let message = message {
                    Text(message)
                        .font(.app(14))
                        .foregroundColor(.appAccent)
                }

                addPayrollSection
                filterSection
                entriesList
            }
            .padding(.horizontal, 16)
        }
        .navigationTitle("Payroll Admin")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $entryToEdit) { entry in
            EditPayrollEntrySheet(
                entry: entry,
                payText: $editPayText,
                tipsText: $editTipsText,
                periodStart: $editStartDate,
                periodEnd: $editEndDate
            ) { newPay, newTips, newStart, newEnd in
                viewModel.update(
                    entry: entry,
                    newPay: newPay,
                    newTips: newTips,
                    newStart: newStart,
                    newEnd: newEnd
                )
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 4) {
            Text("Payroll (Admin)")
                .font(.app(26))
                .foregroundColor(.white)

            Text("Add & manage staff payroll entries")
                .font(.app(16))
                .foregroundColor(.appAccent)
        }
        .padding(.top, 10)
    }

    // MARK: - Add Payroll Section

    private var addPayrollSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Add Payroll")
                .font(.app(18))
                .foregroundColor(.white)

            // Employee picker
            Picker("Employee", selection: $selectedEmployeePin) {
                Text("Select employee").tag("")
                ForEach(employees) { user in
                    Text(user.name).tag(user.pin)
                }
            }
            .pickerStyle(.menu)
            .tint(.white)

            // Pay + Tips
            HStack {
                TextField("Pay after commission", text: $payText)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)

                TextField("Tips", text: $tipsText)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
            }

            // Date range
            HStack {
                DatePicker("Start", selection: $periodStart, displayedComponents: .date)
                DatePicker("End", selection: $periodEnd, displayedComponents: .date)
            }
            .font(.app(14))
            .foregroundColor(.white)

            Button {
                savePayroll()
            } label: {
                Text("Save Payroll Entry")
                    .font(.app(16))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.appAccent)
                    .foregroundColor(.black)
                    .cornerRadius(10)
            }
        }
        .padding()
        .background(Color.appSurface)
        .cornerRadius(18)
        .shadow(color: .black.opacity(0.6), radius: 10, x: 0, y: 6)
    }

    private func savePayroll() {
        guard let pay = Double(payText),
              let tipsValue = Double(tipsText) else {
            message = "Enter valid numbers for pay and tips."
            return
        }

        guard let employee = employees.first(where: { $0.pin == selectedEmployeePin }) else {
            message = "Please select an employee."
            return
        }

        FirestoreService.shared.savePayrollEntry(
            employeeName: employee.name,
            employeePin: employee.pin,
            periodStart: periodStart,
            periodEnd: periodEnd,
            payAfterCommission: pay,
            tips: tipsValue,
            enteredBy: currentUser.name
        )

        message = "Payroll entry saved for \(employee.name)."
        payText = ""
        tipsText = ""
    }

    // MARK: - Filter Section

    private var filterSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: "All staff", pin: "ALL")

                ForEach(employees) { user in
                    filterChip(title: user.name, pin: user.pin)
                }
            }
        }
    }

    private func filterChip(title: String, pin: String) -> some View {
        Button {
            filterPin = pin
        } label: {
            Text(title)
                .font(.app(14))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(filterPin == pin ? Color.appAccent : Color.appSurface)
                .foregroundColor(filterPin == pin ? .black : .white)
                .cornerRadius(14)
        }
    }

    // MARK: - Entries List

    @ViewBuilder
    private var entriesList: some View {
        if filteredEntries.isEmpty {
            VStack {
                Spacer()
                Text("No payroll entries yet.")
                    .font(.app(16))
                    .foregroundColor(.gray)
                Spacer()
            }
        } else {
            List {
                ForEach(filteredEntries) { entry in
                    Button {
                        entryToEdit = entry
                        editPayText = String(format: "%.2f", entry.payAfterCommission)
                        editTipsText = String(format: "%.2f", entry.tips)
                        editStartDate = entry.periodStart
                        editEndDate = entry.periodEnd
                    } label: {
                        payrollRow(entry)
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(Color.appSurface)
                    .swipeActions {
                        Button(role: .destructive) {
                            viewModel.delete(entry: entry)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color.appBackground)
        }
    }

    private func payrollRow(_ entry: RemotePayrollEntry) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(entry.employeeName)
                    .font(.app(18))
                    .foregroundColor(.white)

                Spacer()

                Text("\(entry.periodStart, style: .date) – \(entry.periodEnd, style: .date)")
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

                let total = entry.payAfterCommission + entry.tips
                Text(total, format: .currency(code: "USD"))
                    .font(.app(16))
                    .foregroundColor(.appAccent)
            }

            Text("Entered by \(entry.enteredBy)")
                .font(.app(12))
                .foregroundColor(.gray)
        }
        .padding(.vertical, 6)
    }
}

// MARK: - Edit Sheet

struct EditPayrollEntrySheet: View {
    let entry: RemotePayrollEntry
    @Binding var payText: String
    @Binding var tipsText: String
    @Binding var periodStart: Date
    @Binding var periodEnd: Date

    let onSave: (Double, Double, Date, Date) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Edit payroll for \(entry.employeeName)") {
                    TextField("Pay after commission", text: $payText)
                        .keyboardType(.decimalPad)

                    TextField("Tips", text: $tipsText)
                        .keyboardType(.decimalPad)

                    DatePicker("Start", selection: $periodStart, displayedComponents: .date)
                    DatePicker("End", selection: $periodEnd, displayedComponents: .date)
                }
            }
            .navigationTitle("Edit Payroll")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard let pay = Double(payText),
                              let tips = Double(tipsText) else {
                            return
                        }
                        onSave(pay, tips, periodStart, periodEnd)
                        dismiss()
                    }
                }
            }
        }
    }
}