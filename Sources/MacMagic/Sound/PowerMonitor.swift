import Foundation
import IOKit.ps

/// Monitors power adapter state and battery level via IOKit push notifications.
class PowerMonitor {
    var onChargerConnected: (() -> Void)?
    var onChargerDisconnected: (() -> Void)?
    var onBatteryLow20: (() -> Void)?
    var onBatteryLow10: (() -> Void)?
    var onBatteryFull: (() -> Void)?

    private var runLoopSource: CFRunLoopSource?
    private var lastACPower: Bool = false
    private var sentLow20 = false
    private var sentLow10 = false
    private var sentFull = false

    func start() {
        let (ac, level) = powerState()
        lastACPower = ac
        updateBatteryThresholds(isAC: ac, level: level, initial: true)

        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        guard let src = IOPSNotificationCreateRunLoopSource(
            { ctx in
                guard let ctx else { return }
                Unmanaged<PowerMonitor>.fromOpaque(ctx).takeUnretainedValue().powerSourceChanged()
            },
            selfPtr
        ) else { return }

        runLoopSource = src.takeRetainedValue()
        CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource!, .defaultMode)
    }

    private func powerSourceChanged() {
        let (isAC, level) = powerState()

        if isAC != lastACPower {
            lastACPower = isAC
            if isAC {
                onChargerConnected?()
            } else {
                onChargerDisconnected?()
            }
        }

        updateBatteryThresholds(isAC: isAC, level: level, initial: false)
    }

    private func updateBatteryThresholds(isAC: Bool, level: Int, initial: Bool) {
        if isAC {
            // Reset low-battery flags when charging resumes
            if level >= 20 { sentLow20 = false }
            if level >= 10 { sentLow10 = false }

            if level == 100 && !sentFull {
                sentFull = true
                if !initial { onBatteryFull?() }
            } else if level < 100 {
                sentFull = false
            }
        } else {
            sentFull = false

            if level < 10 && !sentLow10 {
                sentLow10 = true
                sentLow20 = true // 10% implies 20% was also passed
                if !initial { onBatteryLow10?() }
            } else if level < 20 && !sentLow20 {
                sentLow20 = true
                if !initial { onBatteryLow20?() }
            }
        }
    }

    // Returns (isOnAC, batteryPercent)
    private func powerState() -> (Bool, Int) {
        let snapshot = IOPSCopyPowerSourcesInfo().takeRetainedValue()
        let sourcesList = IOPSCopyPowerSourcesList(snapshot).takeRetainedValue() as NSArray

        var isAC = false
        var level = 100

        for source in sourcesList {
            guard let info = IOPSGetPowerSourceDescription(snapshot, source as AnyObject)?
                    .takeUnretainedValue() as? [String: Any] else { continue }

            if let state = info[kIOPSPowerSourceStateKey] as? String {
                isAC = (state == kIOPSACPowerValue)
            }
            if let cur = info[kIOPSCurrentCapacityKey] as? Int,
               let max = info[kIOPSMaxCapacityKey] as? Int, max > 0 {
                level = Int(Double(cur) / Double(max) * 100)
            }
        }
        return (isAC, level)
    }

    deinit {
        if let src = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), src, .defaultMode)
        }
    }
}
