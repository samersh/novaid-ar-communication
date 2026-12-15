import SwiftUI

struct ProfessionalVideoCallView: View {
    @StateObject private var multipeerService = MultipeerService.shared
    @StateObject private var audioService = AudioService.shared
    @StateObject private var livekit = LiveKitService.shared
    @StateObject private var novaid = NovaidService.shared
    @EnvironmentObject var callManager: CallManager
    @Environment(\.dismiss) private var dismiss

    @State private var showControls = true
    @State private var isDrawingMode = false
    @State private var isAudioEnabled = true
    @State private var isFlashlightOn = false
    @State private var showEndCallAlert = false
    @State private var controlsTimer: Timer?

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()

                let videoFrame = VideoFrameHelper.calculateVideoFrame(containerSize: geometry.size)

                // Remote video from caller's iPhone camera
                Color.black
                    .ignoresSafeArea()

                // Annotations overlay
                AnnotationOverlayView(annotations: callManager.annotations)
                    .frame(width: videoFrame.width, height: videoFrame.height)
                    .position(x: videoFrame.midX, y: videoFrame.midY)

                // Drawing canvas
                if isDrawingMode {
                    DrawingCanvasView(
                        annotationService: callManager.annotationService,
                        onAnnotationCreated: { annotation in
                            callManager.annotations.append(annotation)
                            if multipeerService.isConnected {
                                multipeerService.sendAnnotation(annotation)
                            }
                        }
                    )
                    .frame(width: videoFrame.width, height: videoFrame.height)
                    .position(x: videoFrame.midX, y: videoFrame.midY)
                }

                // Frozen badge
                if callManager.isVideoFrozen {
                    VStack {
                        frozenBadge.padding(.top, 100)
                        Spacer()
                    }
                }

                // Connection banner
                if !multipeerService.isConnected {
                    VStack {
                        Spacer()
                        connectionBanner.padding(.bottom, 150)
                    }
                }

                // Controls overlay
                if showControls {
                    controlsOverlay
                }
            }
        }
        .navigationBarHidden(true)
        .statusBar(hidden: true)
        .onTapGesture {
            if !isDrawingMode { toggleControls() }
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            startControlsTimer()
            setupAnnotationCallback()
            setupAudioCallbacks()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            controlsTimer?.invalidate()
        }
        .onChange(of: multipeerService.isConnected) { _, newValue in
            if !newValue { dismiss() }
        }
        .alert("End Call", isPresented: $showEndCallAlert) {
            Button("Cancel", role: .cancel) {}
            Button("End Call", role: .destructive) { endCall() }
        } message: {
            Text("Are you sure you want to end this call?")
        }
    }

    // MARK: - Frozen Badge
    private var frozenBadge: some View {
        HStack(spacing: 6) {
            Image(systemName: "pause.circle.fill")
                .foregroundColor(.yellow)
            Text("Video Frozen")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.yellow)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(Color.black.opacity(0.6))
        .cornerRadius(20)
    }

    // MARK: - Connection Banner
    private var connectionBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "wifi.slash").foregroundColor(.yellow)
            Text("Waiting for caller to connect...")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.yellow)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.black.opacity(0.7))
        .cornerRadius(12)
    }

    // MARK: - Controls Overlay
    private var controlsOverlay: some View {
        VStack {
            // Top bar
            HStack {
                Image("novaid_logo")
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 22)
                Spacer()
                HStack(spacing: 6) {
                    Circle().fill(Color.red).frame(width: 8, height: 8)
                    Text("LIVE")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 10).padding(.vertical, 4)
                .background(Color.black.opacity(0.5))
                .cornerRadius(8)
            }
            .padding(.horizontal, 20).padding(.top, 48)

            Spacer()

            // Bottom controls
            HStack(spacing: 24) {
                // Draw toggle
                controlButton(
                    icon: isDrawingMode ? "pencil.slash" : "pencil",
                    label: isDrawingMode ? "Stop Draw" : "Draw",
                    color: isDrawingMode ? .yellow : .white
                ) { isDrawingMode.toggle() }

                // Mic
                controlButton(
                    icon: isAudioEnabled ? "mic.fill" : "mic.slash.fill",
                    label: isAudioEnabled ? "Mute" : "Unmute",
                    color: isAudioEnabled ? .white : .red
                ) {
                    isAudioEnabled.toggle()
                    Task { await livekit.toggleMic() }
                }

                // End call
                controlButton(icon: "phone.down.fill", label: "End Call",
                               color: .white, bg: .red) {
                    showEndCallAlert = true
                }

                // Freeze
                controlButton(
                    icon: callManager.isVideoFrozen ? "play.fill" : "pause.fill",
                    label: callManager.isVideoFrozen ? "Unfreeze" : "Freeze",
                    color: callManager.isVideoFrozen ? .yellow : .white
                ) { callManager.toggleVideoFreeze() }
            }
            .padding(.horizontal, 24).padding(.vertical, 20)
            .background(
                LinearGradient(colors: [.clear, Color.black.opacity(0.7)],
                               startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            )
        }
    }

    // MARK: - Control Button
    private func controlButton(icon: String, label: String,
                                color: Color, bg: Color = Color.white.opacity(0.15),
                                action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(color)
                    .frame(width: 52, height: 52)
                    .background(bg)
                    .clipShape(Circle())
                Text(label)
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.7))
            }
        }
    }

    // MARK: - Helpers
    private func toggleControls() {
        withAnimation { showControls.toggle() }
        if showControls { startControlsTimer() }
    }

    private func startControlsTimer() {
        controlsTimer?.invalidate()
        controlsTimer = Timer.scheduledTimer(withTimeInterval: 4.0, repeats: false) { _ in
            withAnimation { self.showControls = false }
        }
    }

    private func setupAnnotationCallback() {
        multipeerService.onAnnotationReceived = { [weak callManager] annotation in
            DispatchQueue.main.async { callManager?.annotations.append(annotation) }
        }
    }

    private func setupAudioCallbacks() {
        multipeerService.onAudioDataReceived = { audioData in
            AudioService.shared.playAudioData(audioData)
        }
        audioService.startAudioCapture()
    }

    private func endCall() {
        controlsTimer?.invalidate()
        multipeerService.disconnect()
        audioService.stopAudioCapture()
        callManager.endCall()
        Task {
            await livekit.disconnect()
            await novaid.closeSession()
        }
        dismiss()
    }
}
