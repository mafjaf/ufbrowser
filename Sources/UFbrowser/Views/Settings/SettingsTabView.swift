import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct SettingsTabView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.browserTheme) private var theme
    @ObservedObject var data: BrowserData
    @State private var selectedCategory: SettingsCategory = .general
    @State private var searchText = ""
    @State private var matchedTitle: String?

    var body: some View {
        HStack(spacing: 0) {
            SettingsSidebar(
                selectedCategory: Binding(
                    get: { selectedCategory },
                    set: { newValue in
                        selectedCategory = newValue
                        matchedTitle = nil
                    }
                ),
                searchText: $searchText,
                onSelectResult: { entry in
                    selectedCategory = entry.category
                    matchedTitle = entry.title
                    searchText = ""
                }
            )
            .frame(width: 220)

            Divider()

            SettingsDetail(
                data: data,
                category: selectedCategory,
                matchedTitle: matchedTitle,
                onClearMatch: { matchedTitle = nil }
            )
            .id(selectedCategory)
        }
        .background(theme.background)
    }
}

private struct SettingsSidebar: View {
    @Environment(\.browserTheme) private var theme
    @Binding var selectedCategory: SettingsCategory
    @Binding var searchText: String
    let onSelectResult: (SettingsSearchEntry) -> Void

    private var results: [SettingsSearchEntry] {
        SettingsSearchIndex.matches(searchText)
    }

    private var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(L10n.tr("Settings"))
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(theme.textPrimary)
                .padding(.horizontal, 16)
                .padding(.top, 18)
                .padding(.bottom, 10)

            searchField
                .padding(.horizontal, 12)
                .padding(.bottom, 10)

            Divider()

            if isSearching {
                resultsList
            } else {
                categoryList
            }
        }
        .background(
            ZStack {
                VisualEffectView(material: .sidebar, blendingMode: .behindWindow)
                theme.sidebar.opacity(0.30)
            }
        )
    }

    private var searchField: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 11))
                .foregroundStyle(theme.textSecondary)

            TextField(L10n.tr("Search settings"), text: $searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 12))

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(theme.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .frame(height: 26)
        .background(RoundedRectangle(cornerRadius: theme.cornerRadius).fill(theme.omnibox))
        .overlay(
            RoundedRectangle(cornerRadius: theme.cornerRadius)
                .stroke(theme.stroke, lineWidth: 1)
        )
    }

    private var categoryList: some View {
        ScrollView {
            LazyVStack(spacing: 2) {
                ForEach(SettingsCategory.allCases) { category in
                    SettingsCategoryRow(
                        category: category,
                        selected: category == selectedCategory
                    ) {
                        selectedCategory = category
                    }
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 8)
        }
    }

    @ViewBuilder
    private var resultsList: some View {
        if results.isEmpty {
            VStack(spacing: 8) {
                Spacer()
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 22))
                    .foregroundStyle(theme.textSecondary)
                Text(L10n.tr("No results"))
                    .font(.system(size: 12))
                    .foregroundStyle(theme.textSecondary)
                Spacer()
            }
            .frame(maxWidth: .infinity)
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 2) {
                    ForEach(results) { entry in
                        Button {
                            onSelectResult(entry)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.title)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(theme.textPrimary)
                                if entry.category.title != entry.title {
                                    Text(entry.category.title)
                                        .font(.system(size: 10))
                                        .foregroundStyle(theme.textSecondary)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 8)
            }
        }
    }
}

private struct SettingsCategoryRow: View {
    @Environment(\.browserTheme) private var theme
    let category: SettingsCategory
    let selected: Bool
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: category.icon)
                    .font(.system(size: 12))
                    .frame(width: 18)
                Text(category.title)
                    .font(.system(size: 12, weight: selected ? .semibold : .regular))
                Spacer(minLength: 0)
            }
            .foregroundStyle(selected ? theme.accent : theme.textPrimary)
            .padding(.horizontal, 8)
            .frame(height: 28)
            .background(
                RoundedRectangle(cornerRadius: theme.smallCornerRadius)
                    .fill(selected ? theme.accent.opacity(0.16) : (hovering ? theme.tabHover : Color.clear))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}

