import Foundation
@testable import Task

/// Mock Network Client for testing
final class MockRESTNetworkClient: NetworkClientProtocol {
    var mockData: Data?
    var mockError: Error?
    var fetchCallCount = 0
    var lastRequestedURL: URL?
    
    func fetchData(from url: URL) async throws -> Data {
        fetchCallCount += 1
        lastRequestedURL = url
        
        if let error = mockError {
            throw error
        }
        
        guard let data = mockData else {
            throw NetworkError.noData
        }
        
        return data
    }
    
    // Helper to set mock JSON response
    func setMockResponse<T: Encodable>(_ response: T) throws {
        mockData = try JSONEncoder().encode(response)
    }
}

/// Mock XML Network Client for testing
final class MockXMLNetworkClient: NetworkClientProtocol {
    var mockData: Data?
    var mockError: Error?
    var fetchCallCount = 0
    var lastRequestedURL: URL?
    
    func fetchData(from url: URL) async throws -> Data {
        fetchCallCount += 1
        lastRequestedURL = url
        
        if let error = mockError {
            throw error
        }
        
        guard let data = mockData else {
            throw NetworkError.noData
        }
        
        return data
    }
    
    // Helper to set mock XML response
    func setMockXMLResponse(_ xmlString: String) {
        mockData = xmlString.data(using: .utf8)
    }
}
