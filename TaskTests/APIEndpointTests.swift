import Testing
import Foundation
@testable import Task

/// Tests for API Endpoints configuration
@Suite("API Endpoint Tests")
struct APIEndpointTests {
    
    @Test("DEWA locations URL is valid")
    func dewaLocationsURL() {
        let url = APIEndpoint.dewaLocations.url
        
        #expect(url != nil)
        #expect(url?.absoluteString == "https://smartapps.dewa.gov.ae/iphone/Locations/Locations-En.xml")
    }
    
    @Test("Movie search URL is valid with query")
    func movieSearchURL() {
        let url = APIEndpoint.movieSearch(query: "Batman", page: 1).url
        
        #expect(url != nil)
        #expect(url?.absoluteString.contains("s=Batman") == true)
        #expect(url?.absoluteString.contains("page=1") == true)
        #expect(url?.absoluteString.contains("type=movie") == true)
    }
    
    @Test("Movie search URL handles spaces in query")
    func movieSearchURLWithSpaces() {
        let url = APIEndpoint.movieSearch(query: "The Dark Knight", page: 1).url
        
        #expect(url != nil)
        #expect(url?.absoluteString.contains("The%20Dark%20Knight") == true)
    }
    
    @Test("Movie search URL handles pagination")
    func movieSearchURLPagination() {
        let url1 = APIEndpoint.movieSearch(query: "Star", page: 1).url
        let url2 = APIEndpoint.movieSearch(query: "Star", page: 2).url
        let url3 = APIEndpoint.movieSearch(query: "Star", page: 10).url
        
        #expect(url1?.absoluteString.contains("page=1") == true)
        #expect(url2?.absoluteString.contains("page=2") == true)
        #expect(url3?.absoluteString.contains("page=10") == true)
    }
    
    @Test("Movie details URL is valid with ID")
    func movieDetailsURL() {
        let url = APIEndpoint.movieDetails(id: "tt0468569").url
        
        #expect(url != nil)
        #expect(url?.absoluteString.contains("i=tt0468569") == true)
        #expect(url?.absoluteString.contains("plot=full") == true)
    }
}

/// Tests for Network Error types
@Suite("Network Error Tests")
struct NetworkErrorTests {
    
    @Test("Error descriptions are user-friendly")
    func errorDescriptions() {
        let errors: [NetworkError] = [
            .invalidURL,
            .invalidResponse,
            .httpError(statusCode: 404),
            .noData,
            .networkUnavailable,
            .timeout
        ]
        
        for error in errors {
            #expect(error.errorDescription != nil)
            #expect(!error.errorDescription!.isEmpty)
        }
    }
    
    @Test("HTTP error includes status code")
    func httpErrorStatusCode() {
        let error = NetworkError.httpError(statusCode: 503)
        
        #expect(error.errorDescription?.contains("503") == true)
    }
}
