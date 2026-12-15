import SwiftUI

struct SplashView: View {
    @State private var logoScale: CGFloat = 0.8
    @State private var logoOpacity: Double = 0
    @State private var taglineOpacity: Double = 0
    @State private var glowOpacity: Double = 0

    var body: some View {
        ZStack {
            Color(hex: "#0d0d1a")!.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                VStack(spacing: 28) {
                    // Novaid Logo — transparent PNG on dark background
                    ZStack {
                        // Red glow behind logo
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.red.opacity(0.12))
                            .frame(width: 280, height: 90)
                            .blur(radius: 24)
                            .opacity(glowOpacity)

                        Image("novaid_logo")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 240, height: 72)
                            .renderingMode(.original)
                    }

                    // Tagline
                    Text("Emergency Assistance")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.4))
                        .tracking(3)
                        .textCase(.uppercase)
                        .opacity(taglineOpacity)
                }
                .scaleEffect(logoScale)
                .opacity(logoOpacity)

                Spacer()

                // Bottom
                VStack(spacing: 10) {
                    ProgressView()
                        .tint(.red.opacity(0.5))
                        .scaleEffect(0.75)
                        .opacity(taglineOpacity)

                    Text("Powered by Novaid AI")
                        .font(.system(size: 11, weight: .regular))
                        .foregroundColor(.white.opacity(0.2))
                        .tracking(1)
                        .opacity(taglineOpacity)
                }
                .padding(.bottom, 52)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.65).delay(0.15)) {
                logoScale = 1.0
                logoOpacity = 1.0
            }
            withAnimation(.easeInOut(duration: 1.0).delay(0.4)) {
                glowOpacity = 1.0
            }
            withAnimation(.easeIn(duration: 0.5).delay(0.7)) {
                taglineOpacity = 1.0
            }
        }
    }
}
