import SwiftUI

/// Horizontal row of filter chips with live counts. Active chip uses the accent gradient.
struct FilterChips: View {
    let clips: [Clip]
    @Binding var active: ClipFilter

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(ClipFilter.allCases) { filter in
                    chip(filter)
                }
            }
            .padding(.horizontal, 11)
        }
    }

    private func chip(_ filter: ClipFilter) -> some View {
        let isActive = active == filter
        let count = filter.count(in: clips)

        return Button {
            withAnimation(Theme.ease(0.3)) { active = filter }
        } label: {
            HStack(spacing: 6) {
                Text(filter.label)
                    .font(.system(size: 12.5, weight: isActive ? .semibold : .medium))
                Text("\(count)")
                    .font(.system(size: 11))
                    .monospacedDigit()
                    .foregroundStyle(isActive ? Color(hex: 0x0D0D14).opacity(0.6) : Theme.ink3)
            }
            .tracking(-0.1)
            .foregroundStyle(isActive ? Color(hex: 0x0D0D14) : Theme.ink2)
            .padding(.horizontal, 11)
            .padding(.vertical, 5)
            .background {
                if isActive {
                    Capsule().fill(Theme.accentGradient)
                        .shadow(color: Color(hex: 0x7C5CFF, alpha: 0.42), radius: 5, y: 2)
                } else {
                    Capsule().fill(Color.white.opacity(0.05))
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.07), lineWidth: 0.5))
                }
            }
        }
        .buttonStyle(.plain)
    }
}
