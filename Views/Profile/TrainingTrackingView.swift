import SwiftUI
import Charts

struct TrainingTrackingView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                TrainingTrackingSummary()
                WeeklyTrainingChart()
                TrainingLoadChart()
            }
            .padding(18)
            .padding(.bottom, 24)
        }
        .background(PaperBackground())
        .navigationTitle("Training Tracking")
        .navigationBarTitleDisplayMode(.inline)
        .appPageTheme()
    }
}

private struct TrainingTrackingSummary: View {
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 10)], spacing: 10) {
            TrainingMetricCard(value: "4", label: "Sessions", icon: "figure.run")
            TrainingMetricCard(value: "182", label: "Minutes", icon: "clock.fill")
            TrainingMetricCard(value: "+8%", label: "Weekly Load", icon: "arrow.up.right")
        }
    }
}

private struct TrainingMetricCard: View {
    let value: String
    let label: LocalizedStringKey
    let icon: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .foregroundStyle(.blue)
            Text(value)
                .font(.title3.bold())
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .glassCard(cornerRadius: 16, tint: .blue)
    }
}

private struct TrainingDataPoint: Identifiable {
    let day: String
    let minutes: Int
    let load: Int

    var id: String { day }

    static let week: [TrainingDataPoint] = [
        .init(day: "Mon", minutes: 35, load: 48),
        .init(day: "Tue", minutes: 52, load: 72),
        .init(day: "Wed", minutes: 20, load: 28),
        .init(day: "Thu", minutes: 45, load: 65),
        .init(day: "Fri", minutes: 0, load: 12),
        .init(day: "Sat", minutes: 70, load: 88),
        .init(day: "Sun", minutes: 25, load: 34)
    ]
}

private struct WeeklyTrainingChart: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Training minutes", systemImage: "chart.bar.fill")
                .font(.headline)
            Chart(TrainingDataPoint.week) { point in
                BarMark(
                    x: .value("Day", point.day),
                    y: .value("Minutes", point.minutes)
                )
                .foregroundStyle(.blue.gradient)
                .cornerRadius(5)
            }
            .frame(minHeight: 210)
            .accessibilityLabel("Weekly training minutes chart")
        }
        .padding(18)
        .glassCard(cornerRadius: 20, tint: .blue)
    }
}

private struct TrainingLoadChart: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Training load", systemImage: "waveform.path.ecg")
                .font(.headline)
            Chart(TrainingDataPoint.week) { point in
                LineMark(
                    x: .value("Day", point.day),
                    y: .value("Load", point.load)
                )
                .foregroundStyle(.orange)
                .interpolationMethod(.catmullRom)

                PointMark(
                    x: .value("Day", point.day),
                    y: .value("Load", point.load)
                )
                .foregroundStyle(.orange)
            }
            .frame(minHeight: 210)
            .accessibilityLabel("Weekly training load chart")
        }
        .padding(18)
        .glassCard(cornerRadius: 20, tint: .orange)
    }
}

private struct TrainingTrackingViewPreview: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            TrainingTrackingView()
        }
    }
}
