//
//  LocationsViewModel.swift
//  Task
//
//  MVVM Layer: ViewModel
//  Purpose: Manages UI state and business logic for Customer Service Locations
//
//  ViewModel Responsibilities:
//  - Manages view state (loading, loaded, error, empty)
//  - Coordinates data fetching via Repository
//  - Prepares data for display in Views
//  - Handles user interactions (selection, refresh)
//  - Observes Repository changes for real-time updates
//
//  Data Binding:
//  Uses @Published properties for reactive UI updates via SwiftUI's ObservableObject
//
//  State Machine:
//  idle -> loading -> loaded/empty/error
//                 |-> (user action) -> loading -> ...
//

import Foundation
import Combine

// MARK: - View State Enum
/// Represents all possible states of the locations list screen.
///
/// Using an enum for view state provides:
/// - Type-safe state management
/// - Exhaustive switch statements in Views
/// - Clear state transitions
/// - Easy testing of all states
enum LocationsViewState: Equatable {
    /// Initial state before any data operation
    case idle
    
    /// Data is being fetched
    case loading
    
    /// Data loaded successfully with locations
    case loaded([CustomerServiceCenter])
    
    /// No locations available
    case empty
    
    /// An error occurred
    case error(String)
    
    /// Custom equality for Equatable conformance
    /// Required because associated values need comparison
    static func == (lhs: LocationsViewState, rhs: LocationsViewState) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle), (.loading, .loading), (.empty, .empty):
            return true
        case (.loaded(let l1), .loaded(let l2)):
            // Compare by IDs for efficiency
            return l1.map { $0.id } == l2.map { $0.id }
        case (.error(let e1), .error(let e2)):
            return e1 == e2
        default:
            return false
        }
    }
}

// MARK: - Locations ViewModel
/// ViewModel for the Customer Service Locations feature.
///
/// This class serves as the intermediary between the View (LocationsListView)
/// and the data layer (LocationRepository). It:
/// - Manages UI state through @Published properties
/// - Handles user actions (fetch, refresh, select)
/// - Observes repository for real-time distance updates
///
/// Usage in SwiftUI:
/// ```swift
/// struct LocationsListView: View {
///     @StateObject var viewModel: LocationsViewModel
///     
///     var body: some View {
///         switch viewModel.state {
///         case .loading: ProgressView()
///         case .loaded(let locations): List(locations) { ... }
///         // ...
///         }
///     }
/// }
/// ```
@MainActor
final class LocationsViewModel: ObservableObject {
    
    // MARK: - Published Properties (UI State)
    
    /// Current view state - drives UI rendering
    @Published private(set) var state: LocationsViewState = .idle
    
    /// Current list of locations (for convenience access)
    @Published private(set) var locations: [CustomerServiceCenter] = []
    
    /// Currently selected location for detail view
    @Published var selectedLocation: CustomerServiceCenter?
    
    /// Controls presentation of detail view
    @Published var showingDetail: Bool = false
    
    // MARK: - Dependencies
    
    /// Repository for data access - injected for testability
    private let repository: LocationRepository
    
    /// Combine subscriptions storage
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Initialization
    
    /// Creates a new LocationsViewModel
    /// - Parameter repository: Data source for location operations
    init(repository: LocationRepository) {
        self.repository = repository
        setupObservers()
    }
    
    // MARK: - Public Methods (User Actions)
    
    /// Fetches locations from the repository
    ///
    /// Called on initial view load. Updates state based on result:
    /// - Sets .loading while fetching
    /// - Sets .loaded with data on success
    /// - Sets .empty if no locations found
    /// - Sets .error on failure
    func fetchLocations() async {
        state = .loading
        
        do {
            // Fetch sorted by distance (nearest first)
            let fetchedLocations = try await repository.getLocationsSortedByDistance()
            
            if fetchedLocations.isEmpty {
                state = .empty
            } else {
                locations = fetchedLocations
                state = .loaded(fetchedLocations)
            }
        } catch {
            state = .error(error.localizedDescription)
        }
    }
    
    /// Refreshes locations from the API
    ///
    /// Called on pull-to-refresh. Forces a fresh fetch from the network
    /// rather than using cached data.
    func refresh() async {
        do {
            // Force fetch fresh data from API
            _ = try await repository.fetchCustomerServiceCenters()
            // Then get sorted results
            let sorted = try await repository.getLocationsSortedByDistance()
            
            if sorted.isEmpty {
                state = .empty
            } else {
                locations = sorted
                state = .loaded(sorted)
            }
        } catch {
            state = .error(error.localizedDescription)
        }
    }
    
    /// Selects a location to view its details
    ///
    /// - Parameter location: The CustomerServiceCenter to view
    ///
    /// This triggers navigation to the detail view by:
    /// 1. Storing the selected location
    /// 2. Setting showingDetail to true (triggers sheet/navigation)
    func selectLocation(_ location: CustomerServiceCenter) {
        selectedLocation = location
        showingDetail = true
    }
    
    // MARK: - Private Methods
    
    /// Sets up Combine observers for reactive updates
    ///
    /// Observes the repository's cachedLocations to receive
    /// real-time updates when user location changes (causing
    /// distance recalculations and re-sorting).
    private func setupObservers() {
        repository.$cachedLocations
            .dropFirst()  // Skip initial empty value
            .receive(on: DispatchQueue.main)  // Ensure UI updates on main thread
            .sink { [weak self] updatedLocations in
                guard let self = self, !updatedLocations.isEmpty else { return }
                // Update local state with new sorted locations
                self.locations = updatedLocations
                self.state = .loaded(updatedLocations)
            }
            .store(in: &cancellables)
    }
}
