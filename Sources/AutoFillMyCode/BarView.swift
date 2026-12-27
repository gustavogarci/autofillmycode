import SwiftUI

enum BarState: Equatable {
    /// Waiting for a click. Holds the browser's name.
    case ready(String)
    /// How many digits have been typed so far.
    case filling(Int)
    case done
    case problem(String)
}

/// What the bar looks like. It shows progress, never the digits themselves.
struct BarView: View {
    /// Clear space around the bar for its shadow.
    static let margin: CGFloat = 18

    let state: BarState
    /// Changes each time the bar appears, to make the button glow once.
    var entrance = 0
    @State private var isGlowing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 10) {
            switch state {
            case .ready:
                AppIcon()
                message
                button("Fill", showsKeys: true)
            case .filling(let count):
                AppIcon()
                Boxes(filled: count, isDone: false)
                message
            case .done:
                AppIcon()
                Boxes(filled: 6, isDone: true)
                message
            case .problem:
                Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 15)).foregroundStyle(.orange)
                    .padding(.leading, 4)
                message
                button("Try Again", showsKeys: false)
            }
        }
        .padding(.leading, 10)
        .padding(.trailing, hasButton ? 8 : 16)
        .frame(height: 44)
        .background(Color(nsColor: .windowBackgroundColor), in: Capsule())
        .overlay(Capsule().strokeBorder(.primary.opacity(0.14)))
        .background(Capsule().fill(.black.opacity(0.5)).blur(radius: 8).offset(y: 4).opacity(0.6))
        .padding(Self.margin)
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
        .accessibilityAddTraits(.isButton)
        .task(id: entrance) {
            guard entrance > 0, !reduceMotion else { return }
            try? await Task.sleep(for: .seconds(0.35))
            withAnimation(.easeOut(duration: 0.3)) { isGlowing = true }
            try? await Task.sleep(for: .seconds(0.45))
            withAnimation(.easeIn(duration: 0.6)) { isGlowing = false }
        }
    }

    private var message: some View {
        Text(text).font(.system(size: 13, weight: .medium)).foregroundStyle(.primary)
    }

    private func button(_ title: String, showsKeys: Bool) -> some View {
        HStack(spacing: 6) {
            Text(title).font(.system(size: 13, weight: .semibold))
            if showsKeys { Text("⌘↩").font(.system(size: 12)).opacity(0.8) }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 13)
        .frame(height: 28)
        .background(Color.accentColor, in: Capsule())
        .shadow(color: .accentColor.opacity(isGlowing ? 0.9 : 0), radius: isGlowing ? 9 : 0)
    }

    private var hasButton: Bool {
        switch state {
        case .ready, .problem: true
        case .filling, .done: false
        }
    }

    private var text: String {
        switch state {
        case .ready(let browser): "Fill this code in \(browser)?"
        case .filling: "Filling…"
        case .done: "Filled"
        case .problem(let text): text
        }
    }
}

private struct AppIcon: View {
    var body: some View {
        Image(nsImage: NSApp.applicationIconImage).resizable().interpolation(.high).frame(width: 28, height: 28)
    }
}

private struct Boxes: View {
    let filled: Int
    let isDone: Bool

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<6, id: \.self) { index in
                let isFull = index < filled
                let isCheck = isDone && index == 5
                RoundedRectangle(cornerRadius: 3.5)
                    .fill(isCheck ? Color.green : isFull ? .accentColor : .primary.opacity(0.06))
                    .strokeBorder(.primary.opacity(isFull ? 0 : 0.3), lineWidth: 1)
                    .frame(width: 14, height: 17)
                    .overlay {
                        if isCheck {
                            Image(systemName: "checkmark").font(.system(size: 8.5, weight: .black)).foregroundStyle(.white)
                        } else if isFull {
                            Circle().fill(.white).frame(width: 4.5)
                        }
                    }
            }
        }
    }
}
