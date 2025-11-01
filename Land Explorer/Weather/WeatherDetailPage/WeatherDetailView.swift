//
//  WeatherDetailView.swift
//  Land Explorer
//
//  Created by Tom Marchandise1 on 20/07/2025.
//

import SwiftUI
import CoreLocation

struct WeatherDetailView: View {
    let coordinate: CLLocationCoordinate2D?
    @State private var groupedForecasts: [String: [ForecastEntry]] = [:]
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Prévisions sur 5 jours")
                    .font(.title2)
                    .fontWeight(.bold)
                    .padding(.top)
                    .padding(.horizontal)
                
                ForEach(groupedForecasts.keys.sorted(), id: \.self) { dateKey in
                    if let dayEntries = groupedForecasts[dateKey] {
                        let minMax = minMaxTemp(for: dayEntries)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(dateKey)
                                    .font(.headline)
                                Spacer()
                                Text("Min \(minMax.min)°  Max \(minMax.max)°")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.horizontal)
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 16) {
                                    ForEach(groupedForecasts[dateKey] ?? []) { forecast in
                                        ForecastCardView(
                                            forecast: forecast,
                                            hourFormatter: hourFormatter
                                        )
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                    }
                }
            }
            .padding(.bottom)
        }
        .onAppear {
            guard let coords = coordinate else { return }
            WeatherService().fetchForecast(for: coords) { entries in
                self.groupedForecasts = Dictionary(grouping: entries) { entry in
                    let date = Date(timeIntervalSince1970: entry.dt)
                    return dayFormatter.string(from: date)
                }
            }
        }
    }
    
    // Affiche "Lundi 22 Juillet"
    private var dayFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE d MMMM"
        formatter.locale = Locale(identifier: "fr_FR")
        return formatter
    }
    
    // Affiche "15h" dans la card
    private var hourFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH'h'"
        formatter.locale = Locale(identifier: "fr_FR")
        return formatter
    }
    
    private func minMaxTemp(for entries: [ForecastEntry]) -> (min: Int, max: Int) {
        let temps = entries.map { $0.main.temp }
        return (Int(temps.min() ?? 0), Int(temps.max() ?? 0))
    }
    
}

struct ForecastCardView: View {
    let forecast: ForecastEntry
    let hourFormatter: DateFormatter

    var body: some View {
        VStack(spacing: 8) {
            Spacer(minLength: 0)
            
            Text(hourFormatter.string(from: Date(timeIntervalSince1970: forecast.dt)))
                .font(.caption2)
                .foregroundColor(.secondary)
            
            Image(systemName: iconName(for: forecast.weather.first?.main ?? ""))
                .font(.system(size: 28))
                .foregroundColor(iconColor(for: forecast.weather.first?.main ?? ""))
            
            Text("\(Int(forecast.main.temp))°C")
                .font(.title3)
                .fontWeight(.semibold)
            
            Text(forecast.weather.first?.description.capitalized ?? "")
                .font(.caption2)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            
            Spacer(minLength: 0)
        }
        .frame(width: 100, height: 140)
        .padding()
        .background(RoundedRectangle(cornerRadius: 20).fill(iconColor(for: forecast.weather.first?.main ?? "").opacity(0.1)))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(iconColor(for: forecast.weather.first?.main ?? "").opacity(0.3), lineWidth: 1))
    }

    private func iconName(for main: String) -> String {
        switch main {
        case "Clear": return "sun.max.fill"
        case "Clouds": return "cloud.fill"
        case "Rain": return "cloud.rain.fill"
        case "Snow": return "snow"
        default: return "cloud.fill"
        }
    }

    private func iconColor(for main: String) -> Color {
        switch main {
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
