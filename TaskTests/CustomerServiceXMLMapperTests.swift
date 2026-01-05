import Testing
import Foundation
@testable import Task

/// Tests for Customer Service XML Mapper
@Suite("Customer Service XML Mapper Tests")
struct CustomerServiceXMLMapperTests {
    
    let sampleXML = """
    <?xml version="1.0" encoding="UTF-8"?>
    <Locations>
        <CustomerService>
            <item>
                <id>1</id>
                <code>HO</code>
                <latitude>25.226737</latitude>
                <longitude>55.323109</longitude>
                <title>Head Office - Customer Happiness Centre</title>
                <address>Sheikh Rashid Road, Umm Hureir 2, Dubai</address>
                <addressdetails>Near Citi Bank and Wafi Center</addressdetails>
                <addressline1>Sheikh Rashid Road, Umm Hureir, Dubai</addressline1>
                <landmark>Near Citi Bank</landmark>
                <city>Dubai</city>
                <countrycode>ae</countrycode>
                <zipcode>564</zipcode>
                <officenumber>0097146019999</officenumber>
                <callcenternumber>0097146019999</callcenternumber>
                <emergencynumber>991</emergencynumber>
                <workinghours>Saturday to Thursday from 7:30 AM to 2:00 PM</workinghours>
                <website>www.dewa.gov.ae</website>
                <email>customercare@dewa.gov.ae</email>
                <makaninumber>31079 91073</makaninumber>
                <businesscardlink>https://smartapps.dewa.gov.ae/businesscards/HO.vcf</businesscardlink>
                <image></image>
            </item>
            <item>
                <id>2</id>
                <code>AB</code>
                <latitude>25.123456</latitude>
                <longitude>55.654321</longitude>
                <title>Al Barsha Customer Happiness Centre</title>
                <address>Al Barsha, Dubai</address>
                <addressdetails></addressdetails>
                <addressline1>Al Barsha, Dubai</addressline1>
                <landmark>Near Mall of Emirates</landmark>
                <city>Dubai</city>
                <countrycode>ae</countrycode>
                <zipcode>123</zipcode>
                <officenumber>0097146019998</officenumber>
                <callcenternumber>0097146019998</callcenternumber>
                <emergencynumber>991</emergencynumber>
                <workinghours>Sunday to Thursday from 8:00 AM to 3:00 PM</workinghours>
                <website>www.dewa.gov.ae</website>
                <email>albarsha@dewa.gov.ae</email>
                <makaninumber>12345 67890</makaninumber>
                <businesscardlink></businesscardlink>
                <image></image>
            </item>
        </CustomerService>
        <PaymentLocations>
            <item>
                <id>100</id>
                <name>Some Payment Location</name>
            </item>
        </PaymentLocations>
    </Locations>
    """
    
    @Test("Parse XML returns correct number of customer service centers")
    func parseXMLCount() throws {
        let mapper = CustomerServiceXMLMapper()
        let data = sampleXML.data(using: .utf8)!
        
        let locations = try mapper.parse(data: data)
        
        // Should only return CustomerService items, not PaymentLocations
        #expect(locations.count == 2)
    }
    
    @Test("Parse XML returns correct first location data")
    func parseXMLFirstLocation() throws {
        let mapper = CustomerServiceXMLMapper()
        let data = sampleXML.data(using: .utf8)!
        
        let locations = try mapper.parse(data: data)
        let first = locations.first!
        
        #expect(first.id == 1)
        #expect(first.code == "HO")
        #expect(first.title == "Head Office - Customer Happiness Centre")
        #expect(first.latitude == 25.226737)
        #expect(first.longitude == 55.323109)
        #expect(first.city == "Dubai")
        #expect(first.callCenterNumber == "0097146019999")
        #expect(first.email == "customercare@dewa.gov.ae")
        #expect(first.workingHours == "Saturday to Thursday from 7:30 AM to 2:00 PM")
    }
    
    @Test("Parse XML returns correct second location data")
    func parseXMLSecondLocation() throws {
        let mapper = CustomerServiceXMLMapper()
        let data = sampleXML.data(using: .utf8)!
        
        let locations = try mapper.parse(data: data)
        let second = locations[1]
        
        #expect(second.id == 2)
        #expect(second.code == "AB")
        #expect(second.title == "Al Barsha Customer Happiness Centre")
        #expect(second.landmark == "Near Mall of Emirates")
    }
    
    @Test("Parse empty XML returns empty array")
    func parseEmptyXML() throws {
        let mapper = CustomerServiceXMLMapper()
        let emptyXML = """
        <?xml version="1.0" encoding="UTF-8"?>
        <Locations>
            <CustomerService>
            </CustomerService>
        </Locations>
        """
        let data = emptyXML.data(using: .utf8)!
        
        let locations = try mapper.parse(data: data)
        
        #expect(locations.isEmpty)
    }
    
    @Test("Parse invalid XML throws error")
    func parseInvalidXML() {
        let mapper = CustomerServiceXMLMapper()
        let invalidXML = "not valid xml <>"
        let data = invalidXML.data(using: .utf8)!
        
        #expect(throws: NetworkError.self) {
            try mapper.parse(data: data)
        }
    }
}
