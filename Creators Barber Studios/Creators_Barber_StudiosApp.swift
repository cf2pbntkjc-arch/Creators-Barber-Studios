//
//  Creators_Barber_StudiosApp.swift
//  Creators Barber Studios
//
//  Created by Garrett Donaldson on 12/18/25.
//

import SwiftUI
import SwiftData

@main
struct Creators_Barber_StudiosApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Item.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}
