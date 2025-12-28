import LiveViewNative
import MusicKit
import SwiftUI

struct MusicAuthorizationButton: View {
    @ObservedElement private var element: ElementNode
    @LiveContext<MusicKitRegistry> private var context

    @State private var authorizationStatus: MusicAuthorization.Status = .notDetermined
    @State private var subscriptionStatus: MusicSubscription.Status?

    var body: some View {
        Button(action: requestAuthorization) {
            buttonContent
        }
        .disabled(authorizationStatus == .authorized)
        .task {
            authorizationStatus = MusicAuthorization.currentStatus
            await checkSubscription()
        }
    }

    @ViewBuilder
    private var buttonContent: some View {
        switch authorizationStatus {
        case .notDetermined:
            Label("Connect Apple Music", systemImage: "apple.logo")
        case .authorized:
            Label("Connected", systemImage: "checkmark.circle.fill")
        case .denied:
            Label("Access Denied", systemImage: "xmark.circle")
        case .restricted:
            Label("Restricted", systemImage: "lock.fill")
        @unknown default:
            Label("Unknown", systemImage: "questionmark.circle")
        }
    }

    private func requestAuthorization() {
        Task {
            let status = await MusicAuthorization.request()
            await MainActor.run {
                authorizationStatus = status
            }

            // Send event back to LiveView
            if status == .authorized {
                await checkSubscription()
                sendAuthorizationEvent(authorized: true)
            } else {
                sendAuthorizationEvent(authorized: false)
            }
        }
    }

    private func checkSubscription() async {
        do {
            subscriptionStatus = try await MusicSubscription.current
        } catch {
            print("Failed to check subscription: \(error)")
        }
    }

    private func sendAuthorizationEvent(authorized: Bool) {
        let eventName = element.attributeValue(for: "phx-authorized") ?? "music_authorized"
        let payload: [String: Any] = [
            "authorized": authorized,
            "can_play_catalog": subscriptionStatus?.canPlayCatalogContent ?? false,
            "has_cloud_library": subscriptionStatus?.hasCloudLibraryEnabled ?? false,
        ]

        Task {
            try? await context.coordinator.pushEvent(
                type: "click",
                event: eventName,
                value: payload
            )
        }
    }
}
