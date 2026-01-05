//
//  CustomerServiceXMLMapper.swift
//  Task
//
//  MVVM Layer: Mapper (Data Transformation)
//  Purpose: Parses DEWA SOAP/XML responses into CustomerServiceCenter models
//
//  Design Pattern: Mapper Pattern
//  - Transforms raw XML data into strongly-typed Swift models
//  - Isolates XML parsing logic from business logic
//  - Uses Foundation's XMLParser with delegate pattern
//
//  XML Structure Expected:
//  ```xml
//  <CustomerService>
//      <item>
//          <id>1</id>
//          <title>DEWA Main Office</title>
//          <latitude>25.2048</latitude>
//          <longitude>55.2708</longitude>
//          ...
//      </item>
//  </CustomerService>
//  ```
//
//  Why XMLParser over third-party libraries:
//  - No external dependencies
//  - Built into Foundation framework
//  - Memory efficient (SAX-style parsing)
//  - Sufficient for this use case
//

import Foundation

// MARK: - Customer Service XML Mapper
/// Parses DEWA Customer Service XML responses into Swift models.
///
/// This class implements the XMLParserDelegate protocol to perform
/// SAX-style (event-driven) XML parsing. This is memory efficient
/// as it doesn't load the entire document into memory.
///
/// Usage:
/// ```swift
/// let mapper = CustomerServiceXMLMapper()
/// let centers = try mapper.parse(data: xmlData)
/// ```
final class CustomerServiceXMLMapper: NSObject, XMLParserDelegate {
    
    // MARK: - Parser State Properties
    
    /// Accumulated parsed locations
    private var locations: [CustomerServiceCenter] = []
    
    /// Current XML element being parsed
    private var currentElement: String = ""
    
    /// Accumulated character data for current element
    private var currentValue: String = ""
    
    // MARK: - Parsing Context Flags
    
    /// True when inside <CustomerService> element
    private var isParsingCustomerService = false
    
    /// True when inside <item> element (individual service center)
    private var isParsingItem = false
    
    // MARK: - Temporary Item Fields
    // These accumulate values while parsing a single <item> element
    // Reset when starting a new item, used when item parsing completes
    
    private var itemId: Int = 0
    private var code: String = ""
    private var latitude: Double = 0
    private var longitude: Double = 0
    private var title: String = ""
    private var address: String = ""
    private var addressDetails: String = ""
    private var addressLine1: String = ""
    private var landmark: String = ""
    private var city: String = ""
    private var countryCode: String = ""
    private var zipCode: String = ""
    private var officeNumber: String = ""
    private var callCenterNumber: String = ""
    private var emergencyNumber: String = ""
    private var workingHours: String = ""
    private var website: String = ""
    private var email: String = ""
    private var makaniNumber: String = ""
    private var businessCardLink: String = ""
    private var image: String = ""
    
    // MARK: - Public API
    
    /// Parses XML data and returns an array of CustomerServiceCenter models
    ///
    /// - Parameter data: Raw XML data from DEWA API
    /// - Returns: Array of parsed CustomerServiceCenter objects
    /// - Throws: NetworkError.parsingError if XML is malformed
    ///
    /// Example:
    /// ```swift
    /// let mapper = CustomerServiceXMLMapper()
    /// do {
    ///     let centers = try mapper.parse(data: xmlData)
    ///     print("Parsed \(centers.count) centers")
    /// } catch {
    ///     print("Failed to parse: \(error)")
    /// }
    /// ```
    func parse(data: Data) throws -> [CustomerServiceCenter] {
        // Reset state for fresh parse
        locations = []
        
        // Create parser with XML data
        let parser = XMLParser(data: data)
        parser.delegate = self
        
        // Execute parsing - delegate methods are called during this
        guard parser.parse() else {
            if let error = parser.parserError {
                throw NetworkError.parsingError(error.localizedDescription)
            }
            throw NetworkError.parsingError("Unknown XML parsing error")
        }
        
        return locations
    }
    
    // MARK: - XMLParserDelegate Methods
    
