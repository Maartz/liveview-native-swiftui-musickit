import SwiftUI
import MusicKit
import LiveViewNative

/// A view that displays a single song row.
///
/// ```html
/// <SongRow
///     song-id="1234567890"
///     title="Song Title"
///     artist="Artist Name"
///     album="Album Name"
///     artwork-url="https://..."
///     duration="213"
///     phx-click="song_selected"
/// />
/// ```
///
/// ## Attributes
/// - `song-id`: The MusicKit song ID
/// - `title`: Song title
/// - `artist`: Artist name
/// - `album`: Album name (optional)
/// - `artwork-url`: URL for artwork image (optional)
/// - `duration`: Duration in seconds (optional)
/// - `phx-click`: Event to send when tapped
struct SongRowView: View {
    @ObservedElement private var element: ElementNode
    @LiveContext<MusicKitRegistry> private var context

    private var songId: String? {
        element.attributeValue(for: "song-id")
    }

    private var title: String {
        element.attributeValue(for: "title") ?? "Unknown Title"
    }

    private var artist: String {
        element.attributeValue(for: "artist") ?? "Unknown Artist"
    }

    private var album: String? {
        element.attributeValue(for: "album")
    }

    private var artworkUrl: String? {
        element.attributeValue(for: "artwork-url")
    }

    private var duration: TimeInterval? {
        guard let durationStr = element.attributeValue(for: "duration"),
              let seconds = Double(durationStr) else { return nil }
        return seconds
    }

    var body: some View {
        Button(action: handleTap) {
            HStack(spacing: 12) {
                // Artwork
                artworkView
                    .frame(width: 50, height: 50)
                    .cornerRadius(6)

                // Song info
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body)
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Text(artist)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)

                    if let album = album {
                        Text(album)
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                            .lineLimit(1)
                    }
                }

                Spacer()

                // Duration
                if let duration = duration {
                    Text(formatDuration(duration))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var artworkView: some View {
        if let urlString = artworkUrl, let url = URL(string: urlString) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                case .failure:
                    placeholderArtwork
                case .empty:
                    ProgressView()
                @unknown default:
                    placeholderArtwork
                }
            }
        } else {
            placeholderArtwork
        }
    }

    private var placeholderArtwork: some View {
        ZStack {
            Color(.secondarySystemBackground)
            Image(systemName: "music.note")
                .foregroundStyle(.secondary)
        }
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", minutes, secs)
    }

    private func handleTap() {
        guard let eventName = element.attributeValue(for: "phx-click") else { return }

        let payload: [String: Any] = [
            "song_id": songId ?? "",
            "title": title,
            "artist": artist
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
