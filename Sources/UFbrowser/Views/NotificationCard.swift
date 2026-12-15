import SwiftUI

struct NotificationCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let actionTitle: String
    let theme: BrowserTheme
    var isActionEnabled: Bool = true
    var isLoading: Bool = false
    let action: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                Circle()
                    .fill(theme.accent.opacity(0.16))
                Circle()
                    .strokeBorder(theme.accent.opacity(0.24), lineWidth: 1)
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(theme.accent)
            }
            .frame(width: 36, height: 36)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 4)

            VStack(alignment: .trailing, spacing: 8) {
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .bold))
                        .frame(width: 18, height: 18)
                        .background(Circle().fill(theme.tabHover))
                        .foregroundStyle(theme.textSecondary)
                }
                .buttonStyle(.plain)

                if isLoading {
                    ProgressView()
                        .controlSize(.small)
                        .frame(height: 20)
                } else {
                    Button(actionTitle, action: action)
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .disabled(!isActionEnabled)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(width: 360, alignment: .leading)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(.regularMaterial)
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(theme.card.opacity(0.55))
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(theme.stroke.opacity(0.9), lineWidth: 1)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(theme.accent.opacity(0.08), lineWidth: 1)
                .padding(1)
        )
        .shadow(color: .black.opacity(0.22), radius: 18, y: 8)
    }
}
