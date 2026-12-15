//
//  PushKitService.swift
//  NovaidAssist
//

import PushKit
import CallKit
import UIKit
import Foundation

class PushKitService: NSObject, ObservableObject {

    static let shared = PushKitService()

    private let registry = PKPushRegistry(queue: .main)
    private var callProvider: CXProvider
    private let callController = CXCallController()

    @Published var incomingSessionId: String?
    @Published var incomingCallerLat: Double?
    @Published var incomingCallerLng: Double?
    @Published var incomingEmergencyType: String?
    @Published var incomingSeverity: String?
    @Published var hasIncomingCall = false

    private var activeCallUUID: UUID?

    override init() {
        let config = CXProviderConfiguration()
        config.supportsVideo = true
        config.supportedHandleTypes = [.generic]
        config.maximumCallsPerCallGroup = 1
        config.maximumCallGroups = 1
        callProvider = CXProvider(configuration: config)
        super.init()
        callProvider.setDelegate(self, queue: .main)
    }

    func register() {
        registry.delegate = self
        registry.desiredPushTypes = [.voIP]
    }

    func reportCallAnswered() {
        guard let uuid = activeCallUUID else { return }
        let action = CXAnswerCallAction(call: uuid)
        callController.request(CXTransaction(action: action)) { error in
            if let error = error { print("❌ CXAnswerCallAction failed: \(error)") }
        }
    }

    func reportCallEnded() {
        guard let uuid = activeCallUUID else { return }
        let action = CXEndCallAction(call: uuid)
        callController.request(CXTransaction(action: action)) { _ in }
        callProvider.reportCall(with: uuid, endedAt: Date(), reason: .remoteEnded)
        activeCallUUID = nil
        DispatchQueue.main.async {
            self.hasIncomingCall = false
            self.incomingSessionId = nil
        }
    }
}

// MARK: - PKPushRegistryDelegate
extension PushKitService: PKPushRegistryDelegate {

    func pushRegistry(_ registry: PKPushRegistry,
                      didUpdate pushCredentials: PKPushCredentials,
                      for type: PKPushType) {
        guard type == .voIP else { return }
        let token = pushCredentials.token.map { String(format: "%02x", $0) }.joined()
        UserDefaults.standard.set(token, forKey: "apns_voip_token")
        Task {
            let lat = LocationManager.shared.lastLocation?.coordinate.latitude ?? 25.2854
            let lng = LocationManager.shared.lastLocation?.coordinate.longitude ?? 51.5310
            await NovaidService.shared.goOnline(lat: lat, lng: lng)
        }
    }

    func pushRegistry(_ registry: PKPushRegistry,
                      didReceiveIncomingPushWith payload: PKPushPayload,
                      for type: PKPushType,
                      completion: @escaping () -> Void) {
        guard type == .voIP else { completion(); return }
        guard let novaid = payload.dictionaryPayload["novaid"] as? [String: Any],
              let sessionId = novaid["sessionId"] as? String else {
            reportDummyCall(); completion(); return
        }
        let callerLat = novaid["callerLat"] as? Double
        let callerLng = novaid["callerLng"] as? Double
        let emergencyType = novaid["emergencyType"] as? String ?? "Emergency"
        let severity = novaid["severity"] as? String ?? "unknown"
        let callUUID = UUID()
        activeCallUUID = callUUID
        let update = CXCallUpdate()
        update.remoteHandle = CXHandle(type: .generic, value: "Novaid Emergency")
        update.localizedCallerName = "\(emergencyType.capitalized) — \(severity.capitalized)"
        update.hasVideo = true
        update.supportsGrouping = false
        update.supportsUngrouping = false
        update.supportsHolding = false
        update.supportsDTMF = false
        callProvider.reportNewIncomingCall(with: callUUID, update: update) { [weak self] error in
            if let error = error {
                print("❌ CallKit error: \(error)")
            } else {
                DispatchQueue.main.async {
                    self?.incomingSessionId = sessionId
                    self?.incomingCallerLat = callerLat
                    self?.incomingCallerLng = callerLng
                    self?.incomingEmergencyType = emergencyType
                    self?.incomingSeverity = severity
                    self?.hasIncomingCall = true
                }
            }
            completion()
        }
    }

    private func reportDummyCall() {
        let uuid = UUID()
        let update = CXCallUpdate()
        update.remoteHandle = CXHandle(type: .generic, value: "Unknown")
        callProvider.reportNewIncomingCall(with: uuid, update: update) { _ in
            self.callProvider.reportCall(with: uuid, endedAt: Date(), reason: .failed)
        }
    }
}

// MARK: - CXProviderDelegate
extension PushKitService: CXProviderDelegate {
    func providerDidReset(_ provider: CXProvider) {
        DispatchQueue.main.async {
            self.hasIncomingCall = false
            self.incomingSessionId = nil
        }
    }
    func provider(_ provider: CXProvider, perform action: CXAnswerCallAction) {
        action.fulfill()
        DispatchQueue.main.async { self.hasIncomingCall = true }
    }
    func provider(_ provider: CXProvider, perform action: CXEndCallAction) {
        action.fulfill()
        Task {
            await NovaidService.shared.closeSession()
            await LiveKitService.shared.disconnect()
        }
        DispatchQueue.main.async {
            self.hasIncomingCall = false
            self.incomingSessionId = nil
        }
    }
}
