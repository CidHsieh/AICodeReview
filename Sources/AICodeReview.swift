import Foundation
import OpenAI

/// 定義 CLI 工具可能遇到的錯誤類型
enum CLIError: Error {
    case missingAPIKey      // 未提供 OpenAI API 金鑰
    case noGitDiff          // 沒有取得 git diff 資料
    case runGitDiffFailed   // git diff 失敗
    case callAPIFailed      // API 呼叫失敗
    
    var localizedDescription: String {
        switch self {
        case .missingAPIKey:
            return "Missing OpenAI API key. Please set `OPENAI_API_KEY` environment variable. "
        case .noGitDiff:
            return "No git diff found."
        case .runGitDiffFailed:
            return "Run git diff failed."
        case .callAPIFailed:
            return "Call OpenAI API failed."
        }
    }
}

/// CLI 程式進入點，使用 Swift 5.5+ 的 @main 屬性
@main
struct EntryPoint {
    static func main() async {
        let args = CommandLine.arguments

        // 顯示使用說明
        if args.contains("--help") {
            print("""
            🛠️ AICodeReview CLI 使用說明：
            
            在執行本工具之前，請先設定環境變數以提供 OpenAI API Key：
              export OPENAI_API_KEY="你的API_KEY"
            或是把 key 寫到 shell 啟動設定檔
              echo 'export OPENAI_API_KEY="你的API_KEY"' >> ~/.zshrc
              source ~/.zshrc

            使用方式：
              ./AICodeReview [--repo <repo_path>] [--patch <patch_path>] [--output <output_path>]

            參數說明：
              --repo     指定 Git repository 路徑，工具會執行 git diff 分析變更
              --patch    指定 diff.patch 檔案路徑，工具會直接分析 patch 內容
              --output   指定輸出 markdown 檔案路徑（預設為顯示於終端機）
              --help     顯示此說明訊息

            範例：
              ./AICodeReview --repo /Users/dev/myproject --output /Users/Desktop/review.md
              ./AICodeReview --patch /Users/Desktop/diff.patch
            """)
            return
        }

        do {
            var repoPath: String?
            var patchPath: String?
            var outputPath: String?

            for i in 0..<args.count {
                switch args[i] {
                case "--repo":
                    repoPath = i + 1 < args.count ? args[i + 1] : nil
                case "--patch":
                    patchPath = i + 1 < args.count ? args[i + 1] : nil
                case "--output":
                    outputPath = i + 1 < args.count ? args[i + 1] : nil
                default:
                    continue
                }
            }

            try await AICodeReview.run(repoPath: repoPath, patchPath: patchPath, outputPath: outputPath)
        } catch let error {
            guard let e = error as? CLIError else {
                print("❌ CLI failed: \(error.localizedDescription)")
                return
            }
            print("❌ CLI failed: \(e.localizedDescription)")
        }
    }
}



/// AI Code Review 的主邏輯模組
struct AICodeReview {
    
    static func run(repoPath: String?, patchPath: String?, outputPath: String?) async throws {
        print("🚀 AICodeReview started")

        let fileManager = FileManager.default
        let diff: String

        if let patchPath = patchPath {
            print("📄 使用 patch 檔案：\(patchPath)")
            guard fileManager.fileExists(atPath: patchPath) else {
                throw CLIError.noGitDiff
            }
            diff = try String(contentsOfFile: patchPath, encoding: .utf8)
        } else {
            let path = repoPath ?? fileManager.currentDirectoryPath
            print("📂 使用 repo 路徑：\(path)")
            diff = try runGitDiff(at: path)
        }

        guard !diff.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw CLIError.noGitDiff
        }

        // 從環境變數中取得 OpenAI API 金鑰
        guard let apiKey = ProcessInfo.processInfo.environment["OPENAI_API_KEY"] else {
            throw CLIError.missingAPIKey
        }

        // 初始化 OpenAI 客戶端
        let client = OpenAI(apiToken: apiKey)

        // 建立 ChatQuery，包含系統提示與使用者輸入
        let chatQuery = ChatQuery(
            messages: [
                .system(.init(content: .textContent(
                    """
                    你是專業 code reviewer，請針對目前所有的 git diff (包含新增、刪除、修改、重新命名) 的檔案逐一找出 有問題的位置與行數，或是建議改進的部分，並提出改進方法，不能有任何遺漏。Review 的重點如下：
                    1. 無任何程式碼的 Warning,
                    2. 無任何的 Memory Leaks、Retain Cycle,
                    3. 所有 Closures、Delegate 都已使用 weak 處理
                    4. 中文字串是否都加到 Localizable.strings,
                    5. 可能發生程式閃退的淺在問題或 Bug,
                    6. 變數、函式英文命名是否清晰明瞭，檔案命名是否正確,
                    7. 格式檢查，指出錯誤檔案的行數
                    
                    回應格式範例：
                    
                    ## 檔案 `ViewController.swift`
                    #### 1. 架構設計
                    - ❌ 此 ViewController 內部直接處理 API 呼叫，是否考慮將邏輯移至 ViewModel？
                    - ✅ 建議使用 MVVM 模式以提升測試性與模組化。

                    ## 檔案 `ViewModel.swift`
                    #### 1. 語法與語意
                    - ❌ 你在第 23 行使用了 `force unwrap`（`!`），是否確定該變數不會為 nil？
                    - ✅ 建議改用 `guard let` 或 `if let` 來處理可選型別。
                    """
                ))),
                .user(.init(content: .string(diff)))
            ],
            model: .gpt4_o_mini,    // 使用 GPT-4 Omni Mini 模型
            temperature: 0          // 設定為 0 以獲得穩定、可預測的回應
        )

        do {
            // 呼叫 OpenAI API 並取得回應
            let response = try await client.chats(query: chatQuery)
            let review = response.choices.first?.message.content ?? "⚠️ No review generated"

            print("📝 Review result:\n")

            if let customPath = outputPath {
                // 將回應寫入指定路徑上的 markdown 檔案
                let outputURL = URL(fileURLWithPath: customPath)
                try review.write(to: outputURL, atomically: true, encoding: .utf8)
                print("✅ Review saved to \(outputURL.path)")
            } else {
                print("📢 未指定 --output，結果僅顯示於終端機")
                print(review)
            }
        } catch {
            // 若 API 呼叫失敗，顯示錯誤訊息
            throw CLIError.callAPIFailed
        }
    }

    /// 執行 git diff 指令，取得所有暫存區的變更（新增、修改、複製、重新命名）
    static func runGitDiff(at path: String) throws -> String {
        // 先把所有檔案 add 到暫存區
        let addProcess = Process()
        addProcess.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        addProcess.arguments = ["add", "-A"]
        addProcess.currentDirectoryURL = URL(fileURLWithPath: path)
        try addProcess.run()
        addProcess.waitUntilExit()
        
        // 再跑 git diff --cached（取得 staged 的完整 diff，包括新增的檔案內容）
        let diffProcess = Process()
        diffProcess.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        diffProcess.arguments = ["diff", "--cached", "--find-renames", "--find-copies", "--diff-filter=ACMRT"]
        diffProcess.currentDirectoryURL = URL(fileURLWithPath: path)

        let pipe = Pipe()
        diffProcess.standardOutput = pipe

        do {
            try diffProcess.run()
            diffProcess.waitUntilExit()
        } catch {
            throw CLIError.runGitDiffFailed
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8) ?? ""
    }
}
