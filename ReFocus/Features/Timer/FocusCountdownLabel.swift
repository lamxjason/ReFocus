import SwiftUI

struct FocusCountdownLabel: View {
    let endTime: Date?
    let idleSeconds: Int
    let isActive: Bool
    var font: Font
    var countsDown: Bool = true
    var accessibilitySuffix: String = " remaining"

    var body: some View {
        Group {
            if isActive, endTime != nil {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    labeledText(seconds: seconds(at: context.date))
                }
            } else {
                labeledText(seconds: max(0, idleSeconds))
            }
        }
    }

    private func seconds(at now: Date) -> Int {
        DisplayTickPlanner.remainingSeconds(
            now: now,
            endTime: endTime,
            isActive: isActive,
            idleSeconds: idleSeconds
        )
    }

    private func labeledText(seconds: Int) -> some View {
        let text = DisplayTickPlanner.clockString(remainingSeconds: seconds)
        return Text(text)
            .font(font)
            .monospacedDigit()
            .contentTransition(.numericText(countsDown: countsDown && isActive))
            .accessibilityLabel("\(text)\(accessibilitySuffix)")
    }
}