private struct SettingsDetail: View {
    @EnvironmentObject var app: AppState
    @Environment(\.browserTheme) private var theme
    @Environment(\.colorScheme) private var scheme
    @ObservedObject var data: BrowserData
    @ObservedObject private var updater = UpdateChecker.shared
    let category: SettingsCategory
    let matchedTitle: String?
    let onClearMatch: () -> Void

    @State private var wallpaperError: String?
    @State private var languageNeedsRestart = false

    private let accentPresets = [
        "#6C8CFF", "#4DD0E1", "#88C0D0", "#A3BE8C",
        "#EBCB8B", "#D08770", "#BF616A", "#B48EAD", "#FF4FD8"
    ]

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            Form {
                previewSection
                formContent
            }
            .formStyle(.grouped)
        }
        .background(theme.background)
        .alert(L10n.tr("Could not import wallpaper"), isPresented: Binding(
            get: { wallpaperError != nil },
            set: { if !$0 { wallpaperError = nil } }
        )) {
            Button(L10n.tr("OK"), role: .cancel) { wallpaperError = nil }
        } message: {
            Text(wallpaperError ?? "")
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(category.title)
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(theme.textPrimary)
                Text(category.subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(theme.textSecondary)
            }

            Spacer(minLength: 0)

            if let matchedTitle {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 10))
                    Text(L10n.format("Matched: %@", matchedTitle))
                        .font(.system(size: 11, weight: .medium))
                    Button {
                        onClearMatch()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .buttonStyle(.plain)
                }
                .foregroundStyle(theme.accent)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Capsule().fill(theme.accent.opacity(0.14)))
            }

            Button(L10n.tr("Done")) {
                app.closeSettingsTab()
            }
            .keyboardShortcut(.defaultAction)
        }
        .padding(.horizontal, 28)
        .padding(.top, 24)
        .padding(.bottom, 12)
    }

    @ViewBuilder
    private var previewSection: some View {
        if category.showsPreview {
            Section(L10n.tr("Preview")) {
                SettingsPreview(data: data)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    @ViewBuilder
    private var formContent: some View {
        switch category {
        case .general:
            generalContent
        case .appearance:
            appearanceContent
        case .layout:
            layoutContent
        case .startPage:
            startPageContent
        case .search:
            searchContent
        case .performance:
            performanceContent
        case .content:
            contentContent
        case .network:
            networkContent
        case .notifications:
            notificationsContent
        case .advanced:
            advancedContent
        }
    }

    private var generalContent: some View {
        Group {
            Section(L10n.tr("Language")) {
                Picker(L10n.tr("Language"), selection: $data.settings.language) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(language.title).tag(language)
                    }
                }
                .onChange(of: data.settings.language) { _, newValue in
                    app.applyLanguage(newValue)
                    languageNeedsRestart = true
                }

                if languageNeedsRestart {
                    HStack(alignment: .center, spacing: 10) {
                        Image(systemName: "arrow.clockwise.circle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(theme.accent)
                        Text(L10n.tr("Restart to apply language changes."))
                            .font(.system(size: 12))
                            .foregroundStyle(theme.textSecondary)
                        Spacer(minLength: 0)
                        Button(L10n.tr("Restart Now")) {
                            app.restartApp()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding(.vertical, 2)
                }
            }

            Section(L10n.tr("Startup")) {
                Picker(L10n.tr("On startup"), selection: $data.settings.startupBehavior) {
                    ForEach(NewTabBehavior.allCases) { behavior in
                        Text(behavior.title).tag(behavior)
                    }
                }
                Picker(L10n.tr("New tabs open"), selection: $data.settings.newTabBehavior) {
                    ForEach(NewTabBehavior.allCases) { behavior in
                        Text(behavior.title).tag(behavior)
                    }
                }
                TextField(L10n.tr("Homepage"), text: $data.settings.homepage)
                Text(L10n.tr("Used for Home and when a new tab opens to the homepage."))
                    .font(.caption)
                    .foregroundStyle(theme.textSecondary)
            }

            Section(L10n.tr("Zoom")) {
                HStack {
                    Text(L10n.tr("Default zoom"))
                    Slider(value: $data.settings.defaultZoom, in: 0.5...2.0, step: 0.05)
                        .onChange(of: data.settings.defaultZoom) { _, _ in
                            app.applyDefaultZoomToAllTabs()
                        }
                    Text("\(Int(data.settings.defaultZoom * 100))%")
                        .monospacedDigit()
                        .frame(width: 44, alignment: .trailing)
                }
                Button(L10n.tr("Apply to all tabs")) {
                    app.applyDefaultZoomToAllTabs()
                }
                Text(L10n.tr("Applies to new pages and tabs."))
                    .font(.caption)
                    .foregroundStyle(theme.textSecondary)
            }
        }
    }

    private var appearanceContent: some View {
        Group {
            Section(L10n.tr("Theme")) {
                presetGallery
                Picker(L10n.tr("Appearance"), selection: $data.settings.theme.appearance) {
                    ForEach(AppearanceMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
            }

            Section(L10n.tr("Accent")) {
                accentSwatches
                ColorPicker(L10n.tr("Custom accent"), selection: accentBinding, supportsOpacity: false)
                if !data.settings.theme.accentHex.isEmpty {
                    Button(L10n.tr("Use preset accent")) {
                        data.settings.theme.accentHex = ""
                    }
                }
            }

            Section(L10n.tr("Shape")) {
                HStack {
                    Text(L10n.tr("Corner radius"))
                    Slider(value: $data.settings.theme.cornerRadius, in: 0...24, step: 1)
                    Text("\(Int(data.settings.theme.cornerRadius))pt")
                        .monospacedDigit()
                        .frame(width: 42, alignment: .trailing)
                }
                HStack {
                    Text(L10n.tr("Glass intensity"))
                    Slider(value: $data.settings.theme.glassIntensity, in: 0...1, step: 0.05)
                    Text("\(Int(data.settings.theme.glassIntensity * 100))%")
                        .monospacedDigit()
                        .frame(width: 40, alignment: .trailing)
                }
            }
        }
    }

    private var presetGallery: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 10)], spacing: 10) {
            ForEach(ThemePreset.allCases) { preset in
                Button {
                    data.settings.theme.preset = preset
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(
                                LinearGradient(
                                    colors: swatchColors(preset),
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(height: 44)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
                            )
                        Text(preset.title)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(theme.textPrimary)
                    }
                    .padding(6)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(data.settings.theme.preset == preset ? theme.accent.opacity(0.10) : theme.surface)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(
                                data.settings.theme.preset == preset ? theme.accent : theme.stroke,
                                lineWidth: data.settings.theme.preset == preset ? 2 : 1
                            )
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }

    private var accentSwatches: some View {
        HStack(spacing: 8) {
            ForEach(accentPresets, id: \.self) { hex in
                Circle()
                    .fill(Color(hex: hex) ?? theme.accent)
                    .frame(width: 20, height: 20)
                    .overlay(
                        Circle()
                            .stroke(
                                theme.textPrimary,
                                lineWidth: data.settings.theme.accentHex.uppercased() == hex ? 2 : 0
                            )
                    )
                    .onTapGesture {
                        data.settings.theme.accentHex = hex
                    }
                    .help(hex)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 2)
    }

    private var accentBinding: Binding<Color> {
        Binding(
            get: { Color(hex: data.settings.theme.accentHex) ?? theme.accent },
            set: { data.settings.theme.accentHex = $0.hexString }
        )
    }

    private func swatchColors(_ preset: ThemePreset) -> [Color] {
        var config = ThemeConfig()
        config.preset = preset
        let resolved = BrowserTheme.resolve(config, scheme: scheme)
        return [resolved.background, resolved.surface, resolved.accent]
    }

    private var layoutContent: some View {
        Group {
            Section(L10n.tr("Tabs")) {
                Picker(L10n.tr("Tab layout"), selection: $data.settings.layout.tabLayout) {
                    ForEach(TabLayout.allCases) { layout in
                        Text(layout.title).tag(layout)
                    }
                }
                Picker(L10n.tr("Density"), selection: $data.settings.layout.density) {
                    ForEach(Density.allCases) { density in
                        Text(density.title).tag(density)
                    }
                }
            }

            Section(L10n.tr("Panel")) {
                HStack {
                    Text(L10n.tr("Panel width"))
                    Slider(value: $data.settings.layout.panelWidth, in: 200...360, step: 10)
                    Text("\(Int(data.settings.layout.panelWidth))pt")
                        .monospacedDigit()
                        .frame(width: 46, alignment: .trailing)
                }
                Toggle(L10n.tr("Compact toolbar"), isOn: $data.settings.layout.compactToolbar)
            }
        }
    }

    private var startPageContent: some View {
        Group {
            Section(L10n.tr("Background")) {
                Picker(L10n.tr("Background"), selection: $data.settings.startPage.background) {
                    ForEach(StartBackground.allCases) { background in
                        Text(background.title).tag(background)
                    }
                }
                Picker(L10n.tr("Gradient"), selection: $data.settings.startPage.gradient) {
                    ForEach(GradientPreset.allCases) { gradient in
                        Text(gradient.title).tag(gradient)
                    }
                }
                HStack {
                    Text(L10n.tr("Wallpaper"))
                    Spacer()
                    Text(WallpaperStore.displayName(for: data.settings.startPage.wallpaperPath))
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .foregroundStyle(theme.textSecondary)
                    Button(L10n.tr("Choose…")) { chooseWallpaper() }
                    if !data.settings.startPage.wallpaperPath.isEmpty {
                        Button(L10n.tr("Remove"), role: .destructive) { removeWallpaper() }
                    }
                }
                if data.settings.startPage.background == .wallpaper {
                    Picker(L10n.tr("Wallpaper fit"), selection: $data.settings.startPage.wallpaperFit) {
                        ForEach(WallpaperFit.allCases) { fit in
                            Text(fit.title).tag(fit)
                        }
                    }
                    Picker(L10n.tr("Text color"), selection: $data.settings.startPage.wallpaperTextColor) {
                        ForEach(StartPageTextColor.allCases) { color in
                            Text(color.title).tag(color)
                        }
                    }
                    HStack {
                        Text(L10n.tr("Blur"))
                        Slider(value: $data.settings.startPage.wallpaperBlur, in: 0...40, step: 1)
                        Text("\(Int(data.settings.startPage.wallpaperBlur))")
                            .monospacedDigit()
                            .frame(width: 34, alignment: .trailing)
                    }
                    HStack {
                        Text(L10n.tr("Dim"))
                        Slider(value: $data.settings.startPage.wallpaperDim, in: 0...0.9, step: 0.05)
                        Text("\(Int(data.settings.startPage.wallpaperDim * 100))%")
                            .monospacedDigit()
                            .frame(width: 40, alignment: .trailing)
                    }
                    Toggle(L10n.tr("Parallax on hover"), isOn: $data.settings.startPage.parallax)
                    Text(L10n.tr("You can also drag an image onto the start page to use it as wallpaper."))
                        .font(.caption)
                        .foregroundStyle(theme.textSecondary)
                }
            }

            Section(L10n.tr("Clock")) {
                Toggle(L10n.tr("Show clock"), isOn: $data.settings.startPage.showClock)
                if data.settings.startPage.showClock {
                    Picker(L10n.tr("Clock format"), selection: $data.settings.startPage.clockFormat) {
                        ForEach(ClockFormat.allCases) { format in
                            Text(format.title).tag(format)
                        }
                    }
                    Toggle(L10n.tr("Show seconds"), isOn: $data.settings.startPage.showSeconds)
                    Toggle(L10n.tr("Show date"), isOn: $data.settings.startPage.showDate)
                    TextField(L10n.tr("Greeting name"), text: $data.settings.startPage.greetingName)
                }
            }

            Section(L10n.tr("Content")) {
                Toggle(L10n.tr("Show search field"), isOn: $data.settings.startPage.showSearchField)
                Toggle(L10n.tr("Show quick links"), isOn: $data.settings.startPage.showQuickLinks)
                if data.settings.startPage.showQuickLinks {
                    Picker(L10n.tr("Quick links source"), selection: $data.settings.startPage.quickLinksSource) {
                        ForEach(QuickLinksSource.allCases) { source in
                            Text(source.title).tag(source)
                        }
                    }
                    if data.settings.startPage.quickLinksSource == .bookmarks {
                        Stepper(
                            L10n.format("Quick links: %d", Int32(data.settings.startPage.quickLinkCount)),
                            value: $data.settings.startPage.quickLinkCount,
                            in: 0...24
                        )
                    } else {
                        customQuickLinksEditor
                    }
                }
                Toggle(L10n.tr("Show recent history"), isOn: $data.settings.startPage.showRecentHistory)
                if data.settings.startPage.showRecentHistory {
                    Stepper(
                        L10n.format("Recent history: %d", Int32(data.settings.startPage.recentHistoryCount)),
                        value: $data.settings.startPage.recentHistoryCount,
                        in: 0...12
                    )
                }
            }
        }
    }

    private var customQuickLinksEditor: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach($data.settings.startPage.customQuickLinks) { $link in
                HStack(spacing: 6) {
                    TextField(L10n.tr("Title"), text: $link.title)
                        .frame(width: 110)
                    TextField(L10n.tr("URL"), text: $link.urlString)
                    Button {
                        data.settings.startPage.customQuickLinks.removeAll { $0.id == link.id }
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless)
                    .help(L10n.tr("Remove"))
                }
            }
            Button(L10n.tr("Add Link")) {
                data.settings.startPage.customQuickLinks.append(QuickLink(title: "", urlString: ""))
            }
        }
        .padding(.vertical, 2)
    }

    private var searchContent: some View {
        Section(L10n.tr("Search")) {
            Picker(L10n.tr("Search engine"), selection: $data.settings.searchEngine) {
                ForEach(SearchEngine.allCases) { engine in
                    Text(engine.displayName).tag(engine)
                }
            }
            if data.settings.searchEngine == .custom {
                TextField(L10n.tr("Custom search URL"), text: $data.settings.customSearchURL)
                Text(L10n.tr("Use %s or {query} where the search term should go."))
                    .font(.caption)
                    .foregroundStyle(theme.textSecondary)
            }
        }
    }

    private var performanceContent: some View {
        Section(L10n.tr("Performance")) {
            Toggle(L10n.tr("Discard inactive tabs"), isOn: Binding(
                get: { data.settings.discardDelay > 0 },
                set: { data.settings.discardDelay = $0 ? 60 : 0 }
            ))
            if data.settings.discardDelay > 0 {
                HStack {
                    Text(L10n.tr("Delay"))
                    Slider(value: $data.settings.discardDelay, in: 10...300, step: 10)
                    Text("\(Int(data.settings.discardDelay))s")
                        .monospacedDigit()
                        .frame(width: 42, alignment: .trailing)
                }
            }
            Text(L10n.tr("Discarded tabs stay in the tab bar and reload when selected."))
                .font(.caption)
                .foregroundStyle(theme.textSecondary)
        }
    }

    private var contentContent: some View {
        Section(L10n.tr("Content")) {
            Toggle(L10n.tr("Enable ad & tracker blocking"), isOn: $data.settings.enableAdBlock)
                .onChange(of: data.settings.enableAdBlock) { _, _ in
                    app.applyBlockerToAllTabs()
                }
            Toggle(L10n.tr("Enable userscripts"), isOn: $data.settings.enableUserscripts)
            Button(L10n.tr("Open Userscripts Folder")) {
                openUserscriptsFolder()
            }
            Text("~/Library/Application Support/UFbrowser/userscripts")
                .font(.caption)
                .foregroundStyle(theme.textSecondary)
        }
    }

    private var networkContent: some View {
        Group {
            Section(L10n.tr("DNS")) {
                Toggle(L10n.tr("Use custom DNS"), isOn: $data.settings.dns.enabled)
                    .onChange(of: data.settings.dns.enabled) { _, _ in
                        app.applyDNSSettings()
                    }
                Picker(L10n.tr("DNS method"), selection: $data.settings.dns.mode) {
                    ForEach(DNSMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .disabled(!data.settings.dns.enabled)
                .onChange(of: data.settings.dns.mode) { _, _ in
                    app.applyDNSSettings()
                }

                if data.settings.dns.mode == .plain {
                    TextField(L10n.tr("DNS server IP"), text: $data.settings.dns.server)
                        .textFieldStyle(.roundedBorder)
                        .disabled(!data.settings.dns.enabled)
                        .onSubmit { app.applyDNSSettings() }
                    HStack {
                        Button("Google 8.8.8.8") { setDNSServer("8.8.8.8") }
                        Button("Cloudflare 1.1.1.1") { setDNSServer("1.1.1.1") }
                        Button("Quad9 9.9.9.9") { setDNSServer("9.9.9.9") }
                    }
                    .buttonStyle(.bordered)
                    .disabled(!data.settings.dns.enabled)
                    Text(L10n.tr("Plain DNS is not encrypted."))
                        .font(.caption)
                        .foregroundStyle(theme.textSecondary)
                } else {
                    TextField(L10n.tr("DoH URL"), text: $data.settings.dns.dohURL)
                        .textFieldStyle(.roundedBorder)
                        .disabled(!data.settings.dns.enabled)
                        .onSubmit { app.applyDNSSettings() }
                    HStack {
                        Button("Cloudflare") { setDoHURL("https://cloudflare-dns.com/dns-query") }
                        Button("Google") { setDoHURL("https://dns.google/dns-query") }
                        Button("Quad9") { setDoHURL("https://dns.quad9.net/dns-query") }
                    }
                    .buttonStyle(.bordered)
                    .disabled(!data.settings.dns.enabled)
                    Toggle(L10n.tr("Fall back to system DNS"), isOn: $data.settings.dns.fallbackToSystem)
                        .disabled(!data.settings.dns.enabled)
                        .onChange(of: data.settings.dns.fallbackToSystem) { _, _ in
                            app.applyDNSSettings()
                        }
                }

                Button(L10n.tr("Apply DNS Settings")) {
                    app.applyDNSSettings()
                }
                .disabled(!data.settings.dns.enabled)
                if let port = app.dnsProxyPort {
                    Label(L10n.format("Local proxy: 127.0.0.1:%d", Int32(port)), systemImage: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
                if let error = app.dnsError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                Text(L10n.tr("DNS applies to browser traffic only. Reload open pages after changing it."))
                    .font(.caption)
                    .foregroundStyle(theme.textSecondary)
            }
        }
    }

    private var notificationsContent: some View {
        Group {
            Section(L10n.tr("Notifications")) {
                Toggle(L10n.tr("Show notifications"), isOn: $data.settings.notifications.enabled)
                Picker(L10n.tr("Position"), selection: $data.settings.notifications.position) {
                    ForEach(NotificationPosition.allCases) { position in
                        Text(position.title).tag(position)
                    }
                }
                .pickerStyle(.segmented)
                .disabled(!data.settings.notifications.enabled)
                Text(L10n.tr("Cards appear over the browser window."))
                    .font(.caption)
                    .foregroundStyle(theme.textSecondary)
            }

            Section(L10n.tr("Previous Session")) {
                Toggle(L10n.tr("Show restore card on launch"), isOn: $data.settings.notifications.showRestorePrompt)
                    .disabled(!data.settings.notifications.enabled)
                Toggle(L10n.tr("Hide restore card automatically"), isOn: $data.settings.notifications.autoHideRestorePrompt)
                    .disabled(!data.settings.notifications.enabled || !data.settings.notifications.showRestorePrompt)
                if data.settings.notifications.autoHideRestorePrompt {
                    HStack {
                        Text(L10n.tr("Delay"))
                        Slider(value: $data.settings.notifications.restoreAutoHideDelay, in: 5...120, step: 5)
                        Text("\(Int(data.settings.notifications.restoreAutoHideDelay))s")
                            .monospacedDigit()
                            .frame(width: 42, alignment: .trailing)
                    }
                    .disabled(!data.settings.notifications.enabled || !data.settings.notifications.showRestorePrompt)
                }
                if let snapshot = app.pendingRestore {
                    HStack {
                        Text(L10n.format("%d tabs", Int32(snapshot.tabs.count)))
                            .font(.caption)
                            .foregroundStyle(theme.textSecondary)
                        Spacer(minLength: 0)
                        Button(L10n.tr("Restore Now")) {
                            app.restorePreviousSession()
                        }
                        Button(L10n.tr("Discard"), role: .destructive) {
                            app.dismissRestorePrompt()
                        }
                    }
                } else {
                    Text(L10n.tr("No previous session to restore."))
                        .font(.caption)
                        .foregroundStyle(theme.textSecondary)
                }
                Text(L10n.tr("If the restore card is hidden, use Tabs > Restore Previous Session."))
                    .font(.caption)
                    .foregroundStyle(theme.textSecondary)
            }

            Section(L10n.tr("Updates")) {
                Toggle(L10n.tr("Show update card"), isOn: $data.settings.notifications.showUpdateBanner)
                    .disabled(!data.settings.notifications.enabled)
                Toggle(L10n.tr("Hide update card automatically"), isOn: $data.settings.notifications.autoHideUpdateBanner)
                    .disabled(!data.settings.notifications.enabled || !data.settings.notifications.showUpdateBanner)
                if data.settings.notifications.autoHideUpdateBanner {
                    HStack {
                        Text(L10n.tr("Delay"))
                        Slider(value: $data.settings.notifications.updateAutoHideDelay, in: 5...120, step: 5)
                        Text("\(Int(data.settings.notifications.updateAutoHideDelay))s")
                            .monospacedDigit()
                            .frame(width: 42, alignment: .trailing)
                    }
                    .disabled(!data.settings.notifications.enabled || !data.settings.notifications.showUpdateBanner)
                }
                Text(L10n.tr("Update installs remain available in Advanced."))
                    .font(.caption)
                    .foregroundStyle(theme.textSecondary)
            }
        }
    }

    private var advancedContent: some View {
        Group {
            Section(L10n.tr("Advanced")) {
                TextField(L10n.tr("Custom user agent"), text: $data.settings.customUserAgent)
                Button(L10n.tr("Open Settings Folder")) {
                    NSWorkspace.shared.open(JSONFile.supportDirectory)
                }
                Text("~/Library/Application Support/UFbrowser")
                    .font(.caption)
                    .foregroundStyle(theme.textSecondary)
            }

            Section(L10n.tr("Updates")) {
                Toggle(L10n.tr("Check for updates automatically"), isOn: $data.settings.updates.autoCheck)
                TextField(L10n.tr("GitHub repository (owner/repo)"), text: $data.settings.updates.repository)
                    .textFieldStyle(.roundedBorder)
                Button(L10n.tr("Check Now")) {
                    app.checkForUpdates()
                }
                .disabled(updater.isChecking || data.settings.updates.repository.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if updater.isChecking {
                    ProgressView()
                        .controlSize(.small)
                }
                if let status = updater.status {
                    Text(status)
                        .font(.caption)
                        .foregroundStyle(theme.textSecondary)
                }
                if let release = updater.availableRelease {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L10n.format("Version %@", release.version))
                            .font(.headline)
                        if !release.notes.isEmpty {
                            Text(release.notes)
                                .font(.caption)
                                .lineLimit(3)
                        }
                        HStack {
                            Button(L10n.tr("Download & Install")) {
                                updater.install(release)
                            }
                            .disabled(updater.isInstalling)
                            Button(L10n.tr("Later")) {
                                updater.dismissUpdate()
                            }
                        }
                    }
                }
                if updater.isInstalling {
                    ProgressView()
                        .controlSize(.small)
                }
                if let error = updater.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                Text(L10n.tr("Uses GitHub Releases. ZIP assets can be installed automatically."))
                    .font(.caption)
                    .foregroundStyle(theme.textSecondary)
            }
        }
    }

    private func setDoHURL(_ value: String) {
        data.settings.dns.dohURL = value
        app.applyDNSSettings()
    }

    private func setDNSServer(_ value: String) {
        data.settings.dns.server = value
        app.applyDNSSettings()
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

        do {
            let path = try WallpaperStore.importImage(from: url)
            if !data.settings.startPage.wallpaperPath.isEmpty {
                WallpaperStore.remove(at: data.settings.startPage.wallpaperPath)
            }
            data.settings.startPage.wallpaperPath = path
            data.settings.startPage.background = .wallpaper
        } catch {
            wallpaperError = error.localizedDescription
        }
    }

    private func removeWallpaper() {
        WallpaperStore.remove(at: data.settings.startPage.wallpaperPath)
        data.settings.startPage.wallpaperPath = ""
        if data.settings.startPage.background == .wallpaper {
            data.settings.startPage.background = .gradient
        }
    }

    private func openUserscriptsFolder() {
        let dir = JSONFile.supportDirectory.appendingPathComponent("userscripts", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        NSWorkspace.shared.open(dir)
    }
}
