import LocalAuthentication
import SwiftUI

/// FaceID.dc.html: reposo → escaneando → listo (SEG-01 a SEG-03).
struct BloqueoView: View {
    var nombre: String
    var entrar: () -> Void

    private enum Paso { case reposo, escaneando, listo }
    @State private var paso = Paso.reposo
    @State private var pulso = false
    @Environment(\.accessibilityReduceMotion) private var sinMovimiento

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 14) {
                Image(systemName: "wallet.pass")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(Color.acento)
                    .frame(width: 76, height: 76)
                    .background(.white, in: RoundedRectangle(cornerRadius: 24))
                Text("MisFinanzas").font(.system(size: 26, weight: .heavy))
                Text("Tus finanzas, protegidas").font(.system(size: 15, weight: .medium))
            }
            .padding(.top, 72)

            Spacer()
            Button { autenticar(.deviceOwnerAuthenticationWithBiometrics) } label: { icono }
                .accessibilityLabel("Desbloquear con Face ID")
                .disabled(paso != .reposo)
            VStack(spacing: 6) {
                Text(textos.0).font(.system(size: 20, weight: .heavy))
                Text(textos.1).font(.system(size: 14, weight: .medium)).frame(maxWidth: 260)
            }
            .multilineTextAlignment(.center)
            .padding(.top, 26)
            Spacer()

            VStack(spacing: 10) {
                if paso == .listo {
                    Button(action: entrar) {
                        Text("Entrar").font(.system(size: 16, weight: .heavy))
                            .foregroundStyle(Color.acento)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .background(.white, in: RoundedRectangle(cornerRadius: 18))
                    }
                    .transition(.scale.combined(with: .opacity))
                } else {
                    Button { autenticar(.deviceOwnerAuthentication) } label: {
                        Text("Usar código de acceso").font(.system(size: 15, weight: .bold))
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.white.opacity(0.55), lineWidth: 1.5))
                    }
                    .disabled(paso != .reposo)
                }
            }
            .padding(.bottom, 16)
        }
        .padding(.horizontal, 32)
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.acento.ignoresSafeArea())
        .onAppear {
            if !sinMovimiento { withAnimation(.easeOut(duration: 2.2).repeatForever(autoreverses: false)) { pulso = true } }
            // Solo se lanza sola la biometría; el código del dispositivo espera a que el usuario lo pida.
            if LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) {
                autenticar(.deviceOwnerAuthenticationWithBiometrics)
            }
        }
    }

    private var textos: (String, String) {
        switch paso {
        case .reposo: ("Mira tu iPhone", "Toca el ícono para desbloquear con Face ID")
        case .escaneando: ("Reconociendo…", "Mantén el iPhone frente a tu cara")
        case .listo: (nombre.isEmpty ? "¡Hola!" : "¡Hola, \(nombre)!", "Listo, ya puedes entrar")
        }
    }

    private var icono: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 40).fill(.white.opacity(0.14))
            if paso == .reposo {
                RoundedRectangle(cornerRadius: 40)
                    .strokeBorder(.white.opacity(0.7), lineWidth: 2)
                    .scaleEffect(pulso ? 1.18 : 1)
                    .opacity(pulso ? 0 : 1)
            }
            if paso == .listo {
                Image(systemName: "checkmark")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(Color.exito)
                    .frame(width: 84, height: 84)
                    .background(.white, in: Circle())
                    .transition(.scale(scale: 0.4).combined(with: .opacity))
            } else {
                Image(systemName: "faceid").font(.system(size: 64, weight: .light))
            }
            if paso == .escaneando && !sinMovimiento {
                LineaDeEscaneo()
            }
        }
        .frame(width: 132, height: 132)
    }

    private func autenticar(_ politica: LAPolicy) {
        guard paso == .reposo else { return }
        let contexto = LAContext()
        var politica = politica
        if !contexto.canEvaluatePolicy(politica, error: nil) {
            politica = .deviceOwnerAuthentication
            // Sin biometría ni código en el dispositivo no hay con qué proteger: no dejar al usuario por fuera.
            guard contexto.canEvaluatePolicy(politica, error: nil) else { return listo() }
        }
        paso = .escaneando
        Task {
            let ok = (try? await contexto.evaluatePolicy(politica, localizedReason: "Desbloquea tus finanzas")) ?? false
            if ok { listo() } else { paso = .reposo }
        }
    }

    private func listo() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) { paso = .listo }
    }
}

private struct LineaDeEscaneo: View {
    @State private var abajo = false

    var body: some View {
        Capsule()
            .fill(.white)
            .frame(height: 3)
            .shadow(color: .white.opacity(0.7), radius: 7)
            .padding(.horizontal, 22)
            .offset(y: abajo ? 40 : -40)
            .onAppear {
                withAnimation(.easeInOut(duration: 1.1).repeatForever()) { abajo = true }
            }
    }
}

#Preview {
    BloqueoView(nombre: "Luis Carlos") {}
}
