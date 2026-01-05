//
//  CustomerServiceCenter.swift
//  Task
//
//  MVVM Layer: Model
//  Purpose: Data model representing a DEWA Customer Service Center
//
//  Data Source: DEWA XML API (SOAP/XML format)
//  The model is populated by CustomerServiceXMLMapper which parses
//  the XML response and creates instances of this struct.
//
//  Model Characteristics:
//  - Immutable (struct with let properties)
//  - Identifiable for SwiftUI List usage
//  - Equatable for comparison and diffing
//  - Contains computed properties for UI convenience
//

import Foundation
import CoreLocation

// MARK: - Customer Service Center Model
/// Represents a DEWA Customer Service Center location with contact information.
///
/// This is a value type (struct) that holds all information about a service center
/// as retrieved from the DEWA XML API. The model is designed to be:
/// - Thread-safe (immutable)
/// - SwiftUI compatible (Identifiable)
/// - Usable with MapKit (provides CLLocationCoordinate2D)
///
/// Example Usage:
/// ```swift
/// let center = CustomerServiceCenter(id: 1, code: "DSC01", ...)
/// let coordinate = center.coordinate  // For MapKit annotations
/// let distance = center.formattedDistance  // "1.5 km" or "500 m"
/// ```
struct CustomerServiceCenter: Identifiable, Equatable {
    
    // MARK: - Identity Properties
    
    /// Unique identifier for the service center
    let id: Int
    
    /// Internal code used by DEWA system
    let code: String
    
    // MARK: - Location Properties
    
    /// Geographic latitude coordinate
    let latitude: Double
    
    /// Geographic longitude coordinate
    let longitude: Double
    
    // MARK: - Display Properties
    
    /// Display name of the service center
    let title: String
    
    /// Full address string
    let address: String
    
    /// Additional address details
    let addressDetails: String
    
    /// First line of address
    let addressLine1: String
    
    /// Nearby landmark for navigation
    let landmark: String
    
    /// City where center is located
    let city: String
    
    /// Country code (e.g., "AE")
    let countryCode: String
    
    /// Postal/ZIP code
    let zipCode: String
    
    // MARK: - Contact Properties
    
    /// Office phone number
    let officeNumber: String
    
    /// DEWA call center number
    let callCenterNumber: String
    
    /// Emergency contact number
    let emergencyNumber: String
    
    /// Operating hours description
    let workingHours: String
    
    /// Website URL string
    let website: String
    
    /// Contact email address
    let email: String
    
    // MARK: - Additional Properties
    
    /// Makani number (UAE addressing system)
    let makaniNumber: String
    
    /// URL to business card resource
    let businessCardLink: String
    
    /// Image URL for the center
    let image: String
    
    // MARK: - Computed Distance Property
    
    /// Distance from user's current location (in meters)
    /// - Note: This is set by the repository after fetching user location
    /// - Mutable because it's calculated separately from API data
    var distance: Double?
    
    /// User-friendly formatted distance string
    /// - Returns "500 m" for distances under 1km
    /// - Returns "1.5 km" for distances 1km and above
    /// - Returns "N/A" if distance hasn't been calculated
    var formattedDistance: String {
        guard let distance = distance else { return "N/A" }
        if distance < 1000 {
            return String(format: "%.0f m", distance)
        } else {
            return String(format: "%.1f km", distance / 1000)
        }
    }
    
    // MARK: - MapKit Integration
    
    /// CoreLocation coordinate for MapKit annotations
    /// - Use this property when displaying pins on a map
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
    
    // MARK: - Equatable Conformance
    
    /// Two centers are equal if they have the same ID
    /// - Optimizes SwiftUI list diffing and state updates
    static func == (lhs: CustomerServiceCenter, rhs: CustomerServiceCenter) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Placeholder / Empty State
extension CustomerServiceCenter {
    
    /// Placeholder instance for loading states or previews
    /// - Used in SwiftUI previews and skeleton loading states
    static let placeholder = CustomerServiceCenter(
        id: 0,
        code: "",
        latitude: 0,
        longitude: 0,
        title: "Loading...",
        address: "",
        addressDetails: "",
        addressLine1: "",
        landmark: "",
        city: "",
        countryCode: "",
        zipCode: "",
        officeNumber: "",
        callCenterNumber: "",
        emergencyNumber: "",
        workingHours: "",
        website: "",
        email: "",
        makaniNumber: "",
        businessCardLink: "",
        image: "",
        distance: nil
    )
}
