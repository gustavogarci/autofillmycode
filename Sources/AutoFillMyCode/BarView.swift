import SwiftUI

enum BarState: Equatable {
    case ready
    /// How many digits have been typed so far.
    case filling(Int)
    case done
    case problem(String)
}

extension Color {
    static let brandTop = Color(red: 0.36, green: 0.37, blue: 0.94)
    static let brandBottom = Color(red: 0.21, green: 0.22, blue: 0.58)
    static let brandGreen = Color(red: 0.18, green: 0.89, blue: 0.56)
}

/// What the bar looks like. It shows progress, never the digits themselves.
struct BarView: View {
    let state: BarState

    var body: some View {
        HStack(spacing: 10) {
            if case .problem = state {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.yellow)
            } else {
                Boxes(filled: filled, isDone: state == .done)
            }
            Text(label).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
            if state == .ready {
                Text("⌘↩")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 5))
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 38)
        .background(LinearGradient(colors: [.brandTop, .brandBottom], startPoint: .top, endPoint: .bottom), in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.2)))
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityAddTraits(.isButton)
    }

    private var filled: Int {
        switch state {
        case .filling(let count): count
        case .done: 6
        default: 0
        }
    }

    private var label: String {
        switch state {
        case .ready: "Fill my code"
        case .filling: "Filling…"
        case .done: "Filled"
        case .problem(let text): text
        }
    }
}

private struct Boxes: View {
    let filled: Int
    let isDone: Bool

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<6, id: \.self) { index in
                let isCheck = isDone && index == 5
                RoundedRectangle(cornerRadius: 3.5)
                    .fill(isCheck ? Color.brandGreen : .white.opacity(index < filled ? 0.95 : 0.12))
                    .strokeBorder(.white.opacity(index < filled ? 0 : 0.55), lineWidth: 1)
                    .frame(width: 13, height: 16)
                    .overlay {
                        if isCheck {
                            Image(systemName: "checkmark").font(.system(size: 8, weight: .black)).foregroundStyle(.black.opacity(0.75))
                        } else if index < filled {
                            Circle().fill(Color.brandBottom).frame(width: 4.5)
                        }
                    }
            }
        }
    }
}
