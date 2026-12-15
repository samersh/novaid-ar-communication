import SwiftUI

struct UserHomeView: View {

    @StateObject private var novaid = NovaidService.shared
    @StateObject private var livekit = LiveKitService.shared
    @StateObject private var location = LocationManager.shared

    @State private var navigateToCall = false
    @State private var showFallbackAlert = false
    @State private var pulseAnimation = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "#0d0d1a")!, Color(hex: "#131328")!],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {
                    headerSection
                    statusSection
                    emergencyButtonSection
                    featureCardsSection
                    Spacer(minLength: 32)
                }
                .padding(.horizontal, 20)
            }
        }
        .navigationDestination(isPresented: $navigateToCall) {
            UserVideoCallView()
        }
        .alert("No Responder Nearby", isPresented: $showFallbackAlert) {
            Button("Call 999 Now", role: .destructive) {
                UIApplication.shared.open(URL(string: "tel://999")!)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("No Novaid responder is available. Please call Qatar Emergency Services (999) immediately.")
        }
        .alert("Connection Error", isPresented: .constant(novaid.errorMessage != nil)) {
            Button("OK") { novaid.errorMessage = nil }
        } message: {
            Text(novaid.errorMessage ?? "Could not connect to the server.")
        }
        .onAppear { pulseAnimation = true }
    }

    // MARK: - Header with Novaid Logo
    private var headerSection: some View {
        VStack(spacing: 12) {
            // Novaid logo — transparent PNG, white on dark
            Image("novaid_logo")
                .resizable()
                .scaledToFit()
                .frame(width: 180, height: 54)
                .renderingMode(.original)
                .padding(.top, 48)

            Text("Emergency Assistance")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.4))
                .tracking(2)
                .textCase(.uppercase)
        }
    }

    // MARK: - Location Status
    private var statusSection: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(location.isAuthorized ? Color.green : Color.orange)
                .frame(width: 8, height: 8)
            Text(location.isAuthorized ? "Location Ready" : "Enable Location")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(location.isAuthorized ? .green : .orange)

            if let responder = novaid.matchedResponder {
                Spacer()
                Text("\(String(format: "%.0f", responder.distanceKm * 1000))m away")
                    .font(.system(size: 12))
                    .foregroundColor(.green.opacity(0.8))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .stroke(location.isAuthorized ? Color.green.opacity(0.3) : Color.orange.opacity(0.3), lineWidth: 1)
                .background(RoundedRectangle(cornerRadius: 20).fill(Color.white.opacity(0.04)))
        )
    }

    // MARK: - Emergency Button
    private var emergencyButtonSection: some View {
        VStack(spacing: 20) {
            Button {
                Task { await triggerEmergency() }
            } label: {
                ZStack {
                    // Outer glow ring
                    Circle()
                        .fill(Color.red.opacity(0.15))
                        .frame(width: 240, height: 240)
                        .scaleEffect(pulseAnimation ? 1.08 : 1.0)
                        .animation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true), value: pulseAnimation)

                    // Main button
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color(hex: "#ff2d2d")!, Color(hex: "#c0392b")!],
                                center: .center,
                                startRadius: 0,
                                endRadius: 100
                            )
                        )
                        .frame(width: 200, height: 200)
                        .shadow(color: .red.opacity(0.5), radius: 24, x: 0, y: 8)

                    if novaid.isLoading {
                        ProgressView().tint(.white).scaleEffect(2)
                    } else {
                        VStack(spacing: 10) {
                            Image(systemName: "phone.fill")
                                .font(.system(size: 46, weight: .bold))
                                .foregroundColor(.white)
                            Text("CALL\nEMERGENCY")
                                .font(.system(size: 15, weight: .heavy))
                                .foregroundColor(.white)
                                .multilineTextAlignment(.center)
                                .tracking(1)
                        }
                    }
                }
            }
            .disabled(novaid.isLoading)

            Text("Press to instantly connect with the nearest\nNovAid responder")
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.35))
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 8)
    }

    // MARK: - Feature Cards
    private var featureCardsSection: some View {
        HStack(spacing: 12) {
            featureCard(icon: "star.fill", color: .red, title: "Fast Response", subtitle: "Nearest responder in under 2 min")
            featureCard(icon: "clock.fill", color: .blue, title: "24/7 Active", subtitle: "Always available for you")
            featureCard(icon: "checkmark.seal.fill", color: .green, title: "Verified", subtitle: "Certified professionals only")
        }
    }

    private func featureCard(icon: String, color: Color, title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)
                .padding(8)
                .background(color.opacity(0.15))
                .clipShape(Circle())

            Text(title)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white)

            Text(subtitle)
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.4))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.white.opacity(0.05))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.08), lineWidth: 1))
        )
    }

    // MARK: - Emergency Action
    private func triggerEmergency() async {
        let lat = location.lat
        let lng = location.lng
        guard let livekitInfo = await novaid.callEmergency(lat: lat, lng: lng) else {
            if novaid.noResponderAvailable { showFallbackAlert = true }
            return
        }
        await livekit.connect(wsUrl: livekitInfo.wsUrl, token: livekitInfo.token)
        if livekit.isConnected { navigateToCall = true }
    }
}
