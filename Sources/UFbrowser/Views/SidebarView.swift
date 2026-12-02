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
    @Environment(\.browserTheme) private var theme
    let section: SidebarSection
    @ObservedObject var data: BrowserData
    @ObservedObject var downloads: DownloadManager

    @State private var query = ""
    @State private var confirmClear = false

    var body: some View {
        VStack(spacing: 0) {
            if section != .downloads {
                searchBar
                Divider().opacity(0.5)
            }
            content
        }
        .alert(clearTitle, isPresented: $confirmClear) {
            Button(L10n.tr("Cancel"), role: .cancel) {}
            Button(L10n.tr("Clear"), role: .destructive) { clearCurrentSection() }
        } message: {
            Text(L10n.tr("This cannot be undone."))
        }
        .onChange(of: section) { _, _ in
            query = ""
            confirmClear = false
        }
    }

    @ViewBuilder
    private var content: some View {
        switch section {
        case .bookmarks:
            bookmarkList
        case .history:
            historyList
        case .downloads:
            DownloadListView(downloads: downloads)
        }
    }

    private var searchBar: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 10))
                .foregroundStyle(.secondary)

            TextField(
                section == .bookmarks ? L10n.tr("Search bookmarks") : L10n.tr("Search history"),
                text: $query
            )
            .textFieldStyle(.plain)
            .font(.system(size: 12))

            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            if hasItems {
                Button {
                    confirmClear = true
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help(L10n.tr("Clear All"))
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 30)
        .background(
            RoundedRectangle(cornerRadius: theme.smallCornerRadius)
                .fill(theme.omnibox)
        )
        .overlay(
            RoundedRectangle(cornerRadius: theme.smallCornerRadius)
                .stroke(theme.stroke, lineWidth: 1)
        )
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private var bookmarkList: some View {
        if data.bookmarks.isEmpty {
            emptyState(L10n.tr("No bookmarks yet"), "star")
        } else if filteredBookmarks.isEmpty {
            emptyState(L10n.tr("No matches"), "magnifyingglass")
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 1) {
                    ForEach(filteredBookmarks) { bookmark in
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
        } else if filteredHistory.isEmpty {
            emptyState(L10n.tr("No matches"), "magnifyingglass")
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 1) {
                    ForEach(historyGroups) { group in
                        Text(group.title)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 10)
                            .padding(.top, 8)
                            .padding(.bottom, 2)

                        ForEach(group.entries) { entry in
                            row(
                                icon: "clock",
                                title: entry.title,
                                subtitle: entry.urlString,
                                action: { app.openInCurrentTab(entry.urlString) },
                                delete: { data.removeHistory(entry) }
                            )
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    private var filteredBookmarks: [Bookmark] {
        guard !searchText.isEmpty else { return data.bookmarks }
        return data.bookmarks.filter {
            $0.title.localizedCaseInsensitiveContains(searchText)
                || $0.urlString.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var filteredHistory: [HistoryEntry] {
        guard !searchText.isEmpty else { return data.history }
        return data.history.filter {
            $0.title.localizedCaseInsensitiveContains(searchText)
                || $0.urlString.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var historyGroups: [HistoryGroup] {
        let calendar = Calendar.current
        let groups = Dictionary(grouping: filteredHistory) {
            calendar.startOfDay(for: $0.date)
        }
        return groups.keys.sorted(by: >).map { date in
            HistoryGroup(
                id: date,
                title: dayTitle(for: date),
                entries: (groups[date] ?? []).sorted { $0.date > $1.date }
            )
        }
    }

    private var searchText: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var hasItems: Bool {
        switch section {
        case .bookmarks: return !data.bookmarks.isEmpty
        case .history: return !data.history.isEmpty
        case .downloads: return false
        }
    }

    private var clearTitle: String {
        switch section {
        case .bookmarks: return L10n.tr("Clear all bookmarks?")
        case .history: return L10n.tr("Clear all history?")
        case .downloads: return ""
        }
    }

    private func clearCurrentSection() {
        switch section {
        case .bookmarks:
            app.clearBookmarks()
        case .history:
            data.clearHistory()
        case .downloads:
            break
        }
    }

    private func dayTitle(for date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return L10n.tr("Today")
        }
        if calendar.isDateInYesterday(date) {
            return L10n.tr("Yesterday")
        }
        return date.formatted(.dateTime.year().month(.abbreviated).day())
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

    private struct HistoryGroup: Identifiable {
        let id: Date
        let title: String
        let entries: [HistoryEntry]
    }
}
