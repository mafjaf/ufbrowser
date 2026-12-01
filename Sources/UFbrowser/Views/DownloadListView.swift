import SwiftUI
import AppKit

struct DownloadListView: View {
    @ObservedObject var downloads: DownloadManager

    var body: some View {
        if downloads.items.isEmpty {
            VStack(spacing: 8) {
                Spacer()
                Image(systemName: "arrow.down.circle")
                    .font(.system(size: 26))
                    .foregroundStyle(.secondary)
                Text(L10n.tr("No downloads yet"))
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 1) {
                    ForEach(downloads.items) { item in
                        DownloadRow(item: item, downloads: downloads)
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
}

private struct DownloadRow: View {
    @Environment(\.browserTheme) private var theme
    let item: DownloadItem
    @ObservedObject var downloads: DownloadManager

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundStyle(iconColor)
                .frame(width: 16)

            VStack(alignment: .leading, spacing: 3) {
                Text(item.filename)
                    .font(.system(size: 12))
                    .lineLimit(1)

                if item.state == .downloading {
                    ProgressView(value: item.progress)
                        .progressViewStyle(.linear)
                        .controlSize(.small)
                } else {
                    Text(subtitle)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 4)

            if item.state == .downloading {
                Button {
                    downloads.cancel(item)
                } label: {
                    Image(systemName: "xmark.circle")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            } else if item.state == .completed {
                Button {
                    if let url = item.localURL {
                        NSWorkspace.shared.open(url)
                    }
                } label: {
                    Image(systemName: "folder")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .onTapGesture {
            if item.state == .completed, let url = item.localURL {
                NSWorkspace.shared.open(url)
            }
        }
    }

    private var icon: String {
        switch item.state {
        case .downloading: return "arrow.down.circle"
        case .completed: return "checkmark.circle.fill"
        case .failed: return "exclamationmark.triangle.fill"
        case .cancelled: return "xmark.circle"
        }
    }

    private var iconColor: Color {
        switch item.state {
        case .downloading: return theme.accent
        case .completed: return .green
        case .failed: return .red
        case .cancelled: return .secondary
        }
    }

    private var subtitle: String {
        switch item.state {
        case .downloading:
            return ByteCountFormatter.string(fromByteCount: item.receivedBytes, countStyle: .file)
        case .completed:
            return ByteCountFormatter.string(fromByteCount: item.receivedBytes, countStyle: .file)
        case .failed:
            return item.errorMessage.isEmpty ? L10n.tr("Failed") : item.errorMessage
        case .cancelled:
            return L10n.tr("Cancelled")
        }
    }
}
