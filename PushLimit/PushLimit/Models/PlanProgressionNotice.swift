import Foundation

/// One closed training week, kept so a new calendar week cannot erase the reps
/// the progression check still needs to judge.
struct ClosedWeekSnapshot: Codable, Equatable {
    var weekStart: Date
    var pushupsCompleted: Int
    var situpsCompleted: Int
    var squatsCompleted: Int
    var pushupsGoal: Int
    var situpsGoal: Int
    var squatsGoal: Int

    init(progress: WeeklyProgress, goals: WeeklyGoals) {
        weekStart = progress.weekStartDate
        pushupsCompleted = progress.pushupsCompleted
        situpsCompleted = progress.situpsCompleted
        squatsCompleted = progress.squatsCompleted
        pushupsGoal = goals.pushups
        situpsGoal = goals.situps
        squatsGoal = goals.squats
    }

    /// Same ratio the plan uses: push-ups, core, and legs over those three goals.
    var completionRate: Double {
        let goal = pushupsGoal + situpsGoal + squatsGoal
        guard goal > 0 else { return 0 }
        let done = pushupsCompleted + situpsCompleted + squatsCompleted
        return min(Double(done) / Double(goal), 1)
    }
}

enum PlanWeekClock {
    static func weekStart(for date: Date, calendar: Calendar) -> Date {
        calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? calendar.startOfDay(for: date)
    }
}

/// What the weekly check does to the plan. Matches the thresholds in `WorkoutViewModel`.
struct PlanProgressionAction: Equatable {
    var advancesWeek: Bool
    var goalMultiplier: Double

    static func decide(completionRate: Double, currentWeek: Int) -> PlanProgressionAction {
        if currentWeek >= 6 {
            if completionRate >= 0.9 {
                return PlanProgressionAction(advancesWeek: false, goalMultiplier: 1.1)
            } else if completionRate >= 0.7 {
                return PlanProgressionAction(advancesWeek: false, goalMultiplier: 1.0)
            } else {
                return PlanProgressionAction(advancesWeek: false, goalMultiplier: 0.9)
            }
        }

        if completionRate >= 0.9 {
            return PlanProgressionAction(advancesWeek: true, goalMultiplier: 1.05)
        } else if completionRate >= 0.7 {
            return PlanProgressionAction(advancesWeek: true, goalMultiplier: 1.0)
        } else if completionRate >= 0.5 {
            return PlanProgressionAction(advancesWeek: false, goalMultiplier: 1.0)
        } else {
            return PlanProgressionAction(advancesWeek: false, goalMultiplier: 0.9)
        }
    }
}

enum PlanGoalAdjustment: Equatable {
    case raised
    case held
    case eased
}

/// Home card for the latest weekly plan decision. Dismissing removes it.
struct PlanProgressionNotice: Codable, Equatable, Identifiable {
    var id: String
    var decidedAt: Date
    var judgedWeekStart: Date
    var completionRate: Double
    var previousWeek: Int
    var newWeek: Int
    var previousPhase: String
    var newPhase: String
    var goalMultiplier: Double
    var advancesWeek: Bool

    var completionPercent: Int {
        Int((completionRate * 100).rounded())
    }

    var goalChangePercent: Int {
        Int((abs(goalMultiplier - 1) * 100).rounded())
    }

    var adjustment: PlanGoalAdjustment {
        if goalMultiplier > 1.001 { return .raised }
        if goalMultiplier < 0.999 { return .eased }
        return .held
    }

    var symbolName: String {
        switch adjustment {
        case .raised: return "arrow.up.circle.fill"
        case .eased: return "arrow.down.circle.fill"
        case .held: return advancesWeek ? "flag.fill" : "pause.circle.fill"
        }
    }

    func title(tone: FeedbackTone) -> String {
        switch (tone, advancesWeek, adjustment) {
        case (.supportive, true, _):
            return "Week \(newWeek)"
        case (.supportive, false, .raised):
            return "Goal raised"
        case (.supportive, false, .held):
            return "Staying on week \(newWeek)"
        case (.supportive, false, .eased):
            return "Goal eased"
        case (.disciplined, true, .raised):
            return "Week \(newWeek). Goal up."
        case (.disciplined, true, .held):
            return "Week \(newWeek). Goal stays."
        case (.disciplined, true, .eased):
            return "Week \(newWeek). Goal down."
        case (.disciplined, false, .raised):
            return "Goal up."
        case (.disciplined, false, .held):
            return "Week \(newWeek) stays."
        case (.disciplined, false, .eased):
            return "Goal down."
        }
    }

