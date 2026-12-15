import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct StartPageView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.browserTheme) private var theme
    @ObservedObject var tab: BrowserTab
    @ObservedObject var data: BrowserData
    @State private var query = ""
    @State private var wallpaperImage: NSImage?
    @State private var wallpaperLuminance: Double?
    @State private var hoverLocation: CGPoint = .zero
    @State private var pageSize: CGSize = .zero
    @State private var isDropTargeted = false
    @State private var wallpaperError: String?

    private let columns = [GridItem(.adaptive(minimum: 110), spacing: 12)]

    private var config: StartPageConfig { data.settings.startPage }

    private var isWallpaperActive: Bool {
        config.background == .wallpaper && wallpaperImage != nil
    }

    private var reduceMotion: Bool {
        data.settings.effects.respectReduceMotion && NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }

    private var parallaxEnabled: Bool {
        config.parallax
            && isWallpaperActive
            && config.wallpaperFit == .fill
            && data.settings.effects.level != .off
            && !reduceMotion
    }

    private var usesLightText: Bool {
        guard isWallpaperActive else { return false }
        switch config.wallpaperTextColor {
        case .white:
            return true
        case .black:
            return false
        case .auto:
            guard let luminance = wallpaperLuminance else { return true }
            return luminance < 0.55
        }
    }

    private var primaryText: Color {
        isWallpaperActive ? (usesLightText ? .white : .black) : Color.primary
    }

    private var secondaryText: Color {
        isWallpaperActive
            ? (usesLightText ? Color.white.opacity(0.78) : Color.black.opacity(0.66))
            : Color.secondary
    }

    private var textShadow: Color {
        isWallpaperActive && usesLightText ? Color.black.opacity(0.45) : Color.clear
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                background(size: geo.size)
                Color.clear
                    .contentShape(Rectangle())
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let location):
                            hoverLocation = location
                        case .ended:
                            hoverLocation = .zero
                        }
                    }
                content
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
            .contentShape(Rectangle())
            .overlay(alignment: .bottomTrailing) { wallpaperButton }
            .overlay { dropOverlay }
            .onAppear {
                pageSize = geo.size
                loadWallpaper()
            }
            .onChange(of: geo.size) { _, newValue in
                pageSize = newValue
            }
            .onChange(of: config.wallpaperPath) { _, _ in
                loadWallpaper()
            }
            .onChange(of: config.background) { _, _ in
                loadWallpaper()
            }
            .onDrop(of: [UTType.fileURL], isTargeted: $isDropTargeted) { providers in
                handleDrop(providers: providers)
            }
            .contextMenu {
                Button(L10n.tr("Change Wallpaper…")) {
                    chooseWallpaper()
                }
                if !config.wallpaperPath.isEmpty {
                    Button(L10n.tr("Remove Wallpaper"), role: .destructive) {
                        removeWallpaper()
                    }
                }
            }
            .alert(L10n.tr("Could not import wallpaper"), isPresented: Binding(
                get: { wallpaperError != nil },
                set: { if !$0 { wallpaperError = nil } }
            )) {
                Button(L10n.tr("OK"), role: .cancel) { wallpaperError = nil }
            } message: {
                Text(wallpaperError ?? "")
            }
        }
    }

    @ViewBuilder
    private func background(size: CGSize) -> some View {
        Group {
            if isWallpaperActive, let image = wallpaperImage {
                wallpaperBackground(image: image, size: size)
            } else {
                gradientBackground(size: size)
            }
        }
        .allowsHitTesting(false)
    }

    private func wallpaperBackground(image: NSImage, size: CGSize) -> some View {
        ZStack {
            theme.background
            wallpaperImageLayer(image: image, size: size)
            Color.black.opacity(config.wallpaperDim)
            LinearGradient(
                colors: [Color.black.opacity(0.10), Color.black.opacity(0.30)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .frame(width: size.width, height: size.height)
        .clipped()
    }

    @ViewBuilder
    private func wallpaperImageLayer(image: NSImage, size: CGSize) -> some View {
        let base = Image(nsImage: image).resizable()
        switch config.wallpaperFit {
        case .fill:
            base
                .scaledToFill()
                .frame(width: size.width, height: size.height)
                .scaleEffect(wallpaperScale)
                .offset(x: parallaxOffset.width, y: parallaxOffset.height)
                .blur(radius: config.wallpaperBlur)
        case .fit:
            base
                .scaledToFit()
                .frame(width: size.width, height: size.height)
                .blur(radius: config.wallpaperBlur)
        case .stretch:
            base
                .frame(width: size.width, height: size.height)
                .blur(radius: config.wallpaperBlur)
        }
    }

    private func gradientBackground(size: CGSize) -> some View {
        let level = data.settings.effects.level
        let paused = level == .off || reduceMotion
        let interval = level == .full ? 1.0 / 30.0 : 1.0 / 18.0
        return TimelineView(.animation(minimumInterval: interval, paused: paused)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            let speed = level == .full ? 0.18 : 0.10
            let x = 0.5 + 0.38 * sin(time * speed)
            let y = 0.5 + 0.32 * cos(time * speed * 0.8)
            ZStack {
                LinearGradient(
                    colors: config.gradient.colors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                RadialGradient(
                    colors: [Color.white.opacity(0.14), Color.clear],
                    center: UnitPoint(x: x, y: y),
                    startRadius: 0,
                    endRadius: max(size.width, size.height) * 0.7
                )
                RadialGradient(
                    colors: [Color.black.opacity(0.30), Color.clear],
                    center: UnitPoint(x: 1 - x, y: 1 - y),
                    startRadius: 0,
                    endRadius: max(size.width, size.height) * 0.8
                )
            }
        }
    }

    private var wallpaperScale: CGFloat {
        guard config.wallpaperFit == .fill else { return 1 }
        let base = 1.03 + config.wallpaperBlur / 300.0
        return parallaxEnabled ? max(1.10, base) : base
    }

    private var parallaxOffset: CGSize {
        guard parallaxEnabled, pageSize.width > 0, pageSize.height > 0 else { return .zero }
        let maxOffset: CGFloat = data.settings.effects.level == .full ? 24 : 12
        let x = (hoverLocation.x / pageSize.width - 0.5) * maxOffset * 2
        let y = (hoverLocation.y / pageSize.height - 0.5) * maxOffset * 2
        return CGSize(width: -x, height: -y)
    }

    private var content: some View {
        VStack(spacing: 18) {
            Spacer()

            header

            if config.showClock {
                clock
            }

            if config.showSearchField {
                searchField
            }

            pastVersionsLink

            if config.showQuickLinks, !quickLinksData.isEmpty {
                quickLinks
            }

            if config.showRecentHistory, !recentHistoryData.isEmpty {
                recentHistory
            }

            Spacer()
            Spacer()
        }
        .padding(40)
    }

    private var header: some View {
        VStack(spacing: 6) {
            Image(systemName: "safari")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(isWallpaperActive ? primaryText : theme.accent)
                .shadow(color: textShadow, radius: 12)

            Text("UFbrowser")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundStyle(primaryText)
                .shadow(color: textShadow, radius: 12)

            Text(L10n.tr("Fast. Light. Yours."))
                .font(.system(size: 13))
                .foregroundStyle(secondaryText)
                .shadow(color: textShadow, radius: 8)
        }
    }

    private var clock: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            VStack(spacing: 3) {
                Text(context.date, format: clockStyle)
                    .font(.system(size: 46, weight: .light, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(primaryText)
                    .shadow(color: textShadow, radius: 12)

                Text(greeting)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(secondaryText)
                    .shadow(color: textShadow, radius: 8)

                if config.showDate {
                    Text(context.date, format: .dateTime.weekday(.wide).month(.wide).day())
                        .font(.system(size: 12))
                        .foregroundStyle(secondaryText.opacity(0.9))
                        .shadow(color: textShadow, radius: 8)
                }
            }
        }
    }

    private var clockStyle: Date.FormatStyle {
        if config.clockFormat == .system {
            return Date.FormatStyle(date: .omitted, time: config.showSeconds ? .standard : .shortened)
        }

        var style: Date.FormatStyle
        if config.clockFormat == .twentyFourHour {
            style = Date.FormatStyle(date: .omitted, time: .omitted)
                .hour(.twoDigits(amPM: .omitted))
                .minute(.twoDigits)
        } else {
            style = Date.FormatStyle(date: .omitted, time: .omitted)
                .hour(.defaultDigits(amPM: .abbreviated))
                .minute(.twoDigits)
        }
        if config.showSeconds {
            style = style.second()
        }
        return style
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let key = hour < 12 ? "greeting.morning" : (hour < 18 ? "greeting.afternoon" : "greeting.evening")
        let name = config.greetingName.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty {
            return L10n.tr(key)
        }
        return L10n.format(key + ".named", name)
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(isWallpaperActive ? primaryText.opacity(0.8) : Color.secondary)
            TextField(
                L10n.format("Search %@ or enter address", data.settings.searchEngine.displayName),
                text: $query
            )
            .textFieldStyle(.plain)
            .font(.system(size: 13))
            .onSubmit {
                app.navigate(query)
                query = ""
            }
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: 520)
        .frame(height: 42)
        .background(
            RoundedRectangle(cornerRadius: theme.cornerRadius + 11)
                .fill(isWallpaperActive ? AnyShapeStyle(.ultraThinMaterial) : AnyShapeStyle(theme.omnibox))
        )
        .overlay(
            RoundedRectangle(cornerRadius: theme.cornerRadius + 11)
                .stroke(theme.stroke, lineWidth: 1)
        )
    }

    private var pastVersionsLink: some View {
        Button {
            app.openInCurrentTab("https://ultrafg.4l.vc/works/ufbrowser/versions/")
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 11, weight: .semibold))
                Text(L10n.tr("Past versions"))
                    .font(.system(size: 11, weight: .medium))
            }
            .foregroundStyle(secondaryText)
            .padding(.horizontal, 12)
            .frame(height: 28)
            .background(
                Capsule().fill(isWallpaperActive ? AnyShapeStyle(.ultraThinMaterial) : AnyShapeStyle(theme.card))
            )
            .overlay(Capsule().stroke(theme.stroke, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .help(L10n.tr("Open UFbrowser past versions"))
    }

    private var quickLinks: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(quickLinksData) { link in
                QuickLinkTile(
                    title: link.title,
                    urlString: link.urlString,
                    onWallpaper: isWallpaperActive,
                    textColor: primaryText
                )
            }
        }
        .frame(maxWidth: 520)
    }

    private var recentHistory: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.tr("Recent"))
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(secondaryText)
                .shadow(color: textShadow, radius: 6)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 8)], spacing: 8) {
                ForEach(recentHistoryData) { entry in
                    Button {
                        app.openInCurrentTab(entry.urlString)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "clock")
                                .font(.system(size: 10))
                            Text(entry.title)
                                .font(.system(size: 10))
                                .lineLimit(1)
                        }
                        .foregroundStyle(primaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 8)
                        .frame(height: 26)
                        .background(
                            RoundedRectangle(cornerRadius: theme.smallCornerRadius)
                                .fill(isWallpaperActive ? AnyShapeStyle(.ultraThinMaterial) : AnyShapeStyle(theme.card))
                        )
                    }
                    .buttonStyle(.plain)
                    .help(entry.urlString)
                }
            }
        }
        .frame(maxWidth: 520)
    }

    private var quickLinksData: [StartPageLink] {
        switch config.quickLinksSource {
        case .bookmarks:
            return data.bookmarks.prefix(max(0, config.quickLinkCount)).map {
                StartPageLink(id: $0.id.uuidString, title: $0.title, urlString: $0.urlString)
            }
        case .custom:
            return config.customQuickLinks.prefix(max(0, config.quickLinkCount)).map {
                StartPageLink(id: $0.id.uuidString, title: $0.title, urlString: $0.urlString)
            }
        }
    }

    private var recentHistoryData: [HistoryEntry] {
        var seen = Set<String>()
        return Array(data.history.filter { seen.insert($0.urlString).inserted }.prefix(max(0, config.recentHistoryCount)))
    }

    private var wallpaperButton: some View {
        Button {
            chooseWallpaper()
        } label: {
            Image(systemName: "photo")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(primaryText)
                .frame(width: 28, height: 28)
                .background(Circle().fill(.ultraThinMaterial))
        }
        .buttonStyle(.plain)
        .help(L10n.tr("Change Wallpaper…"))
        .padding(16)
    }

    @ViewBuilder
    private var dropOverlay: some View {
        if isDropTargeted {
            RoundedRectangle(cornerRadius: theme.cornerRadius + 8)
                .strokeBorder(theme.accent, style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
                .background(
                    RoundedRectangle(cornerRadius: theme.cornerRadius + 8)
                        .fill(.ultraThinMaterial)
                )
                .overlay(
                    VStack(spacing: 8) {
                        Image(systemName: "photo.badge.arrow.down")
                            .font(.system(size: 28))
                        Text(L10n.tr("Drop an image to set the wallpaper"))
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundStyle(theme.textPrimary)
                )
                .padding(18)
                .allowsHitTesting(false)
        }
    }

    private func loadWallpaper() {
        guard config.background == .wallpaper, !config.wallpaperPath.isEmpty else {
            wallpaperImage = nil
            wallpaperLuminance = nil
            return
        }
        let path = config.wallpaperPath
        wallpaperImage = WallpaperStore.image(at: path)
        wallpaperLuminance = WallpaperStore.averageLuminance(at: path)
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
            var url: URL?
            if let data = item as? Data {
                url = URL(dataRepresentation: data, relativeTo: nil)
            } else if let itemURL = item as? URL {
                url = itemURL
            }
            guard let url else { return }
            DispatchQueue.main.async {
                applyWallpaper(from: url)
            }
        }
        return true
    }

    private func applyWallpaper(from url: URL) {
        do {
            let path = try WallpaperStore.importImage(from: url)
            if !config.wallpaperPath.isEmpty {
                WallpaperStore.remove(at: config.wallpaperPath)
            }
            data.settings.startPage.wallpaperPath = path
            data.settings.startPage.background = .wallpaper
        } catch {
            wallpaperError = error.localizedDescription
        }
    }

    private func chooseWallpaper() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.title = L10n.tr("Choose Wallpaper")
        panel.prompt = L10n.tr("Choose")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        applyWallpaper(from: url)
    }

    private func removeWallpaper() {
        WallpaperStore.remove(at: config.wallpaperPath)
        data.settings.startPage.wallpaperPath = ""
        if data.settings.startPage.background == .wallpaper {
            data.settings.startPage.background = .gradient
        }
    }

    private struct StartPageLink: Identifiable {
        let id: String
        let title: String
        let urlString: String
    }

    private struct QuickLinkTile: View {
        @EnvironmentObject var app: AppState
        @Environment(\.browserTheme) private var theme
        let title: String
        let urlString: String
        let onWallpaper: Bool
        let textColor: Color
        @State private var hovering = false

        var body: some View {
            Button {
                app.openInCurrentTab(urlString)
            } label: {
                VStack(spacing: 8) {
                    Image(systemName: "globe")
                        .font(.system(size: 20))
                        .foregroundStyle(textColor)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(onWallpaper ? AnyShapeStyle(.ultraThinMaterial) : AnyShapeStyle(theme.card)))
                    Text(title)
                        .font(.system(size: 11))
                        .lineLimit(1)
                        .foregroundStyle(textColor)
                        .shadow(color: onWallpaper ? Color.black.opacity(0.35) : Color.clear, radius: 6)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: theme.cornerRadius + 2)
                        .fill(hovering ? (onWallpaper ? Color.white.opacity(0.12) : theme.card) : Color.clear)
                )
            }
            .buttonStyle(.plain)
            .onHover { hovering = $0 }
            .help(urlString)
        }
    }
}
