//
//  ViewController.swift
//  MapAndGeo
//
//  Created by Artem Apokin on 29.10.2025.
//

import UIKit
import MapKit

class ViewController: UIViewController {
    
    private lazy var mapView = MKMapView()
    private lazy var locationManager = CLLocationManager()
    
    private lazy var geoCoder = CLGeocoder()

    private lazy var zoomInButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("+", for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 30)
        button.backgroundColor = UIColor.white.withAlphaComponent(0.8)
        button.layer.cornerRadius = 5
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(zoomIn), for: .touchUpInside)
        return button
    }()
    
    private lazy var zoomOutButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("-", for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 30)
        button.backgroundColor = UIColor.white.withAlphaComponent(0.8)
        button.layer.cornerRadius = 5
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(zoomOut), for: .touchUpInside)
        return button
    }()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        view.backgroundColor = .systemBackground
        
        setupUI()
        setupMap()
        
    }
    
    private func setupUI() {
        view.addSubview(mapView)
        view.addSubview(zoomInButton)
        view.addSubview(zoomOutButton)
        
        mapView.translatesAutoresizingMaskIntoConstraints = false
        
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            mapView.topAnchor.constraint(equalTo: safe.topAnchor),
            mapView.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            mapView.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            mapView.bottomAnchor.constraint(equalTo: safe.bottomAnchor),
            
            zoomInButton.trailingAnchor.constraint(equalTo: mapView.trailingAnchor, constant: -20),
            zoomInButton.bottomAnchor.constraint(equalTo: zoomOutButton.topAnchor, constant: -10),
            zoomInButton.widthAnchor.constraint(equalToConstant: 44),
            zoomInButton.heightAnchor.constraint(equalToConstant: 44),

            zoomOutButton.trailingAnchor.constraint(equalTo: mapView.trailingAnchor, constant: -20),
            zoomOutButton.bottomAnchor.constraint(equalTo: mapView.bottomAnchor, constant: -20),
            zoomOutButton.widthAnchor.constraint(equalToConstant: 44),
            zoomOutButton.heightAnchor.constraint(equalToConstant: 44)
        ])
        
    }
    
    private func setupMap() {
        locationManager.requestWhenInUseAuthorization()
        locationManager.delegate = self
        locationManager.startUpdatingLocation()
        
       
        
        mapView.showsUserLocation = true
        mapView.mapType = .hybrid
        mapView.delegate = self
        
        // Обработчик одного тапа - строим маршрут
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleMapTap(_:)))
        mapView.addGestureRecognizer(tapGesture)
        
        // Обработчик двойного тапа - подписываем место
        let longPressRecognizer = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress(_:)))
        longPressRecognizer.minimumPressDuration = 0.5 // длительность удержания в секундах
        mapView.addGestureRecognizer(longPressRecognizer)
   
    }

    
    @objc private func handleLongPress(_ gestureRecognizer: UITapGestureRecognizer) {
        let point = gestureRecognizer.location(in: mapView)
        let coordinate = mapView.convert(point, toCoordinateFrom: mapView)
        showPlaceNameInput(for: coordinate)
        
    }
    
    @objc private func handleMapTap(_ gestureRecognizer: UITapGestureRecognizer) {
        guard let startPoint = mapView.userLocation.location?.coordinate else { return }
        let destPoint = mapView.convert(gestureRecognizer.location(in: mapView), toCoordinateFrom: mapView)
        
        showRouteOnMap(pickupCoordinate: startPoint, destinationCoordinate: destPoint)
        
    }
    
    @objc func zoomIn() {
        let region = mapView.region
        let span = MKCoordinateSpan(latitudeDelta: region.span.latitudeDelta / 2, longitudeDelta: region.span.longitudeDelta / 2)
        let newRegion = MKCoordinateRegion(center: region.center, span: span)
        mapView.setRegion(newRegion, animated: true)
    }

    @objc func zoomOut() {
        let region = mapView.region
        let span = MKCoordinateSpan(latitudeDelta: region.span.latitudeDelta * 2, longitudeDelta: region.span.longitudeDelta * 2)
        let newRegion = MKCoordinateRegion(center: region.center, span: span)
        mapView.setRegion(newRegion, animated: true)
    }
    
    private func showPlaceNameInput(for coordinate: CLLocationCoordinate2D) {
            let alert = UIAlertController(title: "Введите название места",
                                          message: nil,
                                          preferredStyle: .alert)

            alert.addTextField { textField in
                textField.placeholder = "Название"
            }

            let addAction = UIAlertAction(title: "Добавить", style: .default) { [weak self] _ in
                guard let self = self else { return }
                if let placeName = alert.textFields?.first?.text, !placeName.isEmpty {
                    let annotation = MKPointAnnotation()
                    annotation.coordinate = coordinate
                    annotation.title = placeName
                    self.mapView.addAnnotation(annotation)
                }
            }

            let cancelAction = UIAlertAction(title: "Отмена", style: .cancel, handler: nil)

            alert.addAction(addAction)
            alert.addAction(cancelAction)

            present(alert, animated: true, completion: nil)
        }
    
    func showRouteOnMap(pickupCoordinate: CLLocationCoordinate2D, destinationCoordinate: CLLocationCoordinate2D) {

            let request = MKDirections.Request()
            request.source = MKMapItem(placemark: MKPlacemark(coordinate: pickupCoordinate, addressDictionary: nil))
            request.destination = MKMapItem(placemark: MKPlacemark(coordinate: destinationCoordinate, addressDictionary: nil))
            request.requestsAlternateRoutes = true
            request.transportType = .automobile

            let directions = MKDirections(request: request)

            directions.calculate { [unowned self] response, error in
                guard let unwrappedResponse = response else { return }
                
                //for getting just one route
                if let route = unwrappedResponse.routes.first {
                    //show on map
                    mapView.removeOverlays(mapView.overlays)
                    self.mapView.addOverlay(route.polyline)
                    //set the map area to show the route
                    self.mapView.setVisibleMapRect(route.polyline.boundingMapRect, edgePadding: UIEdgeInsets.init(top: 80.0, left: 20.0, bottom: 100.0, right: 20.0), animated: true)
                }

                //if you want to show multiple routes then you can get all routes in a loop in the following statement
                //for route in unwrappedResponse.routes {}
            }
        }

}

extension ViewController: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        //print(locations.first?.coordinate)
        
        
        mapView.setRegion(MKCoordinateRegion(center: locations.first!.coordinate, latitudinalMeters: 1000, longitudinalMeters: 1000), animated: true)
        
        geoCoder.reverseGeocodeLocation(locations.first!) { placemarks, error in
            if let placemark = placemarks?.first {
  //              print(placemark.name)
            }
            
        }
        
    }
}

extension ViewController: MKMapViewDelegate {
    
    func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
         let renderer = MKPolylineRenderer(overlay: overlay)
         renderer.strokeColor = UIColor.red
         renderer.lineWidth = 5.0
         return renderer
    }

}
