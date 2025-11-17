import Flutter
import UIKit
import Network
import SystemConfiguration

public class NetworkWatcherPlugin: NSObject, FlutterPlugin {
    private var methodChannel: FlutterMethodChannel?
    private var eventChannel: FlutterEventChannel?
    private var eventStreamHandler: ConnectivityStreamHandler?

    public static func register(with registrar: FlutterPluginRegistrar) {
        let instance = NetworkWatcherPlugin()

        // Setup method channel
        let methodChannel = FlutterMethodChannel(
            name: "network_watcher",
            binaryMessenger: registrar.messenger()
        )
        instance.methodChannel = methodChannel
        registrar.addMethodCallDelegate(instance, channel: methodChannel)

        // Setup event channel
        let eventChannel = FlutterEventChannel(
            name: "network_watcher/connectivity",
            binaryMessenger: registrar.messenger()
        )
        instance.eventChannel = eventChannel
        instance.eventStreamHandler = ConnectivityStreamHandler()
        eventChannel.setStreamHandler(instance.eventStreamHandler)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "getPlatformVersion":
            result("iOS " + UIDevice.current.systemVersion)
        case "check":
            let connectivity = checkConnectivity()
            result(connectivity)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func checkConnectivity() -> [String] {
        var connectivityTypes: [String] = []

        if #available(iOS 12.0, *) {
            // Use NWPathMonitor for iOS 12+
            let monitor = NWPathMonitor()
            let semaphore = DispatchSemaphore(value: 0)

            monitor.pathUpdateHandler = { path in
                connectivityTypes = self.getConnectivityTypes(from: path)
                semaphore.signal()
            }

            let queue = DispatchQueue(label: "NetworkMonitor")
            monitor.start(queue: queue)

            // Wait with timeout
            _ = semaphore.wait(timeout: .now() + 1.0)
            monitor.cancel()
        } else {
            // Fallback for older iOS versions
            connectivityTypes = checkConnectivityLegacy()
        }

        return connectivityTypes.isEmpty ? ["none"] : connectivityTypes
    }

    @available(iOS 12.0, *)
    private func getConnectivityTypes(from path: NWPath) -> [String] {
        var types: [String] = []

        guard path.status == .satisfied else {
            return ["none"]
        }

        if path.usesInterfaceType(.wifi) {
            types.append("wifi")
        }

        if path.usesInterfaceType(.cellular) {
            types.append("mobile")
        }

        if path.usesInterfaceType(.wiredEthernet) {
            types.append("ethernet")
        }

        if #available(iOS 13.0, *) {
            // Check if using VPN - path.isExpensive can be an indicator
            // More reliable VPN detection would require additional checks
            let isVPN = !path.availableInterfaces.contains { interface in
                interface.type == .wifi || interface.type == .cellular || interface.type == .wiredEthernet
            }
            if isVPN && path.status == .satisfied {
                types.append("vpn")
            }
        }

        if types.isEmpty && path.status == .satisfied {
            types.append("other")
        }

        return types.isEmpty ? ["none"] : types
    }

    private func checkConnectivityLegacy() -> [String] {
        var zeroAddress = sockaddr_in()
        zeroAddress.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        zeroAddress.sin_family = sa_family_t(AF_INET)

        guard let defaultRouteReachability = withUnsafePointer(to: &zeroAddress, {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                SCNetworkReachabilityCreateWithAddress(nil, $0)
            }
        }) else {
            return ["none"]
        }

        var flags: SCNetworkReachabilityFlags = []
        if !SCNetworkReachabilityGetFlags(defaultRouteReachability, &flags) {
            return ["none"]
        }

        let isReachable = flags.contains(.reachable)
        let needsConnection = flags.contains(.connectionRequired)
        let canConnectAutomatically = flags.contains(.connectionOnDemand) || flags.contains(.connectionOnTraffic)
        let canConnectWithoutUserInteraction = canConnectAutomatically && !flags.contains(.interventionRequired)
        let isNetworkReachable = isReachable && (!needsConnection || canConnectWithoutUserInteraction)

        if !isNetworkReachable {
            return ["none"]
        }

        if flags.contains(.isWWAN) {
            return ["mobile"]
        } else {
            // Assume WiFi for non-WWAN connections on iOS
            return ["wifi"]
        }
    }
}

@available(iOS 12.0, *)
class ConnectivityStreamHandler: NSObject, FlutterStreamHandler {
    private var eventSink: FlutterEventSink?
    private var pathMonitor: NWPathMonitor?
    private var monitorQueue: DispatchQueue?

    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events

        if #available(iOS 12.0, *) {
            startMonitoring()
        } else {
            // For iOS < 12, send current status and setup reachability notifications
            events(checkConnectivityLegacy())
        }

        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        stopMonitoring()
        self.eventSink = nil
        return nil
    }

    @available(iOS 12.0, *)
    private func startMonitoring() {
        monitorQueue = DispatchQueue(label: "NetworkMonitor")
        pathMonitor = NWPathMonitor()

        pathMonitor?.pathUpdateHandler = { [weak self] path in
            guard let self = self, let eventSink = self.eventSink else { return }

            let connectivityTypes = self.getConnectivityTypes(from: path)

            DispatchQueue.main.async {
                eventSink(connectivityTypes)
            }
        }

        pathMonitor?.start(queue: monitorQueue!)
    }

    private func stopMonitoring() {
        pathMonitor?.cancel()
        pathMonitor = nil
        monitorQueue = nil
    }

    @available(iOS 12.0, *)
    private func getConnectivityTypes(from path: NWPath) -> [String] {
        var types: [String] = []

        guard path.status == .satisfied else {
            return ["none"]
        }

        if path.usesInterfaceType(.wifi) {
            types.append("wifi")
        }

        if path.usesInterfaceType(.cellular) {
            types.append("mobile")
        }

        if path.usesInterfaceType(.wiredEthernet) {
            types.append("ethernet")
        }

        if #available(iOS 13.0, *) {
            // Check for VPN or other interface types
            let isVPN = !path.availableInterfaces.contains { interface in
                interface.type == .wifi || interface.type == .cellular || interface.type == .wiredEthernet
            }
            if isVPN && path.status == .satisfied {
                types.append("vpn")
            }
        }

        if types.isEmpty && path.status == .satisfied {
            types.append("other")
        }

        return types.isEmpty ? ["none"] : types
    }

    private func checkConnectivityLegacy() -> [String] {
        var zeroAddress = sockaddr_in()
        zeroAddress.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        zeroAddress.sin_family = sa_family_t(AF_INET)

        guard let defaultRouteReachability = withUnsafePointer(to: &zeroAddress, {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                SCNetworkReachabilityCreateWithAddress(nil, $0)
            }
        }) else {
            return ["none"]
        }

        var flags: SCNetworkReachabilityFlags = []
        if !SCNetworkReachabilityGetFlags(defaultRouteReachability, &flags) {
            return ["none"]
        }

        let isReachable = flags.contains(.reachable)
        let needsConnection = flags.contains(.connectionRequired)
        let canConnectAutomatically = flags.contains(.connectionOnDemand) || flags.contains(.connectionOnTraffic)
        let canConnectWithoutUserInteraction = canConnectAutomatically && !flags.contains(.interventionRequired)
        let isNetworkReachable = isReachable && (!needsConnection || canConnectWithoutUserInteraction)

        if !isNetworkReachable {
            return ["none"]
        }

        if flags.contains(.isWWAN) {
            return ["mobile"]
        } else {
            return ["wifi"]
        }
    }
}
