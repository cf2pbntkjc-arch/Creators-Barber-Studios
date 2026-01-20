//
//  EmployeeSettingsView.swift
//  Creators Barber Studios
//
//  Created by Garrett Donaldson on 12/21/25.
//

//
//  EmployeeSettingsView.swift
//  Creators Barber Studios
//

import SwiftUI
import SwiftData

struct EmployeeSettingsView: View {

    @Environment(\.modelContext) private var context
    @Query(sort: \UserAccount.name) private var users: [UserAccount]

    let currentUser: UserAccount   // the logged-in owner

    @State private var isShowingAddSheet = false
    @State private var userToEdit: UserAccount?
    @State private var alertMessage: String?

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()

            VStack(spacing: 16) {
                header

                if let alertMessage {
                    Text(alertMessage)
                        .font(.app(12))
                        .foregroundColor(.appAccent)
                }

                if users.isEmpty {
                    Spacer()
                    Text("No employees yet.")
                        .font(.app(18))
                        .foregroundColor(.gray)
                    Spacer()
                } else {
                    List {
                        ForEach(users) { user in
                            employeeRow(user)
                                .listRowBackground(Color.appSurface)
                        }
                        .onDelete(perform: delete)
                    }
                    .scrollContentBackground(.hidden)
                    .background(Color.appBackground)
                }

                Button {
                    userToEdit = nil           // add mode
                    isShowingAddSheet = true
                } label: {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Add Employee")
                    }
                    .font(.app(18))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.appAccent)
                    .foregroundColor(.black)
                    .cornerRadius(14)
                }
                .padding(.horizontal, 4)
                .padding(.bottom, 12)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
        }
        .navigationTitle("Employee Settings")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isShowingAddSheet) {
            EmployeeEditSheet(
                user: userToEdit,
                isNew: userToEdit == nil,
                onSave: handleSave(user:name:pin:isOwner:)
            )
        }
    }

    // MARK: - Subviews

    private var header: some View {
        VStack(spacing: 6) {
            Text("Manage Employees")
                .font(.app(28))
                .foregroundColor(.white)

            Text("Add, edit or remove staff accounts")
                .font(.app(16))
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func employeeRow(_ user: UserAccount) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(user.name)
                    .font(.app(18))
                    .foregroundColor(.white)

                HStack {
                    Text("PIN: \(user.pin)")
                    Text(user.isOwner ? "Owner" : "Employee")
                }
                .font(.app(12))
                .foregroundColor(.gray)
            }

            Spacer()

            Button {
                userToEdit = user
                isShowingAddSheet = true
            } label: {
                Image(systemName: "pencil")
                    .foregroundColor(.appAccent)
            }
        }
        .padding(.vertical, 6)
    }

    // MARK: - Actions

    private func handleSave(
        user existingUser: UserAccount?,
        name: String,
        pin: String,
        isOwner: Bool
    ) {
        alertMessage = nil

        if let existingUser {
            // EDIT (pin is shown but not changed here to keep things simple)
            existingUser.name = name
            existingUser.isOwner = isOwner

            do {
                try context.save()
                FirestoreService.shared.upsertUser(
                    pin: existingUser.pin,
                    name: name,
                    isOwner: isOwner
                )
                alertMessage = "Updated \(name)."
            } catch {
                alertMessage = "Could not update employee."
                print("❌ SwiftData update user error:", error)
            }

        } else {
            // ADD
            let newUser = UserAccount(pin: pin, name: name, isOwner: isOwner)
            context.insert(newUser)

            do {
                try context.save()
                FirestoreService.shared.upsertUser(
                    pin: pin,
                    name: name,
                    isOwner: isOwner
                )
                alertMessage = "Added \(name)."
            } catch {
                alertMessage = "Could not save new employee."
                print("❌ SwiftData add user error:", error)
            }
        }
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            let user = users[index]

            // prevent deleting yourself (optional)
            if user.pin == currentUser.pin {
                alertMessage = "You can't delete your own account."
                continue
            }

            context.delete(user)
            FirestoreService.shared.deleteUser(pin: user.pin)
        }

        do {
            try context.save()
        } catch {
            print("❌ SwiftData delete user error:", error)
        }
    }
}

// MARK: - Edit / Add Sheet

private struct EmployeeEditSheet: View {

    let user: UserAccount?
    let isNew: Bool
    let onSave: (UserAccount?, String, String, Bool) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var pin: String = ""
    @State private var isOwner: Bool = false

    var body: some View {
        NavigationStack {
            Form {
                Section(isNew ? "New Employee" : "Edit Employee") {
                    TextField("Name", text: $name)
                        .font(.app(16))

                    if isNew {
                        TextField("4-digit PIN", text: $pin)
                            .keyboardType(.numberPad)
                            .font(.app(16))
                    } else {
                        HStack {
                            Text("PIN")
                            Spacer()
                            Text(pin)
                                .foregroundColor(.gray)
                        }
                        .font(.app(16))
                    }

                    Toggle("Owner account", isOn: $isOwner)
                }
            }
            .navigationTitle(isNew ? "Add Employee" : "Edit Employee")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(user, name, pin, isOwner)
                        dismiss()
                    }
                }
            }
            .onAppear {
                if let user, !initializedFromUser {
                    name = user.name
                    pin = user.pin
                    isOwner = user.isOwner
                    initializedFromUser = true
                }
            }
        }
    }

    @State private var initializedFromUser = false
}
