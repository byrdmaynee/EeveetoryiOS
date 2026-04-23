// EeveetoryApp.swift
// Eeveetory — App Entry Point

import SwiftUI

@main
struct EeveetoryApp: App {
    @StateObject private var appState = AppState.shared
    @StateObject private var store    = CollectionStore.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}

// ── Root routing ──────────────────────────────────────────────────────────────

struct RootView: View {
    @EnvironmentObject var appState: AppState
    @State private var hasChecked = false

    var body: some View {
        Group {
            if !hasChecked {
                SplashView()
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                            hasChecked = true
                        }
                    }
            } else if appState.isAuthenticated {
                MainTabView()
            } else {
                LoginView()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: appState.isAuthenticated)
        .animation(.easeInOut(duration: 0.3), value: hasChecked)
    }
}

// ── Main Tab View ─────────────────────────────────────────────────────────────

struct MainTabView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var store:    CollectionStore

    var body: some View {
        TabView {
            CollectionView()
                .tabItem {
                    Label("Collection", systemImage: "square.grid.2x2.fill")
                }
                .environmentObject(store)
                .environmentObject(appState)

            ScanView()
                .tabItem {
                    Label("Scan", systemImage: "camera.fill")
                }
                .environmentObject(store)

            SearchView()
                .tabItem {
                    Label("Search", systemImage: "magnifyingglass")
                }
                .environmentObject(store)

            MessagesView()
                .tabItem {
                    Label("Messages", systemImage: "message.fill")
                }
                .environmentObject(appState)
                .environmentObject(store)

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
                .environmentObject(appState)
                .environmentObject(store)
        }
        .tint(Color.evPurple)
        .onAppear {
            // Dark tab bar
            let appearance = UITabBarAppearance()
            appearance.configureWithOpaqueBackground()
            appearance.backgroundColor = UIColor(Color.evCard)
            UITabBar.appearance().standardAppearance   = appearance
            UITabBar.appearance().scrollEdgeAppearance = appearance
        }
    }
}
