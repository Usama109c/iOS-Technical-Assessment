//
//  TaskApp.swift
//  Task
//
//  MVVM Layer: Application Entry Point
//  Purpose: Configures and launches the iOS application
//
//  This file contains:
//  - @main attribute marking the app entry point
//  - SwiftData model container setup for persistence
//  - Root view configuration
//
//  SwiftData Configuration:
//  - Stores FavoriteMovie entities
//  - Uses file-based storage (not in-memory)
//  - Ensures Application Support directory exists
//

import SwiftUI
import SwiftData

// MARK: - Application Entry Point
/// Main application struct - entry point for the iOS app.
///
/// This struct configures:
/// 1. SwiftData persistence for favorites
/// 2. Root ContentView
/// 3. Environment injection for model container
@main
struct TaskApp: App {
    
    // MARK: - SwiftData Model Container
    
    /// Shared model container for SwiftData persistence.
    ///
    /// This container manages:
    /// - FavoriteMovie entity storage
    /// - Database file in Application Support directory
    /// - Automatic schema migration (if needed)
    ///
    /// The container is created once at app launch and shared
    /// throughout the app via the .modelContainer modifier.
    var sharedModelContainer: ModelContainer = {
        // Define the schema with all SwiftData models
        let schema = Schema([
            FavoriteMovie.self,  // Stores user's favorite movies
        ])
        
        // Ensure Application Support directory exists
        // This prevents file creation errors on first launch
        let appSupportURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        if !FileManager.default.fileExists(atPath: appSupportURL.path) {
            try? FileManager.default.createDirectory(at: appSupportURL, withIntermediateDirectories: true)
        }
        
        // Configure model storage (file-based, not in-memory)
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            // Fatal error if database cannot be created
            // This should only happen due to disk issues or schema conflicts
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()
    
    // MARK: - App Body
    
    /// The main scene configuration for the app.
    ///
    /// Sets up:
    /// - WindowGroup as the primary scene type
    /// - ContentView as the root view
    /// - Model container environment for SwiftData access
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        // Inject model container into environment
        // This makes @Query and @Environment(\.modelContext) work in child views
        .modelContainer(sharedModelContainer)
    }
}
