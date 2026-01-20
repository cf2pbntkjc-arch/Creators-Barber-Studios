// File: FirestoreService.swift
// Creators Barber Studios

import Foundation
import FirebaseFirestore
import FirebaseStorage

// MARK: - Models

struct RemoteUser: Identifiable {
    let id: String
    let name: String
    let pin: String
    let role: String
    let isOwner: Bool
    let isActive: Bool

    init?(document: DocumentSnapshot) {
        let data = document.data() ?? [:]

        guard
            let name = data["name"] as? String,
            let pin  = data["pin"] as? String
        else { return nil }

        self.id       = document.documentID
        self.name     = name
        self.pin      = pin
        self.role     = data["role"] as? String ?? ""
        self.isOwner  = data["isOwner"] as? Bool ?? false
        self.isActive = data["active"] as? Bool ?? true
    }
}

struct RemotePayrollEntry: Identifiable {
    let id: String
    let employeeName: String
    let employeePin: String
    let payAfterCommission: Double
    let tips: Double
    let periodStart: Date
    let periodEnd: Date
    let createdAt: Date
    let enteredBy: String

    init?(document: DocumentSnapshot) {
        let data = document.data() ?? [:]

        guard
            let employeeName = data["employeeName"] as? String,
            let employeePin  = data["employeePin"] as? String
        else { return nil }

        self.id = document.documentID
        self.employeeName = employeeName
        self.employeePin  = employeePin
        self.payAfterCommission = data["payAfterCommission"] as? Double ?? 0
        self.tips                = data["tips"] as? Double ?? 0

        let startTs  = data["periodStart"] as? Timestamp
        let endTs    = data["periodEnd"]   as? Timestamp
        let createTs = data["createdAt"]   as? Timestamp

        self.periodStart = startTs?.dateValue() ?? Date()
        self.periodEnd   = endTs?.dateValue() ?? Date()
        self.createdAt   = createTs?.dateValue() ?? Date()
        self.enteredBy   = data["enteredBy"] as? String ?? ""
    }
}

// MARK: - Service

final class FirestoreService {
    static let shared = FirestoreService()
    private let db = Firestore.firestore()
    private let storage = Storage.storage()
}

// MARK: - Users

import Firebase   // (or FirebaseFirestore, both are fine)

extension FirestoreService {

    /// Live updates for all users
    func listenUsers(handler: @escaping ([RemoteUser]) -> Void) -> ListenerRegistration {
        db.collection("users")
            .addSnapshotListener { snapshot, error in
                if let error = error {
                    print("🔥 listenUsers error:", error)
                    handler([])
                    return
                }
                let users = snapshot?.documents.compactMap { RemoteUser(document: $0) } ?? []
                handler(users)
            }
    }

    /// Create or update a user by PIN
    func upsertUser(
        pin: String,
        name: String,
        isOwner: Bool,
        role: String = "employee",
        isActive: Bool = true,
        completion: ((Error?) -> Void)? = nil
    ) {
        let users = db.collection("users")

        users.whereField("pin", isEqualTo: pin).limit(to: 1).getDocuments { snapshot, error in
            if let error = error { print("🔥 upsertUser query:", error); completion?(error); return }

            let data: [String: Any] = [
                "pin": pin,
                "name": name,
                "isOwner": isOwner,
                "role": role,
                "active": isActive
            ]

            if let doc = snapshot?.documents.first {
                users.document(doc.documentID).setData(data, merge: true) { err in
                    if let err = err { print("🔥 upsertUser update:", err) } else { print("✅ user updated") }
                    completion?(err)
                }
            } else {
                users.addDocument(data: data) { err in
                    if let err = err { print("🔥 upsertUser create:", err) } else { print("✅ user created") }
                    completion?(err)
                }
            }
        }
    }

    /// Delete a user by PIN
    func deleteUser(pin: String, completion: ((Error?) -> Void)? = nil) {
        let users = db.collection("users")
        users.whereField("pin", isEqualTo: pin).getDocuments { snapshot, error in
            if let error = error { print("🔥 deleteUser query:", error); completion?(error); return }

            let group = DispatchGroup()
            var lastError: Error?

            snapshot?.documents.forEach { doc in
                group.enter()
                users.document(doc.documentID).delete { err in
                    if let err = err { lastError = err }
                    group.leave()
                }
            }

            group.notify(queue: .main) {
                if let err = lastError { print("🔥 deleteUser:", err) } else { print("🗑️ user deleted") }
                completion?(lastError)
            }
        }
    }
}
// MARK: - Payroll

extension FirestoreService {

    func listenAllPayrollEntries(handler: @escaping ([RemotePayrollEntry]) -> Void) -> ListenerRegistration {
        db.collection("payrollEntries")
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { snapshot, error in
                if let error = error {
                    print("🔥 listenAllPayrollEntries error:", error)
                    handler([])
                    return
                }
                let entries = snapshot?.documents.compactMap { RemotePayrollEntry(document: $0) } ?? []
                handler(entries)
            }
    }

