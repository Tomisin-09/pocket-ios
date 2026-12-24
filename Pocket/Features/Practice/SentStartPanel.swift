import SwiftUI

/// Start, at the bottom of a page somebody sent you to read (ADR 0393, 0399), with a lock on it and what it needs.
struct SentStartPanel: View {
    enum Kind: String { case routine, exercise }

    let kind: Kind
    let start: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 12) {
            // At the largest sizes the sentence goes into the page, so what was sent keeps the screen and only Start stays.
            if !typeSize.isAccessibilitySize {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: "lock.fill")
                        .foregroundStyle(PocketColor.practice)
                        .accessibilityHidden(true)
                    Self.sentence(for: kind)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Button(action: start) { RoutineStartLabel(systemImage: "lock.fill") }
                .accessibilityLabel("Start \(kind.rawValue)")
                .planLockedValue(true)
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 8)
        .readableWidth()
        .frame(maxWidth: .infinity)
        .background(PocketColor.background)
        .overlay(alignment: .top) {
            Rectangle().fill(PocketColor.surfaceStandard).frame(height: 1)
        }
    }

    static func sentence(for kind: Kind) -> some View {
        Text("Practising is part of the plan. Reading this \(kind.rawValue) and keeping it are free.")
            .font(.futura(.footnote))
            .foregroundStyle(PocketColor.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
