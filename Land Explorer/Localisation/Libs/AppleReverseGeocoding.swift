import CoreLocation
import Foundation

class GeocodeService: ObservableObject {
    // @Published permet aux vues de s'abonner automatiquement aux changements
    @Published var currentPlacemark: CLPlacemark?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // CLGeocoder est l'outil d'Apple pour la conversion coordonnées <-> adresses
    private let geocoder = CLGeocoder()
    
    // Cache simple pour éviter des appels répétés pour des positions similaires
    private var lastLocation: CLLocation?
    private var cacheTimeout: TimeInterval = 300 // 5 minutes
    private var lastCacheTime: Date?
    
    func reverseGeocode(location: CLLocation) {
        // Optimisation : ne pas faire d'appel si la position n'a pas assez changé
        if shouldUseCachedResult(for: location) {
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        // reverseGeocodeLocation est asynchrone - il travaille en arrière-plan
        // puis appelle notre closure quand il a terminé
        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, error in
            // [weak self] évite les cycles de référence - concept important en Swift
            
            // Toutes les mises à jour d'interface doivent se faire sur le thread principal
            DispatchQueue.main.async {
                self?.isLoading = false
                
                if let error = error {
                    self?.errorMessage = "Impossible de déterminer la localisation: \(error.localizedDescription)"
                    return
                }
                
                // placemarks est un tableau trié par précision décroissante
                // Le premier élément est généralement le plus précis
                if let placemark = placemarks?.first {
                    self?.currentPlacemark = placemark
                    self?.lastLocation = location
                    self?.lastCacheTime = Date()
                } else {
                    self?.errorMessage = "Aucune information de localisation trouvée"
                }
            }
        }
    }
    
    // Fonction d'optimisation pour éviter des appels inutiles
    private func shouldUseCachedResult(for location: CLLocation) -> Bool {
        guard let lastLocation = lastLocation,
              let lastCacheTime = lastCacheTime else {
            return false
        }
        
        // Si moins de 5 minutes se sont écoulées et que l'utilisateur n'a bougé que de 100m
        let timeSinceLastCache = Date().timeIntervalSince(lastCacheTime)
        let distanceFromLastLocation = location.distance(from: lastLocation)
        
        return timeSinceLastCache < cacheTimeout && distanceFromLastLocation < 100
    }
    
    func getCityName() -> String {
        guard let placemark = currentPlacemark else {
            return "Localisation inconnue"
        }
        
        if let locality = placemark.locality {
            return locality
        }
        
        return "Localisation inconnue"
    }
    
    // Fonction utilitaire pour obtenir le meilleur nom de lieu disponible
    func getBestLocationName() -> String {
        guard let placemark = currentPlacemark else {
            return "Localisation inconnue"
        }
        
        // Hiérarchie de préférence pour les applications de randonnée
        // On privilégie les informations les plus spécifiques et utiles
        
        // D'abord, chercher un nom de lieu naturel (parc, forêt, etc.)
        if let areasOfInterest = placemark.areasOfInterest, !areasOfInterest.isEmpty {
            return areasOfInterest.first!
        }
        
        // Ensuite, le nom du lieu/quartier
        if let name = placemark.name, !name.isEmpty, !name.contains("+") {
            // On évite les noms qui ressemblent à des coordonnées (contiennent "+")
            return name
        }
        
        // Puis la localité (village, quartier)
        if let locality = placemark.locality {
            return locality
        }
        
        // Ensuite la sous-localité administrative (arrondissement, canton)
        if let subLocality = placemark.subLocality {
            return subLocality
        }
        
        // Puis la zone administrative (département, région)
        if let administrativeArea = placemark.administrativeArea {
            return administrativeArea
        }
        
        // En dernier recours, le pays
        if let country = placemark.country {
            return country
        }
        
        return "Localisation inconnue"
    }
    
    // Fonction pour obtenir une description complète de la localisation
    func getDetailedLocationDescription() -> String {
        guard let placemark = currentPlacemark else {
            return "Informations de localisation indisponibles"
        }
        
        var components: [String] = []
        
        // Construction d'une description hiérarchique
        if let locality = placemark.locality {
            components.append(locality)
        }
        
        if let administrativeArea = placemark.administrativeArea {
            components.append(administrativeArea)
        }
        
        if let country = placemark.country {
            components.append(country)
        }
        
        return components.isEmpty ? "Localisation inconnue" : components.joined(separator: ", ")
    }
}
