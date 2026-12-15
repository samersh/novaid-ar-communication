import SwiftUI
import AVFoundation

struct UserVideoCallView: View {

    @StateObject private var livekit = LiveKitService.shared
    @StateObject private var novaid = NovaidService.shared
    @StateObject private var arAnnotationManager = ARAnnotationManager()
    @StateObject private var audioService = AudioService.shared
    @EnvironmentObject var callManager: CallManager
    @Environment(\.dismiss) private var dismiss

    @State private var showControls = true
    @State private var isAudioEnabled = true
    @State private var isVideoEnabled = true
    @State private var showEndCallAlert = false
    @State private var controlsTimer: Timer?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ARCameraView(
                annotationManager: arAnnotationManager,
                isVideoFrozen: callManager.isVideoFrozen
            )
            .ignoresSafeArea()

            AnnotationOverlayView(annotations: callManager.annotations)
                .ignoresSafeArea()

            if showControls {
                VStack {
                    HStack {
                        Image("novaid_logo")
                            .renderingMode(.original)
                            .resizable()
                            .scaledToFit()
                            .frame(height: 24)
                        Spacer()
                        HStack(spacing: 6) {
                            Circle().fill(Color.red).frame(width: 8, height: 8)
                            Text("LIVE")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.5))
                        .cornerRadius(8)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 56)

                    Spacer()

                    HStack(spacing: 28) {
                        controlButton(
                            icon: isAudioEnabled ? "mic.fill" : "mic.slash.fill",
                            label: isAudioEnabled ? "Mute" : "Unmute",
                            color: isAudioEnabled ? .white : .red
                        ) {
                            isAudioEnabled.toggle()
                            Task { await livekit.toggleMic() }
                        }

                        controlButton(icon: "phone.down.fill", label: "End Call",
                                      color: .white, bg: .red) {
                            showEndCallAlert = true
                        }

                        controlButton(
                            icon: isVideoEnabled ? "video.fill" : "video.slash.fill",
                            label: isVideoEnabled ? "Camera" : "No Cam",
                            color: isVideoEnabled ? .white : .red
                        ) {
                            isVideoEnabled.toggle()
                            Task { await livekit.toggleCamera() }
                        }
                    }
                    .padding(.horizontal, 32)
                    .padding(.vertical, 20)
                    .background(
                        LinearGradient(
                            colors: [Color.clear, Color.black.opacity(0.7)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .ignoresSafeArea()
                    )
                }
            }
        }
        .navigationBarHidden(true)
        .onTapGesture { toggleControls() }
        .onAppear { startControlsTimer() }
        .onDisappear { endCall() }
        .alert("End Call", isPresented: $showEndCallAlert) {
            Button("End Call", role: .destructive) { endCall(); dismiss() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to end the emergency call?")
        }
    }

    private func controlButton(
        icon: String,
        label: String,
        color: Color,
        bg: Color = Color.white.opacity(0.15),
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(color)
                    .frame(width: 56, height: 56)
                    .background(bg)
                    .clipShape(Circle())
                Text(label)
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.7))
            }
        }
    }

    private func toggleControls() {
        showControls = true
        startControlsTimer()
    }

    private func startControlsTimer() {
        controlsTimer?.invalidate()
        controlsTimer = Timer.scheduledTimer(withTimeInterval: 4.0, repeats: false) { _ in
            withAnimation { self.showControls = false }
        }
    }

    private func endCall() {
        controlsTimer?.invalidate()
        Task {
            await livekit.disconnect()
            await novaid.closeSession()
        }
    }
}
