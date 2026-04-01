import Foundation
import IOKit

/// Monitors external device connect/disconnect.
///
/// Strategy:
///   • IOThunderboltSwitch  — catches actual Thunderbolt 3/4 devices (docks, displays, TB drives)
///   • IOUSBHostDevice      — catches USB-C devices that are NOT Thunderbolt (hubs, storage, etc.)
///                            Apple-internal devices (vendor 0x05ac) are filtered out.
class DeviceMonitor {
    var onDeviceConnected: (() -> Void)?
    var onDeviceDisconnected: (() -> Void)?

    private var notifyPort: IONotificationPortRef?

    // Thunderbolt iterators
    private var tbConnectIter: io_iterator_t = 0
    private var tbTerminateIter: io_iterator_t = 0

    // USB iterators
    private var usbConnectIter: io_iterator_t = 0
    private var usbTerminateIter: io_iterator_t = 0

    /// Registry entry IDs of external USB devices currently connected.
    /// Used to match disconnect events only for external (non-Apple) devices.
    private var trackedUSBIDs = Set<UInt64>()

    func start() {
        guard let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
        notifyPort = port
        CFRunLoopAddSource(CFRunLoopGetMain(),
                           IONotificationPortGetRunLoopSource(port).takeUnretainedValue(),
                           .defaultMode)

        let ctx = Unmanaged.passUnretained(self).toOpaque()

        // ── Thunderbolt ──────────────────────────────────────────────────────
        addNotification(port, ioClass: "IOThunderboltSwitch",
                        type: kIOFirstMatchNotification,
                        callback: DeviceMonitor.tbConnectCB, ctx: ctx, iter: &tbConnectIter)
        tbConnected(tbConnectIter, notify: false)   // drain startup matches silently

        addNotification(port, ioClass: "IOThunderboltSwitch",
                        type: kIOTerminatedNotification,
                        callback: DeviceMonitor.tbTerminateCB, ctx: ctx, iter: &tbTerminateIter)
        drainSimple(tbTerminateIter)

        // ── USB (covers USB-C non-TB devices) ────────────────────────────────
        addNotification(port, ioClass: "IOUSBHostDevice",
                        type: kIOFirstMatchNotification,
                        callback: DeviceMonitor.usbConnectCB, ctx: ctx, iter: &usbConnectIter)
        usbConnected(usbConnectIter, notify: false) // drain + populate trackedUSBIDs

        addNotification(port, ioClass: "IOUSBHostDevice",
                        type: kIOTerminatedNotification,
                        callback: DeviceMonitor.usbTerminateCB, ctx: ctx, iter: &usbTerminateIter)
        drainSimple(usbTerminateIter)
    }

    // MARK: - C-compatible static callbacks (no context captures allowed)

    private static let tbConnectCB: IOServiceMatchingCallback = { ctx, iter in
        guard let ctx else { return }
        Unmanaged<DeviceMonitor>.fromOpaque(ctx).takeUnretainedValue()
            .tbConnected(iter, notify: true)
    }

    private static let tbTerminateCB: IOServiceMatchingCallback = { ctx, iter in
        guard let ctx else { return }
        Unmanaged<DeviceMonitor>.fromOpaque(ctx).takeUnretainedValue()
            .tbDisconnected(iter)
    }

    private static let usbConnectCB: IOServiceMatchingCallback = { ctx, iter in
        guard let ctx else { return }
        Unmanaged<DeviceMonitor>.fromOpaque(ctx).takeUnretainedValue()
            .usbConnected(iter, notify: true)
    }

    private static let usbTerminateCB: IOServiceMatchingCallback = { ctx, iter in
        guard let ctx else { return }
        Unmanaged<DeviceMonitor>.fromOpaque(ctx).takeUnretainedValue()
            .usbDisconnected(iter)
    }

    // MARK: - Thunderbolt drain

    private func tbConnected(_ iter: io_iterator_t, notify: Bool) {
        var found = false
        var svc = IOIteratorNext(iter)
        while svc != IO_OBJECT_NULL {
            found = true
            IOObjectRelease(svc)
            svc = IOIteratorNext(iter)
        }
        if notify && found { onDeviceConnected?() }
    }

    private func tbDisconnected(_ iter: io_iterator_t) {
        var found = false
        var svc = IOIteratorNext(iter)
        while svc != IO_OBJECT_NULL {
            found = true
            IOObjectRelease(svc)
            svc = IOIteratorNext(iter)
        }
        if found { onDeviceDisconnected?() }
    }

    // MARK: - USB drain

    private func usbConnected(_ iter: io_iterator_t, notify: Bool) {
        var found = false
        var svc = IOIteratorNext(iter)
        while svc != IO_OBJECT_NULL {
            if !isAppleInternal(svc) {
                var entryID: UInt64 = 0
                IORegistryEntryGetRegistryEntryID(svc, &entryID)
                trackedUSBIDs.insert(entryID)
                found = true
            }
            IOObjectRelease(svc)
            svc = IOIteratorNext(iter)
        }
        if notify && found { onDeviceConnected?() }
    }

    private func usbDisconnected(_ iter: io_iterator_t) {
        var found = false
        var svc = IOIteratorNext(iter)
        while svc != IO_OBJECT_NULL {
            var entryID: UInt64 = 0
            IORegistryEntryGetRegistryEntryID(svc, &entryID)
            if trackedUSBIDs.remove(entryID) != nil {
                found = true
            }
            IOObjectRelease(svc)
            svc = IOIteratorNext(iter)
        }
        if found { onDeviceDisconnected?() }
    }

    // MARK: - Helpers

    /// Returns true for Apple-branded internal USB devices (built-in camera, Bluetooth, etc.)
    private func isAppleInternal(_ service: io_object_t) -> Bool {
        guard let ref = IORegistryEntryCreateCFProperty(
                service, "idVendor" as CFString, kCFAllocatorDefault, 0) else {
            return false
        }
        let vendorID = ref.takeRetainedValue() as? Int ?? -1
        return vendorID == 0x05ac   // Apple vendor ID
    }

    private func drainSimple(_ iter: io_iterator_t) {
        var svc = IOIteratorNext(iter)
        while svc != IO_OBJECT_NULL {
            IOObjectRelease(svc)
            svc = IOIteratorNext(iter)
        }
    }

    private func addNotification(_ port: IONotificationPortRef,
                                  ioClass: String,
                                  type: String,
                                  callback: IOServiceMatchingCallback,
                                  ctx: UnsafeMutableRawPointer,
                                  iter: inout io_iterator_t) {
        guard let dict = IOServiceMatching(ioClass) else { return }
        IOServiceAddMatchingNotification(port, type, dict, callback, ctx, &iter)
    }

    deinit {
        for iter in [tbConnectIter, tbTerminateIter, usbConnectIter, usbTerminateIter] {
            if iter != 0 { IOObjectRelease(iter) }
        }
        if let port = notifyPort { IONotificationPortDestroy(port) }
    }
}
