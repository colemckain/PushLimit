import Foundation

/// Eight weeks of volume plus lifetime personal bests, derived from saved workouts.
struct ProgressSnapshot: Equatable {
    var weeks: [ProgressWeekBucket]
    var bestPushupSession: Int
    var bestCoreDay: Int
    var bestSquatSession: Int
    var longestRunMeters: Double
    var recentRunMeters: Double

    var currentWeekReps: Int {
        weeks.last?.totalReps ?? 0
    }

    var bestWeekReps: Int {
        weeks.map(\.totalReps).max() ?? 0
    }

    /// One sentence under the weekly bars.
    var summary: String {
        let current = currentWeekReps
        let best = bestWeekReps
        guard best > 0 else {
            return "Your weeks will fill in as you train."
        }
        if current == best {
            let tiedWeeks = weeks.filter { $0.totalReps == best }.count
            if tiedWeeks == 1 {
                return "This week is your biggest in the last 8 weeks, at \(current) reps."
            }
            return "This week matches your best, at \(current) reps."
        }
        return "This week \(current) reps. Best week \(best) reps."
    }
}

struct ProgressWeekBucket: Identifiable, Equatable {
    var weekStart: Date
    var totalReps: Int
    var runMeters: Double
    var isCurrentWeek: Bool

    var id: TimeInterval { weekStart.timeIntervalSinceReferenceDate }
}

enum ProgressHistory {
    static let weekCount = 8

    /// Sunday-start week, matching the day row on Progress.
    static func weekStart(for date: Date, calendar: Calendar) -> Date {
        let day = calendar.startOfDay(for: date)
        let weekday = calendar.component(.weekday, from: day)
        let daysFromSunday = weekday - 1
        return calendar.date(byAdding: .day, value: -daysFromSunday, to: day) ?? day
    }

    static func make(workouts: [Workout], now: Date = Date(), calendar: Calendar = .current) -> ProgressSnapshot {
        let currentStart = weekStart(for: now, calendar: calendar)
        let weekStarts: [Date] = (0..<weekCount).compactMap { offset in
            calendar.date(byAdding: .day, value: -(weekCount - 1 - offset) * 7, to: currentStart)
        }

        var repsByWeek: [Date: Int] = [:]
        var runByWeek: [Date: Double] = [:]
        for start in weekStarts {
            repsByWeek[start] = 0
            runByWeek[start] = 0
        }

        var bestPush = 0
        var bestSquat = 0
        var longestRun = 0.0
        var coreByDay: [Date: Int] = [:]

        for workout in workouts {
            let reps = max(0, workout.reps)
            if isPush(workout.exercise) {
                bestPush = max(bestPush, reps)
            }
            if isSquatSession(workout.exercise) {
                bestSquat = max(bestSquat, reps)
            }
            if CoreWorkoutSupport.isCoreWorkoutLog(workout.exercise) {
                let day = calendar.startOfDay(for: workout.timestamp)
                coreByDay[day, default: 0] += reps
            }
            if workout.isRunWorkout {
                let distance = max(0, workout.distanceMeters ?? 0)
                longestRun = max(longestRun, distance)
            }

            let start = weekStart(for: workout.timestamp, calendar: calendar)
            guard repsByWeek[start] != nil else { continue }
            repsByWeek[start, default: 0] += reps
            if workout.isRunWorkout {
                runByWeek[start, default: 0] += max(0, workout.distanceMeters ?? 0)
            }
        }

        let weeks = weekStarts.map { start in
            ProgressWeekBucket(
                weekStart: start,
                totalReps: repsByWeek[start] ?? 0,
                runMeters: runByWeek[start] ?? 0,
                isCurrentWeek: calendar.isDate(start, inSameDayAs: currentStart)
            )
        }

        return ProgressSnapshot(
            weeks: weeks,
            bestPushupSession: bestPush,
            bestCoreDay: coreByDay.values.max() ?? 0,
            bestSquatSession: bestSquat,
            longestRunMeters: longestRun,
            recentRunMeters: weeks.reduce(0) { $0 + $1.runMeters }
        )
    }

    static func isPush(_ exercise: String) -> Bool {
        let name = exercise.lowercased()
        return name == "push-ups" || name == "pushups" || name.contains("push")
    }

    /// Strength squats only. A GPS run stores credited reps and is not a squat personal best.
    static func isSquatSession(_ exercise: String) -> Bool {
        let name = exercise.lowercased()
        guard !name.contains("run") else { return false }
        return name.contains("squat")
    }
}
