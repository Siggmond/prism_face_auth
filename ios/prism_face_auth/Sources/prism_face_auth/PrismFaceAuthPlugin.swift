import Flutter
import LocalAuthentication
import UIKit

public final class PrismFaceAuthPlugin: NSObject, FlutterPlugin {
  private var pending: (id: Int, context: LAContext, reply: FlutterResult)?

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "dev.siggmond/prism_face_id", binaryMessenger: registrar.messenger())
    let plugin = PrismFaceAuthPlugin()
    registrar.addMethodCallDelegate(plugin, channel: channel)
    registrar.addApplicationDelegate(plugin)
  }

  private static var isIPhone: Bool {
    #if targetEnvironment(macCatalyst)
    return false
    #elseif targetEnvironment(simulator)
    return ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"]?.hasPrefix("iPhone") == true
    #else
    if #available(iOS 14.0, *), ProcessInfo.processInfo.isiOSAppOnMac { return false }
    // iPhone compatibility mode on iPad can report a phone interface idiom.
    var system = utsname()
    guard uname(&system) == 0 else { return false }
    let model = withUnsafeBytes(of: &system.machine) {
      String(decoding: $0.prefix(while: { $0 != 0 }), as: UTF8.self)
    }
    return model.hasPrefix("iPhone")
    #endif
  }

  private static func failure(_ error: Error?) -> String {
    guard let error = error as? LAError else { return "unavailable" }
    switch error.code {
    case .biometryNotEnrolled: return "notEnrolled"
    case .biometryLockout: return "lockedOut"
    case .userCancel, .appCancel, .systemCancel, .userFallback: return "cancelled"
    case .authenticationFailed: return "rejected"
    default: return "unavailable"
    }
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let args = call.arguments as? [String: Any], let id = args["id"] as? Int else {
      result("unavailable")
      return
    }
    if call.method == "cancel" {
      if pending?.id == id { cancel() }
      result(nil)
      return
    }
    guard call.method == "verify" else { result(FlutterMethodNotImplemented); return }
    guard pending == nil else { result("busy"); return }
    guard Self.isIPhone else { result("unsupported"); return }
    guard let description = Bundle.main.object(forInfoDictionaryKey: "NSFaceIDUsageDescription") as? String,
      !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
      let reason = args["reason"] as? String,
      !reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    else { result("configuration"); return }

    let context = LAContext()
    context.localizedFallbackTitle = ""
    let policy = LAPolicy.deviceOwnerAuthenticationWithBiometrics
    var error: NSError?
    let available = context.canEvaluatePolicy(policy, error: &error)
    guard context.biometryType == .faceID else {
      result(context.biometryType == .touchID ? "unsupported" : Self.failure(error))
      return
    }
    guard available else { result(Self.failure(error)); return }
    pending = (id, context, result)
    context.evaluatePolicy(policy, localizedReason: reason) { [weak self] success, error in
      DispatchQueue.main.async {
        guard let self = self, let request = self.pending, request.context === context else { return }
        self.pending = nil
        let verified = success && error == nil && context.biometryType == .faceID
        context.invalidate()
        request.reply(verified ? "verified" : Self.failure(error))
      }
    }
  }

  private func cancel() {
    guard let request = pending else { return }
    pending = nil
    request.context.invalidate()
    request.reply("cancelled")
  }

  public func applicationDidEnterBackground(_ application: UIApplication) { cancel() }
  public func detachFromEngine(for registrar: FlutterPluginRegistrar) { cancel() }
}
