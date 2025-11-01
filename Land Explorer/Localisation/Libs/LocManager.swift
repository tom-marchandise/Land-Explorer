//
//  LocManager.swift
//  Land Explorer
//
//  Created by Tom Marchandise1 on 18/07/2025.
//

import CoreLocation
import Foundation

// Cette classe observe les changements de localisation
class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    // @Published signifie que quand cette variable change,
    // toutes les vues qui l'utilisent se mettent à jour automatiquement
    @Published var location: CLLocation?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    
    // CLLocationManager est l'outil d'Apple pour gérer la localisation
    private let locationManager = CLLocationManager()
    
    override init() {
        super.init()
        // On dit à locationManager que cette classe va gérer ses événements
        locationManager.delegate = self
        // On demande la précision la plus élevée pour avoir des coordonnées précises
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
    }
    
    // Fonction pour demander l'autorisation et commencer la localisation
    func requestLocation() {
        // D'abord, on demande la permission
        locationManager.requestWhenInUseAuthorization()
        // Puis on demande la position actuelle (une seule fois)
        locationManager.requestLocation()
    }
    
    // Cette fonction est appelée automatiquement quand l'autorisation change
    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        authorizationStatus = status
        
        // Si l'utilisateur a donné son accord, on peut demander sa position
        if status == .authorizedWhenInUse || status == .authorizedAlways {
            locationManager.requestLocation()
        }
    }
    
    // Cette fonction est appelée quand on reçoit une nouvelle position
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        // locations est un tableau, on prend la position la plus récente
        if let newLocation = locations.last {
            location = newLocation
        }
    }
    
    // Cette fonction est appelée s'il y a une erreur
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Erreur de localisation: \(error.localizedDescription)")
    }
}
