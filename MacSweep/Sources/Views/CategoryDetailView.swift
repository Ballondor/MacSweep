import SwiftUI

struct CategoryDetailView: View {
    @EnvironmentObject var scanner: StorageScanner
    let category: ScanCategory

    @State private var searchText = ""
    @State private var showDeleteConfirm = false
    @State private var deleteResult: (deleted: Int, freedSize: Int64)?
    @State private var showDeleteResult = false
    @State private var sortOrder: SortOrder = .sizeDesc

    enum SortOrder: String, CaseIterable {
        case sizeDesc = "크기 (큰 순)"
        case sizeAsc  = "크기 (작은 순)"
        case name     = "이름"
    }

    private var result: CategoryResult? {
        scanner.results[category]
    }

    private var filteredItems: [CleanableItem] {
        guard let items = result?.items else { return [] }
        let filtered = searchText.isEmpty
            ? items
            : items.filter { $0.name.localizedCaseInsensitiveContains(searchText) }

        switch sortOrder {
        case .sizeDesc: return filtered.sorted { $0.size > $1.size }
        case .sizeAsc:  return filtered.sorted { $0.size < $1.size }
        case .name:     return filtered.sorted { $0.name < $1.name }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // 헤더
            headerView

            Divider()

            // 항목 목록
            if let result, !result.items.isEmpty {
                itemListView
            } else if scanner.isScanning {
                scanningView
            } else {
                noItemsView
            }
        }
        .searchable(text: $searchText, prompt: "항목 검색")
        .alert("삭제 완료", isPresented: $showDeleteResult) {
            Button("확인") {}
        } message: {
            if let r = deleteResult {
                Text("\(r.deleted)개 항목 삭제, \(ByteCountFormatter.string(fromByteCount: r.freedSize, countStyle: .file)) 확보")
            }
        }
    }

    // MARK: - 헤더

    private var headerView: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Image(systemName: category.icon)
                        .font(.title2)
                    Text(category.rawValue)
                        .font(.title2.bold())
                }
                Text(category.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if let result, result.totalSize > 0 {
                VStack(alignment: .trailing, spacing: 4) {
                    Text(result.sizeText)
                        .font(.title.bold())
                        .foregroundStyle(.orange)
                    Text("\(result.items.count)개 항목 발견")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            // 카테고리별 삭제 버튼
            if let result, result.selectedCount > 0 {
                Button {
                    showDeleteConfirm = true
                } label: {
                    Label("선택 삭제", systemImage: "trash")
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                .controlSize(.large)
                .confirmationDialog(
                    "\(category.rawValue) 선택 항목 삭제",
                    isPresented: $showDeleteConfirm,
                    titleVisibility: .visible
                ) {
                    Button("삭제 (\(result.selectedCount)개)", role: .destructive) {
                        Task {
                            deleteResult = await scanner.deleteSelectedItems(in: category)
                            showDeleteResult = true
                        }
                    }
                }
            }
        }
        .padding()
    }

    // MARK: - 항목 목록

    private var itemListView: some View {
        VStack(spacing: 0) {
            // 정렬 & 전체 선택
            HStack {
                Picker("정렬", selection: $sortOrder) {
                    ForEach(SortOrder.allCases, id: \.self) { order in
                        Text(order.rawValue).tag(order)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 300)

                Spacer()

                Button(allSelected ? "전체 해제" : "전체 선택") {
                    toggleAll()
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.blue)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)

            Divider()

            // 항목 리스트
            List {
                ForEach(groupedByLabel, id: \.label) { group in
                    Section(group.label) {
                        ForEach(group.items) { item in
                            ItemRowView(item: item) {
                                toggleItem(item)
                            }
                        }
                    }
                }
            }
            .listStyle(.inset(alternatesRowBackgrounds: true))
        }
    }

    // MARK: - 그룹핑

    private struct ItemGroup {
        let label: String
        let items: [CleanableItem]
    }

    private var groupedByLabel: [ItemGroup] {
        let dict = Dictionary(grouping: filteredItems) { $0.label }
        return dict.map { ItemGroup(label: $0.key, items: $0.value) }
            .sorted { $0.items.reduce(0) { $0 + $1.size } > $1.items.reduce(0) { $0 + $1.size } }
    }

    // MARK: - 선택 토글

    private var allSelected: Bool {
        result?.items.allSatisfy(\.isSelected) ?? false
    }

    private func toggleAll() {
        guard var r = result else { return }
        let newValue = !allSelected
        for i in r.items.indices {
            r.items[i].isSelected = newValue
        }
        scanner.results[category] = r
    }

    private func toggleItem(_ item: CleanableItem) {
        guard var r = result,
              let index = r.items.firstIndex(where: { $0.id == item.id }) else { return }
        r.items[index].isSelected.toggle()
        scanner.results[category] = r
    }

    // MARK: - 빈 상태

    private var scanningView: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text("스캔 중...")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var noItemsView: some View {
        if result == nil {
            // 아직 스캔하지 않음
            VStack(spacing: 14) {
                Image(systemName: "sparkle.magnifyingglass")
                    .font(.system(size: 40))
                    .foregroundStyle(.tint)
                Text("아직 스캔하지 않았습니다")
                    .font(.title3)
                Button {
                    Task { await scanner.scanAll() }
                } label: {
                    Label("스캔 시작", systemImage: "sparkle.magnifyingglass")
                        .padding(.horizontal, 8)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(scanner.isScanning)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            // 스캔했지만 항목 없음
            VStack(spacing: 12) {
                Image(systemName: "checkmark.circle")
                    .font(.system(size: 40))
                    .foregroundStyle(.green)
                Text("정리할 항목이 없습니다")
                    .font(.title3)
                Text("이 카테고리는 깨끗해요")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: - 항목 행

struct ItemRowView: View {
    let item: CleanableItem
    let onToggle: () -> Void

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 12) {
            // 체크박스
            Image(systemName: item.isSelected ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(item.isSelected ? .blue : .secondary)
                .font(.title3)
                .onTapGesture(perform: onToggle)

            // 아이콘
            Image(systemName: item.isDirectory ? "folder.fill" : "doc.fill")
                .foregroundStyle(.secondary)
                .frame(width: 20)

            // 이름 & 경로
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.body)
                    .lineLimit(1)

                Text(item.path)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()

            // 크기
            Text(item.sizeText)
                .font(.body.monospacedDigit())
                .foregroundStyle(sizeColor)

            // Finder에서 보기
            if isHovered {
                Button {
                    NSWorkspace.shared.selectFile(item.path, inFileViewerRootedAtPath: "")
                } label: {
                    Image(systemName: "arrow.right.circle")
                }
                .buttonStyle(.borderless)
                .help("Finder에서 보기")
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture(perform: onToggle)
        .onHover { isHovered = $0 }
    }

    private var sizeColor: Color {
        if item.size > 1_073_741_824 { return .red }       // > 1GB
        if item.size > 104_857_600 { return .orange }      // > 100MB
        return .secondary
    }
}
