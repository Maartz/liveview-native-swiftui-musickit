import SwiftUI
import MusicKit
import LiveViewNative

/// A view that displays music search results.
///
/// ```html
/// <MusicSearchResults
///     query="taylor swift"
///     limit="25"
///     types="songs,albums,artists"
///     phx-result="search_results"
///     phx-select="song_selected"
/// />
/// ```
///
/// ## Attributes
/// - `query`: Search term
/// - `limit`: Maximum number of results (default: 25)
/// - `types`: Comma-separated list of types to search (songs, albums, artists)
/// - `phx-result`: Event sent when search completes with results
/// - `phx-select`: Event sent when an item is selected
struct MusicSearchResultsView: View {
    @ObservedElement private var element: ElementNode
    @LiveContext<MusicKitRegistry> private var context

    @State private var songs: MusicItemCollection<Song> = []
    @State private var albums: MusicItemCollection<Album> = []
    @State private var artists: MusicItemCollection<Artist> = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    private var query: String? {
        element.attributeValue(for: "query")
    }

    private var limit: Int {
        guard let limitStr = element.attributeValue(for: "limit"),
              let limit = Int(limitStr) else { return 25 }
        return limit
    }

    private var searchTypes: Set<String> {
        guard let typesStr = element.attributeValue(for: "types") else {
            return ["songs"]
        }
        return Set(typesStr.split(separator: ",").map { String($0).trimmingCharacters(in: .whitespaces) })
    }

    var body: some View {
        Group {
            if isLoading {
                loadingView
            } else if let error = errorMessage {
                errorView(error)
            } else if songs.isEmpty && albums.isEmpty && artists.isEmpty {
                emptyView
            } else {
                resultsList
            }
        }
        .task(id: query) {
            await performSearch()
        }
    }

    private var loadingView: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text("Searching...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func errorView(_ message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }

    private var emptyView: some View {
        VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text(query == nil ? "Enter a search term" : "No results found")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var resultsList: some View {
        List {
            // Artists section
            if !artists.isEmpty && searchTypes.contains("artists") {
                Section("Artists") {
                    ForEach(artists, id: \.id) { artist in
                        artistRow(artist)
                    }
                }
            }

            // Albums section
            if !albums.isEmpty && searchTypes.contains("albums") {
                Section("Albums") {
                    ForEach(albums, id: \.id) { album in
                        albumRow(album)
                    }
                }
            }

            // Songs section
            if !songs.isEmpty && searchTypes.contains("songs") {
                Section("Songs") {
                    ForEach(songs, id: \.id) { song in
                        songRow(song)
                    }
                }
            }
        }
        .listStyle(.plain)
    }

    private func artistRow(_ artist: Artist) -> some View {
        Button {
            selectItem(type: "artist", id: artist.id.rawValue, name: artist.name)
        } label: {
            HStack(spacing: 12) {
                if let artwork = artist.artwork {
                    ArtworkImage(artwork, width: 50, height: 50)
                        .clipShape(Circle())
                } else {
                    Circle()
                        .fill(Color(.secondarySystemBackground))
                        .frame(width: 50, height: 50)
                        .overlay {
                            Image(systemName: "person.fill")
                                .foregroundStyle(.secondary)
                        }
                }

                Text(artist.name)
                    .font(.body)

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .buttonStyle(.plain)
    }

    private func albumRow(_ album: Album) -> some View {
        Button {
            selectItem(type: "album", id: album.id.rawValue, name: album.title)
        } label: {
            HStack(spacing: 12) {
                if let artwork = album.artwork {
                    ArtworkImage(artwork, width: 50, height: 50)
                        .cornerRadius(6)
                } else {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color(.secondarySystemBackground))
                        .frame(width: 50, height: 50)
                        .overlay {
                            Image(systemName: "square.stack")
                                .foregroundStyle(.secondary)
                        }
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(album.title)
                        .font(.body)
                        .lineLimit(1)

                    Text(album.artistName)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .buttonStyle(.plain)
    }

    private func songRow(_ song: Song) -> some View {
        Button {
            selectSong(song)
        } label: {
            HStack(spacing: 12) {
                if let artwork = song.artwork {
                    ArtworkImage(artwork, width: 50, height: 50)
                        .cornerRadius(6)
                } else {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color(.secondarySystemBackground))
                        .frame(width: 50, height: 50)
                        .overlay {
                            Image(systemName: "music.note")
                                .foregroundStyle(.secondary)
                        }
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(song.title)
                        .font(.body)
                        .lineLimit(1)

                    Text(song.artistName)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                if let duration = song.duration {
                    Text(formatDuration(duration))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Search

    private func performSearch() async {
        guard let query = query, !query.isEmpty else {
            songs = []
            albums = []
            artists = []
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            var request = MusicCatalogSearchRequest(term: query, types: [Song.self, Album.self, Artist.self])
            request.limit = limit

            let response = try await request.response()

            await MainActor.run {
                if searchTypes.contains("songs") {
                    songs = response.songs
                }
                if searchTypes.contains("albums") {
                    albums = response.albums
                }
                if searchTypes.contains("artists") {
                    artists = response.artists
                }
                isLoading = false
            }

            sendResultsEvent(
                songsCount: songs.count,
                albumsCount: albums.count,
                artistsCount: artists.count
            )

        } catch {
            await MainActor.run {
                errorMessage = "Search failed: \(error.localizedDescription)"
                isLoading = false
            }
        }
    }

    // MARK: - Events

    private func sendResultsEvent(songsCount: Int, albumsCount: Int, artistsCount: Int) {
        guard let eventName = element.attributeValue(for: "phx-result") else { return }

        let payload: [String: Any] = [
            "query": query ?? "",
            "songs_count": songsCount,
            "albums_count": albumsCount,
            "artists_count": artistsCount,
            "total_count": songsCount + albumsCount + artistsCount
        ]

        Task {
            try? await context.coordinator.pushEvent(
                type: "click",
                event: eventName,
                value: payload
            )
        }
    }

    private func selectItem(type: String, id: String, name: String) {
        guard let eventName = element.attributeValue(for: "phx-select") else { return }

        let payload: [String: Any] = [
            "type": type,
            "id": id,
            "name": name
        ]

        Task {
            try? await context.coordinator.pushEvent(
                type: "click",
                event: eventName,
                value: payload
            )
        }
    }

    private func selectSong(_ song: Song) {
        guard let eventName = element.attributeValue(for: "phx-select") else { return }

        let payload: [String: Any] = [
            "type": "song",
            "id": song.id.rawValue,
            "title": song.title,
            "artist": song.artistName,
            "album": song.albumTitle ?? "",
            "duration": song.duration ?? 0
        ]

        Task {
            try? await context.coordinator.pushEvent(
                type: "click",
                event: eventName,
                value: payload
            )

            // Auto-play the selected song
            await playSong(song)
        }
    }

    private func playSong(_ song: Song) async {
        let player = ApplicationMusicPlayer.shared
        player.queue = [song]
        try? await player.play()
    }

    // MARK: - Helpers

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", minutes, secs)
    }
}
