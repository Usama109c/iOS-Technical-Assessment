//
//  NetworkError.swift
//  Task
//
//  MVVM Layer: Networking Module
//  Purpose: Centralized error handling for all network operations
//
//  This enum provides a unified error type that:
//  - Covers all possible network failure scenarios
//  - Provides user-friendly error messages via LocalizedError
//  - Enables consistent error handling across the app
//  - Supports pattern matching for specific error cases
//

import Foundation

// MARK: - Network Error Types
/// Comprehensive error enum for all network-related failures.
///
/// Conforms to `LocalizedError` to provide human-readable error descriptions
/// that can be displayed directly in the UI.
///
/// Usage in ViewModel:
/// ```swift
/// do {
///     let data = try await networkClient.fetchData(from: url)
/// } catch let error as NetworkError {
///     state = .error(error.localizedDescription)
/// }
/// ```
enum NetworkError: Error, LocalizedError {
    
    // MARK: - URL Errors
    /// The provided URL string could not be converted to a valid URL
    case invalidURL
    
    // MARK: - Response Errors
    /// Server returned a response that couldn't be interpreted as HTTP
    case invalidResponse
    
    /// Server returned an HTTP error status code (4xx or 5xx)
    /// - Parameter statusCode: The HTTP status code returned by the server
    case httpError(statusCode: Int)
    
    // MARK: - Parsing Errors
    /// JSON decoding failed - model doesn't match response structure
    /// - Parameter Error: The underlying decoding error with details
    case decodingError(Error)
    
    /// XML or custom parsing failed
    /// - Parameter String: Description of what went wrong during parsing
    case parsingError(String)
    
    /// Server returned empty response body
    case noData
    
    // MARK: - Connectivity Errors
    /// Device has no internet connection or connection was lost
    case networkUnavailable
    
    /// Request exceeded the allowed time limit
    case timeout
    
    // MARK: - API-Specific Errors
    /// Search returned too many results (API limitation)
    /// User should provide more specific search criteria
    case tooManyResults
    
    /// Service is temporarily unavailable (503 or maintenance)
    case serviceUnavailable
    
    // MARK: - Fallback Error
    /// Catch-all for unexpected errors
    /// - Parameter Error: The original error that was caught
    case unknown(Error)
    
    // MARK: - LocalizedError Implementation
    /// Human-readable error description for UI display
    /// These messages are designed to be:
    /// - User-friendly (no technical jargon)
    /// - Actionable (suggest what user can do)
    /// - Localization-ready (can be moved to Localizable.strings)
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "The URL provided is invalid."
            
        case .invalidResponse:
            return "The server response was invalid."
            
        case .httpError(let statusCode):
            return "Server returned error with status code: \(statusCode)"
            
        case .decodingError(let error):
            return "Failed to decode response: \(error.localizedDescription)"
            
        case .parsingError(let message):
            return "Failed to parse data: \(message)"
            
        case .noData:
            return "No data received from the server."
            
        case .networkUnavailable:
            return "Network connection is unavailable."
            
        case .timeout:
            return "The request timed out."
            
        case .tooManyResults:
            return "Too many results. Please enter a more specific search term."
            
        case .serviceUnavailable:
            return "Service is currently unavailable. Please try again later."
            
        case .unknown(let error):
            return "An unknown error occurred: \(error.localizedDescription)"
        }
    }
}
