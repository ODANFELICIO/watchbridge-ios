import Foundation
import HealthKit

/// Ponte com o Apple Saúde: grava batimentos lidos do relógio (serviço BLE padrão)
/// somente com a sua permissão.
final class HealthBridge: ObservableObject {
    @Published var authorized = false
    @Published var saveHeartRate = true
    @Published var samples: [HeartSample] = []

    private let store = HKHealthStore()
    private let heartType = HKQuantityType.quantityType(forIdentifier: .heartRate)!

    func requestAuthorization() {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        store.requestAuthorization(toShare: [heartType], read: [heartType]) { [weak self] ok, _ in
            DispatchQueue.main.async { self?.authorized = ok }
        }
    }

    func record(bpm: Int) {
        let sample = HeartSample(bpm: bpm, date: Date())
        DispatchQueue.main.async { self.samples.insert(sample, at: 0); self.samples = Array(self.samples.prefix(50)) }
        guard authorized, saveHeartRate, bpm > 0 else { return }
        let quantity = HKQuantity(unit: .count().unitDivided(by: .minute()), doubleValue: Double(bpm))
        let hkSample = HKQuantitySample(type: heartType, quantity: quantity, start: sample.date, end: sample.date)
        store.save(hkSample) { _, _ in }
    }
}
