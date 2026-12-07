import SwiftUI

struct ContentView: View {
    @EnvironmentObject var scanner: StorageScanner
    @State private var selectedCategory: ScanCategory? = .systemCache
    @State private var showPermissionAlert = false
    @State private var showDeleteConfirm = false
    @State private var deleteResult: (deleted: Int, freedSize: Int64)?
    @State private var showDeleteResult = false

    var body: some View {
        NavigationSplitView {
            SidebarView(selectedCategory: $selectedCategory)
        } detail: {
            if let category = selectedCategory {
                CategoryDetailView(category: category)
            } else {
                emptyState
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                toolbarButtons
            }
        }
        .navigationTitle("MacSweep")
        .onAppear(perform: checkPermission)
        .alert("Full Disk Access 필요", isPresented: $showPermissionAlert) {
            Button("설정 열기") {
                PermissionChecker.openFullDiskAccessSettings()
            }
            Button("나중에", role: .cancel) {}
        } message: {
            Text("모든 캐시 파일을 스캔하려면 Full Disk Access 권한이 필요합니다.\n시스템 설정 > 개인정보 보호 및 보안 > Full Disk Access에서 MacSweep을 추가해주세요.")
        }
        .alert("삭제 완료", isPresented: $showDeleteResult) {
            Button("확인") {}
        } message: {
            if let result = deleteResult {
                Text("\(result.deleted)개 항목 삭제됨\n\(ByteCountFormatter.string(fromByteCount: result.freedSize, countStyle: .file)) 확보")
            }
        }
        .confirmationDialog(
            "선택한 항목을 삭제하시겠습니까?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("삭제", role: .destructive) {
                Task {
                    deleteResult = await scanner.deleteAllSelected()
                    showDeleteResult = true
                }
            }
            Button("취소", role: .cancel) {}
        } message: {
            Text("\(scanner.totalSelectedSizeText)를 확보할 수 있습니다.\n이 작업은 되돌릴 수 없습니다.")
        }
    }

    // MARK: - 빈 상태

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "externaldrive.badge.questionmark")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("카테고리를 선택하세요")
                .font(.title3)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - 툴바

    @ViewBuilder
    private var toolbarButtons: some View {
        if scanner.isScanning {
            ProgressView()
                .controlSize(.small)
            Text(scanner.currentScanLabel)
                .font(.caption)
                .foregroundStyle(.secondary)
        }

        Button {
            Task { await scanner.scanAll() }
        } label: {
            Label(scanner.results.isEmpty ? "스캔" : "다시 스캔", systemImage: "sparkle.magnifyingglass")
                .labelStyle(.titleAndIcon)
        }
        .buttonStyle(.borderedProminent)
        .help("모든 카테고리 스캔")
        .disabled(scanner.isScanning)

        if scanner.totalSelectedSize > 0 {
            Button {
                showDeleteConfirm = true
            } label: {
                Label(
                    "정리 (\(scanner.totalSelectedSizeText))",
                    systemImage: "trash"
                )
            }
            .tint(.red)
            .disabled(scanner.isScanning)
        }
    }

    // MARK: - 권한 확인

    private func checkPermission() {
        if !PermissionChecker.hasFullDiskAccess {
            showPermissionAlert = true
        }
    }
}
