//
//  CompassView.swift
//  Land Explorer
//
//  Created by Tom Marchandise1 on 19/07/2025.
//

import SwiftUI
import CoreLocation
import CoreMotion

struct CompassView: View {
    @StateObject private var compassVM = CompassViewModel()

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            ZStack {
                Circle()
                    .stroke(Color.gray, lineWidth: 2)
                    .frame(width: 200, height: 200)

                Image(systemName: "arrow.up.circle.fill")
                    .resizable()
                    .foregroundColor(.blue)
                    .frame(width: 50, height: 50)
                    .rotationEffect(Angle(degrees: compassVM.heading)) // direction du nord

                // Ajoute un autre indicateur d'orientation si tu veux
            }

            Text("Nord à \(abs(Int(compassVM.heading)))°")
                .font(.title2)

            Divider()

            VStack {
                Text("Yaw (Orientation) : \(compassVM.yaw * 180 / .pi, specifier: "%.1f")°")
                Text("Pitch (Inclinaison avant/arrière) : \(compassVM.pitch * 180 / .pi, specifier: "%.1f")°")
                Text("Roll (Basculement gauche/droite) : \(compassVM.roll * 180 / .pi, specifier: "%.1f")°")
            }
            .font(.footnote)
            .foregroundColor(.gray)

            Spacer()
        }
        .onAppear {
            compassVM.start()
        }
        .onDisappear {
            compassVM.stop()
        }
        .padding()
    }
}

#Preview {
    CompassView()
}