    /// Called when parser encounters opening tag
    /// - Parameters:
    ///   - parser: The XMLParser instance
    ///   - elementName: Name of the element (e.g., "item", "title")
    ///   - namespaceURI: XML namespace URI (unused)
    ///   - qName: Qualified name (unused)
    ///   - attributeDict: Element attributes (unused for this XML)
    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        currentElement = elementName
        currentValue = ""  // Reset value accumulator for new element
        
        // Track entry into CustomerService section
        if elementName == "CustomerService" {
            isParsingCustomerService = true
        }
        // Track entry into individual item (service center)
        else if elementName == "item" && isParsingCustomerService {
            isParsingItem = true
            resetItemFields()  // Prepare for new item
        }
    }
    
    /// Called when parser finds character data between tags
    /// - Note: May be called multiple times for same element (chunked data)
    func parser(_ parser: XMLParser, foundCharacters string: String) {
        // Accumulate characters (parser may split text into multiple calls)
        currentValue += string
    }
    
    /// Called when parser encounters closing tag
    /// - This is where we process accumulated values and create objects
    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        // Clean up whitespace from accumulated value
        let trimmedValue = currentValue.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Only process elements when inside an <item>
        if isParsingItem {
            // Map XML element names to model properties
            switch elementName {
            case "id":
                itemId = Int(trimmedValue) ?? 0
            case "code":
                code = trimmedValue
            case "latitude":
                latitude = Double(trimmedValue) ?? 0
            case "longitude":
                longitude = Double(trimmedValue) ?? 0
            case "title":
                title = trimmedValue
            case "address":
                address = trimmedValue
            case "addressdetails":
                addressDetails = trimmedValue
            case "addressline1":
                addressLine1 = trimmedValue
            case "landmark":
                landmark = trimmedValue
            case "city":
                city = trimmedValue
            case "countrycode":
                countryCode = trimmedValue
            case "zipcode":
                zipCode = trimmedValue
            case "officenumber":
                officeNumber = trimmedValue
            case "callcenternumber":
                callCenterNumber = trimmedValue
            case "emergencynumber":
                emergencyNumber = trimmedValue
            case "workinghours":
                workingHours = trimmedValue
            case "website":
                website = trimmedValue
            case "email":
                email = trimmedValue
            case "makaninumber":
                makaniNumber = trimmedValue
            case "businesscardlink":
                businessCardLink = trimmedValue
            case "image":
                image = trimmedValue
            case "item":
                // End of item - create CustomerServiceCenter object
                // with all accumulated field values
                let center = CustomerServiceCenter(
                    id: itemId,
                    code: code,
                    latitude: latitude,
                    longitude: longitude,
                    title: title,
                    address: address,
                    addressDetails: addressDetails,
                    addressLine1: addressLine1,
                    landmark: landmark,
                    city: city,
                    countryCode: countryCode,
                    zipCode: zipCode,
                    officeNumber: officeNumber,
                    callCenterNumber: callCenterNumber,
                    emergencyNumber: emergencyNumber,
                    workingHours: workingHours,
                    website: website,
                    email: email,
                    makaniNumber: makaniNumber,
                    businessCardLink: businessCardLink,
                    image: image,
                    distance: nil  // Distance calculated later by repository
                )
                locations.append(center)
                isParsingItem = false
            default:
                break  // Ignore unknown elements
            }
        }
        
        // Track exit from CustomerService section
        if elementName == "CustomerService" {
            isParsingCustomerService = false
        }
        
        // Reset value accumulator
        currentValue = ""
    }
    
    // MARK: - Private Helper Methods
    
    /// Resets all temporary field values before parsing a new item
    /// - Called at the start of each <item> element
    private func resetItemFields() {
        itemId = 0
        code = ""
        latitude = 0
        longitude = 0
        title = ""
        address = ""
        addressDetails = ""
        addressLine1 = ""
        landmark = ""
        city = ""
        countryCode = ""
        zipCode = ""
        officeNumber = ""
        callCenterNumber = ""
        emergencyNumber = ""
        workingHours = ""
        website = ""
        email = ""
        makaniNumber = ""
        businessCardLink = ""
        image = ""
    }
}
