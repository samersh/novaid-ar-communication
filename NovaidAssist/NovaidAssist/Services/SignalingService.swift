import Foundation

/// SignalingService — DISABLED
/// WebSocket signaling replaced by NovaidService (REST) + LiveKitService (WebRTC).
/// Kept as no-op to avoid breaking CallManager references.
class SignalingService {

    var onConnected: (() -> Void)?
    var onDisconnected: (() -> Void)?
    var onCallRequest: ((String) -> Void)?
    var onCallAccepted: ((String) -> Void)?
    var onCallRejected: (() -> Void)?
    var onCallEnded: (() -> Void)?
    var onAnnotation: ((Annotation) -> Void)?
    var onVideoFreeze: (() -> Void)?
    var onVideoResume: (([Annotation]) -> Void)?
    var onNoProfessionalAvailable: (() -> Void)?
    var onOffer: ((String) -> Void)?
    var onAnswer: ((String) -> Void)?
    var onIceCandidate: ((String) -> Void)?

    private let userId: String

    init(userId: String, serverURL: String = "") {
        self.userId = userId
    }

    func connect() async throws {
        // DISABLED — no WebSocket, using NovaidService + LiveKit
    }

    func disconnect() {}
    func requestCall(targetUserId: String) {}
    func acceptCall(callerId: String) {}
    func rejectCall(callerId: String) {}
    func endCall() {}
    func sendAnnotation(_ annotation: Annotation) {}
    func sendOffer(_ sdp: String, to userId: String) {}
    func sendAnswer(_ sdp: String, to userId: String) {}
    func sendIceCandidate(_ candidate: String, to userId: String) {}
    func sendVideoFreeze() {}
    func sendVideoResume(annotations: [Annotation]) {}
}
