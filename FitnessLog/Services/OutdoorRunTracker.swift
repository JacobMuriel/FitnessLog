import Foundation
import CoreLocation
import AVFoundation

enum OutdoorRunState {
    case idle
    case running
    case paused
}

@MainActor
final class OutdoorRunTracker: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var state: OutdoorRunState = .idle
    @Published private(set) var elapsedSeconds: Int = 0
    @Published private(set) var distanceMeters: Double = 0
    @Published private(set) var authorizationStatus: CLAuthorizationStatus

    private let locationManager = CLLocationManager()
    private var timer: Timer?
    private var runStartDate: Date?
    private var pausedAccumulatedSeconds: Int = 0
    private var lastLocation: CLLocation?

    // MARK: – Mile marker announcements
    private let speechSynthesizer = AVSpeechSynthesizer()
    private var lastAnnouncedMilestone: Int = 0

    override init() {
        authorizationStatus = locationManager.authorizationStatus
        super.init()
        locationManager.delegate = self
        locationManager.activityType = .fitness
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = 5
        locationManager.pausesLocationUpdatesAutomatically = false
    }

    func requestPermission() {
        if authorizationStatus == .notDetermined {
            locationManager.requestWhenInUseAuthorization()
        }
    }

    func start() {
        // IMPORTANT: Background speech announcements depend on UIBackgroundModes in Info.plist
        // containing both "location" and "audio". Without those entries the CLLocationManager
        // delegate stops firing with the screen off and AVSpeechSynthesizer is silenced.
        // Do not remove those plist entries.
        reset()
        requestPermission()
        guard canUseLocation else { return }

        // Allow speech announcements to play over and duck background audio.
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers, .duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)

        state = .running
        runStartDate = Date()
        pausedAccumulatedSeconds = 0
        startTimer()
        configureBackgroundLocationIfSupported()
        locationManager.startUpdatingLocation()
    }

    func pause() {
        guard state == .running else { return }
        pausedAccumulatedSeconds += Int(Date().timeIntervalSince(runStartDate ?? Date()))
        runStartDate = nil
        state = .paused
        stopTimer()
        locationManager.stopUpdatingLocation()
        lastLocation = nil
    }

    func resume() {
        guard state == .paused else { return }
        guard canUseLocation else { return }

        state = .running
        runStartDate = Date()
        startTimer()
        locationManager.startUpdatingLocation()
    }

    func stop() -> (durationSeconds: Int, distanceMiles: Double) {
        if state == .running {
            pausedAccumulatedSeconds += Int(Date().timeIntervalSince(runStartDate ?? Date()))
            runStartDate = nil
            updateElapsedTime()
        }
        stopTimer()
        locationManager.stopUpdatingLocation()
        locationManager.allowsBackgroundLocationUpdates = false
        state = .idle

        let duration = elapsedSeconds
        let miles = distanceMeters / 1609.344
        return (duration, miles)
    }

    func reset() {
        stopTimer()
        state = .idle
        elapsedSeconds = 0
        distanceMeters = 0
        pausedAccumulatedSeconds = 0
        runStartDate = nil
        lastLocation = nil
        lastAnnouncedMilestone = 0
        locationManager.stopUpdatingLocation()
        locationManager.allowsBackgroundLocationUpdates = false
    }

    // MARK: – Private helpers

    private var canUseLocation: Bool {
        authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways
    }

    private func startTimer() {
        stopTimer()
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateElapsedTime()
            }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func updateElapsedTime() {
        elapsedSeconds = pausedAccumulatedSeconds + (runStartDate.map { Int(Date().timeIntervalSince($0)) } ?? 0)
    }

    private func configureBackgroundLocationIfSupported() {
        let modes = Bundle.main.object(forInfoDictionaryKey: "UIBackgroundModes") as? [String]
        let supportsBackgroundLocation = modes?.contains("location") == true
        locationManager.allowsBackgroundLocationUpdates = supportsBackgroundLocation
        if #available(iOS 11.0, *) {
            locationManager.showsBackgroundLocationIndicator = supportsBackgroundLocation
        }
    }

    func refreshElapsedTime() {
        if state == .running {
            updateElapsedTime()
        }
    }

    // MARK: – Mile marker announcements

    private func announceIfNeeded() {
        // Each milestone unit = 804.67 m = 0.5 miles.
        let milestone = Int(distanceMeters / 804.67)
        guard milestone > lastAnnouncedMilestone else { return }
        lastAnnouncedMilestone = milestone

        let text = announcementText(forMilestone: milestone)
        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = 0.5
        speechSynthesizer.speak(utterance)
    }

    private func announcementText(forMilestone milestone: Int) -> String {
        // Odd milestones are half-mile markers, even are whole miles.
        if milestone == 1 { return "half a mile" }
        if milestone % 2 == 0 {
            let miles = milestone / 2
            return miles == 1 ? "1 mile" : "\(miles) miles"
        } else {
            let whole = milestone / 2
            return "\(whole).5 miles"
        }
    }

    // MARK: – CLLocationManagerDelegate

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            self.authorizationStatus = manager.authorizationStatus
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        Task { @MainActor in
            guard self.state == .running else { return }

            for location in locations {
                guard location.horizontalAccuracy >= 0, location.horizontalAccuracy <= 25 else { continue }
                guard location.timestamp.timeIntervalSinceNow > -120 else { continue }

                if let last = self.lastLocation {
                    let delta = location.distance(from: last)
                    let dt = location.timestamp.timeIntervalSince(last.timestamp)
                    let speed = dt > 0 ? delta / dt : Double.greatestFiniteMagnitude

                    // Accept realistic movement; reject improbable jumps.
                    if delta > 0, speed <= 8 {
                        self.distanceMeters += delta
                        self.announceIfNeeded()
                    }
                }
                self.lastLocation = location
            }
        }
    }
}
