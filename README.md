
# 🛠️ AICodeReview CLI

AICodeReview 是一個使用 OpenAI API 的 Swift CLI 工具，能夠自動分析 Git 專案的程式碼變更，並提供詳細的 Code Review 建議。

---

## ✨ 功能特色
- 分析 Git repository 或 patch 檔案的變更內容
- 呼叫 GPT-4 Omni 模型進行 AI 程式碼審查
- 自動偵測問題行數、命名、架構、記憶體管理等
- 可輸出為 Markdown 格式的審查報告

---

## 📦 安裝與編譯方式

### 1. 安裝 Swift 工具鏈（需 macOS 或 Linux）
請確認已安裝 Swift 5.5 以上版本：
```bash
swift --version
```

### 2. 編譯 CLI 工具
```bash
swift build -c release
cp .build/release/AICodeReview ./AICodeReview
chmod +x ./AICodeReview
```

---

## 🚀 使用方式

### 1. 設定 OpenAI API 金鑰
```bash
export OPENAI_API_KEY="你的API_KEY"
```
或加入 shell 啟動檔：
```bash
echo 'export OPENAI_API_KEY="你的API_KEY"' >> ~/.zshrc
source ~/.zshrc
```

### 2. 執行 CLI 工具

#### 使用 Git repo 模式：
```bash
./AICodeReview --repo /Users/yourname/myproject --output ~/Desktop/review.md
```

#### 使用 patch 檔案模式：
```bash
./AICodeReview --patch ~/Desktop/diff.patch --output ~/Desktop/review.md
```

#### 顯示說明文件：
```bash
./AICodeReview --help
```

---

## 🧰 參數說明
| 參數       | 說明                                 |
|------------|--------------------------------------|
| `--repo`   | 指定 Git 專案路徑，工具會執行 git diff |
| `--patch`  | 指定 patch 檔案路徑                   |
| `--output` | 指定輸出 markdown 檔案路徑            |
| `--help`   | 顯示使用說明                          |

---

## 🐞 常見問題

### ❌ Missing OpenAI API key
請確認已設定 `OPENAI_API_KEY` 環境變數。

### ❌ No git diff found
請確認 patch 檔案存在，或 repo 沒有 git diff。

### ❌ Call OpenAI API failed
請確認網路連線正常，API 金鑰有效。

---
