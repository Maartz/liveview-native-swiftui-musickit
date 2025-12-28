import LiveViewNative
import LiveViewNativeStylesheet
import MusicKit
import SwiftUI

extension Addons {
    public static var musicKit: LiveViewNativeMusicKit { LiveViewNativeMusicKit() }
}

public struct LiveViewNativeMusicKit: Addon {
    public init() {}

    public func registry() -> some CustomRegistry<some View> {
        MusicKitRegistry()
    }
}

struct MusicKitRegistry: CustomRegistry {
    enum TagName: String {
        case musicAuthorizationButton = "MusicAuthorizationButton"
        case musicPlayer = "MusicPlayer"
        case nowPlaying = "NowPlaying"
        case musicSearchResults = "MusicSearchResults"
        case songRow = "SongRow"
    }

    static func lookup(_ name: TagName, element: ElementNode) -> some View {
        switch name {
        case .musicAuthorizationButton:
            MusicAuthorizationButton()
        case .musicPlayer:
            MusicPlayerView()
        case .nowPlaying:
            NowPlayingView()
        case .musicSearchResults:
            MusicSearchResultsView()
        case .songRow:
            SongRowView()
        }
    }
}
