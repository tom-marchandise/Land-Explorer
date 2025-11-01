//
//  WeatherModel.swift
//  Land Explorer
//
//  Created by Tom Marchandise1 on 18/07/2025.
//

import Foundation

struct WeatherData: Codable {
    let main: MainWeather
    let weather: [Weather]
    let name: String
}

struct MainWeather: Codable {
    let temp: Double
    let feels_like: Double
    let humidity: Int
}

struct Weather: Codable {
    let main: String
    let description: String
    let icon: String
}

struct ForecastResponse: Codable {
    let list: [ForecastEntry]
}

struct ForecastEntry: Codable, Identifiable {
    let dt: TimeInterval
    let main: ForecastMain
    let weather: [ForecastWeather]
    
    var id: TimeInterval { dt }
}

struct ForecastMain: Codable {
    let temp: Double
}

struct ForecastWeather: Codable {
    let main: String
    let description: String
    let icon: String
}
