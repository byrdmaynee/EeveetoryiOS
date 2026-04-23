// Views/Auth/SplashView.swift
// Eeveetory — Splash / Launch Screen

import SwiftUI

struct SplashView: View {
    @EnvironmentObject var appState: AppState
    @State private var opacity = 0.0
    @State private var scale   = 0.8

    var body: some View {
        ZStack {
            Color.evBg.ignoresSafeArea()
            VStack(spacing: 16) {
                Text("🦊")
                    .font(.system(size: 80))
                Text("Eeveetory")
                    .font(.system(size: 36, weight: .black))
                    .foregroundStyle(.white)
                Text("Your Pokémon Card Collection")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.evSubtext)
            }
            .scaleEffect(scale)
            .opacity(opacity)
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                opacity = 1
                scale   = 1
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                appState.restoreSession()
            }
        }
    }
}
