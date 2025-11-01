//
//  HikingsService.swift
//  Land Explorer
//
//  Created by Tom Marchandise1 on 19/07/2025.
//

import Foundation
import CoreLocation

class HikingService {
    static let shared = HikingService()
    
    private let overpassURL = "https://overpass-api.de/api/interpreter"
    
    private init() {}
    
    
    
    func fetchNearbyTrails(
        latitude: Double,
        longitude: Double,
        radiusKm: Int = 15,
        completion: @escaping (Result<[OverpassElement], Error>) -> Void
    ) {
        
        let radiusMeters = radiusKm * 1000
        
        // Requête Overpass pour chercher les sentiers de randonnée
        let query = """
        [out:json][timeout:25];
        (
          // Sentiers de randonnée typiques (même sans sac_scale)
          way["highway"~"^(path|footway|track)$"](around:\(radiusMeters),\(latitude),\(longitude));
          // Routes explicitement marquées randonnée
          way["route"="hiking"](around:\(radiusMeters),\(latitude),\(longitude));
          relation["route"="hiking"](around:\(radiusMeters),\(latitude),\(longitude));
        );
        out geom;
        """
        
        guard let url = URL(string: overpassURL) else {
            completion(.failure(HikingError.invalidURL))
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = query.data(using: .utf8)
        request.addValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                if let error = error {
                    completion(.failure(error))
                    return
                }
                
                guard let data = data else {
                    completion(.failure(HikingError.noData))
                    return
                }
                
                do {
                    let overpassResponse = try JSONDecoder().decode(OverpassResponse.self, from: data)
                    
                    // Filtrer et trier les résultats
                    let validTrails = overpassResponse.elements
                        .filter { element in
                            guard let geometry = element.geometry,
                                  geometry.count > 1,
                                  let distance = element.trailDistanceInMeters(),
                                  distance >= 2000 else {
                                return false
                            }

                            // Filtrer les surfaces béton/asphalte
                            let surface = element.surface.lowercased()
                            if surface.contains("asphalt") || surface.contains("concrete") {
                                return false
                            }

                            // Facultatif : exclure ceux sans nom
                            if element.tags?.name == nil {
                                return false
                            }

                            return true
                        }
                        .sorted { trail1, trail2 in
                            // Trier par distance depuis l'utilisateur
                            let userLoc = CLLocation(latitude: latitude, longitude: longitude)
                            let dist1 = trail1.distanceFromUser(userLocation: userLoc) ?? Double.greatestFiniteMagnitude
                            let dist2 = trail2.distanceFromUser(userLocation: userLoc) ?? Double.greatestFiniteMagnitude
                            return dist1 < dist2
                        }
                        .prefix(5) // Limiter à 5 résultats
                    
                    completion(.success(Array(validTrails)))
                } catch {
                    print("Erreur de décodage Overpass: \(error)")
                    completion(.failure(error))
                }
            }
        }.resume()
    }
    
    // Recherche plus spécifique pour les sentiers de grande randonnée
    func fetchNamedHikingTrails(
        latitude: Double,
        longitude: Double,
        radiusKm: Int = 25,
        completion: @escaping (Result<[OverpassElement], Error>) -> Void
    ) {
        
        let radiusMeters = radiusKm * 1000
        
        // Requête plus spécifique pour les GR et sentiers nommés
        let query = """
        [out:json][timeout:30];
        (
          relation["route"="hiking"]["name"~"."](around:\(radiusMeters),\(latitude),\(longitude));
          relation["route"="foot"]["name"~"."](around:\(radiusMeters),\(latitude),\(longitude));
          way["highway"~"^(path|footway|track)$"]["name"~"."](around:\(radiusMeters),\(latitude),\(longitude));
        );
        out geom;
        """
        
        guard let url = URL(string: overpassURL) else {
            completion(.failure(HikingError.invalidURL))
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = query.data(using: .utf8)
        request.addValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                if let error = error {
                    completion(.failure(error))
                    return
                }
                
                guard let data = data else {
                    completion(.failure(HikingError.noData))
                    return
                }
                
                do {
                    let overpassResponse = try JSONDecoder().decode(OverpassResponse.self, from: data)
                    
                    let namedTrails = overpassResponse.elements
                        .filter { element in
                            guard let geometry = element.geometry,
                                  geometry.count > 1,
                                  let distance = element.trailDistanceInMeters(),
                                  distance >= 2000 else {
                                return false
                            }

                            let surface = element.surface.lowercased()
                            if surface.contains("asphalt") || surface.contains("concrete") {
                                return false
                            }

                            return true
                        }
                        .sorted { trail1, trail2 in
                            let userLoc = CLLocation(latitude: latitude, longitude: longitude)
                            let dist1 = trail1.distanceFromUser(userLocation: userLoc) ?? Double.greatestFiniteMagnitude
                            let dist2 = trail2.distanceFromUser(userLocation: userLoc) ?? Double.greatestFiniteMagnitude
                            return dist1 < dist2
                        }
                        .prefix(5)
                    
                    completion(.success(Array(namedTrails)))
                } catch {
                    print("Erreur décodage sentiers nommés: \(error)")
                    completion(.failure(error))
                }
            }
        }.resume()
    }
}

// MARK: - Erreurs personnalisées
enum HikingError: Error, LocalizedError {
    case invalidURL
    case noData
    case decodingError
    case networkError
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "URL invalide"
        case .noData:
            return "Aucune donnée reçue"
        case .decodingError:
            return "Erreur de décodage des données"
        case .networkError:
            return "Erreur de connexion"
        }
    }
}
