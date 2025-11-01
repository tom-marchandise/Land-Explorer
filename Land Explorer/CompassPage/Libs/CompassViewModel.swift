//
//  CompassViewModel.swift
//  Land Explorer
//
//  Created by Tom Marchandise1 on 19/07/2025.
//

import Foundation
import CoreLocation
import CoreMotion

class CompassViewModel: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var heading: Double = 0.0
    @Published var pitch: Double = 0.0
    @Published var roll: Double = 0.0
    @Published var yaw: Double = 0.0

    private var locationManager = CLLocationManager()
    private var motionManager = CMMotionManager()

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.requestWhenInUseAuthorization()

        // 👉 Configuration complète ici
        locationManager.headingOrientation = .portrait // selon orientation de ton app
        locationManager.headingFilter = kCLHeadingFilterNone
        locationManager.startUpdatingLocation() // nécessaire pour activer le nord géographique
        locationManager.startUpdatingHeading()
    }

    func start() {
        // 👉 Gyroscope / Attitude
        if motionManager.isDeviceMotionAvailable {
            motionManager.deviceMotionUpdateInterval = 0.1
            motionManager.startDeviceMotionUpdates(to: .main) { [weak self] (motion, error) in
                guard let self = self, let motion = motion else { return }
                self.pitch = motion.attitude.pitch
                self.roll = motion.attitude.roll
                self.yaw = motion.attitude.yaw
            }
        }
    }

    func stop() {
        motionManager.stopDeviceMotionUpdates()
    }

    // 👉 Nord géographique vs nord magnétique
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let headingValue = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        heading = -headingValue
    }

    func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool {
        return true
    }
}


