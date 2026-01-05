import SwiftUI
import UIKit
import MapKit

/// UIKit View Controller for Location Details (as per requirement)
final class LocationDetailViewController: UIViewController {
    
    // MARK: - Properties
    private let location: CustomerServiceCenter
    private var mapView: MKMapView!
    private var scrollView: UIScrollView!
    private var contentView: UIView!
    
    // MARK: - Initialization
    init(location: CustomerServiceCenter) {
        self.location = location
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupMap()
        setupDetails()
    }
    
    // MARK: - UI Setup
    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "Location Details"
        
        // Navigation bar
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .done,
            target: self,
            action: #selector(dismissView)
        )
        
        // Scroll View
        scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        
        contentView = UIView()
        contentView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentView)
        
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            contentView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor)
        ])
    }
    
    private func setupMap() {
        mapView = MKMapView()
        mapView.translatesAutoresizingMaskIntoConstraints = false
        mapView.delegate = self
        mapView.layer.cornerRadius = 12
        mapView.clipsToBounds = true
        contentView.addSubview(mapView)
        
        NSLayoutConstraint.activate([
            mapView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 16),
            mapView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            mapView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            mapView.heightAnchor.constraint(equalToConstant: 250)
        ])
        
        // Add annotation
        let annotation = LocationAnnotation(location: location)
        mapView.addAnnotation(annotation)
        
        // Set region
        let coordinate = CLLocationCoordinate2D(
            latitude: location.latitude,
            longitude: location.longitude
        )
        let region = MKCoordinateRegion(
            center: coordinate,
            latitudinalMeters: 1000,
            longitudinalMeters: 1000
        )
        mapView.setRegion(region, animated: false)
    }
    
    private func setupDetails() {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 16
        stackView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stackView)
        
        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: mapView.bottomAnchor, constant: 24),
            stackView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            stackView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            stackView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -24)
        ])
        
        // Title
        let titleLabel = createTitleLabel(location.title)
        stackView.addArrangedSubview(titleLabel)
        
        // Details cards
        stackView.addArrangedSubview(createDetailCard(icon: "mappin.circle.fill", title: "Address", value: location.address, iconColor: .systemRed))
        
        if !location.landmark.isEmpty {
            stackView.addArrangedSubview(createDetailCard(icon: "building.2.fill", title: "Landmark", value: location.landmark, iconColor: .systemBlue))
        }
        
        if !location.workingHours.isEmpty {
            stackView.addArrangedSubview(createDetailCard(icon: "clock.fill", title: "Working Hours", value: location.workingHours, iconColor: .systemOrange))
        }
        
        if !location.callCenterNumber.isEmpty {
            let phoneCard = createDetailCard(icon: "phone.fill", title: "Call Center", value: location.callCenterNumber, iconColor: .systemGreen, isInteractive: true)
            phoneCard.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(callNumber)))
            stackView.addArrangedSubview(phoneCard)
        }
        
        if !location.email.isEmpty {
            let emailCard = createDetailCard(icon: "envelope.fill", title: "Email", value: location.email, iconColor: .systemPurple, isInteractive: true)
            emailCard.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(sendEmail)))
            stackView.addArrangedSubview(emailCard)
        }
        
        if !location.website.isEmpty {
            let websiteCard = createDetailCard(icon: "globe", title: "Website", value: location.website, iconColor: .systemTeal, isInteractive: true)
            websiteCard.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(openWebsite)))
            stackView.addArrangedSubview(websiteCard)
        }
        
        if !location.makaniNumber.isEmpty {
            stackView.addArrangedSubview(createDetailCard(icon: "number", title: "Makani Number", value: location.makaniNumber, iconColor: .systemIndigo))
        }
        
        // Navigate button
        let navigateButton = createNavigateButton()
        stackView.addArrangedSubview(navigateButton)
    }
    
    // MARK: - UI Components
    
    private func createTitleLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 24, weight: .bold)
        label.numberOfLines = 0
        label.textColor = .label
        return label
    }
    
    private func createDetailCard(icon: String, title: String, value: String, iconColor: UIColor, isInteractive: Bool = false) -> UIView {
        let card = UIView()
        card.backgroundColor = .secondarySystemBackground
        card.layer.cornerRadius = 12
        card.isUserInteractionEnabled = isInteractive
        
        let iconImageView = UIImageView(image: UIImage(systemName: icon))
        iconImageView.tintColor = iconColor
        iconImageView.contentMode = .scaleAspectFit
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        
        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = .systemFont(ofSize: 12, weight: .medium)
        titleLabel.textColor = .secondaryLabel
        
        let valueLabel = UILabel()
        valueLabel.text = value
        valueLabel.font = .systemFont(ofSize: 15, weight: .regular)
        valueLabel.textColor = isInteractive ? .systemBlue : .label
        valueLabel.numberOfLines = 0
        
        let textStack = UIStackView(arrangedSubviews: [titleLabel, valueLabel])
        textStack.axis = .vertical
        textStack.spacing = 4
        textStack.translatesAutoresizingMaskIntoConstraints = false
        
        card.addSubview(iconImageView)
        card.addSubview(textStack)
        
        NSLayoutConstraint.activate([
            iconImageView.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            iconImageView.centerYAnchor.constraint(equalTo: card.centerYAnchor),
            iconImageView.widthAnchor.constraint(equalToConstant: 24),
            iconImageView.heightAnchor.constraint(equalToConstant: 24),
            
            textStack.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 12),
            textStack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            textStack.topAnchor.constraint(equalTo: card.topAnchor, constant: 12),
            textStack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -12)
        ])
        
        return card
    }
    
    private func createNavigateButton() -> UIButton {
        var config = UIButton.Configuration.filled()
        config.title = "Navigate with Google Maps"
        config.image = UIImage(systemName: "arrow.triangle.turn.up.right.diamond.fill")
        config.imagePadding = 8
        config.contentInsets = NSDirectionalEdgeInsets(top: 16, leading: 24, bottom: 16, trailing: 24)
        config.baseBackgroundColor = .systemBlue
        config.baseForegroundColor = .white
        config.cornerStyle = .large
        
        let button = UIButton(configuration: config)
        button.addTarget(self, action: #selector(navigateToLocation), for: .touchUpInside)
        return button
    }
    
    // MARK: - Actions
    
    @objc private func dismissView() {
        dismiss(animated: true)
    }
    
    @objc private func navigateToLocation() {
        let urlString = "https://www.google.com/maps/dir/?api=1&destination=\(location.latitude),\(location.longitude)"
        if let url = URL(string: urlString), UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        } else {
            // Fallback to Apple Maps
            let coordinate = CLLocationCoordinate2D(latitude: location.latitude, longitude: location.longitude)
            let mapItem = MKMapItem(location: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude), address: nil)
            mapItem.name = location.title
            mapItem.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
        }
    }
    
    @objc private func callNumber() {
        let phoneNumber = location.callCenterNumber.replacingOccurrences(of: " ", with: "")
        if let url = URL(string: "tel://\(phoneNumber)") {
            UIApplication.shared.open(url)
        }
    }
    
    @objc private func sendEmail() {
        if let url = URL(string: "mailto:\(location.email)") {
            UIApplication.shared.open(url)
        }
    }
    
    @objc private func openWebsite() {
        var urlString = location.website
        if !urlString.hasPrefix("http") {
            urlString = "https://\(urlString)"
        }
        if let url = URL(string: urlString) {
            UIApplication.shared.open(url)
        }
    }
}

