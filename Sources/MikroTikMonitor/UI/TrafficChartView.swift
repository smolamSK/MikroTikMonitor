import SwiftUI
import Charts

struct TrafficChartView: View {
    let samples: [TrafficSample]

    var body: some View {
        Chart(samples) { sample in
            AreaMark(
                x: .value("Time", sample.date),
                y: .value("Rate", sample.rxBps),
                series: .value("Direction", "Download")
            )
            .foregroundStyle(by: .value("Direction", "Download"))
            .opacity(0.35)
            .interpolationMethod(.monotone)

            LineMark(
                x: .value("Time", sample.date),
                y: .value("Rate", sample.rxBps),
                series: .value("Direction", "Download")
            )
            .foregroundStyle(by: .value("Direction", "Download"))
            .interpolationMethod(.monotone)

            AreaMark(
                x: .value("Time", sample.date),
                y: .value("Rate", sample.txBps),
                series: .value("Direction", "Upload")
            )
            .foregroundStyle(by: .value("Direction", "Upload"))
            .opacity(0.35)
            .interpolationMethod(.monotone)

            LineMark(
                x: .value("Time", sample.date),
                y: .value("Rate", sample.txBps),
                series: .value("Direction", "Upload")
            )
            .foregroundStyle(by: .value("Direction", "Upload"))
            .interpolationMethod(.monotone)
        }
        .chartForegroundStyleScale([
            "Download": Color.blue,
            "Upload": Color.orange,
        ])
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let v = value.as(Double.self) {
                        Text(Format.bps(v))
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .second, count: 30)) { _ in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.hour().minute().second())
            }
        }
        .chartLegend(position: .top, alignment: .trailing)
    }
}
