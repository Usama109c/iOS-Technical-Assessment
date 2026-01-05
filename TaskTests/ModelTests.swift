import Testing
import Foundation
@testable import Task

/// Tests for Movie and MovieDetail models
@Suite("Movie Model Tests")
struct MovieModelTests {
    
    @Test("Movie decodes from JSON correctly")
    func movieDecoding() throws {
        let json = """
        {
            "Title": "The Dark Knight",
            "Year": "2008",
            "imdbID": "tt0468569",
            "Type": "movie",
            "Poster": "https://example.com/poster.jpg"
        }
        """
        
        let data = json.data(using: .utf8)!
        let movie = try JSONDecoder().decode(Movie.self, from: data)
        
        #expect(movie.title == "The Dark Knight")
        #expect(movie.year == "2008")
        #expect(movie.imdbID == "tt0468569")
        #expect(movie.type == "movie")
        #expect(movie.posterURL != nil)
    }
    
    @Test("Movie posterURL returns nil for N/A")
    func moviePosterNA() throws {
        let json = """
        {
            "Title": "Some Movie",
            "Year": "2020",
            "imdbID": "tt1234567",
            "Type": "movie",
            "Poster": "N/A"
        }
        """
        
        let data = json.data(using: .utf8)!
        let movie = try JSONDecoder().decode(Movie.self, from: data)
        
        #expect(movie.posterURL == nil)
    }
    
    @Test("Movie ID uses imdbID")
    func movieId() throws {
        let json = """
        {
            "Title": "Test",
            "Year": "2020",
            "imdbID": "tt9999999",
            "Type": "movie",
            "Poster": "N/A"
        }
        """
        
        let data = json.data(using: .utf8)!
        let movie = try JSONDecoder().decode(Movie.self, from: data)
        
        #expect(movie.id == "tt9999999")
    }
    
    @Test("MovieSearchResponse decodes correctly")
    func searchResponseDecoding() throws {
        let json = """
        {
            "Search": [
                {
                    "Title": "Batman Begins",
                    "Year": "2005",
                    "imdbID": "tt0372784",
                    "Type": "movie",
                    "Poster": "https://example.com/batman.jpg"
                }
            ],
            "totalResults": "50",
            "Response": "True"
        }
        """
        
        let data = json.data(using: .utf8)!
        let response = try JSONDecoder().decode(MovieSearchResponse.self, from: data)
        
        #expect(response.isSuccess)
        #expect(response.search?.count == 1)
        #expect(response.totalResults == "50")
        #expect(response.totalPages == 5) // 50 results / 10 per page
    }
    
    @Test("MovieSearchResponse handles error response")
    func searchResponseError() throws {
        let json = """
        {
            "Response": "False",
            "Error": "Movie not found!"
        }
        """
        
        let data = json.data(using: .utf8)!
        let response = try JSONDecoder().decode(MovieSearchResponse.self, from: data)
        
        #expect(!response.isSuccess)
        #expect(response.error == "Movie not found!")
        #expect(response.search == nil)
    }
    
    @Test("MovieDetail decodes full response")
    func movieDetailDecoding() throws {
        let json = """
        {
            "Title": "Inception",
            "Year": "2010",
            "Rated": "PG-13",
            "Released": "16 Jul 2010",
            "Runtime": "148 min",
            "Genre": "Action, Adventure, Sci-Fi",
            "Director": "Christopher Nolan",
            "Writer": "Christopher Nolan",
            "Actors": "Leonardo DiCaprio, Joseph Gordon-Levitt, Elliot Page",
            "Plot": "A thief who steals corporate secrets...",
            "Language": "English, Japanese, French",
            "Country": "United States, United Kingdom",
            "Awards": "Won 4 Oscars",
            "Poster": "https://example.com/inception.jpg",
            "Ratings": [
                {"Source": "Internet Movie Database", "Value": "8.8/10"},
                {"Source": "Rotten Tomatoes", "Value": "87%"}
            ],
            "Metascore": "74",
            "imdbRating": "8.8",
            "imdbVotes": "2,300,000",
            "imdbID": "tt1375666",
            "Type": "movie",
            "Response": "True"
        }
        """
        
        let data = json.data(using: .utf8)!
        let detail = try JSONDecoder().decode(MovieDetail.self, from: data)
        
        #expect(detail.title == "Inception")
        #expect(detail.director == "Christopher Nolan")
        #expect(detail.genreList == ["Action", "Adventure", "Sci-Fi"])
        #expect(detail.ratings?.count == 2)
        #expect(detail.imdbRating == "8.8")
    }
}

/// Tests for CustomerServiceCenter model
@Suite("Customer Service Center Model Tests")
struct CustomerServiceCenterModelTests {
    
    @Test("Formatted distance shows meters for short distances")
    func formattedDistanceMeters() {
        var center = CustomerServiceCenter.placeholder
        center.distance = 500
        
        #expect(center.formattedDistance == "500 m")
    }
    
    @Test("Formatted distance shows kilometers for long distances")
    func formattedDistanceKilometers() {
        var center = CustomerServiceCenter.placeholder
        center.distance = 2500
        
        #expect(center.formattedDistance == "2.5 km")
    }
    
    @Test("Formatted distance shows N/A when nil")
    func formattedDistanceNil() {
        let center = CustomerServiceCenter.placeholder
        
        #expect(center.formattedDistance == "N/A")
    }
    
    @Test("Coordinate returns valid CLLocationCoordinate2D")
    func coordinateValid() {
        var center = CustomerServiceCenter.placeholder
        // Create a new center with real coordinates
        let realCenter = CustomerServiceCenter(
            id: 1,
            code: "HO",
            latitude: 25.226737,
            longitude: 55.323109,
            title: "Test",
            address: "",
            addressDetails: "",
            addressLine1: "",
            landmark: "",
            city: "Dubai",
            countryCode: "ae",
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
        
        #expect(realCenter.coordinate.latitude == 25.226737)
        #expect(realCenter.coordinate.longitude == 55.323109)
    }
}
