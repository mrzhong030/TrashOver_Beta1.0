# TrashOver 音訊素材

請將 WAV 檔依下表的名稱（包含大小寫）放入專案的 `data/`，再重新啟動遊戲。每個檔案會在啟動時獨立載入。缺檔、無法解碼或音訊裝置無法播放時，遊戲會略過該音軌。

新增素材建議匯出為 **PCM 16-bit、44.1 kHz WAV**。BGM 建議使用立體聲，前後接點應能自然循環，避免在檔案首尾加上長靜音。SFX 可用單聲道，音量避免削波。現有戰鬥曲是 48 kHz PCM，可直接沿用。

## 背景音樂

| 檔名 | 用途與觸發位置 | 建議長度 |
| --- | --- | --- |
| `BGM_Map.wav` | 地圖探索（`gameState == 0`） | 45–90 秒 |
| `Pixel_Combat_Loop.wav` | 進入一般、精英或 Boss 戰鬥（`1`），沿用現有素材 | 沿用現有檔案 |
| `BGM_Story.wav` | 事件／劇情彈窗（`2`）及視覺小說（`5`），包括序章和最終劇情 | 45–90 秒 |
| `BGM_Shop.wav` | 進入商店（`3`） | 30–60 秒 |
| `BGM_Ending.wav` | 勝利或失敗結局（`4`） | 30–60 秒 |

### 場景 BGM 素材來源

以下四首由 Sascha Ende 創作。來源 MP3 的授權標示為 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。專案版本由使用者提供的完整 MP3 轉為 PCM 16-bit、44.1 kHz、立體聲 WAV。遊戲在播放及循環時略過前 5 秒。授權與署名資訊另見 [ENDE.APP 授權頁](https://ende.app/standard-license)。

| 專案檔名 | 曲名與來源 | 實際長度 |
| --- | --- | --- |
| `BGM_Map.wav` | [Sneaky Snitch — Sascha Ende](https://ende.app/en/song/12176-sneaky-snitch) | 2:18 |
| `BGM_Shop.wav` | [Imagefilm 018 — Sascha Ende](https://ende.app/en/song/315-imagefilm-018) | 3:08 |
| `BGM_Story.wav` | [Cry — Sascha Ende](https://ende.app/en/song/10346-cry) | 2:55 |
| `BGM_Ending.wav` | [Total Happy Up And Sunny — Sascha Ende](https://ende.app/en/song/555-total-happy-up-and-sunny) | 3:11 |

既有戰鬥曲 `Pixel_Combat_Loop.wav` 已在提交 `3dac86a` 納入版控。WAV 標籤記錄曲名 `Pixel Combat Loop`、作者欄 `artsysounds126` 及註記 `made with suno`。原始來源連結與授權尚待素材提供者確認。

## 操作音效

| 檔名 | 用途與觸發位置 | 建議長度 |
| --- | --- | --- |
| `SFX_Attack.wav` | 戰鬥中執行掃把普攻時 | 0.15–0.5 秒 |
| `SFX_Skill.wav` | 能量足夠且成功啟動狂暴吸塵器時 | 0.4–1.2 秒 |
| `SFX_Hit.wav` | 敵人反擊使玩家扣血時 | 0.15–0.4 秒 |
| `SFX_Buy.wav` | 商店成功扣款並完成購買時 | 0.2–0.6 秒 |
| `SFX_Refresh.wav` | 商店成功扣款並刷新貨架時 | 0.3–0.7 秒 |
| `SFX_Click.wav` | 有效的 UI 操作，例如地圖選節點、對話推進、背包分頁、設定與重玩 | 0.05–0.2 秒 |
| `SFX_Error.wav` | 購買或刷新時回收金不足、技能能量不足、在場外嘗試使用戰鬥專用道具 | 0.15–0.5 秒 |
| `SFX_Heal.wav` | 道具、事件、劇情補給、治療商品或勝利獎勵實際回復 HP 時 | 0.3–0.8 秒 |
| `SFX_Item.wav` | 戰鬥中或場外背包成功使用道具時 | 0.2–0.6 秒 |

請記錄每個檔案的素材名稱、作者、來源網址、授權條款、署名要求，以及剪輯或混音時使用的原素材。確認授權允許專題展示、隨遊戲再散布，以及提交到專案儲存庫。

### 音效素材來源紀錄

下列原創音效於 2026-12-03 為 TrashOver 以 Python 程式合成。使用振盪器、濾波雜訊及音量包絡，無外部取樣、來源網址或第三方素材署名要求。匯出規格為 PCM 16-bit、44.1 kHz、單聲道。

| 原創檔名 | 合成方式 |
| --- | --- |
| `SFX_Attack.wav` | 濾波雜訊與向下掃頻，模擬掃把破風 |
| `SFX_Skill.wav` | 帶脈動的馬達升頻與低頻能量爆發 |
| `SFX_Hit.wav` | 低頻快速下滑與短促碰撞雜訊 |
| `SFX_Buy_Original.wav` | 兩段清脆的金幣鈴音 |
| `SFX_Refresh.wav` | 三段升降掃頻與輕微摩擦聲 |
| `SFX_Click.wav` | 柔化方波的短電子按鍵音 |
| `SFX_Error.wav` | 音高逐次降低的雙重提示 |
| `SFX_Heal.wav` | 0.55 秒原創治療音效，Python 合成四個柔和上行音符與淡出的尾韻 |
| `SFX_Heal_Original.wav` | 較早的原創治療試作，五個逐步上升的鈴音與尾韻 |
| `SFX_Item.wav` | 下滑的魔法音色接雙音尾韻 |

既有購買音效仍以 `SFX_Buy.wav` 使用。先前使用的治療音效備份為 `SFX_Heal_Previous.wav`。這兩個既有素材為 PCM 24-bit、48 kHz 立體聲，來源與授權待素材提供者補登。

`SFX_Buy_Original.wav`、`SFX_Heal_Original.wav` 和 `SFX_Heal_Previous.wav` 是備用或備份檔，遊戲不會載入。
