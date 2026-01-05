//
//  LocationManager.swift
//  Task
//
//  MVVM Layer: Shared Module
//  Purpose: Centralized location services management
//
//  Module Responsibilities:
//  - Manages CLLocationManager lifecycle
//  - Handles location permission requests
//  - Provides current location updates via @Published
//  - Supports both continuous updates and one-shot requests
//  - Calculates distances to coordinates
//
//  Design Decisions:
//  - MainActor isolation for thread-safe UI updates
//  - ObservableObject for SwiftUI integration
//  - NSObject subclass required for CLLocationManagerDelegate
//  - Combine @Published for reactive state updates
//
//  Usage:
//  ```swift
//  let locationManager = LocationManager()
//  locationManager.requestAuthorization()
//  locationManager.startUpdatingLocation()
//  
//  // Access current location
//  let location = locationManager.currentLocation
//  ```
//

import Foundation
import CoreLocation
import Combine

// MARK: - Location Manager
/// Centralized location services manager for the application.
///
/// This class provides a unified interface for all location-related
/// functionality including permission handling, continuous updates,
/// and distance calculations.
///
/// Key Features:
/// - Automatic permission handling
/// - Continuous location updates with 100m distance filter
/// - One-shot location request via async/await
/// - Distance calculations for coordinates
/// - Thread-safe state updates via @MainActor
///
/// SwiftUI Integration:
/// ```swift
/// struct MyView: View {
///     @ObservedObject var locationManager: LocationManager
///     
///     var body: some View {
///         if let location = locationManager.currentLocation {
///             Text("Lat: \(location.coordinate.latitude)")
///         }
///     }
/// }
/// ```
@MainActor
final class LocationManager: NSObject, ObservableObject {
    
    // MARK: - Published Properties (Observable State)
    
    /// Current user location, updated continuously when tracking
    @Published var currentLocation: CLLocation?
    
    /// Current authorization status for location services
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    
    /// Last error encountered during location operations
    @Published var locationError: Error?
    
    /// Whether location updates are currently active
    @Published var isUpdatingLocation: Bool = false
    
    // MARK: - Private Properties
    
    /// Core Location manager instance
    private let manager: CLLocationManager
    
    /// Continuation for async one-shot location request
    /// Used to bridge delegate callback to async/await
    private var locationContinuation: CheckedContinuation<CLLocation, Error>?
    
    // MARK: - Initialization
    
    /// Creates a new LocationManager instance
    ///
    /// Configures CLLocationManager with:
    /// - Best accuracy (kCLLocationAccuracyBest)
    /// - 100 meter distance filter to reduce battery usage
    override init() {
        manager = CLLocationManager()
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 100  // Only update if moved 100+ meters
    }
    
    // MARK: - Public Methods (Location Control)
    
    /// Requests "When In Use" location authorization from user.
    ///
    /// Shows system permission dialog. Result is delivered via
    /// `locationManagerDidChangeAuthorization` delegate method.
    func requestAuthorization() {
        manager.requestWhenInUseAuthorization()
    }
    
    /// Starts continuous location tracking.
    ///
    /// - Requires prior authorization
    /// - Automatically requests permission if not granted
    /// - Updates `currentLocation` as user moves
    /// - Uses distance filter to reduce update frequency
    func startUpdatingLocation() {
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else {
            requestAuthorization()
            return
        }
        isUpdatingLocation = true
        manager.startUpdatingLocation()
    }
    
    /// Stops continuous location tracking.
    ///
    /// Call this when location updates are no longer needed
    /// to conserve battery.
    func stopUpdatingLocation() {
        isUpdatingLocation = false
        manager.stopUpdatingLocation()
    }
    
    /// Gets the current location using async/await.
    ///
    /// - Returns: The user's current CLLocation
    /// - Throws: LocationError if not authorized or location unavailable
    ///
    /// Uses continuation to bridge CLLocationManager's delegate
    /// pattern to Swift's structured concurrency.
    func getCurrentLocation() async throws -> CLLocation {
        // Check authorization first
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else {
            throw LocationError.notAuthorized
        }
        
        // Return cached location if available
        if let location = currentLocation {
            return location
        }
        
        // Request location and wait for delegate callback
        return try await withCheckedThrowingContinuation { continuation in
            self.locationContinuation = continuation
            manager.requestLocation()  // One-shot location request
        }
    }
    
    // MARK: - Distance Calculations
    
    /// Calculates distance from current location to a coordinate.
    ///
    /// - Parameters:
    ///   - latitude: Target latitude
    ///   - longitude: Target longitude
    /// - Returns: Distance in meters, or nil if current location unavailable
    func distanceFrom(latitude: Double, longitude: Double) -> Double? {
        guard let currentLocation = currentLocation else { return nil }
        let targetLocation = CLLocation(latitude: latitude, longitude: longitude)
        return currentLocation.distance(from: targetLocation)  // Returns meters
    }
    
    /// Formats a distance value for display.
    ///
    /// - Parameter meters: Distance in meters
    /// - Returns: Formatted string ("500 m" or "1.5 km")
    func formattedDistance(meters: Double) -> String {
        if meters < 1000 {
            return String(format: "%.0f m", meters)
        } else {
            return String(format: "%.1f km", meters / 1000)
        }
    }
}

// MARK: - CLLocationManagerDelegate
/// Delegate implementation for receiving location updates and authorization changes.
///
/// Note: Delegate methods are `nonisolated` because CLLocationManager
/// calls them from its own queue. We dispatch back to @MainActor
/// for state updates.
extension LocationManager: CLLocationManagerDelegate {
    
    /// Called when new locations are available.
    ///
    /// Updates `currentLocation` and resumes any pending continuation.
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        Task { @MainActor in
            self.currentLocation = location
            self.locationError = nil
            
            // Resume async continuation if waiting for location
            if let continuation = self.locationContinuation {
                continuation.resume(returning: location)
                self.locationContinuation = nil
            }
        }
    }
    
    /// Called when location request fails.
    ///
    /// Updates `locationError` and resumes continuation with error.
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.locationError = error
            
            // Resume async continuation with error if waiting
            if let continuation = self.locationContinuation {
                continuation.resume(throwing: error)
                self.locationContinuation = nil
            }
        }
    }
    
    /// Called when authorization status changes.
    ///
    /// Automatically starts location updates when authorized.
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            self.authorizationStatus = manager.authorizationStatus
            
            // Auto-start updates when permission granted
            if manager.authorizationStatus == .authorizedWhenInUse ||
               manager.authorizationStatus == .authorizedAlways {
                self.startUpdatingLocation()
            }
        }
    }
}

// MARK: - Location Errors
/// Custom errors for location-related failures.
///
/// Provides user-friendly error messages via LocalizedError conformance.
enum LocationError: Error, LocalizedError {
    /// User has not authorized location access
    case notAuthorized
    
    /// Unable to determine location (GPS signal, etc.)
    case locationUnavailable
    
    /// Wrapper for underlying system errors
    case unknown(Error)
    
    /// User-friendly error description
    var errorDescription: String? {
        switch self {
        case .notAuthorized:
            return "Location access not authorized. Please enable in Settings."
        case .locationUnavailable:
            return "Unable to determine your location."
        case .unknown(let error):
            return error.localizedDescription
        }
    }
}
