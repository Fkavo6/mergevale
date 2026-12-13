import Foundation

/// The phone's time since it last started and an id for that start (phase 4 spec section 5.1), behind a protocol so tests
/// use a fake. Changing the phone's clock moves neither.
protocol BootClock {
    /// Seconds since the phone started, still counting while it sleeps.
    func uptime() -> TimeInterval
    /// An id that is new each time the phone restarts, nil when it cannot be read.
    func restartID() -> String?
}

/// The real phone. `CLOCK_MONOTONIC_RAW` keeps counting while the phone sleeps (`ProcessInfo.systemUptime` stops), and
/// `kern.bootsessionuuid` is new at each start. The privacy manifest declares this as system boot time, reason 35F9.1.
struct SystemBootClock: BootClock {
    func uptime() -> TimeInterval {
        TimeInterval(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)) / 1_000_000_000
    }

    func restartID() -> String? {
        var size = 0
        guard sysctlbyname("kern.bootsessionuuid", nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname("kern.bootsessionuuid", &buffer, &size, nil, 0) == 0 else { return nil }
        let bytes = buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
        let id = String(decoding: bytes, as: UTF8.self)
        return id.isEmpty ? nil : id
    }
}
