//
//  LiveKitService.swift
//  NovaidAssist
//
//  LiveKit v2 compatible — manages WebRTC room connection.
//

import Foundation
import LiveKit
import Combine

@MainActor
class LiveKitService: ObservableObject {

    static let shared = LiveKitService()

    let room = Room()

    @Published var isConnected = false
    @Published var isConnecting = false
    @Published var isMicEnabled = true
    @Published var isCameraEnabled = true
    @Published var errorMessage: String?
    @Published var remoteVideoTrack: VideoTrack?
    @Published var remoteAudioTrack: AudioTrack?

    // MARK: - Connect
    func connect(wsUrl: String, token: String) async {
        guard !isConnected else { return }
        isConnecting = true
        errorMessage = nil

        do {
            let roomOptions = RoomOptions(
                defaultCameraCaptureOptions: CameraCaptureOptions(
                    position: .back,
                    dimensions: .h720_169,
                    fps: 30
                ),
                defaultVideoPublishOptions: VideoPublishOptions(
                    encoding: VideoEncoding(
                        maxBitrate: 1_500_000,
                        maxFps: 30
                    )
                ),
                adaptiveStream: true,
                dynacast: true
            )

            room.add(delegate: self)

            try await room.connect(url: wsUrl, token: token, roomOptions: roomOptions)
            isConnected = true
            isConnecting = false

            _ = try? await room.localParticipant.setCamera(enabled: true)
            _ = try? await room.localParticipant.setMicrophone(enabled: true)

            print("✅ LiveKit connected to room: \(room.name ?? "unknown")")

        } catch {
            errorMessage = "LiveKit connection failed: \(error.localizedDescription)"
            isConnecting = false
            print("❌ LiveKit connect error: \(error)")
        }
    }

    // MARK: - Disconnect
    func disconnect() async {
        await room.disconnect()
        isConnected = false
        isConnecting = false
        remoteVideoTrack = nil
        remoteAudioTrack = nil
        isMicEnabled = true
        isCameraEnabled = true
        print("🔌 LiveKit disconnected")
    }

    // MARK: - Controls
    func toggleMic() async {
        isMicEnabled.toggle()
        _ = try? await room.localParticipant.setMicrophone(enabled: isMicEnabled)
    }

    func toggleCamera() async {
        isCameraEnabled.toggle()
        _ = try? await room.localParticipant.setCamera(enabled: isCameraEnabled)
    }
}

// MARK: - RoomDelegate
extension LiveKitService: RoomDelegate {

    nonisolated func room(_ room: Room, participantDidConnect participant: RemoteParticipant) {
        print("👤 Participant joined: \(participant.identity?.stringValue ?? "unknown")")
    }

    nonisolated func room(_ room: Room, participantDidDisconnect participant: RemoteParticipant) {
        print("👤 Participant left: \(participant.identity?.stringValue ?? "unknown")")
        Task { @MainActor in
            self.remoteVideoTrack = nil
            self.remoteAudioTrack = nil
        }
    }

    nonisolated func room(_ room: Room,
                          participant: RemoteParticipant,
                          didSubscribeTrack publication: RemoteTrackPublication) {
        Task { @MainActor in
            if let videoTrack = publication.track as? VideoTrack {
                self.remoteVideoTrack = videoTrack
                print("📹 Subscribed to remote video")
            } else if let audioTrack = publication.track as? AudioTrack {
                self.remoteAudioTrack = audioTrack
                print("🔊 Subscribed to remote audio")
            }
        }
    }

    nonisolated func room(_ room: Room,
                          participant: RemoteParticipant,
                          didUnsubscribeTrack publication: RemoteTrackPublication) {
        Task { @MainActor in
            if publication.track is VideoTrack { self.remoteVideoTrack = nil }
            else if publication.track is AudioTrack { self.remoteAudioTrack = nil }
        }
    }

    nonisolated func roomDidDisconnect(_ room: Room, reason: String?) {
        Task { @MainActor in
            self.isConnected = false
        }
    }
}
