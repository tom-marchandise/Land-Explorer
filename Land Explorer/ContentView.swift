//
//  ContentView.swift
//  Land Explorer
//
//  Created by Tom Marchandise1 on 17/07/2025.
//

import SwiftUI

struct ContentView: View {
    
    var body: some View {
        VStack {
            ZStack{
                Text("Land Explorer").font(Font.system(size: 36, weight: .bold))
            }
            .padding([.bottom, .top], 20)
            TabView {
                HomeView().tabItem {
                    Label("Accueil", systemImage: "house")
                }
                
                CompassView().tabItem {
                            Label("Boussole", systemImage: "location.north.line.fill")
                        }
            }
        }
            }
}

#Preview {
    ContentView()
}
