import LiveViewNative
import MusicKit
import SwiftUI

struct MusicPlayerView: View {
    @ObservedElement private var element: ElementNode
    @LiveContext<MusicKitRegistry> private var context

    @State private var player = ApplicationMusicPlayer.shared
    @State private var isPlaying = false
    @State private var currentEntry: MusicPlayer.Queue.Entry?

    // Queue from LiveView assigns
    private var searchQuery: String? {
        element.attributeValue(for: "search-query")
    }

    private var triggerSearch: Bool {
        element.attributeBoolean(for: "trigger-search")
    }

    var body: some View {
        VStack(spacing: 16) {
            // Now Playing Info
            if let entry = currentEntry {
                nowPlayingSection(entry: entry)
            } else {
                emptyStateView
            }

            // Playback Controls
            playbackControls
        }
        .task(id: searchQuery) {
            if triggerSearch, let query = searchQuery {
                await searchAndPlay(query: query)
            }
        }
        .onReceive(player.queue.objectWillChange) {
            currentEntry = player.queue.currentEntry
        }
    }

    @ViewBuilder
    private func nowPlayingSection(entry: MusicPlayer.Queue.Entry) -> some View {
        VStack(spacing: 8) {
            if let artwork = entry.artwork {
                ArtworkImage(artwork, width: 200, height: 200)
                    .cornerRadius(12)
            }

            Text(entry.title)
                .font(.headline)
                .lineLimit(1)

            Text(entry.subtitle ?? "")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 8) {
            Image(systemName: "music.note")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("No music playing")
                .font(.headline)
                .foregroundStyle(.secondary)
        }
        .frame(height: 200)
    }

    private var playbackControls: some View {
        HStack(spacing: 32) {
            Button(action: skipToPrevious) {
                Image(systemName: "backward.fill")
                    .font(.title)
            }

            Button(action: togglePlayPause) {
                Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 56))
            }

            Button(action: skipToNext) {
                Image(systemName: "forward.fill")
                    .font(.title)
            }
        }
    }

    // MARK: - Playback Actions

    private func togglePlayPause() {
        Task {
            if isPlaying {
                player.pause()
            } else {
                try? await player.play()
            }
            isPlaying.toggle()
        }
    }

    private func skipToNext() {
        Task {
            try? await player.skipToNextEntry()
            sendNowPlayingEvent()
        }
    }

    private func skipToPrevious() {
        Task {
            try? await player.skipToPreviousEntry()
            sendNowPlayingEvent()
        }
    }

    // MARK: - Search & Queue

    private func searchAndPlay(query: String) async {
        do {
            var request = MusicCatalogSearchRequest(term: query, types: [Song.self])
            request.limit = 25

            let response = try await request.response()
            let songs = response.songs

            guard !songs.isEmpty else {
                sendSearchResultEvent(success: false, count: 0)
                return
            }

            // Queue songs and play
            player.queue = .init(for: songs)
            try await player.play()
            isPlaying = true

            sendSearchResultEvent(success: true, count: songs.count)
            sendNowPlayingEvent()

        } catch {
            print("Search failed: \(error)")
            sendSearchResultEvent(success: false, count: 0)
        }
    }

    // MARK: - LiveView Events

    private func sendNowPlayingEvent() {
        guard let entry = player.queue.currentEntry else { return }

        let eventName = element.attributeValue(for: "phx-now-playing") ?? "now_playing"
        let payload: [String: Any] = [
            "title": entry.title,
            "subtitle": entry.subtitle ?? "",
            "duration": entry.item?.playbackDuration ?? 0,
        ]

        Task {
            try? await context.coordinator.pushEvent(
                type: "click",
                event: eventName,
                value: payload
            )
        }
    }

    private func sendSearchResultEvent(success: Bool, count: Int) {
        let eventName = element.attributeValue(for: "phx-search-complete") ?? "search_complete"
        let payload: [String: Any] = [
            "success": success,
            "count": count,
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
