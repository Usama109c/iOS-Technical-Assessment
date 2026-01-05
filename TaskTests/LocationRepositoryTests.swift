import Testing
import Foundation
@testable import Task

/// Tests for Location Repository with real API
@Suite("Location Repository Tests")
struct LocationRepositoryTests {
    
    @Test("Fetch customer service centers returns valid data")
    @MainActor
    func fetchCustomerServiceCentersSuccess() async throws {
        let xmlClient = XMLNetworkClient()
        let locationManager = LocationManager()
        let repository = LocationRepository(networkClient: xmlClient, locationManager: locationManager)
        
        let locations = try await repository.fetchCustomerServiceCenters()
        
        #expect(locations.count > 0)
        
        let first = locations.first!
        #expect(!first.title.isEmpty)
        #expect(first.latitude != 0)
        #expect(first.longitude != 0)
        #expect(!first.city.isEmpty)
    }
    
    @Test("Customer service centers have valid coordinates")
    @MainActor
    func customerServiceCentersValidCoordinates() async throws {
        let xmlClient = XMLNetworkClient()
        let locationManager = LocationManager()
        let repository = LocationRepository(networkClient: xmlClient, locationManager: locationManager)
        
        let locations = try await repository.fetchCustomerServiceCenters()
        
        for location in locations {
            // Dubai coordinates should be roughly in this range
            #expect(location.latitude > 24 && location.latitude < 26)
            #expect(location.longitude > 54 && location.longitude < 57)
        }
    }
    
    @Test("Locations are cached after fetch")
    @MainActor
    func locationsCaching() async throws {
        let xmlClient = XMLNetworkClient()
        let locationManager = LocationManager()
        let repository = LocationRepository(networkClient: xmlClient, locationManager: locationManager)
        
        // First fetch
        let locations1 = try await repository.fetchCustomerServiceCenters()
        
        // Check cached locations
        #expect(repository.cachedLocations.count == locations1.count)
    }
}
