# TrashOver_Beta

**TrashOver_Beta** 是一款基於 Processing 4（Java）開發的 2D 回合制 Roguelike 地城探索遊戲。專案以大學宿舍環境清潔與生態治理為核心主題，結合節點式地城路徑規劃、資源管理式回合制戰鬥，以及高度模組化的外部資料熱插拔架構。

---

## 目錄

1. [專案概述與核心架構](#1-專案概述與核心架構)
2. [系統模組說明](#2-系統模組說明)
3. [核心遊戲機制設計](#3-核心遊戲機制設計)
4. [環境需求與安裝指南](#4-環境需求與安裝指南)
5. [跨職能協作與資源規範](#5-跨職能協作與資源規範)
6. [開發與測試指令](#6-開發與測試指令)
7. [版本控制與分支策略](#7-版本控制與分支策略)

---

## 1. 專案概述與核心架構

### 1.1 技術棧
* **核心語言與框架**：Processing 4.3+ (Java Mode)
* **資料序列化格式**：JSON (`story_data.json`)
* **顯示與渲染架構**：標準化 16:9 邏輯解析度 (`1920 × 1080`)，採用置中矩陣縮放（Centered Matrix Scaling）與兩側動態遮罩渲染，確保跨螢幕比例下維持一致的幾何對齊與互動熱區判定。

### 1.2 目錄結構
```text
TrashOver_Beta/
├── TrashOver_Beta.pde   # 主程式進入點、全域狀態機、視口縮放與輸入事件分發
├── MapSystem.pde        # 橫向可捲動節點地圖生成、路徑拓撲與攝影機平滑跟隨
├── BattleSystem.pde     # 回合制戰鬥狀態機、能量資源結算、敵方 AI 與背包系統
├── ShopSystem.pde       # 隨機商店貨架生成、刷新機制與玩家永久屬性強化
├── EventSystem.pde      # 外部 JSON 劇本解析引擎與多分支事件狀態管理
├── UISystem.pde         # 全局抬頭顯示器（HUD）、事件／結局彈窗與向量圖標繪製
├── AssetManager.pde     # 靜態圖像資源載入器與自動化幾何向量佔位符退回機制
└── data/
    └── story_data.json  # 隨機事件、主線劇情與道具數值設定檔
```

---

## 2. 系統模組說明

| 模組名稱 | 職責範圍 | 關鍵技術實作 |
| :--- | :--- | :--- |
| **`TrashOver_Beta.pde`** | 系統生命週期管理 | 維護全域 `gameState` 狀態機（地圖探索、戰鬥、商店、隨機事件、結局結算），統一處理視窗縮放轉換與滑鼠／鍵盤座標反算。 |
| **`MapSystem.pde`** | 地城拓撲與導航 | 生成 5 至 6 層橫向延展的節點式迷宮，支援滑鼠拖曳、滾輪捲動與平滑攝影機追蹤；內建自訂向量幾何圖標（書本、購物車等）。 |
| **`BattleSystem.pde`** | 戰鬥邏輯與數值結算 | 實作玩家與敵方交替行動的回合制戰鬥流程，整合能量消耗／回復循環、戰鬥消耗品使用及戰後自動恢復機制。 |
| **`ShopSystem.pde`** | 經濟與成長系統 | 提供恢復類、屬性上限強化類及戰鬥消耗品之動態貨架，並支援低成本貨架刷新邏輯。 |
| **`EventSystem.pde`** | 劇情驅動引擎 | 透過 Processing 內建 `JSONObject` / `JSONArray` 介面動態讀取 `story_data.json`，支援多選項條件判定與即時數值獎懲。 |
| **`AssetManager.pde`** | 資源解耦管理 | 啟動時自動掃描 `data/` 目錄；若外部 `.png` 資源存在則優先渲染，若缺失則無縫退回（Fallback）至程式繪製之幾何佔位圖形，確保零執行期例外（Runtime Exception）。 |

---

## 3. 核心遊戲機制設計

### 3.1 雙軌資源管理（HP 與 Energy）
戰鬥與探索過程圍繞 **生命值（HP）** 與 **能量值（Energy）** 雙核心資源展開：
* **能量消耗**：高威力範圍技能（如「狂暴吸塵器」）需消耗 25 點能量。
* **能量回復途徑**：
  * 戰鬥中使用基礎攻擊（+20 Energy）或執行「觀察」行動（+15 Energy）。
  * 地圖探索階段每推進一個節點（+15 Energy）。
  * 戰鬥勝利後自動觸發戰後整頓（回復 15 HP 與 20 Energy）。
  * 透過商店道具與隨機事件選項補充。

### 3.2 難度曲線與節奏調校
本版本採用流暢體驗導向之數值配置（Balanced Playability Mode）：
* 縮短單局探索深度（每層 5 至 6 列節點），提升單局遊玩節奏。
* 提高初始生命、能量與回收金儲備，並配合戰後自動回復機制，降低非預期損耗導致的卡關風險。

---

## 4. 環境需求與安裝指南

### 4.1 系統需求
* **作業系統**：Windows 10/11、macOS 或 Linux
* **執行環境**：[Processing 4.3](https://processing.org/download) 或以上版本
* **字型支援**：系統需具備中文字型（預設優先載入 `Microsoft JhengHei`）

### 4.2 本機建置與執行步驟
1. **取得原始碼**：
   ```bash
   git clone https://github.com/mrzhong030/TrashOver_Beta.git
   ```
   *(若透過 GitHub 網頁下載 ZIP 壓縮檔，解壓縮後請務必將資料夾名稱由 `TrashOver_Beta-main` 重新命名為 `TrashOver_Beta`，以符合 Processing Sketch 命名規範。)*
2. **開啟專案**：
   雙擊開啟目錄下的 `TrashOver_Beta.pde`，Processing IDE 將自動載入同目錄下的所有 `.pde` 模組分頁。
3. **編譯與執行**：
   點擊 IDE 左上角的 **Run (`▶`)** 按鈕（快捷鍵 `Ctrl + R` / `Cmd + R`）即可啟動遊戲。

---

## 5. 跨職能協作與資源規範

為降低程式開發與內容產製之間的耦合度，美術與文本資源均支援**免編譯熱插拔（Hot-Swapping）**：

### 5.1 美術資源規範（`data/*.png`）
* **格式要求**：統一採用具備 Alpha 透明通道之 `.png` 格式，命名須為全小寫英文與底線組合。
* **標準尺寸與朝向**：
  * **角色與敵方單位**（`512 × 512 px`）：主角（`player_idle.png`）面朝右側；敵方單位（`enemy_*.png`、`boss_*.png`）面朝左側。
  * **地圖節點與道具圖示**（`128 × 128 px`）：`icon_battle.png`、`icon_elite.png`、`icon_story.png`、`icon_shop.png`、`icon_boss.png`。
  * **場景背景**（`1920 × 1080 px`）：`bg_battle_dorm.png`。

### 5.2 文本劇本規範（`data/story_data.json`）
* 檔案編碼必須為 **UTF-8**，並嚴格遵守標準 JSON 語法（字串使用半形雙引號 `""`，陣列末項不加逗號）。
* 每個事件物件包含 `id`、`title`、`description` 與 `choices` 陣列；各選項支援 `hpChange`、`maxHpChange`、`energyChange`、`maxEnergyChange` 與 `moneyChange` 數值變動欄位。

---

## 6. 開發與測試指令

為便於關卡設計驗收、美術資源檢視與事件腳本測試，系統內建開發者除錯指令（Developer Debug Backdoor）：

* **觸發方式**：於遊戲任意執行狀態下，使用鍵盤依序輸入字串 **`xciskk`**（不區分大小寫，無需按下 Enter）。
* **功能效果**：
  1. 系統自動將測試用道具 **`★Developer Sword`** 置入玩家戰鬥背包。
  2. 於戰鬥介面開啟 `[ 背包物品 ]` 並使用該道具，可立即啟動 **`GOD MODE`**（鎖定滿血與無限能量狀態）並強制結束當前戰鬥，以快速推進至指定樓層或 BOSS 節點進行測試。

---

## 7. 版本控制與分支策略

* **`main` 分支**：受保護之穩定整合分支，僅接受經過編譯測試無誤的程式碼與資源。
* **協作流程**：
  1. 開發人員於本機作業前，須先執行 `git pull origin main` 同步遠端最新進度。
  2. 建議針對獨立功能或資源更新建立 Feature Branch（例如 `feat/battle-ui`、`content/story-update`），完成測試後透過 Pull Request（PR）合併回 `main`。
  3. 暫存與本機環境設定檔（如 `.autosave`、`.vscode/`）已列入 `.gitignore` 排除清單，請勿強制追蹤上傳。