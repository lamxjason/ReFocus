import Foundation

/// Mac app termination is in-process. The Network Filter can survive Quit.
/// Never claim “stay blocked until this ends” when apps need ReFocus open.
public enum MacBackgroundWhenPlanner {
    public static let loginRelaunchTitle = "Open at login"
    public static let loginRelaunchDetail = "Work Hours can start after a restart. Quit still lifts apps."
    public static let guardNeedsProcessCopy = "Guard times stay on while ReFocus is open."

    public static func websitesSurviveQuit(
        filterEnabled: Bool,
        blockingIsActive: Bool
    ) -> Bool {
        filterEnabled && blockingIsActive
    }

    public static func shouldRegisterLoginRelaunch(userEnabled: Bool) -> Bool {
        userEnabled
    }
}
