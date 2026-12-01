import SwiftUI
import AppKit

struct SidebarView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.browserTheme) private var theme
    @ObservedObject var data: BrowserData
    @ObservedObject var downloads: DownloadManager

    var body: some View {
        VStack(spacing: 0) {
            Picker("", selection: $app.sidebarSection) {
                ForEach(SidebarSection.allCases) { section in
                    Image(systemName: section.icon).tag(section)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(8)
            .onChange(of: app.sidebarSection) { _, newValue in
                data.settings.layout.librarySection = newValue
            }

            Divider()

            LibraryContentView(section: app.sidebarSection, data: data, downloads: downloads)
        }
        .background(theme.sidebar)
    }
}

struct LibraryContentView: View {
    @EnvironmentObject var app: AppState
    let section: SidebarSection
    @ObservedObject var data: BrowserData
    @ObservedObject var downloads: DownloadManager

    var body: some View {
        switch section {
        case .bookmarks:
            bookmarkList
        case .history:
            historyList
        case .downloads:
            DownloadListView(downloads: downloads)
        }
    }

    @ViewBuilder
    private var bookmarkList: some View {
        if data.bookmarks.isEmpty {
            emptyState(L10n.tr("No bookmarks yet"), "star")
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 1) {
                    ForEach(data.bookmarks) { bookmark in
                        row(
                            icon: "book.fill",
                            title: bookmark.title,
                            subtitle: bookmark.urlString,
                            action: { app.openInCurrentTab(bookmark.urlString) },
                            delete: { app.removeBookmark(bookmark) }
                        )
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    @ViewBuilder
    private var historyList: some View {
        if data.history.isEmpty {
            emptyState(L10n.tr("No history yet"), "clock")
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 1) {
                    ForEach(data.history) { entry in
                        row(
                            icon: "clock",
                            title: entry.title,
                            subtitle: entry.urlString,
                            action: { app.openInCurrentTab(entry.urlString) },
                            delete: { data.removeHistory(entry) }
                        )
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    private func row(
        icon: String,
        title: String,
        subtitle: String,
        action: @escaping () -> Void,
        delete: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .frame(width: 14)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 12))
                    .lineLimit(1)
                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            Button(action: delete) {
                Image(systemName: "trash")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help(L10n.tr("Remove"))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .contentShape(Rectangle())
        .onTapGesture(perform: action)
    }

    private func emptyState(_ message: String, _ icon: String) -> some View {
        VStack(spacing: 8) {
            Spacer()
            Image(systemName: icon)
                .font(.system(size: 26))
                .foregroundStyle(.secondary)
            Text(message)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
