import Testing
import Foundation
@testable import Task

/// Tests for REST Network Client
@Suite("REST Network Client Tests")
struct RESTNetworkClientTests {
    
    @Test("Fetch data returns valid data for successful response")
    func fetchDataSuccess() async throws {
        let client = RESTNetworkClient()
        
        // Test with a known working endpoint (httpbin.org)
        let url = URL(string: "https://httpbin.org/get")!
        
        let data = try await client.fetchData(from: url)
        #expect(data.count > 0)
    }
    
    @Test("Fetch data throws error for invalid URL response")
    func fetchDataInvalidResponse() async {
        let client = RESTNetworkClient()
        let url = URL(string: "https://httpbin.org/status/404")!
        
        do {
            _ = try await client.fetchData(from: url)
            Issue.record("Expected error to be thrown")
        } catch let error as NetworkError {
            if case .httpError(let statusCode) = error {
                #expect(statusCode == 404)
            } else {
                Issue.record("Expected httpError")
            }
        } catch {
            Issue.record("Expected NetworkError")
        }
    }
    
    @Test("Fetch data throws error for 500 server error")
    func fetchDataServerError() async {
        let client = RESTNetworkClient()
        let url = URL(string: "https://httpbin.org/status/500")!
        
        do {
            _ = try await client.fetchData(from: url)
            Issue.record("Expected error to be thrown")
        } catch let error as NetworkError {
            if case .httpError(let statusCode) = error {
                #expect(statusCode == 500)
            } else {
                Issue.record("Expected httpError")
            }
        } catch {
            Issue.record("Expected NetworkError")
        }
    }
}

/// Tests for XML Network Client
@Suite("XML Network Client Tests")
struct XMLNetworkClientTests {
    
    @Test("Fetch XML data returns valid data")
    func fetchXMLDataSuccess() async throws {
        let client = XMLNetworkClient()
        
        // Test with DEWA locations endpoint
        let url = URL(string: "https://smartapps.dewa.gov.ae/iphone/Locations/Locations-En.xml")!
        
        let data = try await client.fetchData(from: url)
        #expect(data.count > 0)
        
        // Verify it's valid XML
        let xmlString = String(data: data, encoding: .utf8)
        #expect(xmlString?.contains("<Locations>") == true)
    }
}
