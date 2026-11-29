import SwiftUI

/// Last eight weeks of rep volume, plus lifetime personal bests and run distance.
struct ProgressHistorySection: View {
    let snapshot: ProgressSnapshot
    let accent: Color

    var body: some View {
        AppScreenSection(title: "Last 8 weeks", accentColor: accent) {
            VStack(alignment: .leading, spacing: 14) {
                weekBars
                Text(snapshot.summary)
                    .font(.system(size: AppTypography.caption, weight: .medium))
                    .foregroundColor(.customSecondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)

                AppGroupedDivider()

                Text("Personal bests")
                    .font(.system(size: AppTypography.bodyMedium, weight: .semibold))
                    .foregroundColor(.customLabel)

                VStack(spacing: 10) {
                    HStack(spacing: 10) {
                        bestCard(
                            icon: "figure.strengthtraining.traditional",
                            label: "Best push-ups",
                            value: countLabel(snapshot.bestPushupSession)
                        )
                        bestCard(
                            icon: "figure.core.training",
                            label: "Best core day",
                            value: countLabel(snapshot.bestCoreDay)
                        )
                    }
                    HStack(spacing: 10) {
                        bestCard(
                            icon: "figure.flexibility",
                            label: "Best squats",
                            value: countLabel(snapshot.bestSquatSession)
                        )
                        bestCard(
                            icon: "figure.run",
                            label: snapshot.longestRunMeters > 0 ? "Longest run" : "8-week reps",
                            value: snapshot.longestRunMeters > 0
                                ? LegWorkoutSupport.formatDistance(snapshot.longestRunMeters)
                                : "\(snapshot.bestWeekReps)"
                        )
                    }
                }

                if snapshot.longestRunMeters > 0 {
                    Text("Run distance over these 8 weeks: \(LegWorkoutSupport.formatDistance(snapshot.recentRunMeters)).")
                        .font(.system(size: AppTypography.caption, weight: .medium))
                        .foregroundColor(.customSecondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(AppSpacing.groupInner)
        }
    }

    private var weekBars: some View {
        let peak = max(snapshot.bestWeekReps, 1)
        return HStack(alignment: .bottom, spacing: 6) {
            ForEach(snapshot.weeks) { week in
                weekColumn(week, peak: peak)
            }
        }
        .frame(height: 108)
        .accessibilityElement(children: .contain)
    }

    private func weekColumn(_ week: ProgressWeekBucket, peak: Int) -> some View {
        let height = barHeight(reps: week.totalReps, peak: peak)
        return VStack(spacing: 6) {
            Spacer(minLength: 0)
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(barColor(for: week))
                .frame(height: height)
            Text(axisLabel(week.weekStart))
                .font(.system(size: 10, weight: week.isCurrentWeek ? .bold : .medium))
                .foregroundColor(week.isCurrentWeek ? accent : .customSecondaryLabel)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText(for: week))
    }

    private func barHeight(reps: Int, peak: Int) -> CGFloat {
        guard reps > 0 else { return 4 }
        let fraction = CGFloat(reps) / CGFloat(peak)
        return max(10, 72 * fraction)
    }

    private func barColor(for week: ProgressWeekBucket) -> Color {
        if week.totalReps == 0 {
            return Color.primary.opacity(0.12)
        }
        return week.isCurrentWeek ? accent : accent.opacity(0.45)
    }

    private func bestCard(icon: String, label: String, value: String) -> some View {
        CompactLifetimeStatCard(icon: icon, label: label, value: value, color: accent)
    }

    private func countLabel(_ value: Int) -> String {
        value > 0 ? "\(value)" : "—"
    }

    private func axisLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.setLocalizedDateFormatFromTemplate("Md")
        return formatter.string(from: date)
    }

    private func accessibilityText(for week: ProgressWeekBucket) -> String {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.setLocalizedDateFormatFromTemplate("MMMd")
        let when = formatter.string(from: week.weekStart)
        let current = week.isCurrentWeek ? "This week, " : ""
        return "\(current)week of \(when), \(week.totalReps) reps"
    }
}
