import SwiftUI

struct SidebarView: View {
    @EnvironmentObject var scanner: StorageScanner
    @Binding var selectedCategory: ScanCategory?

    var body: some View {
        List(selection: $selectedCategory) {
            // 디스크 사용량 헤더
            diskUsageSection

            // 카테고리 목록
            Section("카테고리") {
                ForEach(ScanCategory.allCases) { category in
                    CategoryRowView(category: category)
                        .tag(category)
                }
            }

            // 요약
            if scanner.totalScannedSize > 0 {
                summarySection
            }
        }
        .listStyle(.sidebar)
        .frame(minWidth: 240)
    }

    // MARK: - 디스크 사용량

    private var diskUsageSection: some View {
        Section {
            if let usage = PermissionChecker.diskUsage() {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("디스크 사용량")
                            .font(.headline)
                        Spacer()
                    }

                    StorageBarView(
                        used: usage.used,
                        total: usage.total,
                        reclaimable: scanner.totalSelectedSize
                    )

                    HStack {
                        Text("사용: \(ByteCountFormatter.string(fromByteCount: usage.used, countStyle: .file))")
                        Spacer()
                        Text("전체: \(ByteCountFormatter.string(fromByteCount: usage.total, countStyle: .file))")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
        }
    }

    // MARK: - 요약

    private var summarySection: some View {
        Section {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("발견된 항목")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(scanner.totalScannedSizeText)
                        .font(.caption.bold())
                }
                HStack {
                    Text("선택된 항목")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(scanner.totalSelectedSizeText)
                        .font(.caption.bold())
                        .foregroundStyle(.orange)
                }
            }
            .padding(.vertical, 4)
        }
    }
}

// MARK: - 카테고리 행

struct CategoryRowView: View {
    @EnvironmentObject var scanner: StorageScanner
    let category: ScanCategory

    private var result: CategoryResult? {
        scanner.results[category]
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: category.icon)
                .frame(width: 20)
                .foregroundStyle(iconColor)

            VStack(alignment: .leading, spacing: 2) {
                Text(category.rawValue)
                    .font(.body)

                if let result, !result.items.isEmpty {
                    Text("\(result.items.count)개 항목")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if let result {
                if result.isScanning {
                    ProgressView()
                        .controlSize(.small)
                } else if result.totalSize > 0 {
                    Text(result.sizeText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(.fill.tertiary, in: Capsule())
                }
            }
        }
        .padding(.vertical, 2)
    }

    private var iconColor: Color {
        switch category {
        case .systemCache:    return .blue
        case .browserCache:   return .purple
        case .aiCache:        return .pink
        case .developerCache: return .orange
        case .logs:           return .gray
        case .trash:          return .red
        case .largeFiles:     return .teal
        }
    }
}
