//
//  NetworkClient.swift
//  Task
//
//  MVVM Layer: Networking Module
//  Purpose: Reusable network clients for REST (JSON) and SOAP (XML) APIs
//
//  Design Patterns Used:
//  - Protocol-Oriented Programming: NetworkClientProtocol for abstraction
//  - Dependency Injection: Clients can be injected with custom URLSession
//  - Strategy Pattern: Different clients for different API types
//
//  This separation allows:
//  - Easy unit testing with mock network clients
//  - Different configurations for different API requirements
//  - Consistent error handling across all network operations
//

import Foundation

// MARK: - Network Client Protocol
/// Protocol defining the contract for all network clients.
///
/// This abstraction enables:
/// - Dependency injection in repositories
/// - Easy mocking for unit tests
/// - Swappable implementations (REST, XML, GraphQL, etc.)
///
/// Example Mock for Testing:
/// ```swift
/// class MockNetworkClient: NetworkClientProtocol {
///     var mockData: Data?
///     func fetchData(from url: URL) async throws -> Data {
///         return mockData ?? Data()
///     }
/// }
/// ```
protocol NetworkClientProtocol {
    /// Fetches raw data from the given URL
    /// - Parameter url: The URL to fetch data from
    /// - Returns: Raw Data from the response
    /// - Throws: NetworkError if the request fails
    func fetchData(from url: URL) async throws -> Data
}

// MARK: - REST Network Client
/// Network client optimized for REST APIs returning JSON data.
///
/// Features:
/// - Automatic RapidAPI header injection for IMDb236 API
/// - Response caching for improved performance
/// - Comprehensive error mapping to NetworkError types
/// - Generic JSON decoding support
///
/// Usage:
/// ```swift
/// let client = RESTNetworkClient()
/// let movies = try await client.fetch([Movie].self, from: url)
/// ```
final class RESTNetworkClient: NetworkClientProtocol {
    
    // MARK: - Properties
    
    /// URLSession for making network requests
    /// Injected for testability - can use mock session in tests
    private let session: URLSession
    
    /// URL cache for storing responses
    /// Reduces network calls for repeated requests
    private let cache: URLCache
    
    // MARK: - Initialization
    
    /// Creates a new REST network client
    /// - Parameters:
    ///   - session: URLSession to use (defaults to shared session)
    ///   - cache: URLCache for response caching (defaults to shared cache)
    init(session: URLSession = .shared, cache: URLCache = .shared) {
        self.session = session
        self.cache = cache
    }
    
    // MARK: - NetworkClientProtocol
    
    /// Fetches raw data from a URL with automatic header injection
    /// - Parameter url: The URL to fetch from
    /// - Returns: Raw response data
    /// - Throws: NetworkError on failure
    func fetchData(from url: URL) async throws -> Data {
        // Create request with caching and timeout configuration
        var request = URLRequest(url: url)
        request.cachePolicy = .returnCacheDataElseLoad  // Use cache when available
        request.timeoutInterval = 30                      // 30 second timeout
        
        // Inject RapidAPI authentication headers for IMDb236 API
        // This is checked by hostname to avoid sending keys to other APIs
        if url.host?.contains("rapidapi.com") == true {
            request.setValue(APIConfig.rapidAPIKey, forHTTPHeaderField: "x-rapidapi-key")
            request.setValue(APIConfig.rapidAPIHost, forHTTPHeaderField: "x-rapidapi-host")
        }
        
        do {
            // Perform async network request using Swift Concurrency
            let (data, response) = try await session.data(for: request)
            
            // Validate HTTP response
            guard let httpResponse = response as? HTTPURLResponse else {
                throw NetworkError.invalidResponse
            }
            
            // Check for successful status code (200-299)
            guard (200...299).contains(httpResponse.statusCode) else {
                throw NetworkError.httpError(statusCode: httpResponse.statusCode)
            }
            
            return data
            
        } catch let error as NetworkError {
            // Re-throw NetworkErrors as-is
            throw error
        } catch let error as URLError {
            // Map URLError codes to appropriate NetworkError cases
            switch error.code {
            case .notConnectedToInternet, .networkConnectionLost:
                throw NetworkError.networkUnavailable
            case .timedOut:
                throw NetworkError.timeout
            default:
                throw NetworkError.unknown(error)
            }
        } catch {
            // Wrap unknown errors
            throw NetworkError.unknown(error)
        }
    }
    
    // MARK: - Generic JSON Fetching
    
    /// Fetches and decodes JSON data into a Decodable type
    /// - Parameters:
    ///   - type: The type to decode into (must conform to Decodable)
    ///   - url: The URL to fetch from
    /// - Returns: Decoded object of the specified type
    /// - Throws: NetworkError on failure (including decoding errors)
    func fetch<T: Decodable>(_ type: T.Type, from url: URL) async throws -> T {
        let data = try await fetchData(from: url)
        
        do {
            let decoder = JSONDecoder()
            // Convert snake_case JSON keys to camelCase Swift properties
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            return try decoder.decode(type, from: data)
        } catch {
            throw NetworkError.decodingError(error)
        }
    }
}

// MARK: - XML Network Client
/// Network client optimized for SOAP/XML APIs.
///
/// Features:
/// - Configures headers to mimic native iOS app requests
/// - Handles XML responses (parsing done separately by mappers)
/// - Same error handling as REST client for consistency
///
/// Note: XML parsing is handled by dedicated mapper classes
/// (e.g., CustomerServiceXMLMapper) to maintain separation of concerns.
final class XMLNetworkClient: NetworkClientProtocol {
    
    // MARK: - Properties
    
    /// URLSession for making network requests
    private let session: URLSession
    
    // MARK: - Initialization
    
    /// Creates a new XML network client
    /// - Parameter session: URLSession to use (defaults to shared session)
    init(session: URLSession = .shared) {
        self.session = session
    }
    
    // MARK: - NetworkClientProtocol
    
    /// Fetches XML data from a URL
    /// - Parameter url: The URL to fetch XML from
    /// - Returns: Raw XML data for parsing
    /// - Throws: NetworkError on failure
    func fetchData(from url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        
        // Set headers that mimic a native iOS application request
        // Some APIs (like DEWA) may block requests without proper headers
        request.setValue("*/*", forHTTPHeaderField: "Accept")
        request.setValue("en-US,en;q=0.9", forHTTPHeaderField: "Accept-Language")
        request.setValue("gzip, deflate, br", forHTTPHeaderField: "Accept-Encoding")
        request.setValue("Task/1.0 CFNetwork/1494.0.7 Darwin/23.4.0", forHTTPHeaderField: "User-Agent")
        
        do {
            let (data, response) = try await session.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw NetworkError.invalidResponse
            }
            
            guard (200...299).contains(httpResponse.statusCode) else {
                throw NetworkError.httpError(statusCode: httpResponse.statusCode)
            }
            
            return data
            
        } catch let error as NetworkError {
            throw error
        } catch let error as URLError {
            switch error.code {
            case .notConnectedToInternet, .networkConnectionLost:
                throw NetworkError.networkUnavailable
            case .timedOut:
                throw NetworkError.timeout
            default:
                throw NetworkError.unknown(error)
            }
        } catch {
            throw NetworkError.unknown(error)
        }
    }
}
