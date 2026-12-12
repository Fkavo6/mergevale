import SwiftUI

/// The notice just above the board: a gold gradient for good news, dark for a problem. The board view keeps its space, so the
/// board does not jump. It clears itself after `GameModel.noticeSeconds`, and VoiceOver reads it out when it appears.
struct NoticeBanner: View {
    let notice: Notice?
    /// Called with the notice's id once its time is up.
    let onExpire: (Int) -> Void

    /// Two lines of bold text and their padding. The text grows with the reader's text size up to the largest standard
    /// size, where two lines still fit; past that VoiceOver and the accessibility label carry the whole text.
    static let height: CGFloat = 52

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)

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
            .font(Typeface.scaled(Typeface.bold, size: 16, relativeTo: .subheadline))
            .lineLimit(2)
            .minimumScaleFactor(0.7)
            .multilineTextAlignment(.center)
            .foregroundStyle(good ? Palette.ink : .white)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(background(good: good))
            // One element that reads the text, so the icon is not read out by its symbol name.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(notice.text)
            .accessibilityAddTraits(.isStaticText)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    /// Good news is a gold gradient with a thin white highlight along its top edge; a problem is flat and dark. Both
    /// have a neutral shadow.
    @ViewBuilder
    private func background(good: Bool) -> some View {
        if good {
            shape
                .fill(LinearGradient(colors: [Palette.bannerTop, Palette.bannerBottom], startPoint: .top, endPoint: .bottom))
                .overlay(
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(0.7), .white.opacity(0)],
                            startPoint: .top,
                            endPoint: UnitPoint(x: 0.5, y: 0.25)
                        ),
                        lineWidth: 1
                    )
                )
                .shadow(color: .black.opacity(0.2), radius: 5, y: 3)
        } else {
            shape
                .fill(Palette.problem)
                .shadow(color: .black.opacity(0.2), radius: 5, y: 3)
        }
    }

    private func symbol(for kind: Notice.Kind) -> String {
        switch kind {
        case .readyForTown: return "star.fill"
        case .newPiece: return "sparkles"
        case .boardFull: return "square.grid.3x3.fill"
        case .saveFailed: return "exclamationmark.triangle.fill"
        case .townNews: return "house.fill"
        case .notAllowed: return "hand.raised.fill"
        }
    }
}
