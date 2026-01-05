#!/usr/bin/env swift

import Foundation

// MARK: - Test Utilities
var testsPassed = 0
var testsFailed = 0

func test(_ name: String, _ condition: Bool) {
    if condition {
        print("✅ PASS: \(name)")
        testsPassed += 1
    } else {
        print("❌ FAIL: \(name)")
        testsFailed += 1
    }
}

func testAsync(_ name: String, _ block: () async throws -> Bool) async {
    do {
        let result = try await block()
        test(name, result)
    } catch {
        print("❌ FAIL: \(name) - Error: \(error)")
        testsFailed += 1
    }
}

// MARK: - API Tests

print("\n" + String(repeating: "=", count: 60))
print("🧪 API Integration Tests")
print(String(repeating: "=", count: 60) + "\n")

// Test 1: DEWA XML API
print("📍 Testing DEWA Locations XML API...")
let dewaURL = URL(string: "https://smartapps.dewa.gov.ae/iphone/Locations/Locations-En.xml")!

let semaphore1 = DispatchSemaphore(value: 0)
var dewaSuccess = false
var dewaData: Data?

URLSession.shared.dataTask(with: dewaURL) { data, response, error in
    if let httpResponse = response as? HTTPURLResponse {
        dewaSuccess = (200...299).contains(httpResponse.statusCode)
        dewaData = data
    }
    semaphore1.signal()
}.resume()
semaphore1.wait()

test("DEWA API returns 200 OK", dewaSuccess)

if let data = dewaData, let xmlString = String(data: data, encoding: .utf8) {
    test("DEWA response contains <Locations>", xmlString.contains("<Locations>"))
    test("DEWA response contains <CustomerService>", xmlString.contains("<CustomerService>"))
    test("DEWA response contains location items", xmlString.contains("<item>"))
    test("DEWA response contains latitude data", xmlString.contains("<latitude>"))
    test("DEWA response contains title data", xmlString.contains("<title>"))
    
    // Count CustomerService items
    let itemCount = xmlString.components(separatedBy: "<item>").count - 1
    test("DEWA has multiple customer service centers", itemCount > 0)
    print("   📊 Found approximately \(itemCount) location items in XML")
}

print("")

// Test 2: OMDb API - Search
print("🎬 Testing OMDb Movie Search API...")
let apiKey = "trilogy"
let searchURL = URL(string: "https://www.omdbapi.com/?apikey=\(apiKey)&s=Batman&type=movie&page=1")!

let semaphore2 = DispatchSemaphore(value: 0)
var searchSuccess = false
var searchData: Data?

URLSession.shared.dataTask(with: searchURL) { data, response, error in
    if let httpResponse = response as? HTTPURLResponse {
        searchSuccess = (200...299).contains(httpResponse.statusCode)
        searchData = data
    }
    semaphore2.signal()
}.resume()
semaphore2.wait()

test("OMDb Search API returns 200 OK", searchSuccess)

if let data = searchData {
    do {
        if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
            let response = json["Response"] as? String
            test("OMDb Search returns Response=True", response == "True")
            
            if let search = json["Search"] as? [[String: Any]] {
                test("OMDb Search returns movies array", search.count > 0)
                
                if let firstMovie = search.first {
                    test("Movie has Title field", firstMovie["Title"] != nil)
                    test("Movie has Year field", firstMovie["Year"] != nil)
                    test("Movie has imdbID field", firstMovie["imdbID"] != nil)
                    test("Movie has Poster field", firstMovie["Poster"] != nil)
                    print("   📊 First result: \(firstMovie["Title"] ?? "Unknown") (\(firstMovie["Year"] ?? "?"))")
                }
            }
            
            if let totalResults = json["totalResults"] as? String {
                print("   📊 Total search results: \(totalResults)")
            }
        }
    } catch {
        print("❌ FAIL: JSON parsing - \(error)")
        testsFailed += 1
    }
}

print("")

// Test 3: OMDb API - Movie Details
print("🎥 Testing OMDb Movie Details API...")
let detailsURL = URL(string: "https://www.omdbapi.com/?apikey=\(apiKey)&i=tt0468569&plot=full")!

