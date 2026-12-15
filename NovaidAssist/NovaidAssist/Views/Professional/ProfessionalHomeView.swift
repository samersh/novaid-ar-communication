import SwiftUI

struct ProfessionalHomeView: View {

    @StateObject private var novaid = NovaidService.shared
    @StateObject private var livekit = LiveKitService.shared
    @StateObject private var location = LocationManager.shared
    @StateObject private var pushKit = PushKitService.shared

    @State private var navigateToCall = false
    @State private var isOnline = false
    @State private var isAccepting = false
    @State private var ringScale: CGFloat = 1.0
    @State private var onlineSince: Date? = nil
    @State private var timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    @State private var elapsedSeconds: Int = 0

    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                LinearGradient(
                    stops: [
                        .init(color: Color(red: 0.04, green: 0.08, blue: 0.22), location: 0),
                        .init(color: Color(red: 0.02, green: 0.04, blue: 0.14), location: 0.5),
                        .init(color: Color(red: 0.01, green: 0.02, blue: 0.08), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Logo
                    VStack(spacing: 6) {
                        NovaidLogoView()
                            .padding(.top, 50)
                        Text("Responder · Emergency Response")
                            .font(.system(size: 14, weight: .regular))
                            .foregroundColor(Color.white.opacity(0.45))
                    }
                    .padding(.bottom, 28)

                    // Online toggle
                    HStack {
                        Circle()
                            .fill(isOnline ? Color.green : Color.gray)
                            .frame(width: 10, height: 10)
                        Text(isOnline ? "Online — Available for emergencies" : "Offline — Toggle to go online")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(.white)
                        Spacer()
                        Toggle("", isOn: $isOnline)
                            .tint(.green)
                            .onChange(of: isOnline) { online in
                                Task {
                                    if online {
                                        onlineSince = Date()
                                        elapsedSeconds = 0
                                        await novaid.goOnline(lat: location.lat, lng: location.lng)
                                    } else {
                                        onlineSince = nil
                                        await novaid.goOffline()
                                    }
                                }
                            }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color.white.opacity(0.07))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.1), lineWidth: 1))
                    )
                    .padding(.horizontal, 16)

                    Spacer()

                    // Incoming call or waiting
                    if pushKit.hasIncomingCall {
                        incomingCallSection
                    } else {
                        waitingSection
                    }

                    Spacer()

                    // Stats row
                    HStack(spacing: 12) {
                        StatCard(label: "RESPONSE TIME", value: "1.8", unit: "min", subtitle: "Average today", accentColor: .blue)
                        StatCard(label: "CALLS HANDLED", value: "12", unit: "", subtitle: "This session", accentColor: .green)
                        StatCard(label: "ACTIVE EMERGENCIES", value: "0", unit: "", subtitle: "In your area", accentColor: .red)
                        StatCard(label: "ONLINE SINCE", value: formatElapsed(elapsedSeconds), unit: "", subtitle: "Current session", accentColor: .white)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 30)
                }
            }
            .navigationDestination(isPresented: $navigateToCall) {
                ProfessionalVideoCallView()
            }
            .onAppear {
                pushKit.register()
                Task {
                    let userId = UserDefaults.standard.string(forKey: "novaid_user_id") ?? UUID().uuidString
                    let name = UserDefaults.standard.string(forKey: "novaid_user_name") ?? "Responder"
                    UserDefaults.standard.set(userId, forKey: "novaid_user_id")
                    await novaid.registerResponder(userId: userId, name: name, lat: location.lat, lng: location.lng)
                }
                withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                    ringScale = 1.15
                }
            }
            .onDisappear {
                Task { await novaid.goOffline() }
            }
            .onReceive(timer) { _ in
                if isOnline { elapsedSeconds += 1 }
            }
        }
    }

    // MARK: - Waiting
    private var waitingSection: some View {
        VStack(spacing: 16) {
            ZStack {
                ForEach(0..<2) { i in
                    Circle()
                        .stroke(Color.green.opacity(0.15 - Double(i) * 0.05), lineWidth: 1.5)
                        .frame(width: CGFloat(70 + i * 35), height: CGFloat(70 + i * 35))
                        .scaleEffect(ringScale)
                }
                Image(systemName: "antenna.radiowaves.left.and.right")
                    .font(.system(size: 32))
                    .foregroundColor(isOnline ? .green : Color.white.opacity(0.3))
            }
            .frame(height: 120)

            Text(isOnline ? "Waiting for emergency calls..." : "Toggle online to receive calls")
                .font(.system(size: 15))
                .foregroundColor(Color.white.opacity(0.4))
        }
    }

    // MARK: - Incoming Call
    private var incomingCallSection: some View {
        VStack(spacing: 24) {
            ZStack {
                ForEach(0..<3) { i in
                    Circle()
                        .stroke(Color.red.opacity(0.3 - Double(i) * 0.08), lineWidth: 2)
                        .frame(width: CGFloat(100 + i * 40), height: CGFloat(100 + i * 40))
                        .scaleEffect(ringScale)
                }
                Image(systemName: "phone.fill")
                    .font(.system(size: 36))
                    .foregroundColor(.white)
                    .frame(width: 80, height: 80)
                    .background(Color.red)
                    .clipShape(Circle())
            }
            .frame(height: 220)

            VStack(spacing: 4) {
                Text("Incoming Emergency")
                    .font(.title2.bold())
                    .foregroundColor(.white)
                if let type = pushKit.incomingEmergencyType {
                    Text(type.capitalized)
                        .font(.headline)
                        .foregroundColor(.red)
                }
                if let sev = pushKit.incomingSeverity {
                    Text("Severity: \(sev.capitalized)")
                        .font(.subheadline)
                        .foregroundColor(.orange)
                }
            }

            HStack(spacing: 32) {
                Button { pushKit.reportCallEnded() } label: {
                    Image(systemName: "phone.down.fill")
                        .font(.system(size: 26))
                        .foregroundColor(.white)
                        .frame(width: 64, height: 64)
                        .background(Color.red.opacity(0.85))
                        .clipShape(Circle())
                }
                Button { Task { await acceptEmergency() } } label: {
                    ZStack {
                        Image(systemName: "phone.fill")
                            .font(.system(size: 26))
                            .foregroundColor(.white)
                            .frame(width: 64, height: 64)
                            .background(Color.green)
                            .clipShape(Circle())
                        if isAccepting { ProgressView().tint(.white) }
                    }
                }
                .disabled(isAccepting)
            }
        }
    }

    private func acceptEmergency() async {
        guard let sessionId = pushKit.incomingSessionId else { return }
        isAccepting = true
        pushKit.reportCallAnswered()
        guard let livekitInfo = await novaid.acceptEmergency(sessionId: sessionId) else {
            isAccepting = false; return
        }
        await livekit.connect(wsUrl: livekitInfo.wsUrl, token: livekitInfo.token)
        isAccepting = false
        if livekit.isConnected { navigateToCall = true }
    }

    private func formatElapsed(_ seconds: Int) -> String {
        if seconds < 60 { return "\(seconds)s" }
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        if h > 0 { return "\(h)h \(m)m" }
        return "\(m)m"
    }
}

// MARK: - Stat Card
struct StatCard: View {
    let label: String
    let value: String
    let unit: String
    let subtitle: String
    let accentColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 9, weight: .semibold))
                .foregroundColor(Color.white.opacity(0.4))
                .tracking(0.5)

            HStack(alignment: .lastTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(accentColor)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.system(size: 13))
                        .foregroundColor(accentColor.opacity(0.7))
                }
            }

            Text(subtitle)
                .font(.system(size: 10))
                .foregroundColor(Color.white.opacity(0.35))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(accentColor.opacity(0.25), lineWidth: 1)
                )
        )
    }
}
