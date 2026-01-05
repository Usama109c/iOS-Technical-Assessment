//
//  LocationRepository.swift
//  Task
//
//  MVVM Layer: Repository
//  Purpose: Data access layer for Customer Service Center locations
//
//  Repository Pattern Benefits:
//  - Abstracts data source (API, cache, fallback) from ViewModel
//  - Single source of truth for location data
//  - Handles caching, distance calculations, and sorting
//  - Testable via protocol abstraction
//
//  Features:
//  - Automatic distance calculation from user location
//  - Location update observation via Combine
//  - Fallback data when API is geo-restricted
//  - Sorted results by distance
//

import Foundation
import CoreLocation
import Combine

// MARK: - Repository Protocol
/// Protocol defining the contract for location data access.
///
/// This abstraction enables:
/// - Dependency injection in ViewModels
/// - Easy mocking for unit tests
/// - Swappable implementations (live, mock, cached)
protocol LocationRepositoryProtocol {
    /// Fetches all customer service centers from data source
    func fetchCustomerServiceCenters() async throws -> [CustomerServiceCenter]
    
    /// Gets locations sorted by distance from user
    func getLocationsSortedByDistance() async throws -> [CustomerServiceCenter]
}

// MARK: - Location Repository Implementation
/// Repository for fetching and managing Customer Service Center locations.
///
/// This class acts as the single source of truth for location data,
/// handling API calls, caching, distance calculations, and sorting.
///
/// Key Responsibilities:
/// - Fetch data from DEWA XML API
/// - Provide fallback data when API is unavailable
/// - Calculate distances from user's current location
/// - Auto-update distances when user location changes
/// - Sort locations by proximity
///
/// Usage:
/// ```swift
/// let repo = LocationRepository(networkClient: xmlClient, locationManager: locManager)
/// let locations = try await repo.getLocationsSortedByDistance()
/// ```
@MainActor
final class LocationRepository: LocationRepositoryProtocol, ObservableObject {
    
    // MARK: - Published Properties
    
    /// Cached locations with calculated distances
    /// - Published to allow Views to observe changes
    /// - Updated when new data is fetched or location changes
    @Published private(set) var cachedLocations: [CustomerServiceCenter] = []
    
    // MARK: - Dependencies
    
    /// Network client for XML API requests
    private let networkClient: XMLNetworkClient
    
    /// Location manager for user's current position
    private let locationManager: LocationManager
    
    /// XML parser for converting API response to models
    private let xmlMapper: CustomerServiceXMLMapper
    
    // MARK: - Private Properties
    
    /// Combine subscription storage
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Initialization
    
    /// Creates a new location repository
    /// - Parameters:
    ///   - networkClient: Client for making XML network requests
    ///   - locationManager: Manager for user location services
    init(networkClient: XMLNetworkClient, locationManager: LocationManager) {
        self.networkClient = networkClient
        self.locationManager = locationManager
        self.xmlMapper = CustomerServiceXMLMapper()
        
        // Set up observation of location changes
        setupLocationObserver()
    }
    
    // MARK: - Public Methods
    
    /// Fetches customer service centers from DEWA API
    ///
    /// - Returns: Array of CustomerServiceCenter with calculated distances
    /// - Throws: NetworkError if request fails (except for known blocking errors)
    ///
    /// Note: If API returns 403/406 (geo-blocking), fallback sample data is used
    func fetchCustomerServiceCenters() async throws -> [CustomerServiceCenter] {
        guard let url = APIEndpoint.dewaLocations.url else {
            throw NetworkError.invalidURL
        }
        
        do {
            // Attempt to fetch from live API
            let data = try await networkClient.fetchData(from: url)
            let locations = try xmlMapper.parse(data: data)
            
            // Calculate distances from user's current location
            let locationsWithDistance = calculateDistances(for: locations)
            cachedLocations = locationsWithDistance
            
            return locationsWithDistance
            
        } catch let error as NetworkError {
            // Handle API blocking (geo-restriction)
            switch error {
            case .httpError(let statusCode) where statusCode == 403 || statusCode == 406:
                // API is blocking requests from outside UAE - use sample data
                // This ensures the app remains functional for demonstration
                let sampleLocations = getSampleLocations()
                let locationsWithDistance = calculateDistances(for: sampleLocations)
                cachedLocations = locationsWithDistance
                return locationsWithDistance
            default:
                throw error
            }
        }
    }
    
