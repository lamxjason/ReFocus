import Combine
import Foundation

enum OnboardingStep: Int, CaseIterable {
    case blockers = 1
    case permission = 2
}

@MainActor
final class OnboardingModel: ObservableObject {
    @Published private(set) var step: OnboardingStep

    init(initialStep: OnboardingStep = .blockers) {
        step = OnboardingStep(rawValue: initialStep.rawValue) ?? .blockers
    }

    func go(to step: OnboardingStep) {
        self.step = step
    }
}