    func listenPayrollEntries(pin: String, handler: @escaping ([RemotePayrollEntry]) -> Void) -> ListenerRegistration {
        db.collection("payrollEntries")
            .whereField("employeePin", isEqualTo: pin)
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { snapshot, error in
                if let error = error {
                    print("🔥 listenPayrollEntries error:", error)
                    handler([])
                    return
                }
                let entries = snapshot?.documents.compactMap { RemotePayrollEntry(document: $0) } ?? []
                handler(entries)
            }
    }

    func savePayrollEntry(
        employeeName: String,
        employeePin: String,
        periodStart: Date,
        periodEnd: Date,
        payAfterCommission: Double,
        tips: Double,
        enteredBy: String
    ) {
        let data: [String: Any] = [
            "employeeName": employeeName,
            "employeePin": employeePin,
            "periodStart": Timestamp(date: periodStart),
            "periodEnd": Timestamp(date: periodEnd),
            "payAfterCommission": payAfterCommission,
            "tips": tips,
            "enteredBy": enteredBy,
            "createdAt": Timestamp(date: Date())
        ]

        db.collection("payrollEntries").addDocument(data: data) { error in
            if let error = error {
                print("🔥 savePayrollEntry error:", error)
            } else {
                print("✅ Payroll entry saved")
            }
        }
    }

    func updatePayrollEntry(
        id: String,
        payAfterCommission: Double,
        tips: Double,
        periodStart: Date,
        periodEnd: Date
    ) {
        let data: [String: Any] = [
            "payAfterCommission": payAfterCommission,
            "tips": tips,
            "periodStart": Timestamp(date: periodStart),
            "periodEnd": Timestamp(date: periodEnd),
            "updatedAt": Timestamp(date: Date())
        ]

        db.collection("payrollEntries").document(id).updateData(data) { error in
            if let error = error {
                print("🔥 updatePayrollEntry error:", error)
            } else {
                print("✅ Payroll entry updated")
            }
        }
    }

    func deletePayrollEntry(id: String) {
        db.collection("payrollEntries").document(id).delete { error in
            if let error = error {
                print("🔥 deletePayrollEntry error:", error)
            } else {
                print("🗑️ Payroll entry deleted")
            }
        }
    }
}

// MARK: - Register entries (owner)

extension FirestoreService {

    func listenAllRegisterEntries(handler: @escaping ([RemoteRegisterEntry]) -> Void) -> ListenerRegistration {
        db.collection("registerEntries")
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { snapshot, error in
                if let error = error {
                    print("🔥 listenAllRegisterEntries error:", error)
                    handler([])
                    return
                }
                let entries = snapshot?.documents.compactMap { RemoteRegisterEntry(document: $0) } ?? []
                handler(entries)
            }
    }

    func saveRegisterEntry(
        employeeName: String,
        employeePin: String,
        createdAt: Date,
        cashAmount: Double,
        cardAmount: Double,
        notes: String?
    ) {
        let data: [String: Any] = [
            "employeeName": employeeName,
            "employeePin": employeePin,
            "createdAt": Timestamp(date: createdAt),
            "cashAmount": cashAmount,
            "cardAmount": cardAmount,
            "notes": notes ?? ""
        ]

        db.collection("registerEntries").addDocument(data: data) { error in
            if let error = error {
                print("🔥 saveRegisterEntry error:", error)
            } else {
                print("✅ Register entry saved")
            }
        }
    }

    func updateRegisterEntry(id: String, cashAmount: Double, cardAmount: Double, notes: String?) {
        let data: [String: Any] = [
            "cashAmount": cashAmount,
            "cardAmount": cardAmount,
            "notes": notes ?? "",
            "updatedAt": Timestamp(date: Date())
        ]

        db.collection("registerEntries").document(id).updateData(data) { error in
            if let error = error {
                print("🔥 updateRegisterEntry error:", error)
            } else {
                print("✅ Register entry updated")
            }
        }
    }

    func deleteRegisterEntry(id: String) {
        db.collection("registerEntries").document(id).delete { error in
            if let error = error {
                print("🔥 deleteRegisterEntry error:", error)
            } else {
                print("🗑️ Register entry deleted")
            }
        }
    }
}

// MARK: - Photos (Firebase Storage)

extension FirestoreService {
    func uploadPhoto(
        forUser name: String,
        imageData: Data,
        completion: @escaping (Result<String, Error>) -> Void
    ) {
        let fileName = UUID().uuidString + ".jpg"
        let ref = storage.reference().child("photos/\(name)/\(fileName)")

        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"

        ref.putData(imageData, metadata: metadata) { _, error in
            if let error = error {
                print("🔥 uploadPhoto error:", error)
                completion(.failure(error))
                return
            }

            ref.downloadURL { url, error in
                if let error = error {
                    print("🔥 downloadURL error:", error)
                    completion(.failure(error))
                    return
                }

                guard let url = url else {
                    completion(.failure(NSError(
                        domain: "FirestoreService",
                        code: -1,
                        userInfo: [NSLocalizedDescriptionKey: "Missing URL"]
                    )))
                    return
                }
                completion(.success(url.absoluteString))
            }
        }
    }
}
