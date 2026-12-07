import SwiftUI

struct StorageBarView: View {
    let used: Int64
    let total: Int64
    let reclaimable: Int64

    private var usedRatio: Double {
        guard total > 0 else { return 0 }
        return Double(used) / Double(total)
    }

    private var reclaimableRatio: Double {
        guard total > 0 else { return 0 }
        return Double(reclaimable) / Double(total)
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                // 배경
                RoundedRectangle(cornerRadius: 4)
                    .fill(.fill.quaternary)

                // 사용 중 (회수 가능 영역 제외)
                RoundedRectangle(cornerRadius: 4)
                    .fill(usedGradient)
                    .frame(width: proxy.size.width * usedRatio)

                // 회수 가능 영역 (스트라이프)
                if reclaimable > 0 {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(.orange.opacity(0.6))
                        .frame(width: proxy.size.width * reclaimableRatio)
                        .offset(x: proxy.size.width * (usedRatio - reclaimableRatio))
                }
            }
        }
        .frame(height: 12)
    }

    private var usedGradient: LinearGradient {
        let color: Color = usedRatio > 0.9 ? .red : usedRatio > 0.7 ? .orange : .blue
        return LinearGradient(
            colors: [color, color.opacity(0.7)],
            startPoint: .leading,
            endPoint: .trailing
        )
    }
}