let semaphore3 = DispatchSemaphore(value: 0)
var detailsSuccess = false
var detailsData: Data?

URLSession.shared.dataTask(with: detailsURL) { data, response, error in
    if let httpResponse = response as? HTTPURLResponse {
        detailsSuccess = (200...299).contains(httpResponse.statusCode)
        detailsData = data
    }
    semaphore3.signal()
}.resume()
semaphore3.wait()

test("OMDb Details API returns 200 OK", detailsSuccess)

if let data = detailsData {
    do {
        if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
            test("Details has Title field", json["Title"] != nil)
            test("Details has correct movie (The Dark Knight)", (json["Title"] as? String) == "The Dark Knight")
            test("Details has Director field", json["Director"] != nil)
            test("Details has Actors field", json["Actors"] != nil)
            test("Details has Plot field", json["Plot"] != nil)
            test("Details has imdbRating field", json["imdbRating"] != nil)
            test("Details has Ratings array", json["Ratings"] != nil)
            test("Details has Genre field", json["Genre"] != nil)
            test("Details has Runtime field", json["Runtime"] != nil)
            
            print("   📊 Movie: \(json["Title"] ?? "?") directed by \(json["Director"] ?? "?")")
            print("   📊 IMDb Rating: \(json["imdbRating"] ?? "?")")
        }
    } catch {
        print("❌ FAIL: JSON parsing - \(error)")
        testsFailed += 1
    }
}

print("")

// Test 4: OMDb API - Pagination
print("📄 Testing OMDb Pagination...")
let page1URL = URL(string: "https://www.omdbapi.com/?apikey=\(apiKey)&s=Star%20Wars&type=movie&page=1")!
let page2URL = URL(string: "https://www.omdbapi.com/?apikey=\(apiKey)&s=Star%20Wars&type=movie&page=2")!

let semaphore4a = DispatchSemaphore(value: 0)
let semaphore4b = DispatchSemaphore(value: 0)
var page1IDs: [String] = []
var page2IDs: [String] = []

URLSession.shared.dataTask(with: page1URL) { data, _, _ in
    if let data = data,
       let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
       let search = json["Search"] as? [[String: Any]] {
        page1IDs = search.compactMap { $0["imdbID"] as? String }
    }
    semaphore4a.signal()
}.resume()

URLSession.shared.dataTask(with: page2URL) { data, _, _ in
    if let data = data,
       let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
       let search = json["Search"] as? [[String: Any]] {
        page2IDs = search.compactMap { $0["imdbID"] as? String }
    }
    semaphore4b.signal()
}.resume()

semaphore4a.wait()
semaphore4b.wait()

test("Page 1 returns results", page1IDs.count > 0)
test("Page 2 returns results", page2IDs.count > 0)

let page1Set = Set(page1IDs)
let page2Set = Set(page2IDs)
test("Pages have different results", page1Set.intersection(page2Set).isEmpty)
print("   📊 Page 1 has \(page1IDs.count) results, Page 2 has \(page2IDs.count) results")

print("")

// Test 5: Error handling
print("⚠️ Testing Error Handling...")
let badSearchURL = URL(string: "https://www.omdbapi.com/?apikey=\(apiKey)&s=xyznonexistent123456789&type=movie")!

let semaphore5 = DispatchSemaphore(value: 0)
var errorHandled = false

URLSession.shared.dataTask(with: badSearchURL) { data, _, _ in
    if let data = data,
       let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
        let response = json["Response"] as? String
        let error = json["Error"] as? String
        errorHandled = (response == "False" && error != nil)
    }
    semaphore5.signal()
}.resume()
semaphore5.wait()

test("API returns error for invalid search", errorHandled)

// MARK: - Summary
print("\n" + String(repeating: "=", count: 60))
print("📊 Test Summary")
print(String(repeating: "=", count: 60))
print("✅ Passed: \(testsPassed)")
print("❌ Failed: \(testsFailed)")
print("📈 Total:  \(testsPassed + testsFailed)")
print(String(repeating: "=", count: 60))

if testsFailed == 0 {
    print("\n🎉 All tests passed! APIs are working correctly.\n")
} else {
    print("\n⚠️ Some tests failed. Please check the API connections.\n")
}
