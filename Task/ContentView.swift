//
//  ContentView.swift
//  Task
//
//  MVVM Layer: View (Root)
//  Purpose: Main container view with tab-based navigation
//
//  This is the root view of the application, providing:
//  - Tab bar navigation between features
//  - Dependency injection for child views
//  - Environment setup (location manager, color scheme)
//
//  Dependency Injection:
//  - Uses DependencyContainer.shared for all dependencies
//  - Creates ViewModels via factory methods
//  - Injects LocationManager as environment object
//

import SwiftUI
import SwiftData

// MARK: - Content View
/// Root view containing the main tab bar navigation.
///
/// This view serves as the entry point for user interaction,
/// organizing the app's two main features into a tab-based interface:
/// 1. Customer Service Centers (SOAP/XML API)
/// 2. Movie Browser (REST/JSON API)
///
/// Supports both Light and Dark mode through system color scheme.
struct ContentView: View {
    
    // MARK: - Dependencies
    
    /// Shared dependency container for ViewModels and services
    private var container = DependencyContainer.shared
    
    /// Current color scheme (light/dark) from environment
    @Environment(\.colorScheme) private var colorScheme
    
    // MARK: - Body
    
    var body: some View {
        TabView {
            // MARK: Tab 1 - Customer Service Centers
            /// Displays DEWA Customer Service Center locations
            /// - Fetches data from SOAP/XML API
            /// - Shows locations sorted by distance
            /// - Detail view uses UIKit (MapKit integration)
            LocationsListView(viewModel: container.makeLocationsViewModel())
                .environmentObject(container.locationManager)  // Inject location services
                .tabItem {
                    Label("Service Centers", systemImage: "building.2")
                }
            
            // MARK: Tab 2 - Movie Browser
            /// Movie search and browsing interface
            /// - Fetches data from IMDb236 REST API
            /// - Supports search with debouncing
            /// - Favorites stored via SwiftData
            MoviesListView(viewModel: container.makeMoviesViewModel())
                .tabItem {
                    Label("Movies", systemImage: "film")
                }
        }
        // Set accent color for tab bar selection
        .tint(.blue)
    }
}

// MARK: - Previews
/// Preview with in-memory SwiftData container
/// Used for development and testing without affecting real data
#Preview {
    ContentView()
        .modelContainer(for: FavoriteMovie.self, inMemory: true)
}

/// Basic preview without model container
#Preview {
    ContentView()
}
