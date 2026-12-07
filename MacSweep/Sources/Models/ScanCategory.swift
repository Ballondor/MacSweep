import Foundation

// MARK: - 스캔 카테고리 정의

enum ScanCategory: String, CaseIterable, Identifiable {
    case systemCache    = "시스템 캐시"
    case browserCache   = "브라우저 캐시"
    case aiCache        = "AI/ML 캐시"
    case developerCache = "개발자 도구"
    case logs           = "로그 파일"
    case trash          = "휴지통"
    case largeFiles     = "대용량 파일"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .systemCache:    return "gearshape.2"
        case .browserCache:   return "globe"
        case .aiCache:        return "brain"
        case .developerCache: return "hammer"
        case .logs:           return "doc.text"
        case .trash:          return "trash"
        case .largeFiles:     return "externaldrive"
        }
    }

    var description: String {
        switch self {
        case .systemCache:
            return "macOS 및 앱의 캐시 파일"
        case .browserCache:
            return "Safari, Chrome, Arc 등 브라우저 캐시"
        case .aiCache:
            return "Hugging Face, Ollama, Stable Diffusion 모델 캐시"
        case .developerCache:
            return "Xcode DerivedData, npm, pip, CocoaPods 캐시"
        case .logs:
            return "시스템 및 앱 로그 파일"
        case .trash:
            return "휴지통에 있는 파일"
        case .largeFiles:
            return "500MB 이상 대용량 파일 탐지"
        }
    }

    /// 각 카테고리별 스캔 대상 경로 (~ 기준 상대경로)
    var scanPaths: [ScanPath] {
        let home = FileManager.default.homeDirectoryForCurrentUser.path

        switch self {
        case .systemCache:
            return [
                ScanPath(path: "\(home)/Library/Caches", label: "앱 캐시"),
                ScanPath(path: "/Library/Caches", label: "시스템 캐시"),
                ScanPath(path: "\(home)/Library/Saved Application State", label: "앱 상태 저장"),
            ]

        case .browserCache:
            return [
                ScanPath(path: "\(home)/Library/Caches/com.apple.Safari", label: "Safari"),
                ScanPath(path: "\(home)/Library/Caches/Google/Chrome", label: "Chrome 캐시"),
                ScanPath(path: "\(home)/Library/Application Support/Google/Chrome/Default/Cache", label: "Chrome 데이터 캐시"),
                ScanPath(path: "\(home)/Library/Caches/com.microsoft.edgemac", label: "Edge"),
                ScanPath(path: "\(home)/Library/Caches/Firefox", label: "Firefox"),
                ScanPath(path: "\(home)/Library/Caches/company.thebrowser.Browser", label: "Arc"),
            ]

        case .aiCache:
            return [
                ScanPath(path: "\(home)/.cache/huggingface", label: "Hugging Face 모델"),
                ScanPath(path: "\(home)/.ollama/models", label: "Ollama 모델"),
                ScanPath(path: "\(home)/.cache/lm-studio", label: "LM Studio 모델"),
                ScanPath(path: "\(home)/.cache/torch", label: "PyTorch 캐시"),
                ScanPath(path: "\(home)/Library/Application Support/Claude", label: "Claude 앱 캐시"),
                ScanPath(path: "\(home)/.cache/whisper", label: "Whisper 모델"),
                ScanPath(path: "\(home)/stable-diffusion-webui/models", label: "Stable Diffusion 모델"),
            ]

        case .developerCache:
            return [
                ScanPath(path: "\(home)/Library/Developer/Xcode/DerivedData", label: "Xcode DerivedData"),
                ScanPath(path: "\(home)/Library/Developer/Xcode/Archives", label: "Xcode Archives"),
                ScanPath(path: "\(home)/Library/Developer/Xcode/iOS DeviceSupport", label: "iOS DeviceSupport"),
                ScanPath(path: "\(home)/Library/Developer/CoreSimulator/Caches", label: "시뮬레이터 캐시"),
                ScanPath(path: "\(home)/Library/Caches/CocoaPods", label: "CocoaPods"),
                ScanPath(path: "\(home)/.gradle/caches", label: "Gradle 캐시"),
                ScanPath(path: "\(home)/.npm/_cacache", label: "npm 캐시"),
                ScanPath(path: "\(home)/.cache/pip", label: "pip 캐시"),
                ScanPath(path: "\(home)/Library/Caches/Homebrew", label: "Homebrew"),
                ScanPath(path: "\(home)/Library/Developer/Xcode/UserData/IB Support", label: "IB Support 캐시"),
            ]

        case .logs:
            return [
                ScanPath(path: "\(home)/Library/Logs", label: "앱 로그"),
                ScanPath(path: "/Library/Logs", label: "시스템 로그"),
                ScanPath(path: "/private/var/log", label: "시스템 var 로그"),
            ]

        case .trash:
            return [
                ScanPath(path: "\(home)/.Trash", label: "휴지통"),
            ]

        case .largeFiles:
            // 대용량 파일은 별도 로직으로 처리
            return [
                ScanPath(path: "\(home)/Downloads", label: "다운로드 폴더"),
                ScanPath(path: "\(home)/Desktop", label: "데스크톱"),
                ScanPath(path: "\(home)/Documents", label: "문서"),
            ]
        }
    }
}

// MARK: - 스캔 경로

struct ScanPath: Identifiable {
    let id = UUID()
    let path: String
    let label: String
}
