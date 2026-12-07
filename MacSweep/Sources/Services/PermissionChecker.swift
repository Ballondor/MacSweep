import Foundation
import AppKit

// MARK: - Full Disk Access 권한 확인

struct PermissionChecker {

    /// Full Disk Access 권한이 있는지 확인
    static var hasFullDiskAccess: Bool {
        // ~/Library/Mail 접근 가능 여부로 FDA 확인 (일반적인 방법)
        let testPath = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Mail")
            .path
        return FileManager.default.isReadableFile(atPath: testPath)
    }

    /// 시스템 환경설정의 Full Disk Access 패널 열기
    static func openFullDiskAccessSettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles")!
        NSWorkspace.shared.open(url)
    }

    /// 디스크 사용량 가져오기
    static func diskUsage() -> (total: Int64, free: Int64, used: Int64)? {
        let home = FileManager.default.homeDirectoryForCurrentUser
        guard let values = try? home.resourceValues(forKeys: [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey
        ]) else { return nil }

        let total = Int64(values.volumeTotalCapacity ?? 0)
        let free = Int64(values.volumeAvailableCapacityForImportantUsage ?? 0)
        let used = total - free

        return (total, free, used)
    }
}
