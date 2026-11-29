//
//  PushLimitTests.swift
//  PushLimitTests
//

import Foundation
import Testing
@testable import PushLimit

struct PlanProgressionTests {

    @Test func decisionThresholdsBeforeTheTopPhase() {
        #expect(PlanProgressionAction.decide(completionRate: 0.9, currentWeek: 2) == PlanProgressionAction(advancesWeek: true, goalMultiplier: 1.05))
        #expect(PlanProgressionAction.decide(completionRate: 0.7, currentWeek: 2) == PlanProgressionAction(advancesWeek: true, goalMultiplier: 1.0))
        #expect(PlanProgressionAction.decide(completionRate: 0.5, currentWeek: 2) == PlanProgressionAction(advancesWeek: false, goalMultiplier: 1.0))
        #expect(PlanProgressionAction.decide(completionRate: 0.49, currentWeek: 4) == PlanProgressionAction(advancesWeek: false, goalMultiplier: 0.9))
    }

    @Test func decisionThresholdsAtTheTopPhase() {
        #expect(PlanProgressionAction.decide(completionRate: 0.9, currentWeek: 6) == PlanProgressionAction(advancesWeek: false, goalMultiplier: 1.1))
        #expect(PlanProgressionAction.decide(completionRate: 0.7, currentWeek: 8) == PlanProgressionAction(advancesWeek: false, goalMultiplier: 1.0))
        #expect(PlanProgressionAction.decide(completionRate: 0.69, currentWeek: 6) == PlanProgressionAction(advancesWeek: false, goalMultiplier: 0.9))
    }

    @Test func closedWeekCompletionUsesTheThreeRepGoals() {
        let snapshot = ClosedWeekSnapshot(
            progress: WeeklyProgress(pushupsCompleted: 90, situpsCompleted: 80, squatsCompleted: 70, weekStartDate: Date(timeIntervalSince1970: 0)),
            goals: WeeklyGoals(pushups: 100, situps: 100, squats: 100)
        )
        #expect(abs(snapshot.completionRate - 0.8) < 0.0001)
    }

    @Test func weekStartMatchesTheCalendarWeek() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = Date(timeIntervalSince1970: 1_764_374_400)
        let expected = calendar.dateInterval(of: .weekOfYear, for: now)?.start
        #expect(PlanWeekClock.weekStart(for: now, calendar: calendar) == expected)
    }

    @Test func supportiveCopyExplainsARaiseIntoANewPhase() {
        let notice = sampleNotice(
            completionRate: 0.92,
            previousWeek: 2,
            newWeek: 3,
            previousPhase: "Foundation Phase (4 sets)",
            newPhase: "Building Phase (3 sets)",
            goalMultiplier: 1.05,
            advancesWeek: true
        )
        let message = notice.message(tone: .supportive)
        #expect(notice.title(tone: .supportive) == "Week 3")
        #expect(message.contains("92%"))
        #expect(message.contains("Building Phase (3 sets)"))
        #expect(message.contains("5% higher"))
    }

    @Test func supportiveCopyExplainsWhyTheWeekDidNotMove() {
        let notice = sampleNotice(
            completionRate: 0.61,
            previousWeek: 2,
            newWeek: 2,
            previousPhase: "Foundation Phase (4 sets)",
            newPhase: "Foundation Phase (4 sets)",
            goalMultiplier: 1,
            advancesWeek: false
        )
        let message = notice.message(tone: .supportive)
        #expect(notice.title(tone: .supportive) == "Staying on week 2")
        #expect(message.contains("61%"))
        #expect(message.contains("70%"))
    }

    @Test func disciplineCopyExplainsAnEasedGoal() {
        let notice = sampleNotice(
            completionRate: 0.4,
            previousWeek: 2,
            newWeek: 2,
            previousPhase: "Foundation Phase (4 sets)",
            newPhase: "Foundation Phase (4 sets)",
            goalMultiplier: 0.9,
            advancesWeek: false
        )
        let message = notice.message(tone: .disciplined)
        #expect(notice.title(tone: .disciplined) == "Goal down.")
        #expect(message.contains("40%"))
        #expect(message.contains("10%"))
        #expect(message.contains("Under 50%"))
    }

    @Test func topPhaseHoldNamesTheRaiseBar() {
        let notice = sampleNotice(
            completionRate: 0.82,
            previousWeek: 6,
            newWeek: 6,
            previousPhase: "Power Phase (2 sets)",
            newPhase: "Power Phase (2 sets)",
            goalMultiplier: 1,
            advancesWeek: false
        )
        #expect(notice.message(tone: .supportive).contains("90%"))
        #expect(notice.message(tone: .disciplined).contains("90%"))
        #expect(notice.title(tone: .disciplined) == "Week 6 stays.")
    }

    private func sampleNotice(
        completionRate: Double,
        previousWeek: Int,
        newWeek: Int,
        previousPhase: String,
        newPhase: String,
        goalMultiplier: Double,
        advancesWeek: Bool
    ) -> PlanProgressionNotice {
        PlanProgressionNotice(
            id: "test",
            decidedAt: Date(timeIntervalSince1970: 0),
            judgedWeekStart: Date(timeIntervalSince1970: 0),
            completionRate: completionRate,
            previousWeek: previousWeek,
            newWeek: newWeek,
            previousPhase: previousPhase,
            newPhase: newPhase,
            goalMultiplier: goalMultiplier,
            advancesWeek: advancesWeek
        )
    }
}