// MARK: - MKMapViewDelegate
extension LocationDetailViewController: MKMapViewDelegate {
    
    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        guard annotation is LocationAnnotation else { return nil }
        
        let identifier = "LocationAnnotation"
        var annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: identifier) as? MKMarkerAnnotationView
        
        if annotationView == nil {
            annotationView = MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: identifier)
            annotationView?.canShowCallout = true
            annotationView?.markerTintColor = .systemBlue
            
            // Add navigation button to callout
            let button = UIButton(type: .detailDisclosure)
            button.setImage(UIImage(systemName: "arrow.triangle.turn.up.right.diamond.fill"), for: .normal)
            annotationView?.rightCalloutAccessoryView = button
        } else {
            annotationView?.annotation = annotation
        }
        
        return annotationView
    }
    
    func mapView(_ mapView: MKMapView, annotationView view: MKAnnotationView, calloutAccessoryControlTapped control: UIControl) {
        navigateToLocation()
    }
}

// MARK: - Location Annotation
final class LocationAnnotation: NSObject, MKAnnotation {
    let coordinate: CLLocationCoordinate2D
    let title: String?
    let subtitle: String?
    
    init(location: CustomerServiceCenter) {
        self.coordinate = CLLocationCoordinate2D(
            latitude: location.latitude,
            longitude: location.longitude
        )
        self.title = location.title
        self.subtitle = location.addressLine1
        super.init()
    }
}

// MARK: - SwiftUI Wrapper
struct LocationDetailViewControllerWrapper: UIViewControllerRepresentable {
    let location: CustomerServiceCenter
    @Environment(\.dismiss) private var dismiss
    
    func makeUIViewController(context: Context) -> UINavigationController {
        let viewController = LocationDetailViewController(location: location)
        let navController = UINavigationController(rootViewController: viewController)
        return navController
    }
    
    func updateUIViewController(_ uiViewController: UINavigationController, context: Context) {}
}
