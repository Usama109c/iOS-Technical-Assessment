# Task - iOS Sample Application

A SwiftUI iOS application demonstrating modular MVVM architecture with two key features: Customer Service Centers (SOAP/XML) and Movie Browser (REST/JSON).

## Features

### 🏢 Customer Service Centers
- Fetches DEWA Customer Service Center locations from SOAP/XML API
- Displays locations sorted by distance from user's current location
- Real-time distance updates as user moves
- Detail view with MapKit integration (UIKit)
- Navigation to Google Maps for directions
- Fallback sample data when API is geo-restricted

### 🎬 Movie Browser
- Search movies using IMDb236 REST API
- Debounced search (500ms) to reduce API calls
- Movie details with poster, ratings, cast, and crew
- Add/remove favorites with SwiftData persistence
- Favorites section displayed at top of movie list
- Horizontal scrolling favorites carousel

## Architecture

The app follows **MVVM (Model-View-ViewModel)** architecture with clear separation of concerns:

```
Task/
├── Core/
│   ├── DependencyInjection/    # Dependency container (singleton)
│   └── Networking/             # Network clients, endpoints, errors
├── Features/
│   ├── CustomerService/        # DEWA locations feature
│   │   ├── Models/
│   │   ├── Mappers/           # XML parsing
│   │   ├── Repository/
│   │   ├── ViewModel/
│   │   └── Views/
│   └── Movies/                 # Movie browser feature
│       ├── Models/
│       ├── Repository/
│       ├── ViewModel/
│       └── Views/
└── Shared/
    ├── Components/             # Reusable UI components
    └── LocationManager/        # Location services module
```

### Key Patterns

- **Repository Pattern**: Abstracts data sources from ViewModels
- **Dependency Injection**: Centralized via `DependencyContainer`
- **Protocol-Oriented Design**: Enables testability with mock implementations
- **Reactive Updates**: Combine framework for state observation

## Technologies

| Technology | Purpose |
|------------|---------|
| SwiftUI | Primary UI framework |
| UIKit | Location detail view with MapKit |
| SwiftData | Local persistence for favorites |
| Combine | Reactive programming |
| CoreLocation | User location services |
| MapKit | Map display and annotations |
| URLSession | Networking with async/await |
| XMLParser | SOAP/XML response parsing |

## Requirements

- iOS 17.0+
- Xcode 15.0+
- Swift 5.9+

## Setup

1. Clone the repository
2. Open `Task.xcodeproj` in Xcode
3. Build and run on simulator or device

No additional configuration required - API keys are included.

## APIs

### DEWA Locations (XML)
- **Endpoint**: `https://smartapps.dewa.gov.ae/iphone/Locations/Locations-En.xml`
- **Format**: XML/SOAP
- **Note**: May return 403/406 outside UAE (fallback data provided)

### IMDb236 (REST)
- **Provider**: RapidAPI
- **Search**: `/api/imdb/autocomplete`
- **Details**: `/api/imdb/{id}`
- **Format**: JSON

## Project Structure

| Layer | Responsibility |
|-------|----------------|
| **View** | SwiftUI/UIKit UI, user interaction |
| **ViewModel** | UI state, business logic, data transformation |
| **Repository** | Data access, caching, API coordination |
| **Network Client** | HTTP requests, response handling |
| **Model** | Data structures, Codable conformance |

## Features Breakdown

### Networking
- `RESTNetworkClient`: JSON APIs with automatic RapidAPI header injection
- `XMLNetworkClient`: SOAP/XML APIs with proper headers
- `NetworkError`: Comprehensive error handling with localized descriptions

### State Management
- View states: `idle`, `loading`, `loaded`, `empty`, `error`
- Published properties for reactive UI updates
- Combine subscriptions for cross-component communication

### Persistence
- SwiftData `@Model` for `FavoriteMovie`
- `@Query` property wrapper for automatic UI updates
- Unique constraint on IMDb ID prevents duplicates

### Location Services
- Dedicated `LocationManager` module
- Continuous updates with 100m distance filter
- Async/await support via continuations
- Automatic permission handling

## Testing

Unit tests are available in the `TaskTests` target:

- `APIEndpointTests` - URL construction
- `NetworkClientTests` - Network layer
- `CustomerServiceXMLMapperTests` - XML parsing
- `LocationRepositoryTests` - Repository logic
- `MovieRepositoryTests` - Movie data access
- `ModelTests` - Data models

Run tests: `Cmd + U` in Xcode

## Dark Mode

The app fully supports both Light and Dark mode using system color scheme detection and semantic colors.

## License

This project is for demonstration purposes.