    /// Gets locations sorted by distance from user's current location
    ///
    /// - Returns: Array of CustomerServiceCenter sorted by proximity (nearest first)
    /// - Throws: NetworkError if initial fetch fails
    ///
    /// This method will:
    /// 1. Use cached data if available
    /// 2. Fetch fresh data if cache is empty
    /// 3. Recalculate distances based on current location
    /// 4. Sort by distance (closest first)
    func getLocationsSortedByDistance() async throws -> [CustomerServiceCenter] {
        var locations = cachedLocations
        
        // Fetch if no cached data
        if locations.isEmpty {
            locations = try await fetchCustomerServiceCenters()
        } else {
            // Recalculate distances with current location
            locations = calculateDistances(for: locations)
        }
        
        // Sort by distance - locations without distance go to end
        return locations.sorted { loc1, loc2 in
            guard let d1 = loc1.distance else { return false }
            guard let d2 = loc2.distance else { return true }
            return d1 < d2
        }
    }
    
    /// Recalculates distances when user location updates
    /// - Called automatically via Combine subscription
    func updateDistances() {
        let updated = calculateDistances(for: cachedLocations)
        // Re-sort after distance update
        cachedLocations = updated.sorted { loc1, loc2 in
            guard let d1 = loc1.distance else { return false }
            guard let d2 = loc2.distance else { return true }
            return d1 < d2
        }
    }
    
    // MARK: - Private Methods
    
    /// Calculates distance from user to each location
    /// - Parameter locations: Array of locations to update
    /// - Returns: Locations with distance property populated
    private func calculateDistances(for locations: [CustomerServiceCenter]) -> [CustomerServiceCenter] {
        // Require user location for distance calculation
        guard let currentLocation = locationManager.currentLocation else {
            return locations  // Return unchanged if no user location
        }
        
        // Map over locations and add distance to each
        return locations.map { location in
            var updatedLocation = location
            let targetLocation = CLLocation(
                latitude: location.latitude,
                longitude: location.longitude
            )
            // Calculate distance in meters using CoreLocation
            updatedLocation.distance = currentLocation.distance(from: targetLocation)
            return updatedLocation
        }
    }
    
