//
//  DependencyContainer.swift
//  Task
//
//  MVVM Layer: Dependency Injection
//  Purpose: Centralized dependency management using the Service Locator pattern
//
//  Design Patterns Used:
//  - Singleton: Single shared instance accessible throughout the app
//  - Lazy Initialization: Dependencies created only when first accessed
//  - Factory Pattern: ViewModels created through factory methods
//  - Dependency Injection: Components receive their dependencies from container
//
//  Benefits:
//  - Testability: Easy to swap implementations with mocks
//  - Loose Coupling: Components don't create their own dependencies
//  - Single Responsibility: Configuration centralized in one place
//  - Lifecycle Management: Controlled creation and sharing of instances
//

import Foundation

// MARK: - Dependency Container
/// Central container that manages all application dependencies.
///
/// This class implements a simplified form of dependency injection,
/// making it easy to manage dependencies and swap them for testing.
///
/// Usage in Production:
/// ```swift
/// let viewModel = DependencyContainer.shared.makeMoviesViewModel()
/// ```
///
/// Usage in Tests (with mock injection):
/// ```swift
/// class MockMovieRepository: MovieRepositoryProtocol { ... }
/// // Create custom container or inject mock directly
/// ```
@MainActor
final class DependencyContainer {
    
    // MARK: - Network Clients
    
    /// REST client for JSON-based APIs (Movies/IMDb)
    /// - Uses lazy initialization to defer creation until first use
    /// - Single instance shared across all repositories needing REST
    lazy var restClient: RESTNetworkClient = RESTNetworkClient()
    
    /// XML client for SOAP/XML APIs (Customer Service Centers/DEWA)
    /// - Configured with appropriate headers for XML responses
    /// - Separate from REST to handle different response formats
    lazy var xmlClient: XMLNetworkClient = XMLNetworkClient()
    
    // MARK: - Location Manager
    
    /// Shared location manager for user location services
    /// - Single instance ensures consistent location state across app
    /// - Handles permission requests and location updates
    lazy var locationManager: LocationManager = LocationManager()
    
    // MARK: - Repositories
    
    /// Repository for customer service center data
    /// - Injected with XML client for DEWA API communication
    /// - Injected with location manager for distance calculations
    lazy var locationRepository: LocationRepository = LocationRepository(
        networkClient: xmlClient,
        locationManager: locationManager
    )
    
    /// Repository for movie data
    /// - Injected with REST client for IMDb236 API communication
    lazy var movieRepository: MovieRepository = MovieRepository(
        networkClient: restClient
    )
    
    // MARK: - ViewModel Factories
    
    /// Creates a new LocationsViewModel instance
    /// - Returns: Configured LocationsViewModel with injected repository
    /// - Note: Factory method allows creating fresh instances if needed
    func makeLocationsViewModel() -> LocationsViewModel {
        LocationsViewModel(repository: locationRepository)
    }
    
    /// Creates a new MoviesViewModel instance
    /// - Returns: Configured MoviesViewModel with injected repository
    func makeMoviesViewModel() -> MoviesViewModel {
        MoviesViewModel(repository: movieRepository)
    }
    
    // MARK: - Shared Instance (Singleton)
    
    /// Global shared instance accessible throughout the application
    /// - Thread-safe due to @MainActor isolation
    /// - Single point of access for all dependencies
    static let shared = DependencyContainer()
    
    /// Private initializer prevents external instantiation
    /// - Ensures singleton pattern is maintained
    /// - For testing, consider creating a separate test container
    private init() {}
}
