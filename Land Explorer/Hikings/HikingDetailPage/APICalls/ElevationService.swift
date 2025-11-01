//
//  ElevationService.swift
//  Land Explorer
//
//  Created by Tom Marchandise1 on 20/07/2025.
//

import Foundation
import CoreLocation

extension Array {
    func chunked(into size: Int) -> [[Element]] {
        stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}

class ElevationService {
    
    /// Pour un seul point
    func fetchElevation(for coordinate: CLLocationCoordinate2D, completion: @escaping (Result<Double, Error>) -> Void) {
        let urlString = "https://api.open-elevation.com/api/v1/lookup?locations=\(coordinate.latitude),\(coordinate.longitude)"
        
        guard let url = URL(string: urlString) else {
            completion(.failure(NSError(domain: "Bad URL", code: 1)))
            return
        }
        
        URLSession.shared.dataTask(with: url) { data, _, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                completion(.failure(NSError(domain: "No data", code: 2)))
                return
            }
            if let json = String(data: data, encoding: .utf8) {
                print("Raw JSON: \(json)")
            }
            
            do {
                let response = try JSONDecoder().decode(ElevationResponse.self, from: data)
                print(response)
                if let elevation = response.results.first?.elevation {
                    completion(.success(elevation))
                } else {
                    completion(.failure(NSError(domain: "No elevation data", code: 3)))
                }
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }
    
    /// Pour un tableau de points
    func fetchElevations(for coordinates: [CLLocationCoordinate2D], completion: @escaping (Result<[Double], Error>) -> Void) {
        let chunkSize = 50
        let chunks = coordinates.chunked(into: chunkSize)
        
        var allElevations: [Double] = []
        var currentIndex = 0
        var errors: [Error] = []
        
        func fetchNextChunk() {
            guard currentIndex < chunks.count else {
                if let firstError = errors.first {
                    completion(.failure(firstError))
                } else {
                    completion(.success(allElevations))
                }
                return
            }
            
            let chunk = chunks[currentIndex]
            currentIndex += 1
            
            let locationsString = chunk.map { "\($0.latitude),\($0.longitude)" }.joined(separator: "|")
            let urlString = "https://api.open-elevation.com/api/v1/lookup?locations=\(locationsString)"
            
            guard let url = URL(string: urlString) else {
                errors.append(NSError(domain: "Bad URL", code: 1))
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    fetchNextChunk()
                }
                return
            }
            
            URLSession.shared.dataTask(with: url) { data, _, error in
                if let error = error {
                    errors.append(error)
                } else if let data = data {
                    do {
                        let response = try JSONDecoder().decode(ElevationResponse.self, from: data)
                        let elevations = response.results.map { $0.elevation }
                        allElevations.append(contentsOf: elevations)
                    } catch {
                        if let raw = String(data: data, encoding: .utf8) {
                            print("Failed to decode this JSON:\n\(raw)")
                        }
                        errors.append(error)
                    }
                }
                
                // Ajoute un délai avant d'envoyer la prochaine requête
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    fetchNextChunk()
                }
            }.resume()
        }
        
        // Lancement
        fetchNextChunk()
    }
    
}


// MARK: - Models

struct ElevationResponse: Codable {
    let results: [ElevationResult]
}

struct ElevationResult: Codable {
    let elevation: Double
    let latitude: Double
    let longitude: Double
}


