import Foundation

enum FocusSessionReconciliationDecision: Equatable {
    case keepLocal
    case promoteLocal
    case adoptRemote
    case applyQueuedStop
    case applyQueuedExtend
    case discardStaleCommand
    case reconcileExpiry
}

enum FocusSessionReconciliation {
    static func decision(
        local: SharedTimerState?,
        remote: SharedTimerState?,
        queuedCommand: FocusSessionCommand?,
        now: Date
    ) -> FocusSessionReconciliationDecision {
        if let remote, remote.isActive, let endTime = remote.endTime, endTime <= now {
            return .reconcileExpiry
        }

        if let queuedCommand,
           queuedCommand.kind == .stop || queuedCommand.kind == .extend,
           let remote,
           remote.isActive {
            guard queuedCommand.expectedSessionId == remote.sessionId else {
                return .discardStaleCommand
            }
            if let expectedVersion = queuedCommand.expectedVersion,
               expectedVersion != remote.stateVersion {
                return .discardStaleCommand
            }
            return queuedCommand.kind == .stop ? .applyQueuedStop : .applyQueuedExtend
        }

        if let local, local.isActive, let remote, remote.isActive {
            if local.sessionId != remote.sessionId {
                return .keepLocal
            }
            return remote.stateVersion >= local.stateVersion ? .adoptRemote : .keepLocal
        }

        if let remote, remote.isActive {
            return .adoptRemote
        }

        if let local, local.isActive {
            return .promoteLocal
        }

        return .keepLocal
    }
}
