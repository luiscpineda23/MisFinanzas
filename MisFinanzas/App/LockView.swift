import LocalAuthentication
import SwiftUI

/// FaceID.dc.html: reposo → escaneando → listo (SEG-01 a SEG-03).
struct LockView: View {
    var name: String
    var onUnlock: () -> Void

    private enum LockStep { case idle, scanning, unlocked }
    @State private var step = LockStep.idle
    @State private var isPulsing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 14) {
                Image(systemName: "wallet.pass")
                    .scaledFont(34, .semibold)
                    .foregroundStyle(Color.brand)
                    .frame(width: 76, height: 76)
                    .background(.white, in: RoundedRectangle(cornerRadius: 24))
                Text(verbatim: "MisFinanzas").scaledFont(26, .heavy)
                Text(.lockTagline).scaledFont(15, .medium)
            }
            .padding(.top, 72)

            Spacer()
            Button { authenticate(.deviceOwnerAuthenticationWithBiometrics) } label: { icon }
                .accessibilityLabel(Text(.unlockWithFaceId))
                .disabled(step != .idle)
            VStack(spacing: 6) {
                Text(lockTexts.0).scaledFont(20, .heavy)
                Text(lockTexts.1).scaledFont(14, .medium).frame(maxWidth: 260)
            }
            .multilineTextAlignment(.center)
            .padding(.top, 26)
            Spacer()

            VStack(spacing: 10) {
                if step == .unlocked {
                    Button(action: onUnlock) {
                        Text(.enter).scaledFont(16, .heavy)
                            .foregroundStyle(Color.brand)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .background(.white, in: RoundedRectangle(cornerRadius: 18))
                    }
                    .transition(.scale.combined(with: .opacity))
                } else {
                    Button { authenticate(.deviceOwnerAuthentication) } label: {
                        Text(.usePasscode).scaledFont(15, .bold)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.white.opacity(0.55), lineWidth: 1.5))
                    }
                    .disabled(step != .idle)
                }
            }
            .padding(.bottom, 16)
        }
        .padding(.horizontal, 32)
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.brand.ignoresSafeArea())
        .onAppear {
            if !reduceMotion { withAnimation(.easeOut(duration: 2.2).repeatForever(autoreverses: false)) { isPulsing = true } }
            // Solo se lanza sola la biometría; el código del dispositivo espera a que el usuario lo pida.
            if LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) {
                authenticate(.deviceOwnerAuthenticationWithBiometrics)
            }
        }
    }

    private var lockTexts: (LocalizedStringResource, LocalizedStringResource) {
        switch step {
        case .idle: (.lookAtIphone, .tapIconToUnlock)
        case .scanning: (.scanning, .scanningMessage)
        case .unlocked: (name.isEmpty ? .welcome : .welcomeUser(name), .unlockedMessage)
        }
    }

    private var icon: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 40).fill(.white.opacity(0.14))
            if step == .idle {
                RoundedRectangle(cornerRadius: 40)
                    .strokeBorder(.white.opacity(0.7), lineWidth: 2)
                    .scaleEffect(isPulsing ? 1.18 : 1)
                    .opacity(isPulsing ? 0 : 1)
            }
            if step == .unlocked {
                Image(systemName: "checkmark")
                    .scaledFont(40, .bold)
                    .foregroundStyle(Color.success)
                    .frame(width: 84, height: 84)
                    .background(.white, in: Circle())
                    .transition(.scale(scale: 0.4).combined(with: .opacity))
            } else {
                Image(systemName: "faceid").scaledFont(64, .light)
            }
            if step == .scanning && !reduceMotion {
                ScanLine()
            }
        }
        .frame(width: 132, height: 132)
    }

    private func authenticate(_ policy: LAPolicy) {
        guard step == .idle else { return }
        let authContext = LAContext()
        var policy = policy
        if !authContext.canEvaluatePolicy(policy, error: nil) {
            policy = .deviceOwnerAuthentication
            // Sin biometría ni código en el dispositivo no hay con qué proteger: no dejar al usuario por fuera.
            guard authContext.canEvaluatePolicy(policy, error: nil) else { return unlock() }
        }
        step = .scanning
        Task {
            let success = (try? await authContext.evaluatePolicy(policy, localizedReason: String(.unlockReason, locale: locale))) ?? false
            if success { unlock() } else { step = .idle }
        }
    }

    private func unlock() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) { step = .unlocked }
    }
}

private struct ScanLine: View {
    @State private var atBottom = false

    var body: some View {
        Capsule()
            .fill(.white)
            .frame(height: 3)
            .shadow(color: .white.opacity(0.7), radius: 7)
            .padding(.horizontal, 22)
            .offset(y: atBottom ? 40 : -40)
            .onAppear {
                withAnimation(.easeInOut(duration: 1.1).repeatForever()) { atBottom = true }
            }
    }
}

#Preview {
    LockView(name: "Luis Carlos") {}
}
