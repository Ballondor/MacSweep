import Foundation

// MARK: - 삭제 가능한 항목

struct CleanableItem: Identifiable, Hashable {
    let id = UUID()
    let path: String
    let name: String
    let size: Int64
    let category: ScanCategory
    let label: String          // 소속 ScanPath의 label
    let isDirectory: Bool
    var isSelected: Bool = true

    var sizeText: String {
        ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: CleanableItem, rhs: CleanableItem) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - 카테고리별 스캔 결과

struct CategoryResult: Identifiable {
    let id: String
    let category: ScanCategory
    var items: [CleanableItem]
    var isScanning: Bool = false

    var totalSize: Int64 {
        items.reduce(0) { $0 + $1.size }
    }

    var selectedSize: Int64 {
        items.filter(\.isSelected).reduce(0) { $0 + $1.size }
    }

    var selectedCount: Int {
        items.filter(\.isSelected).count
    }

    var sizeText: String {
        ByteCountFormatter.string(fromByteCount: totalSize, countStyle: .file)
    }

    init(category: ScanCategory) {
        self.id = category.id
        self.category = category
        self.items = []
    }
}
