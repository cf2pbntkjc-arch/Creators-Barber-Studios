//
//  Creators_Barber_StudiosApp.swift
//  Creators Barber Studios
//
//  Created by Garrett Donaldson on 12/18/25.
//

import SwiftUI
import SwiftData
import Firebase

@main
struct Creators_Barber_StudiosApp: App {

    init() {
        FirebaseApp.configure()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.font,
                    .custom("BebasNeue-Regular",
                            size: 18,
                            relativeTo: .body)
                )
        }
        .modelContainer(for: [
            UserAccount.self,
            CashRegisterEntry.self,
            PhotoItem.self
        ])
    }
}
