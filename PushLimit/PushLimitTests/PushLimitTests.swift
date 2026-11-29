//
//  PushLimitTests.swift
//  PushLimitTests
//

import Foundation
import Testing
@testable import PushLimit

struct ProgressHistoryTests {

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    /// Sunday, November 29, 2026.
    private var now: Date {
        date(2026, 11, 29, hour: 15)
    }

    @Test func emptyHistoryIsEightZeroWeeks() {
        let snapshot = ProgressHistory.make(workouts: [], now: now, calendar: calendar)
        #expect(snapshot.weeks.count == 8)
        #expect(snapshot.weeks.allSatisfy { $0.totalReps == 0 })
        #expect(snapshot.weeks.last?.isCurrentWeek == true)
        #expect(snapshot.bestPushupSession == 0)
        #expect(snapshot.summary == "Your weeks will fill in as you train.")
    }

    @Test func currentWeekAndPriorWeekLandInSeparateBuckets() {
        let workouts = [
            workout(exercise: "pushups", reps: 20, on: date(2026, 11, 29)),
            workout(exercise: "pushups", reps: 10, on: date(2026, 11, 22))
        ]
        let snapshot = ProgressHistory.make(workouts: workouts, now: now, calendar: calendar)
        #expect(snapshot.weeks.last?.totalReps == 20)
        #expect(snapshot.weeks.dropLast().last?.totalReps == 10)
        #expect(snapshot.currentWeekReps == 20)
        #expect(snapshot.bestWeekReps == 20)
        #expect(snapshot.summary.contains("biggest"))
    }

    @Test func workoutsOlderThanEightWeeksStayOutOfTheChart() {
        let workouts = [
            workout(exercise: "pushups", reps: 40, on: date(2026, 9, 1))
        ]
        let snapshot = ProgressHistory.make(workouts: workouts, now: now, calendar: calendar)
        #expect(snapshot.weeks.allSatisfy { $0.totalReps == 0 })
        #expect(snapshot.bestPushupSession == 40)
    }

    @Test func personalBestsUseTheBestSessionNotTheSum() {
        let workouts = [
            workout(exercise: "pushups", reps: 12, on: date(2026, 11, 28)),
            workout(exercise: "pushups", reps: 30, on: date(2026, 11, 28)),
            workout(exercise: "squats", reps: 18, on: date(2026, 11, 27)),
            workout(exercise: "squats", reps: 8, on: date(2026, 11, 27)),
            workout(exercise: LegWorkoutSupport.runExerciseId, reps: 40, on: date(2026, 11, 26), distance: 3_000)
        ]
        let snapshot = ProgressHistory.make(workouts: workouts, now: now, calendar: calendar)
        #expect(snapshot.bestPushupSession == 30)
        #expect(snapshot.bestSquatSession == 18)
        #expect(snapshot.weeks.dropLast().last?.totalReps == 12 + 30 + 18 + 8 + 40)
    }

    @Test func coreBestIsTheBestCalendarDay() {
        let workouts = [
            workout(exercise: "core-crunches", reps: 10, on: date(2026, 11, 24, hour: 8)),
            workout(exercise: "core-bicycles", reps: 15, on: date(2026, 11, 24, hour: 8)),
            workout(exercise: "core-crunches", reps: 12, on: date(2026, 11, 25, hour: 8))
        ]
        let snapshot = ProgressHistory.make(workouts: workouts, now: now, calendar: calendar)
        #expect(snapshot.bestCoreDay == 25)
    }

    @Test func runDistanceKeepsTheLongestEffortAndTheRecentTotal() {
        let workouts = [
            workout(exercise: LegWorkoutSupport.runExerciseId, reps: 10, on: date(2026, 11, 20), distance: 1_609.344),
            workout(exercise: LegWorkoutSupport.runExerciseId, reps: 10, on: date(2026, 11, 27), distance: 3_200),
            workout(exercise: LegWorkoutSupport.runExerciseId, reps: 10, on: date(2026, 8, 1), distance: 5_000)
        ]
        let snapshot = ProgressHistory.make(workouts: workouts, now: now, calendar: calendar)
        #expect(snapshot.longestRunMeters == 5_000)
        #expect(abs(snapshot.recentRunMeters - (1_609.344 + 3_200)) < 0.01)
    }

    @Test func weekStartIsSunday() {
        let start = ProgressHistory.weekStart(for: date(2026, 11, 25), calendar: calendar)
        let weekday = calendar.component(.weekday, from: start)
        #expect(weekday == 1)
        #expect(calendar.isDate(start, inSameDayAs: date(2026, 11, 22)))
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    private func workout(exercise: String, reps: Int, on timestamp: Date, distance: Double? = nil) -> Workout {
        Workout(
            exercise: exercise,
            reps: reps,
            timestamp: timestamp,
            timeSpent: 600,
            distanceMeters: distance
        )
    }
}