    /// Sets up Combine subscription to observe location changes
    /// - Uses debounce to avoid excessive updates during location tracking
    private func setupLocationObserver() {
        locationManager.$currentLocation
            .dropFirst()  // Skip initial nil value
            .debounce(for: .seconds(1), scheduler: DispatchQueue.main)  // Throttle updates
            .sink { [weak self] _ in
                self?.updateDistances()  // Recalculate on location change
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Fallback Sample Data
    
    /// Provides sample DEWA locations when API is unavailable
    ///
    /// The DEWA API may be geo-restricted (returns 403/406 outside UAE).
    /// This sample data ensures the app remains functional for:
    /// - Development and testing outside UAE
    /// - Demo purposes
    /// - API downtime
    ///
    /// Sample locations represent real DEWA Customer Happiness Centers in Dubai
    private func getSampleLocations() -> [CustomerServiceCenter] {
        return [
            CustomerServiceCenter(
                id: 1,
                code: "HQ",
                latitude: 25.2644,
                longitude: 55.2890,
                title: "DEWA Head Office",
                address: "P.O. Box 564, Dubai, UAE",
                addressDetails: "Dubai, UAE",
                addressLine1: "Zabeel Area",
                landmark: "Near Dubai World Trade Center",
                city: "Dubai",
                countryCode: "AE",
                zipCode: "564",
                officeNumber: "04-601 9999",
                callCenterNumber: "04-601 9999",
                emergencyNumber: "991",
                workingHours: "Sun-Thu: 7:30 AM - 2:30 PM",
                website: "www.dewa.gov.ae",
                email: "customercare@dewa.gov.ae",
                makaniNumber: "1234567890",
                businessCardLink: "",
                image: "",
                distance: nil
            ),
            CustomerServiceCenter(
                id: 2,
                code: "ALQ",
                latitude: 25.1489,
                longitude: 55.2351,
                title: "DEWA Al Quoz Customer Happiness Center",
                address: "Al Quoz Industrial Area 3, Dubai",
                addressDetails: "Industrial Area",
                addressLine1: "Al Quoz Industrial 3",
                landmark: "Near Al Quoz Mall",
                city: "Dubai",
                countryCode: "AE",
                zipCode: "000",
                officeNumber: "04-601 9999",
                callCenterNumber: "04-601 9999",
                emergencyNumber: "991",
                workingHours: "Sun-Thu: 7:30 AM - 2:30 PM",
                website: "www.dewa.gov.ae",
                email: "customercare@dewa.gov.ae",
                makaniNumber: "2345678901",
                businessCardLink: "",
                image: "",
                distance: nil
            ),
            CustomerServiceCenter(
                id: 3,
                code: "DEI",
                latitude: 25.2697,
                longitude: 55.3095,
                title: "DEWA Deira Customer Happiness Center",
                address: "Deira, Near Clock Tower, Dubai",
                addressDetails: "Deira",
                addressLine1: "Near Clock Tower Roundabout",
                landmark: "Clock Tower",
                city: "Dubai",
                countryCode: "AE",
                zipCode: "000",
                officeNumber: "04-601 9999",
                callCenterNumber: "04-601 9999",
                emergencyNumber: "991",
                workingHours: "Sun-Thu: 7:30 AM - 2:30 PM",
                website: "www.dewa.gov.ae",
                email: "customercare@dewa.gov.ae",
                makaniNumber: "3456789012",
                businessCardLink: "",
                image: "",
                distance: nil
            ),
            CustomerServiceCenter(
                id: 4,
                code: "JUM",
                latitude: 25.2124,
                longitude: 55.2530,
                title: "DEWA Jumeirah Customer Happiness Center",
                address: "Jumeirah 1, Beach Road, Dubai",
                addressDetails: "Jumeirah",
                addressLine1: "Beach Road",
                landmark: "Near Jumeirah Beach",
                city: "Dubai",
                countryCode: "AE",
                zipCode: "000",
                officeNumber: "04-601 9999",
                callCenterNumber: "04-601 9999",
                emergencyNumber: "991",
                workingHours: "Sun-Thu: 7:30 AM - 2:30 PM",
                website: "www.dewa.gov.ae",
                email: "customercare@dewa.gov.ae",
                makaniNumber: "4567890123",
                businessCardLink: "",
                image: "",
                distance: nil
            ),
            CustomerServiceCenter(
                id: 5,
                code: "BAR",
                latitude: 25.1177,
                longitude: 55.1969,
                title: "DEWA Al Barsha Customer Happiness Center",
                address: "Al Barsha 1, Near Mall of Emirates, Dubai",
                addressDetails: "Al Barsha",
                addressLine1: "Near Mall of the Emirates",
                landmark: "Mall of the Emirates",
                city: "Dubai",
                countryCode: "AE",
                zipCode: "000",
                officeNumber: "04-601 9999",
                callCenterNumber: "04-601 9999",
                emergencyNumber: "991",
                workingHours: "Sun-Thu: 7:30 AM - 2:30 PM",
                website: "www.dewa.gov.ae",
                email: "customercare@dewa.gov.ae",
                makaniNumber: "5678901234",
                businessCardLink: "",
                image: "",
                distance: nil
            ),
            CustomerServiceCenter(
                id: 6,
                code: "DSO",
                latitude: 25.1212,
                longitude: 55.3773,
                title: "DEWA Silicon Oasis Customer Happiness Center",
                address: "Dubai Silicon Oasis, Dubai",
                addressDetails: "Silicon Oasis",
                addressLine1: "DSO Main Street",
                landmark: "DSO Headquarters",
                city: "Dubai",
                countryCode: "AE",
                zipCode: "000",
                officeNumber: "04-601 9999",
                callCenterNumber: "04-601 9999",
                emergencyNumber: "991",
                workingHours: "Sun-Thu: 7:30 AM - 2:30 PM",
                website: "www.dewa.gov.ae",
                email: "customercare@dewa.gov.ae",
                makaniNumber: "6789012345",
                businessCardLink: "",
                image: "",
                distance: nil
            )
        ]
    }
}
