//
//  MovieRepository.swift
//  Task
//
//  MVVM Layer: Repository
//  Purpose: Data access layer for movie information from IMDb236 API
//
//  Repository Pattern Benefits:
//  - Abstracts API complexity from ViewModels
//  - Provides in-memory caching for performance
//  - Single source of truth for movie data
//  - Testable via protocol abstraction
//
//  Caching Strategy:
//  - In-memory caches for search results and details
//  - Thread-safe access using DispatchQueue
//  - Cache key combines query and page for searches
//  - Details cached by IMDb ID
//
//  Data Flow:
//  ┌────────────────┐     ┌────────────┐     ┌───────────┐
//  │ IMDb236 API    │ --> │ Repository │ --> │ ViewModel │
//  │ (REST/JSON)    │     │  (cache)   │     │           │
//  └────────────────┘     └────────────┘     └───────────┘
//

import Foundation

// MARK: - Search Result Wrapper
/// Wrapper for paginated search results.
///
/// Contains the movies array plus pagination metadata.
/// Note: IMDb236 autocomplete API doesn't support true pagination,
/// so hasMore is typically false.
struct MovieSearchResult {
    /// Array of movies matching the search
    let movies: [Movie]
    
    /// Whether more results are available
    let hasMore: Bool
    
    /// Current page number
    let page: Int
}

// MARK: - Repository Protocol
/// Protocol defining the contract for movie data access.
///
/// This abstraction enables:
/// - Dependency injection in ViewModels
/// - Easy mocking for unit tests
/// - Swappable implementations (live, mock, offline)
protocol MovieRepositoryProtocol {
    /// Searches for movies matching the query
    func searchMovies(query: String, page: Int) async throws -> MovieSearchResult
    
    /// Fetches detailed information for a specific movie
    func getMovieDetails(id: String) async throws -> MovieDetail
}

// MARK: - Movie Repository Implementation
/// Repository for fetching and caching movie data from IMDb236 API.
///
/// This class manages all movie data operations including:
/// - Searching movies via autocomplete API
/// - Fetching full movie details
/// - In-memory caching for performance
///
/// Thread Safety:
/// Cache operations use a concurrent queue with barrier writes
/// to ensure thread-safe access from multiple concurrent requests.
///
/// Usage:
/// ```swift
/// let repo = MovieRepository(networkClient: restClient)
/// let result = try await repo.searchMovies(query: "inception", page: 1)
/// let details = try await repo.getMovieDetails(id: "tt1375666")
/// ```
final class MovieRepository: MovieRepositoryProtocol {
    
    // MARK: - Dependencies
    
    /// Network client for REST API requests
    private let networkClient: RESTNetworkClient
    
    // MARK: - Cache Storage
    
    /// Cache for search results - keyed by "query_page"
    private var searchCache: [String: MovieSearchResult] = [:]
    
    /// Cache for movie details - keyed by IMDb ID
    private var detailsCache: [String: MovieDetail] = [:]
    
    /// Concurrent queue for thread-safe cache access
    /// Uses barrier flag for writes to prevent race conditions
    private let cacheQueue = DispatchQueue(label: "com.task.movieCache", attributes: .concurrent)
    
    // MARK: - Constants
    
    /// Number of results to display per page (for UI purposes)
    private let resultsPerPage = 10
    
    // MARK: - Initialization
    
    /// Creates a new movie repository
    /// - Parameter networkClient: REST client for API requests
    init(networkClient: RESTNetworkClient) {
        self.networkClient = networkClient
    }
    
    // MARK: - Public Methods
    
    /// Searches for movies matching the query.
    ///
    /// - Parameters:
    ///   - query: Search term (movie title)
    ///   - page: Page number for pagination (currently unused by API)
    /// - Returns: MovieSearchResult containing matching movies
    /// - Throws: NetworkError on API or decoding failure
    ///
    /// Implementation Notes:
    /// - Results are cached by query+page combination
    /// - Only movies are returned (TV series filtered out)
    /// - IMDb236 autocomplete doesn't support pagination
    func searchMovies(query: String, page: Int) async throws -> MovieSearchResult {
        // Create cache key from normalized query and page
        let cacheKey = "\(query.lowercased())_\(page)"
        
        // Return cached result if available
        if let cached = getCachedSearch(key: cacheKey) {
            return cached
        }
        
        // Build API URL
        guard let url = APIEndpoint.movieSearch(query: query, page: page).url else {
            throw NetworkError.invalidURL
        }
        
        // Fetch from API
        let data = try await networkClient.fetchData(from: url)
        
        do {
            // IMDb236 API returns an array of movies directly
            let movies = try JSONDecoder().decode([Movie].self, from: data)
            
            // Filter to only include movies (exclude TV series, shorts, etc.)
            let filteredMovies = movies.filter { $0.type == "movie" }
            
            // Autocomplete API doesn't support pagination
            let hasMore = false
            
            let result = MovieSearchResult(
                movies: filteredMovies,
                hasMore: hasMore,
                page: page
            )
            
            // Store in cache for future requests
            setCachedSearch(key: cacheKey, result: result)
            
            return result
            
        } catch {
            throw NetworkError.decodingError(error)
        }
    }
    
    /// Fetches detailed information for a specific movie.
    ///
    /// - Parameter id: IMDb ID (e.g., "tt0111161")
    /// - Returns: Full movie details
    /// - Throws: NetworkError on API or decoding failure
    ///
    /// Caching: Results are cached by IMDb ID for quick access
    func getMovieDetails(id: String) async throws -> MovieDetail {
        // Return cached details if available
        if let cached = getCachedDetails(id: id) {
            return cached
        }
        
        // Build API URL
        guard let url = APIEndpoint.movieDetails(id: id).url else {
            throw NetworkError.invalidURL
        }
        
        // Fetch from API
        let data = try await networkClient.fetchData(from: url)
        
        do {
            // Decode full movie details
            let detail = try JSONDecoder().decode(MovieDetail.self, from: data)
            
            // Store in cache
            setCachedDetails(id: id, detail: detail)
            
            return detail
            
        } catch {
            throw NetworkError.decodingError(error)
        }
    }
    
    // MARK: - Cache Management (Thread-Safe)
    
    /// Retrieves cached search result (thread-safe read)
    private func getCachedSearch(key: String) -> MovieSearchResult? {
        cacheQueue.sync {
            searchCache[key]
        }
    }
    
    /// Stores search result in cache (thread-safe write with barrier)
    private func setCachedSearch(key: String, result: MovieSearchResult) {
        cacheQueue.async(flags: .barrier) {
            self.searchCache[key] = result
        }
    }
    
    /// Retrieves cached movie details (thread-safe read)
    private func getCachedDetails(id: String) -> MovieDetail? {
        cacheQueue.sync {
            detailsCache[id]
        }
    }
    
    /// Stores movie details in cache (thread-safe write with barrier)
    private func setCachedDetails(id: String, detail: MovieDetail) {
        cacheQueue.async(flags: .barrier) {
            self.detailsCache[id] = detail
        }
    }
    
    /// Clears all cached data.
    ///
    /// Call this to free memory or force fresh data on next request.
    /// Uses barrier to ensure no concurrent reads during clear.
    func clearCache() {
        cacheQueue.async(flags: .barrier) {
            self.searchCache.removeAll()
            self.detailsCache.removeAll()
        }
    }
}
