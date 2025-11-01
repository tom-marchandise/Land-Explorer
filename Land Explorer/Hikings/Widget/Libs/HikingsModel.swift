//
//  HikingsModel.swift
//  Land Explorer
//
//  Created by Tom Marchandise1 on 19/07/2025.
//

import Foundation
import CoreLocation

// MARK: - Réponse Overpass API
struct OverpassResponse: Codable {
    let version: Double
    let generator: String
    let elements: [OverpassElement]
}

// MARK: - Élément de chemin/randonnée
struct OverpassElement: Codable, Identifiable {
    let type: String
    let id: Int
    let nodes: [Int]?
    let geometry: [GeometryNode]?
    let tags: Tags?
    
    // Propriétés calculées pour l'interface
    var name: String {
        return tags?.name ?? "Sentier sans nom"
    }
    
    var difficulty: HikingDifficulty {
        guard let difficultyTag = tags?.sac_scale else {
            return .unknown
        }
        return HikingDifficulty.fromSacScale(difficultyTag)
    }
    
    var surface: String {
        return tags?.surface ?? "Non spécifié"
    }
    
    var estimatedLength: Double? {
        guard let geometry = geometry, geometry.count > 1 else { return nil }
        
        var totalDistance: Double = 0
        for i in 0..<(geometry.count - 1) {
            let start = CLLocation(latitude: geometry[i].lat, longitude: geometry[i].lon)
            let end = CLLocation(latitude: geometry[i + 1].lat, longitude: geometry[i + 1].lon)
            totalDistance += start.distance(from: end)
        }
        return totalDistance / 1000.0 // En km
    }
    
    var center: CLLocationCoordinate2D? {
        guard let geometry = geometry, !geometry.isEmpty else { return nil }
        
        let totalLat = geometry.reduce(0) { $0 + $1.lat }
        let totalLon = geometry.reduce(0) { $0 + $1.lon }
        
        return CLLocationCoordinate2D(
            latitude: totalLat / Double(geometry.count),
            longitude: totalLon / Double(geometry.count)
        )
    }
    
    func trailDistanceInMeters() -> Double? {
        guard let geometry = self.geometry else { return nil }
        guard geometry.count > 1 else { return 0 }

        var totalDistance: CLLocationDistance = 0

        for i in 1..<geometry.count {
            let start = CLLocation(latitude: geometry[i-1].lat, longitude: geometry[i-1].lon)
            let end = CLLocation(latitude: geometry[i].lat, longitude: geometry[i].lon)
            totalDistance += start.distance(from: end)
        }

        return totalDistance
    }
}

// MARK: - Tags du chemin
struct Tags: Codable {
    let name: String?
    let highway: String?
    let route: String?
    let sac_scale: String? // Échelle de difficulté SAC (1-6)
    let surface: String?
    let trail_visibility: String?
    let description: String?
    let network: String?
    let osmc_symbol: String?
    
    enum CodingKeys: String, CodingKey {
        case name, highway, route, surface, description, network
        case sac_scale = "sac_scale"
        case trail_visibility = "trail_visibility"
        case osmc_symbol = "osmc:symbol"
    }
}

// MARK: - Géométrie des points
struct GeometryNode: Codable {
    let lat: Double
    let lon: Double
}

// MARK: - Énumération des difficultés
enum HikingDifficulty: String, CaseIterable {
    case easy = "Facile"
    case moderate = "Modéré"
    case difficult = "Difficile"
    case expert = "Expert"
    case extreme = "Extrême"
    case unknown = "Non spécifié"
    
    static func fromSacScale(_ scale: String) -> HikingDifficulty {
        switch scale {
        case "hiking", "T1": return .easy
        case "mountain_hiking", "T2": return .moderate
        case "demanding_mountain_hiking", "T3": return .difficult
        case "alpine_hiking", "T4": return .expert
        case "demanding_alpine_hiking", "T5", "T6": return .extreme
        default: return .unknown
        }
    }
    
    var color: String {
        switch self {
        case .easy: return "🟢"
        case .moderate: return "🔵"
        case .difficult: return "🟠"
        case .expert: return "🔴"
        case .extreme: return "⚫️"
        case .unknown: return "⚪️"
        }
    }
}

// MARK: - Extensions utiles
extension OverpassElement {
    var formattedLength: String {
        guard let length = estimatedLength else {
            return "Distance inconnue"
        }
        return String(format: "%.1f km", length)
    }
    
    func distanceFromUser(userLocation: CLLocation) -> Double? {
        guard let center = center else { return nil }
        let trailLocation = CLLocation(latitude: center.latitude, longitude: center.longitude)
        return userLocation.distance(from: trailLocation) / 1000.0 // En km
    }
}
