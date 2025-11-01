//
//  NearbyPopularHikingsView.swift
//  Land Explorer
//
//  Created by Tom Marchandise1 on 19/07/2025.
//

import SwiftUI
import CoreLocation

struct HikingWidget: View {
    @EnvironmentObject var locationManager: LocationManager
    @State private var trails: [OverpassElement] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "figure.hiking")
                    .foregroundColor(.green)
                Text("Sentiers à proximité")
                    .font(.headline)
                    .fontWeight(.semibold)
                Spacer()
                if isLoading {
                    ProgressView()
                        .scaleEffect(0.8)
                }
            }
            
            if let error = errorMessage {
                VStack {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundColor(.orange)
                    Text(error)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                    
                    Button("Réessayer") {
                        loadTrails()
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                }
                .frame(maxWidth: .infinity)
                .padding()
            } else if trails.isEmpty && !isLoading {
                VStack {
                    Image(systemName: "mountain.2")
                        .font(.largeTitle)
                        .foregroundColor(.gray)
                    Text("Aucun sentier trouvé")
                        .foregroundColor(.secondary)
                    Text("Essayez d'élargir la zone de recherche")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding()
            } else {
                LazyVStack(spacing: 8) {
                    ForEach(trails.prefix(5)) { trail in
                        NavigationLink(destination: TrailDetailView(trail: trail)) {
                            HikingTrailRow(
                                trail: trail,
                                userLocation: locationManager.location
                            )
                        }
                    }
                }
                
            }

#if DEBUG
Button("Tester à Chamonix") {
    locationManager.location = CLLocation(latitude: 45.9237, longitude: 6.8694)
    trails = []
}.disabled(isLoading)
#endif
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 5)
        .onAppear {
            loadTrails()
        }
        .onChange(of: locationManager.location) {
                    // Recharger les sentiers quand la position change
                    loadTrails()
            }
    }
    
    private func loadTrails() {
        guard let location = locationManager.location else {
            if locationManager.authorizationStatus == .denied {
                errorMessage = "Autorisation de localisation refusée"
            } else if locationManager.authorizationStatus == .notDetermined {
                errorMessage = "Autorisation de localisation en attente"
            } else {
                errorMessage = "Position non disponible"
            }
            isLoading = false
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        // D'abord essayer les sentiers nommés (plus intéressants)
        HikingService.shared.fetchNamedHikingTrails(
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude
        ) { result in
            switch result {
            case .success(let namedTrails):
                if !namedTrails.isEmpty {
                    trails = namedTrails
                    isLoading = false
                } else {
                    // Si pas de sentiers nommés, chercher tous les sentiers
                    fetchAllTrails(location: location)
                }
            case .failure:
                fetchAllTrails(location: location)
            }
        }
    }
    
    private func fetchAllTrails(location: CLLocation) {
        HikingService.shared.fetchNearbyTrails(
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude
        ) { result in
            isLoading = false
            switch result {
            case .success(let fetchedTrails):
                trails = fetchedTrails
            case .failure(let error):
                errorMessage = "Erreur de chargement: \(error.localizedDescription)"
            }
        }
    }
}

struct HikingTrailRow: View {
    let trail: OverpassElement
    let userLocation: CLLocation?
    
    var body: some View {
        HStack(spacing: 12) {
            // Icône de difficulté
            VStack {
                Text(trail.difficulty.color)
                    .font(.title2)
                Text(trail.difficulty.rawValue)
                    .font(.caption2)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .frame(width: 60)
            
            VStack(alignment: .leading, spacing: 4) {
                // Nom du sentier
                Text(trail.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .lineLimit(2)
                
                // Informations du sentier
                HStack(spacing: 12) {
                    // Distance du sentier
                    Label(trail.formattedLength, systemImage: "point.topleft.down.curvedto.point.bottomright.up")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    // Surface si disponible
                    if let surface = trail.tags?.surface {
                        Label(surface.capitalized, systemImage: "road.lanes")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }
                
                // Distance depuis l'utilisateur
                HStack {
                    if let userLoc = userLocation,
                       let distance = trail.distanceFromUser(userLocation: userLoc) {
                        Label("\(distance, specifier: "%.1f") km d'ici", systemImage: "location")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    // Type de chemin
                    if let highway = trail.tags?.highway {
                        Text(getTrailTypeLabel(highway))
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.2))
                            .cornerRadius(4)
                    }
                }

            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .foregroundColor(.secondary)
                .font(.caption)
        }
        .padding(.vertical, 6)
    }
    
    private func getTrailTypeLabel(_ highway: String) -> String {
        switch highway {
        case "path": return "Sentier"
        case "footway": return "Piéton"
        case "track": return "Piste"
        default: return "Chemin"
        }
    }
}

#Preview {
    ContentView()
}
