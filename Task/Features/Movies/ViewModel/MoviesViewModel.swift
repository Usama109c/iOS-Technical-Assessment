//
//  MoviesViewModel.swift
//  Task
//
//  MVVM Layer: ViewModel
//  Purpose: Manages UI state and business logic for Movie Browser feature
//
//  ViewModel Responsibilities:
//  - Manages view state (idle, loading, loaded, error, empty)
//  - Handles search with automatic debouncing
//  - Coordinates pagination (load more)
//  - Prepares data for display in Views
//
//  Search Strategy:
//  - Debounces search input by 500ms to reduce API calls
//  - Cancels previous search when new query is entered
//  - Shows loading state during search
//
//  Pagination:
//  - Tracks current page and ability to load more
//  - Appends new results to existing list
//  - Auto-triggers load when reaching end of list
//

import Foundation
import Combine
import SwiftData

// MARK: - View State Enum
/// Represents all possible states of the movies list screen.
enum MoviesViewState: Equatable {
    /// Initial state - no search performed yet
    case idle
    
    /// Initial search in progress
    case loading
    
    /// Movies loaded successfully
    case loaded
    
    /// Loading additional results (pagination)
    case loadingMore
    
    /// No movies found for query
    case empty
    
    /// An error occurred
    case error(String)
}

// MARK: - Movies ViewModel
/// ViewModel for the Movie Browser feature.
///
/// This class manages the search functionality and state for the movies list.
/// It handles:
/// - Search with debouncing to reduce API calls
/// - Pagination for loading more results
/// - State management for loading/error/empty states
///
/// Usage in SwiftUI:
/// ```swift
/// struct MoviesListView: View {
///     @StateObject var viewModel: MoviesViewModel
///     
///     var body: some View {
///         TextField("Search", text: $viewModel.searchQuery)
///         // Search triggers automatically via debounce
///         
///         switch viewModel.state {
///         case .loading: ProgressView()
///         case .loaded: List(viewModel.movies) { ... }
///         // ...
///         }
///     }
/// }
/// ```
@MainActor
final class MoviesViewModel: ObservableObject {
    
    // MARK: - Published Properties (UI State)
    
    /// Current view state - drives UI rendering
    @Published private(set) var state: MoviesViewState = .idle
    
    /// List of movies from search results
    @Published private(set) var movies: [Movie] = []
    
    /// Current search query - bound to TextField
    /// Changes trigger debounced search via Combine
    @Published var searchQuery: String = ""
    
    /// Currently selected movie for navigation
    @Published var selectedMovie: Movie?
    
    /// Whether more results are available to load
    @Published private(set) var canLoadMore: Bool = false
    
    // MARK: - Dependencies
    
    /// Repository for data access
    private let repository: MovieRepository
    
    // MARK: - Private Properties
    
    /// Current pagination page number
    private var currentPage: Int = 1
    
    /// Combine subscriptions storage
    private var cancellables = Set<AnyCancellable>()
    
    /// Reference to current search task (for cancellation)
    private var searchTask: Task<Void, Never>?
    
    // MARK: - Initialization
    
    /// Creates a new MoviesViewModel
    /// - Parameter repository: Data source for movie operations
    init(repository: MovieRepository) {
        self.repository = repository
        setupSearchDebounce()
    }
    
    // MARK: - Public Methods
    
    /// Performs a movie search with the current query.
    ///
    /// Note: This is called automatically via the debounce pipeline,
    /// but can also be called directly for immediate search.
    ///
    /// - Resets to page 1 for new searches
    /// - Updates state based on result
    func search() async {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Clear results for empty query
        guard !query.isEmpty else {
            movies = []
            state = .idle
            return
        }
        
        // Reset to first page for new search
        currentPage = 1
        state = .loading
        
        do {
            let result = try await repository.searchMovies(query: query, page: currentPage)
            
            if !result.movies.isEmpty {
                movies = result.movies
                canLoadMore = result.hasMore
                state = .loaded
            } else {
                movies = []
                state = .empty
            }
        } catch {
            state = .error(error.localizedDescription)
        }
    }
    
    /// Loads additional results for pagination.
    ///
    /// - Increments page number and appends results
    /// - Only works if canLoadMore is true
    /// - Shows loadingMore state during fetch
    func loadMore() async {
        // Guard against duplicate calls or no more results
        guard canLoadMore, state != .loadingMore else { return }
        
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }
        
        state = .loadingMore
        currentPage += 1
        
        do {
            let result = try await repository.searchMovies(query: query, page: currentPage)
            
            // Append new results to existing list
            movies.append(contentsOf: result.movies)
            canLoadMore = result.hasMore
            state = .loaded
            
        } catch {
            // Revert page on failure, keep existing results visible
            currentPage -= 1
            state = .loaded
        }
    }
    
    /// Triggers pagination when user scrolls to a specific item.
    ///
    /// - Parameter currentItem: The movie currently being displayed
    ///
    /// Call this from the view when rendering each item.
    /// If the item is the last one, pagination is triggered.
    func loadMoreIfNeeded(currentItem: Movie) {
        // Only trigger if this is the last item
        guard let lastItem = movies.last, lastItem.id == currentItem.id else { return }
        
        Task {
            await loadMore()
        }
    }
    
    /// Clears the current search and resets state.
    ///
    /// Call this when user taps clear button or wants to start fresh.
    func clearSearch() {
        searchQuery = ""
        movies = []
        currentPage = 1
        canLoadMore = false
        state = .idle
    }
    
    // MARK: - Private Methods
    
    /// Sets up Combine pipeline for search debouncing.
    ///
    /// This creates a reactive pipeline that:
    /// 1. Observes changes to searchQuery
    /// 2. Waits 500ms after last change (debounce)
    /// 3. Ignores duplicate queries
    /// 4. Cancels any in-flight search
    /// 5. Triggers new search
    ///
    /// Debouncing prevents excessive API calls while user is typing.
    private func setupSearchDebounce() {
        $searchQuery
            .debounce(for: .milliseconds(500), scheduler: DispatchQueue.main)
            .removeDuplicates()  // Don't search same query twice
            .sink { [weak self] query in
                guard let self = self else { return }
                
                // Cancel any previous search task to avoid race conditions
                self.searchTask?.cancel()
                
                // Start new search task
                self.searchTask = Task {
                    await self.search()
                }
            }
            .store(in: &cancellables)
    }
}