    func message(tone: FeedbackTone) -> String {
        let percent = completionPercent
        let weekOf = Self.weekOfLabel(judgedWeekStart)
        let phaseChanged = previousPhase != newPhase

        if tone == .supportive {
            return supportiveMessage(
                percent: percent,
                weekOf: weekOf,
                phaseChanged: phaseChanged
            )
        }
        return disciplinedMessage(
            percent: percent,
            weekOf: weekOf,
            phaseChanged: phaseChanged
        )
    }

    private func supportiveMessage(percent: Int, weekOf: String, phaseChanged: Bool) -> String {
        let finished = "You finished \(percent)% of the week of \(weekOf)"
        switch (advancesWeek, adjustment, phaseChanged) {
        case (true, .raised, true):
            return "\(finished), so the plan moves to \(newPhase) and the weekly goal is \(goalChangePercent)% higher."
        case (true, .raised, false):
            return "\(finished), so you move to week \(newWeek), still \(newPhase), and the weekly goal is \(goalChangePercent)% higher."
        case (true, .held, true):
            return "\(finished). That's enough to move into \(newPhase). The goal stays the same until you clear 90%."
        case (true, .held, false):
            return "\(finished). That's enough to move to week \(newWeek), still \(newPhase). The goal stays the same until you clear 90%."
        case (true, .eased, _):
            return "\(finished). The plan moves to week \(newWeek), and the weekly goal is \(goalChangePercent)% lighter."
        case (false, .raised, _):
            return "\(finished). \(newPhase) stays, and the weekly goal is \(goalChangePercent)% higher."
        case (false, .held, _):
            if previousWeek >= 6 {
                return "\(finished). \(newPhase) and the goal stay put. 90% raises it."
            }
            return "\(finished). The plan stays in \(newPhase) until you clear 70%."
        case (false, .eased, _):
            if previousWeek >= 6 {
                return "\(finished), so the goal is \(goalChangePercent)% lighter. \(newPhase) stays. 70% holds the goal, and 90% raises it."
            }
            return "\(finished), so this week's goal is \(goalChangePercent)% lighter. You're still in \(newPhase). 50% holds the goal, and 70% moves the week forward."
        }
    }

    private func disciplinedMessage(percent: Int, weekOf: String, phaseChanged: Bool) -> String {
        let finished = "\(percent)% for the week of \(weekOf)."
        switch (advancesWeek, adjustment, phaseChanged) {
        case (true, .raised, true):
            return "\(finished) \(newPhase). Goal up \(goalChangePercent)%. That was the 90% bar."
        case (true, .raised, false):
            return "\(finished) Week \(newWeek), still \(newPhase). Goal up \(goalChangePercent)%. That was the 90% bar."
        case (true, .held, true):
            return "\(finished) \(newPhase). Goal stays. 90% raises it."
        case (true, .held, false):
            return "\(finished) Week \(newWeek), still \(newPhase). Goal stays. 90% raises it."
        case (true, .eased, _):
            return "\(finished) Week \(newWeek). Goal down \(goalChangePercent)%."
        case (false, .raised, _):
            return "\(finished) Goal up \(goalChangePercent)%. \(newPhase) stays."
        case (false, .held, _):
            if previousWeek >= 6 {
                return "\(finished) Goal stays. 90% raises it."
            }
            return "\(finished) \(newPhase) stays. 70% moves the week forward."
        case (false, .eased, _):
            if previousWeek >= 6 {
                return "\(finished) Goal down \(goalChangePercent)%. Under 70% lightens it. \(newPhase) stays."
            }
            return "\(finished) Goal down \(goalChangePercent)%. Under 50% lightens it. \(newPhase) stays."
        }
    }

    private static func weekOfLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.setLocalizedDateFormatFromTemplate("MMMd")
        return formatter.string(from: date)
    }
}
