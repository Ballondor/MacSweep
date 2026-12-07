import Foundation
import Combine

// MARK: - 저장공간 스캐너

@MainActor
final class StorageScanner: ObservableObject {
    @Published var results: [ScanCategory: CategoryResult] = [:]
    @Published var isScanning = false
    @Published var currentScanLabel = ""
    @Published var progress: Double = 0

    private let fileManager = FileManager.default
    nonisolated private let largeSizeThreshold: Int64 = 500 * 1024 * 1024 // 500MB

    // MARK: - 전체 스캔

    func scanAll() async {
        isScanning = true
        progress = 0
        results = [:]

        // 카테고리별 빈 결과 초기화
        for category in ScanCategory.allCases {
            results[category] = CategoryResult(category: category)
        }

        let categories = ScanCategory.allCases
        for (index, category) in categories.enumerated() {
            currentScanLabel = "\(category.rawValue) 스캔 중..."
            results[category]?.isScanning = true

            let items = await scanCategory(category)
            results[category]?.items = items
            results[category]?.isScanning = false

            progress = Double(index + 1) / Double(categories.count)
        }

        currentScanLabel = "스캔 완료"
        isScanning = false
    }

    // MARK: - 카테고리별 스캔

    func scanCategory(_ category: ScanCategory) async -> [CleanableItem] {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                guard let self else {
                    continuation.resume(returning: [])
                    return
                }

                var items: [CleanableItem] = []

                if category == .largeFiles {
                    items = self.scanLargeFiles(in: category)
                } else {
                    for scanPath in category.scanPaths {
                        let pathItems = self.scanPath(scanPath, category: category)
                        items.append(contentsOf: pathItems)
                    }
                }

                // 크기 내림차순 정렬
                items.sort { $0.size > $1.size }
                continuation.resume(returning: items)
            }
        }
    }

    // MARK: - 경로 스캔

    nonisolated private func scanPath(_ scanPath: ScanPath, category: ScanCategory) -> [CleanableItem] {
        let fileManager = FileManager.default
        let path = scanPath.path
        guard fileManager.fileExists(atPath: path) else { return [] }

        var items: [CleanableItem] = []

        do {
            let contents = try fileManager.contentsOfDirectory(atPath: path)
            for name in contents {
                // 숨김 파일 중 중요한 것은 건너뛰기
                if name == ".DS_Store" { continue }

                let fullPath = (path as NSString).appendingPathComponent(name)
                let size = directorySize(at: fullPath)

                // 너무 작은 항목은 건너뛰기 (1MB 미만)
                guard size > 1_048_576 else { continue }

                var isDir: ObjCBool = false
                fileManager.fileExists(atPath: fullPath, isDirectory: &isDir)

                items.append(CleanableItem(
                    path: fullPath,
                    name: name,
                    size: size,
                    category: category,
                    label: scanPath.label,
                    isDirectory: isDir.boolValue
                ))
            }
        } catch {
            // 접근 권한 없는 경로는 무시
        }

        return items
    }

    // MARK: - 대용량 파일 스캔

    nonisolated private func scanLargeFiles(in category: ScanCategory) -> [CleanableItem] {
        let fileManager = FileManager.default
        var items: [CleanableItem] = []

        for scanPath in category.scanPaths {
            let path = scanPath.path
            guard fileManager.fileExists(atPath: path) else { continue }

            if let enumerator = fileManager.enumerator(
                at: URL(fileURLWithPath: path),
                includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey, .isRegularFileKey],
                options: [.skipsHiddenFiles, .skipsPackageDescendants]
            ) {
                for case let url as URL in enumerator {
                    guard let resourceValues = try? url.resourceValues(
                        forKeys: [.fileSizeKey, .isRegularFileKey]
                    ) else { continue }

                    guard resourceValues.isRegularFile == true else { continue }

                    let size = Int64(resourceValues.fileSize ?? 0)
                    guard size >= largeSizeThreshold else { continue }

                    items.append(CleanableItem(
                        path: url.path,
                        name: url.lastPathComponent,
                        size: size,
                        category: category,
                        label: scanPath.label,
                        isDirectory: false
                    ))
                }
            }
        }

        return items
    }

    // MARK: - 디렉토리 크기 계산

    nonisolated private func directorySize(at path: String) -> Int64 {
        let fileManager = FileManager.default
        var isDir: ObjCBool = false
        guard fileManager.fileExists(atPath: path, isDirectory: &isDir) else { return 0 }

        if !isDir.boolValue {
            let attrs = try? fileManager.attributesOfItem(atPath: path)
            return Int64(attrs?[.size] as? UInt64 ?? 0)
        }

        var totalSize: Int64 = 0

        guard let enumerator = fileManager.enumerator(
            at: URL(fileURLWithPath: path),
            includingPropertiesForKeys: [.fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return 0 }

        for case let url as URL in enumerator {
            if let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                totalSize += Int64(size)
            }
        }

        return totalSize
    }

    // MARK: - 삭제

    func deleteSelectedItems(in category: ScanCategory) async -> (deleted: Int, freedSize: Int64) {
        guard var result = results[category] else { return (0, 0) }

        var deletedCount = 0
        var freedSize: Int64 = 0

        let selectedItems = result.items.filter(\.isSelected)

        for item in selectedItems {
            do {
                try fileManager.removeItem(atPath: item.path)
                deletedCount += 1
                freedSize += item.size
            } catch {
                // 삭제 실패 항목은 무시
                print("삭제 실패: \(item.path) - \(error.localizedDescription)")
            }
        }

        // 결과에서 삭제된 항목 제거
        result.items.removeAll { item in
            item.isSelected && !fileManager.fileExists(atPath: item.path)
        }
        results[category] = result

        return (deletedCount, freedSize)
    }

    func deleteAllSelected() async -> (deleted: Int, freedSize: Int64) {
        var totalDeleted = 0
        var totalFreed: Int64 = 0

        for category in ScanCategory.allCases {
            let (deleted, freed) = await deleteSelectedItems(in: category)
            totalDeleted += deleted
            totalFreed += freed
        }

        return (totalDeleted, totalFreed)
    }

    // MARK: - 통계

    var totalScannedSize: Int64 {
        results.values.reduce(0) { $0 + $1.totalSize }
    }

    var totalSelectedSize: Int64 {
        results.values.reduce(0) { $0 + $1.selectedSize }
    }

    var totalScannedSizeText: String {
        ByteCountFormatter.string(fromByteCount: totalScannedSize, countStyle: .file)
    }

    var totalSelectedSizeText: String {
        ByteCountFormatter.string(fromByteCount: totalSelectedSize, countStyle: .file)
    }
}
