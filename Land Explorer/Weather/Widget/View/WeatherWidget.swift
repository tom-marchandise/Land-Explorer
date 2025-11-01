//
//  WeatherWidget.swift
//  Land Explorer
//
//  Created by Tom Marchandise1 on 18/07/2025.
//

import SwiftUI

struct WeatherWidget: View {
    @EnvironmentObject var locationManager: LocationManager
    @StateObject private var weatherService = WeatherService()
    @StateObject private var geocodeService = GeocodeService()
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: weatherIcon)
                    .font(.title)
                    .foregroundColor(weatherColor)
                
                VStack(alignment: .leading, spacing: 4) {
                    // Titre dynamique basé sur la localisation précise
                    Text(locationTitle)
                        .font(.headline)
                        .lineLimit(2)
                    
                    if weatherService.isLoading || geocodeService.isLoading {
                        // Indicateur de chargement élégant
                        HStack {
                            ProgressView()
                                .scaleEffect(0.8)
                            Text("Chargement...")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    } else if let weather = weatherService.weatherData {
                        Text("\(Int(weather.main.temp))°C")
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        Text(weather.weather.first?.description.capitalized ?? "")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            
                        // Information de localisation détaillée
                        Text(geocodeService.getDetailedLocationDescription())
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                            
                    } else if let error = weatherService.errorMessage ?? geocodeService.errorMessage {
                        Text("Erreur: \(error)")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
                
                Spacer()
            }
        }
        .padding()
        .background(Color.blue.opacity(0.1))
        .cornerRadius(12)
        .onChange(of: locationManager.location) { oldLocation, newLocation in
            // Quand on reçoit une nouvelle localisation, lancer les deux services
            if let location = newLocation {
                // Lancement parallèle des deux services pour plus d'efficacité
                weatherService.fetchWeather(
                    latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude
                )
                
                geocodeService.reverseGeocode(location: location)
            }
        }
        .onAppear()
    }
    
    // Propriété calculée pour le titre dynamique
    private var locationTitle: String {
        let cityName = geocodeService.getCityName()
        let locationName = geocodeService.getBestLocationName()
        
        if cityName != "Localisation inconnue" {
            return "Météo à \(cityName)"
        }
        // Si on a un nom de lieu précis, l'utiliser
        if locationName != "Localisation inconnue" {
            return "Météo à \(locationName)"
        }
        
        // Sinon, utiliser le nom de ville de l'API météo comme fallback
        if let weatherCity = weatherService.weatherData?.name {
            return "Météo à \(weatherCity)"
        }
        
        // En dernier recours
        return "Météo actuelle"
    }
    
    // Tes propriétés calculées existantes pour les icônes et couleurs
    private var weatherIcon: String {
        guard let weather = weatherService.weatherData?.weather.first else {
            return "cloud.fill"
        }
        
        switch weather.main {
        case "Clear": return "sun.max.fill"
        case "Clouds": return "cloud.fill"
        case "Rain": return "cloud.rain.fill"
        case "Snow": return "snow"
        default: return "cloud.fill"
        }
    }
    
    private var weatherColor: Color {
        guard let weather = weatherService.weatherData?.weather.first else {
            return .gray
        }
        
        switch weather.main {
        case "Clear": return .orange
        case "Clouds": return .gray
        case "Rain": return .blue
        case "Snow": return .white
        default: return .gray
        }
    }
}

#Preview {
    ContentView()
}
