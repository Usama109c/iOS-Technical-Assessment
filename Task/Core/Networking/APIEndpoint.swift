//
//  APIEndpoint.swift
//  Task
//
//  MVVM Layer: Networking Module
//  Purpose: Centralized API endpoint configuration for all network requests
//
//  This file follows the Single Responsibility Principle by containing
//  only endpoint URL construction logic, separate from the actual
//  network request handling.
//

import Foundation

// MARK: - API Endpoint Configuration
/// Enum defining all available API endpoints in the application.
///
/// Using an enum provides:
/// - Type-safe endpoint definitions
/// - Centralized URL management
/// - Easy addition of new endpoints
/// - Associated values for dynamic parameters (query, page, id)
///
/// Usage:
/// ```swift
/// let url = APIEndpoint.movieSearch(query: "Batman", page: 1).url
/// ```
enum APIEndpoint {
    
    /// DEWA Customer Service Centers XML endpoint
    /// Returns XML data containing all service center locations
    case dewaLocations
    
    /// IMDb movie search endpoint with query and pagination
    /// - Parameters:
    ///   - query: Search term for movie titles
    ///   - page: Page number for pagination (note: autocomplete doesn't support pagination)
    case movieSearch(query: String, page: Int)
    
    /// IMDb movie details endpoint
    /// - Parameter id: IMDb title ID (e.g., "tt1375666" for Inception)
    case movieDetails(id: String)
    
    /// Computed property that constructs the full URL for each endpoint
    /// Returns nil if URL construction fails (e.g., invalid characters in query)
    var url: URL? {
        switch self {
        case .dewaLocations:
            // DEWA SOAP/XML API for customer service center locations
            // Note: This API may be geo-restricted; fallback data is used when unavailable
            return URL(string: "https://smartapps.dewa.gov.ae/iphone/Locations/Locations-En.xml")
            
        case .movieSearch(let query, _):
            // URL-encode the search query to handle special characters and spaces
            guard let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
                return nil
            }
            // IMDb236 RapidAPI - autocomplete endpoint provides relevant movie suggestions
            // Note: The page parameter is ignored as autocomplete returns all results at once
            return URL(string: "https://imdb236.p.rapidapi.com/api/imdb/autocomplete?query=\(encodedQuery)")
            
        case .movieDetails(let id):
            // IMDb236 RapidAPI - fetch detailed information for a specific title
            // Includes: cast, crew, ratings, budget, box office, etc.
            return URL(string: "https://imdb236.p.rapidapi.com/api/imdb/\(id)")
        }
    }
}

// MARK: - API Configuration
/// Configuration container for API credentials and settings.
///
/// ⚠️ Security Note: In production applications, API keys should be:
/// - Stored in environment variables
/// - Retrieved from secure keychain storage
/// - Never committed to version control
/// - Rotated regularly
///
/// This static configuration is used for demonstration purposes only.
enum APIConfig {
    /// RapidAPI key for IMDb236 API authentication
    /// Used in the "x-rapidapi-key" header
    static let rapidAPIKey = "f957b54455mshef28a52cc4522bbp19b8b5jsn7a2485fd1ac3"
    
    /// RapidAPI host identifier for IMDb236
    /// Used in the "x-rapidapi-host" header
    static let rapidAPIHost = "imdb236.p.rapidapi.com"
}
