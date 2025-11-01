//
//  WeatherService.swift
//  Land Explorer
//
//  Created by Tom Marchandise1 on 18/07/2025.
//

import Foundation
import CoreLocation

class WeatherService: ObservableObject {
    @Published var weatherData: WeatherData?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // Clé API OpenWeatherMap (tu devras créer un compte gratuit)
    private let apiKey = "6b2cc6738f2918caf10451411dcef5f9"
    
    // Fonction pour récupérer la météo selon des coordonnées
    func fetchWeather(latitude: Double, longitude: Double) {
        isLoading = true
        errorMessage = nil
        
        // Construction de l'URL pour l'API
        let urlString = "https://api.openweathermap.org/data/2.5/weather?lat=\(latitude)&lon=\(longitude)&appid=\(apiKey)&units=metric&lang=fr"
        
        // Vérification que l'URL est valide
        guard let url = URL(string: urlString) else {
            errorMessage = "URL invalide"
            isLoading = false
            return
        }
        
        // URLSession est l'outil d'Apple pour faire des requêtes réseau
        URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            // Cette partie s'exécute quand la réponse arrive
            DispatchQueue.main.async {
                self?.isLoading = false
                
                // Vérification des erreurs
                if let error = error {
                    self?.errorMessage = "Erreur réseau: \(error.localizedDescription)"
                    return
                }
                
                // Vérification que nous avons reçu des données
                guard let data = data else {
                    self?.errorMessage = "Aucune donnée reçue"
                    return
                }
                
                do {
                    // Conversion des données JSON en notre structure WeatherData
                    let weather = try JSONDecoder().decode(WeatherData.self, from: data)
                    self?.weatherData = weather
                } catch {
                    self?.errorMessage = "Erreur de décodage: \(error.localizedDescription)"
                }
            }
        }.resume() // N'oublie pas .resume() pour lancer la requête !
    }
    
    func fetchForecast(for coordinate: CLLocationCoordinate2D, completion: @escaping ([ForecastEntry]) -> Void) {
        let urlString = "https://api.openweathermap.org/data/2.5/forecast?lat=\(coordinate.latitude)&lon=\(coordinate.longitude)&units=metric&lang=fr&appid=\(apiKey)"
        
        guard let url = URL(string: urlString) else { return }

        URLSession.shared.dataTask(with: url) { data, _, error in
            guard let data = data else {
                print("Aucune donnée : \(error?.localizedDescription ?? "Erreur inconnue")")
                return
            }

            do {
                let decoded = try JSONDecoder().decode(ForecastResponse.self, from: data)
                DispatchQueue.main.async {
                    completion(decoded.list)
                }
            } catch {
                print("Erreur de décodage JSON : \(error)")
                if let jsonString = String(data: data, encoding: .utf8) {
                    print("JSON brut reçu : \(jsonString)")
                }
            }
        }.resume()
    }
}
