import SwiftUI

/// The notice just above the board: gold for good news, dark for a problem. The board view keeps its space, so the
/// board does not jump. It clears itself after `GameModel.noticeSeconds`, and VoiceOver reads it out when it appears.
struct NoticeBanner: View {
    let notice: Notice?
    /// Called with the notice's id once its time is up.
    let onExpire: (Int) -> Void

    /// Two lines of bold text and their padding. The text grows with the reader's text size up to the largest standard
    /// size, where two lines still fit; past that VoiceOver and the accessibility label carry the whole text.
    static let height: CGFloat = 52

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)

    var body: some View {
        ZStack {
            if let notice {
                banner(notice)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.85).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.3, bounce: 0.4), value: notice?.id)
        .allowsHitTesting(false)
        .task(id: notice?.id) {
            guard let id = notice?.id else { return }
            try? await Task.sleep(for: .seconds(GameModel.noticeSeconds))
            guard !Task.isCancelled else { return }
            onExpire(id)
        }
        .onChange(of: notice?.id) {
            if let notice {
                AccessibilityNotification.Announcement(notice.text).post()
            }
        }
    }

    private func banner(_ notice: Notice) -> some View {
        let good = notice.kind.isGoodNews
        return Label(notice.text, systemImage: symbol(for: notice.kind))
            .font(.subheadline.weight(.bold))
            .lineLimit(2)
            .minimumScaleFactor(0.7)
            .multilineTextAlignment(.center)
            .foregroundStyle(good ? Palette.ink : .white)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(shape.fill(good ? Palette.topTier : Palette.problem))
            // One element that reads the text, so the icon is not read out by its symbol name.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(notice.text)
            .accessibilityAddTraits(.isStaticText)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private func symbol(for kind: Notice.Kind) -> String {
        switch kind {
        case .readyForTown: return "star.fill"
        case .newPiece: return "sparkles"
        case .boardFull: return "square.grid.3x3.fill"
        case .saveFailed: return "exclamationmark.triangle.fill"
        }
    }
}
