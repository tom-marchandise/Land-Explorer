//
//  TrailDetailView.swift
//  Land Explorer
//
//  Created by Tom Marchandise1 on 19/07/2025.
//

import SwiftUI
import CoreLocation

struct TrailDetailView: View {
    let trail: OverpassElement
    @State private var images: [URL] = []
    @State private var elevation: Double?
    @State private var isLoadingElevation = false
    @State private var elevationError: String?
    @State var elevationStart: Double?
    @State var elevationMid: Double?
    @State private var elevationGain: Double?
    @State private var elevationMin: Double?
    @State private var elevationMax: Double?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading) {
                if images.isEmpty {
                    ProgressView()
                    
                } else {
                    TabView {
                        ForEach(images, id: \.self) { url in
                            AsyncImage(url: url) { image in
                                image
                                    .resizable()
                                    .scaledToFill()
                            } placeholder: {
                                ProgressView()
                            }
                            .frame(height: 250)
                            .clipped()
                        }
                    }
                    .tabViewStyle(PageTabViewStyle())
                    .frame(height: 250)
                }

                Text(trail.name)
                    .font(.title)
                    .padding(.top)
                HStack {
                    Label(trail.formattedLength, systemImage: "point.topleft.down.curvedto.point.bottomright.up")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("|").font(.caption).foregroundStyle(.secondary)
                    if let surface = trail.tags?.surface {
                        Label(surface.capitalized, systemImage: "road.lanes")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    } else {
                        Label("❌", systemImage: "road.lanes").font(.caption).foregroundStyle(.secondary)
                    }
                    Text("|").font(.caption).foregroundStyle(.secondary)
                    Text(trail.difficulty.color)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(trail.difficulty.rawValue)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                .padding(.bottom)
                
                
                if isLoadingElevation {
                    ProgressView("Chargement des altitudes...")
                } else if let error = elevationError {
                    Text("Erreur: \(error)")
                        .foregroundColor(.red)
                } else {
                    if let start = elevationStart {
                        Text("Altitude départ : \(Int(start)) m")
                    }
                    if let min = elevationMin, let max = elevationMax {
                        Text("Altitude min : \(Int(min)) m | max : \(Int(max)) m")
                    }
                    if let gain = elevationGain {
                        Text("Dénivelé positif cumulé : \(Int(gain)) m")
                            .bold()
                    }
                }

            }
            .padding()
        }
        .onAppear {
            ImageSearchService().searchImages(for: trail.name) { result in
                switch result {
                case .success(let urls):
                    DispatchQueue.main.async {
                        images = urls
                    }
                case .failure(let error):
                    print("Erreur chargement images: \(error)")
                }
            }
            fetchElevations()
        }
    }
    func getMidCoordinate(from geometry: [GeometryNode]) -> CLLocationCoordinate2D? {
        guard !geometry.isEmpty else { return nil }
        
        let latSum = geometry.map { $0.lat }.reduce(0, +)
        let lonSum = geometry.map { $0.lon }.reduce(0, +)
        let count = Double(geometry.count)
        
        return CLLocationCoordinate2D(latitude: latSum / count, longitude: lonSum / count)
    }
    
    func fetchTotalElevationGain(from geometry: [GeometryNode], completion: @escaping (Result<Double, Error>) -> Void) {
        let coordinates = geometry.map {
            CLLocationCoordinate2D(latitude: $0.lat, longitude: $0.lon)
        }

        let elevationService = ElevationService()
        
        elevationService.fetchElevations(for: coordinates) { result in
            switch result {
            case .success(let elevations):
                guard let min = elevations.min(), let max = elevations.max() else {
                    completion(.failure(NSError(domain: "Altitude vide", code: 0)))
                    return
                }
                let gain = max - min
                completion(.success(gain))
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
    
    func fetchElevations() {
        guard let geometry = trail.geometry, !geometry.isEmpty else {
            elevationError = "Aucune géométrie disponible"
            return
        }

        let start = geometry.first!
        let coordinates = geometry.map { CLLocationCoordinate2D(latitude: $0.lat, longitude: $0.lon) }

        let startCoord = CLLocationCoordinate2D(latitude: start.lat, longitude: start.lon)
        guard let midCoord = getMidCoordinate(from: geometry) else {
            elevationError = "Impossible de trouver le point du milieu"
            return
        }

        let elevationService = ElevationService()
        isLoadingElevation = true

        let group = DispatchGroup()
        var startElevation: Double?
        var midElevation: Double?
        var elevations: [Double] = []
        var errorMessage: String?

        group.enter()
        elevationService.fetchElevation(for: startCoord) { result in
            switch result {
            case .success(let alt):
                startElevation = alt
            case .failure(let error):
                errorMessage = error.localizedDescription
            }
            group.leave()
        }

        group.enter()
        elevationService.fetchElevations(for: coordinates) { result in
            switch result {
            case .success(let allElevations):
                elevations = allElevations
            case .failure(let error):
                errorMessage = error.localizedDescription
            }
            group.leave()
        }

        group.notify(queue: .main) {
            isLoadingElevation = false

            if let error = errorMessage {
                elevationError = error
            } else {
                elevationStart = startElevation
                elevationMid = midElevation

                elevationMin = elevations.min()
                elevationMax = elevations.max()
                elevationGain = zip(elevations.dropLast(), elevations.dropFirst())
                    .map { max(0, $1 - $0) }
                    .reduce(0, +)
            }
        }
    }
}
