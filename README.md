# LiveViewNativeMusicKit

A LiveView Native addon for Apple MusicKit integration.

## Installation

Add to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/your-org/liveview-native-swiftui-musickit", from: "0.1.0")
]
```

## Components

- `<MusicAuthorizationButton>` - Request MusicKit authorization
- `<MusicPlayer>` - Music player controls
- `<NowPlaying>` - Now playing display
- `<MusicSearchResults>` - Search results view
- `<SongRow>` - Song row display

## Requirements

- iOS 17.0+
- macOS 14.0+
- watchOS 10.0+
- tvOS 17.0+

## License

MIT
