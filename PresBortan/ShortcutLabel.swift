import SwiftUI

struct ShortcutLabel: View {
    let title: LocalizedStringKey
    let key: String
    let detail: LocalizedStringKey

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(title)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(key)
                .font(.title3.monospaced())
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(.quaternary, in: .rect(cornerRadius: 6))
                .accessibilityLabel(detail)
        }
    }
}
