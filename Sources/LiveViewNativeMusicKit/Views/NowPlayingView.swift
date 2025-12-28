import LiveViewNative
import MusicKit
import SwiftUI

struct NowPlayingView: View {
    @ObservedElement private var element: ElementNode

    @State private var player = ApplicationMusicPlayer.shared
    @State private var currentEntry: MusicPlayer.Queue.Entry?
    @State private var playbackTime: TimeInterval = 0

    private let timer = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 12) {
            if let entry = currentEntry {
                // Artwork
                if let artwork = entry.artwork {
                    ArtworkImage(artwork, width: 280, height: 280)
                        .cornerRadius(16)
                        .shadow(radius: 10)
                }

                // Track Info
                VStack(spacing: 4) {
                    Text(entry.title)
                        .font(.title2.bold())
                        .lineLimit(1)

                    Text(entry.subtitle ?? "")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .padding(.top, 8)

                // Progress Bar
                if let duration = entry.item?.playbackDuration, duration > 0 {
                    progressView(current: playbackTime, total: duration)
                }
            }
        }
        .onReceive(player.queue.objectWillChange) {
            currentEntry = player.queue.currentEntry
        }
        .onReceive(timer) { _ in
            playbackTime = player.playbackTime
        }
    }

    private func progressView(current: TimeInterval, total: TimeInterval) -> some View {
        VStack(spacing: 4) {
            ProgressView(value: current, total: total)
                .tint(.primary)

            HStack {
                Text(formatTime(current))
                Spacer()
                Text(formatTime(total))
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal)
    }

    private func formatTime(_ time: TimeInterval) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
