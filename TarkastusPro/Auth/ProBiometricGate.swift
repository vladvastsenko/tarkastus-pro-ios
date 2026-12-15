import SwiftUI
import LocalAuthentication

struct ProBiometricGate<Content: View>: View {
    @AppStorage("biometricLock") private var enabled = false
    @Environment(\.scenePhase) private var phase
    @State private var unlocked = false
    @State private var authenticating = false
    @State private var generation = UUID()
    @State private var message = ""
    @ViewBuilder var content: () -> Content
    private var blocked: Bool { enabled && !unlocked }
    var body: some View {
        ZStack {
            content()
                .disabled(blocked)
                .allowsHitTesting(!blocked)
                .accessibilityHidden(blocked)
                .opacity(blocked ? 0 : 1)
            if blocked {
                VStack(spacing: 18) {
                    Image(systemName: "lock.shield").font(.largeTitle)
                    Button("Unlock Tarkastus Pro") { unlock() }.disabled(authenticating)
                    Text(message).font(.footnote)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(uiColor: .systemBackground).ignoresSafeArea())
            }
        }
        .onAppear { if enabled { unlock() } }
        .onChange(of: enabled) { value in
            if value { unlocked = false; unlock() }
            else { unlocked = false; generation = UUID(); authenticating = false }
        }
        .onChange(of: phase) { value in
            if value == .background && enabled {
                unlocked = false; generation = UUID(); authenticating = false
            }
            if value == .active && blocked { unlock() }
        }
    }
    private func unlock() {
        guard enabled, !authenticating else { return }
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            message = "Device authentication is unavailable."
            return
        }
        authenticating = true
        let attempt = UUID()
        generation = attempt
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Unlock Tarkastus Pro reports") { success, _ in
            DispatchQueue.main.async {
                guard generation == attempt else { return }
                authenticating = false
                unlocked = success
                message = success ? "" : "Authentication failed. Try again."
            }
        }
    }
}

struct ProBiometricSetting: View {
    @AppStorage("biometricLock") private var enabled = false
    @State private var message = ""
    @State private var busy = false
    var body: some View {
        Toggle("Face ID / Touch ID protection", isOn: Binding(get: { enabled }, set: { change($0) }))
            .disabled(busy)
        if !message.isEmpty { Text(message).font(.caption) }
    }
    private func change(_ value: Bool) {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            message = "Configure device authentication first."
            return
        }
        busy = true
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Change Tarkastus Pro protection") { success, _ in
            DispatchQueue.main.async {
                busy = false
                if success { enabled = value; message = "" }
                else { message = "Authentication failed." }
            }
        }
    }
}
