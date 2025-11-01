//
//  HomeView.swift
//  Land Explorer
//
//  Created by Tom Marchandise1 on 18/07/2025.
//

import SwiftUI

struct HomeView: View {
    @StateObject private var locationManager = LocationManager()
    @StateObject private var weatherService = WeatherService()
    @StateObject private var geocodeService = GeocodeService()
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack {
                    
                    NavigationLink(destination: WeatherDetailView(coordinate: locationManager.location?.coordinate)) {
                        WeatherWidget().environmentObject(locationManager)
                    }
                    HikingWidget().environmentObject(locationManager)
                }
                .onAppear {
                    // Initialisation : demander la localisation quand le widget apparaît
                    locationManager.requestLocation()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .padding(.horizontal, 20)
            }
        }
        .navigationTitle("Land Explorer")
        .buttonStyle(.plain)
    }

}

#Preview {
    ContentView()
}
