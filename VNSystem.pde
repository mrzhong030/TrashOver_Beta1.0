// ============================================
// VNSystem.pde - 獨立視覺小說演出系統（序章 & 主線專用）
// 支援：全螢幕背景、左右角色立繪、打字機逐字特效、點擊快轉、選項分支、音樂音效指令
// 支援：劇情畫面整體亮度 (背景 + 角色一起調；0.0 全黑 <-> 1.0 正常 <-> 2.0 白光過曝)
// 支援：進入時間 (0 = 馬上)、跳句直接完成未完成動畫、離開劇情自動恢復 1.0、字幕格不受影響
// 支援：結尾劇情 (vnGoToEnding == true) 播完後跳轉至「THE END?」通關畫面
// 支援：自動把說話者「主角」以及台詞中的「OOO」替換成玩家輸入的名稱
// ============================================

class VNLine {
  String cmdType; // "DIALOGUE" 或 "AUDIO"
  String speaker, text, bgKey, leftKey, rightKey;
  String focus;

  // 文本控制劇情畫面亮度欄位（bgBrightness < 0 表示沿用上一句；bgFadeTime <= 0 表示馬上）
  float bgBrightness;
  float bgFadeTime;

  // 音樂／音效指令欄位
  String audioKind;   // "BGM" 或 "SFX"
  String audioFile;
  String audioAction; // "START" 或 "STOP"
  float audioVolume;  // -1 表示沿用目前音量
  boolean audioLoop;

  VNLine(String speaker, String text, String bgKey, String leftKey, String rightKey, String focus, float bgBrightness, float bgFadeTime) {
    this.cmdType = "DIALOGUE";
    this.speaker = speaker;
    this.text = text;
    this.bgKey = bgKey;
    this.leftKey = leftKey;
    this.rightKey = rightKey;
    this.focus = focus;
    this.bgBrightness = bgBrightness;
    this.bgFadeTime = bgFadeTime;
  }

  VNLine(String audioKind, String audioFile, String audioAction, float audioVolume, boolean audioLoop) {
    this.cmdType = "AUDIO";
    this.audioKind = audioKind;
    this.audioFile = audioFile;
    this.audioAction = audioAction;
    this.audioVolume = audioVolume;
    this.audioLoop = audioLoop;
    this.speaker = "";
    this.text = "";
    this.bgKey = "bg_vn_dorm_hall.png";
    this.leftKey = "";
    this.rightKey = "";
    this.focus = "N";
    this.bgBrightness = -1.0;
    this.bgFadeTime = 0.0;
  }
}

// ============================================
// 玩家名稱劇本替換輔助函式
// ============================================
String applyPlayerNameToSpeaker(String rawSpeaker) {
  if (rawSpeaker == null) return "";
  String pName = (playerName != null && !playerName.trim().isEmpty()) ? playerName.trim() : "清潔勇者";
  String s = rawSpeaker.trim();
  if (s.equals("主角") || s.equals("主角（你）")) {
    return pName;
  }
  return s.replace("主角", pName)
          .replace("OOO", pName)
          .replace("ＯＯＯ", pName)
          .replace("{playerName}", pName)
          .replace("{玩家名稱}", pName);
}

String applyPlayerNameToDialogueText(String rawText) {
  if (rawText == null) return "";
  String pName = (playerName != null && !playerName.trim().isEmpty()) ? playerName.trim() : "清潔勇者";
  return rawText.replace("OOO", pName)
                .replace("ＯＯＯ", pName)
                .replace("{playerName}", pName)
                .replace("{玩家名稱}", pName);
}

// ============================================
// 劇情畫面整體亮度控制（0.0 全黑 <-> 1.0 原亮 <-> 2.0 白光過曝）
// 只覆蓋「背景＋角色立繪」區域，字幕格與文字維持正常；離開劇情自動恢復 1.0
// 美術組預留：目前以黑/白遮罩層呈現，後續若要改濾鏡或特效可接在 drawVNSceneBrightnessOverlay()
// ============================================
final float VN_MIN_BRIGHT = 0.0;
final float VN_MAX_BRIGHT = 2.0;

float vnCurrBright = 1.0;
float vnStartBright = 1.0;
float vnTargetBright = 1.0;
float vnBrightDuration = 0.0;
float vnBrightElapsed = 0.0;
boolean vnBrightFading = false;
int vnBrightLastMillis = 0;

void resetVNBrightness(float initialBright) {
  vnCurrBright = constrain(initialBright, VN_MIN_BRIGHT, VN_MAX_BRIGHT);
  vnStartBright = vnCurrBright;
  vnTargetBright = vnCurrBright;
  vnBrightDuration = 0.0;
  vnBrightElapsed = 0.0;
  vnBrightFading = false;
  vnBrightLastMillis = millis();
}

// 切到下一句、快轉或跳過演出時，立刻把上一句還沒跑完的亮度漸變直接完成
void finishVNBrightnessNow() {
  if (vnBrightFading) {
    vnCurrBright = vnTargetBright;
    vnStartBright = vnTargetBright;
    vnBrightElapsed = vnBrightDuration;
    vnBrightFading = false;
  }
}

// 套用該句的亮度指令：targetBright < 0 沿用上一句；fadeSec <= 0 馬上切換
void setVNBrightnessCommand(float targetBright, float fadeSec) {
  finishVNBrightnessNow();
  if (targetBright < 0) return;

  float clamped = constrain(targetBright, VN_MIN_BRIGHT, VN_MAX_BRIGHT);
  if (fadeSec <= 0.001) {
    vnCurrBright = clamped;
    vnStartBright = clamped;
    vnTargetBright = clamped;
    vnBrightDuration = 0.0;
    vnBrightElapsed = 0.0;
    vnBrightFading = false;
  } else {
    vnStartBright = vnCurrBright;
    vnTargetBright = clamped;
    vnBrightDuration = fadeSec;
    vnBrightElapsed = 0.0;
    vnBrightFading = true;
    vnBrightLastMillis = millis();
  }
}

void updateVNBrightness() {
  int now = millis();
  if (vnBrightLastMillis == 0) vnBrightLastMillis = now;
  float dt = max(0, (now - vnBrightLastMillis) / 1000.0);
  vnBrightLastMillis = now;

  if (!vnBrightFading) return;
  vnBrightElapsed += dt;
  if (vnBrightElapsed >= vnBrightDuration) {
    vnCurrBright = vnTargetBright;
    vnBrightFading = false;
  } else {
    float t = constrain(vnBrightElapsed / vnBrightDuration, 0.0, 1.0);
    float smoothT = t * t * (3.0 - 2.0 * t);
    vnCurrBright = lerp(vnStartBright, vnTargetBright, smoothT);
  }
}

// 只套用在劇情畫面（背景與角色立繪），字幕格與台詞在之後繪製，維持正常亮度
void drawVNSceneBrightnessOverlay() {
  updateVNBrightness();
  float b = constrain(vnCurrBright, VN_MIN_BRIGHT, VN_MAX_BRIGHT);
  if (abs(b - 1.0) <= 0.001) return;

  pushStyle();
  noStroke();
  if (b < 1.0) {
    // 0.0 ~ 1.0：變暗／全黑（0.0 為全黑 255）
    float darkAlpha = (1.0 - b) * 255.0;
    fill(0, 0, 0, darkAlpha);
  } else {
    // 1.0 ~ 2.0：變亮／白光過曝（2.0 為全白 255）
    float lightAlpha = (b - 1.0) * 255.0;
    fill(255, 255, 255, lightAlpha);
  }
  rect(0, 80, GAME_W, GAME_H - 80);
  popStyle();
}

// 當 vnIndex 指向（或經過）對話行時，觸發該句的畫面亮度設定
void applyBrightnessForCurrentDialogue() {
  if (vnScript.size() == 0) return;
  int idx = constrain(vnIndex, 0, vnScript.size() - 1);
  VNLine line = vnScript.get(idx);
  if ("DIALOGUE".equals(line.cmdType)) {
    setVNBrightnessCommand(line.bgBrightness, line.bgFadeTime);
  }
}

ArrayList<VNLine> vnScript = new ArrayList<VNLine>();
int vnIndex = 0;
float vnCharProgress = 0;
String vnTitle = "";
JSONArray vnChoices = null;
boolean vnIsPrologue = false;
boolean vnGoToEnding = false;

void startVisualNovel(JSONObject storyObj, boolean isPrologue) {
  startVisualNovel(storyObj, isPrologue, false);
}

// 完整版（goToEnding = true 時，播完該段劇情會切到 STATE_THE_END「THE END?」通關畫面）
void startVisualNovel(JSONObject storyObj, boolean isPrologue, boolean goToEnding) {
  clearScriptCustomAudio();
  resetVNBrightness(1.0);
  vnScript.clear();
  vnIndex = 0;
  vnCharProgress = 0;
  vnIsPrologue = isPrologue;
  vnGoToEnding = goToEnding;

  if (storyObj != null) {
    vnTitle = storyObj.isNull("title") ? "主線劇情" : applyPlayerNameToDialogueText(storyObj.getString("title"));
    vnChoices = storyObj.isNull("choices") ? null : storyObj.getJSONArray("choices");

    if (!storyObj.isNull("dialogues")) {
      JSONArray dArr = storyObj.getJSONArray("dialogues");
      for (int i = 0; i < dArr.size(); i++) {
        JSONObject d = dArr.getJSONObject(i);
        String cmdType = d.isNull("cmdType") ? "DIALOGUE" : d.getString("cmdType");
        if (cmdType.equals("AUDIO")) {
          vnScript.add(new VNLine(
            d.getString("audioKind"),
            d.getString("audioFile"),
            d.getString("audioAction"),
            d.getFloat("audioVolume"),
            d.getBoolean("audioLoop")
          ));
        } else {
          float bVal = d.isNull("bgBrightness") ? -1.0 : d.getFloat("bgBrightness");
          float fVal = d.isNull("bgFadeTime")   ?  0.0 : d.getFloat("bgFadeTime");
          String speakerName = applyPlayerNameToSpeaker(d.getString("speaker"));
          String dialogueTxt = applyPlayerNameToDialogueText(d.getString("text"));
          vnScript.add(new VNLine(
            speakerName,
            dialogueTxt,
            d.getString("bg"),
            d.getString("left"),
            d.getString("right"),
            d.isNull("focus") ? "N" : normalizeVNFocus(d.getString("focus")),
            bVal,
            fVal
          ));
        }
      }
    }

    if (vnScript.size() == 0) {
      String desc = storyObj.isNull("description") ? "劇情載入中..." : applyPlayerNameToDialogueText(storyObj.getString("description"));
      vnScript.add(new VNLine("旁白", desc, "bg_vn_dorm_hall", "vn_player_normal", "", "L", 1.0, 0.0));
    }
  } else {
    vnTitle = isPrologue ? "序章宿舍淨化作戰" : "主線劇情";
    vnScript.add(new VNLine("旁白", "（文本組尚未填寫此段劇情，點擊畫面繼續）", "bg_vn_dorm_hall", "vn_player_normal", "", "L", 1.0, 0.0));
    vnChoices = null;
  }

  gameState = 5;
  processLeadingAudioCommands();
  applyBrightnessForCurrentDialogue();
}

// 遇到音樂／音效指令時立即執行並自動推進到下一句對話
void processLeadingAudioCommands() {
  while (vnIndex < vnScript.size()) {
    VNLine line = vnScript.get(vnIndex);
    if (!"AUDIO".equals(line.cmdType)) break;

    executeScriptAudioCommand(
      line.audioKind,
      line.audioFile,
      line.audioAction,
      line.audioVolume,
      line.audioLoop
    );

    if (vnIndex < vnScript.size() - 1) {
      vnIndex++;
      vnCharProgress = 0;
    } else {
      break;
    }
  }
}

// 判斷目前 vnIndex 之後是否已無任何實際對話（即使後面還有音樂／音效指令也視為已到最後一句）
boolean isAtLastDialogue() {
  for (int i = vnIndex + 1; i < vnScript.size(); i++) {
    if ("DIALOGUE".equals(vnScript.get(i).cmdType)) {
      return false;
    }
  }
  return true;
}

// 找到最後一句實際對話的索引位置（供「跳過演出」精準跳轉）
int getLastDialogueIndex() {
  for (int i = vnScript.size() - 1; i >= 0; i--) {
    if ("DIALOGUE".equals(vnScript.get(i).cmdType)) {
      return i;
    }
  }
  return max(0, vnScript.size() - 1);
}

// 找到畫面顯示用的最近一句對話（避免最後一行為音訊指令時畫面背景消失）
VNLine getDisplayVNLine() {
  int idx = constrain(vnIndex, 0, vnScript.size() - 1);
  for (int i = idx; i >= 0; i--) {
    if ("DIALOGUE".equals(vnScript.get(i).cmdType)) {
      return vnScript.get(i);
    }
  }
  return vnScript.get(idx);
}

void drawVisualNovelUI() {
  if (vnScript.size() == 0) {
    resetVNBrightness(1.0);
    gameState = 0;
    return;
  }

  VNLine curr = getDisplayVNLine();

  // 1. 繪製全畫面背景（扣除頂部 80px 狀態列）
  PImage bgImg = getVNImageSafe(curr.bgKey);
  if (bgImg != null) {
    // 背景依 BG_DIM_VN 壓暗（只壓背景，不影響角色）；同時改用預先縮放好的快取圖，不必每幀縮放大圖
    drawImageCover(bgImg, 0, 80, GAME_W, GAME_H - 80, BG_DIM_VN);
  } else {
    drawVNBackgroundPlaceholder(curr.bgKey);
  }

  // 2. 繪製左右角色立繪（說話者高亮，非說話者微暗）
  float charMaxW = 680;
  float charMaxH = 660;
  float charBottomY = 740;
  float sideMargin = 110;

  boolean leftLit  = curr.focus.equals("L") || curr.focus.equals("B");
  boolean rightLit = curr.focus.equals("R") || curr.focus.equals("B");

  if (!curr.leftKey.isEmpty()) {
    drawVNCharacter(curr.leftKey, sideMargin, charBottomY - charMaxH, charMaxW, charMaxH, leftLit);
  }
  if (!curr.rightKey.isEmpty()) {
    drawVNCharacter(curr.rightKey, GAME_W - sideMargin - charMaxW, charBottomY - charMaxH, charMaxW, charMaxH, rightLit);
  }

  // 2.5 只對「劇情畫面（背景＋角色立繪）」套用亮度濾鏡；字幕格與文字在下方繪製，維持正常亮度
  drawVNSceneBrightnessOverlay();

  // 3. 頂部章節標題條 + 右上角「跳過劇情」按鈕
  noStroke();
  fill(15, 18, 25, 200);
  rect(40, 105, 680, 54, 8);
  fill(255, 215, 90);
  textAlign(LEFT, CENTER);
  textSize(24);
  text("" + vnTitle, 65, 132);

  drawUTButton("跳過演出 ", GAME_W - 240, 105, 200, 54, color(160));

  // 4. 下方視覺小說專用對話框（字幕格與文字不受畫面亮度影響）
  float boxX = 110;
  float boxY = 720;
  float boxW = GAME_W - 220;
  float boxH = 310;

  fill(14, 17, 26, 238);
  stroke(110, 175, 255);
  strokeWeight(4);
  rect(boxX, boxY, boxW, boxH, 14);

  // 說話者名牌（懸浮在對話框左上角）
  if (!curr.speaker.isEmpty()) {
    float tagW = max(220, curr.speaker.length() * 34 + 60);
    fill(35, 95, 180);
    stroke(150, 205, 255);
    strokeWeight(3);
    rect(boxX + 36, boxY - 30, tagW, 56, 10);

    fill(255);
    noStroke();
    textAlign(CENTER, CENTER);
    textSize(26);
    text(curr.speaker, boxX + 36 + tagW / 2, boxY - 2);
  }

  // 打字機逐字推進
  vnCharProgress = min(curr.text.length(), vnCharProgress + 0.85);
  String visibleText = curr.text.substring(0, int(vnCharProgress));

  fill(245);
  noStroke();
  textAlign(LEFT, TOP);
  textSize(30);
  textLeading(44);
  text(visibleText, boxX + 55, boxY + 48, boxW - 110, boxH - 95);

  // 5. 判斷是否為最後一句實際對話
  boolean isLastDialogue = isAtLastDialogue();
  boolean textFinished = (int(vnCharProgress) >= curr.text.length());

  if (isLastDialogue && textFinished) {
    drawVNChoicesOverlay();
  } else {
    if ((frameCount / 20) % 2 == 0) {
      fill(130, 210, 255);
      textAlign(RIGHT, BOTTOM);
      textSize(23);
      text(textFinished ? "▼ 點擊畫面繼續對話" : "▼ 點擊顯示完整台詞", boxX + boxW - 45, boxY + boxH - 28);
    }
  }
}

void drawVNChoicesOverlay() {
  noStroke();
  fill(0, 110);
  rect(0, 80, GAME_W, 635);

  if (vnChoices == null || vnChoices.size() == 0) {
    drawUTButton(vnIsPrologue ? "開始淨化宿舍！ ▶" : "繼續前進 ▶", GAME_W / 2 - 220, 380, 440, 82, color(255, 195, 60));
    return;
  }

  int count = vnChoices.size();
  float btnW = 780;
  float btnH = 78;
  float gap = 22;
  float totalH = count * btnH + (count - 1) * gap;
  float startY = 410 - totalH / 2;

  for (int i = 0; i < count; i++) {
    JSONObject ch = vnChoices.getJSONObject(i);
    String label = applyPlayerNameToDialogueText(ch.getString("text"));
    drawUTButton(" " + label, GAME_W / 2 - btnW / 2, startY + i * (btnH + gap), btnW, btnH, color(255, 195, 60));
  }
}

void handleVNMousePressed() {
  // 1. 右上角「跳過演出」按鈕：直接跳到最後一句實際對話並顯示選項，未完成亮度漸變立刻完成
  if (overBtn(GAME_W - 240, 105, 200, 54)) {
    finishVNBrightnessNow();
    if (vnScript.size() > 0) {
      int lastDialogueIdx = getLastDialogueIndex();
      VNLine lastDisplay = vnScript.get(lastDialogueIdx);
      if (vnIndex < lastDialogueIdx || vnCharProgress < lastDisplay.text.length()) {
        playSFX(SFX_CLICK);
        vnIndex = lastDialogueIdx;
        vnCharProgress = lastDisplay.text.length();
        applyBrightnessForCurrentDialogue();
        finishVNBrightnessNow();
      }
    }
    return;
  }

  if (vnScript.size() == 0) {
    finishVNBrightnessNow();
    resetVNBrightness(1.0);
    gameState = 0;
    return;
  }

  VNLine curr = getDisplayVNLine();
  boolean isLastDialogue = isAtLastDialogue();
  boolean textFinished = (int(vnCharProgress) >= curr.text.length());

  // 2. 若文字還沒跑完，點擊立刻補滿整句（亮度漸變仍依該句設定平滑進行，直到換下一句才強制完成）
  if (!textFinished) {
    playSFX(SFX_CLICK);
    vnCharProgress = curr.text.length();
    return;
  }

  // 3. 若不是最後一句實際對話，點擊進入下一句：上一句未完成亮度直接完成，並套用新一句亮度
  if (!isLastDialogue) {
    finishVNBrightnessNow();
    playSFX(SFX_CLICK);
    vnIndex++;
    vnCharProgress = 0;
    processLeadingAudioCommands();
    applyBrightnessForCurrentDialogue();
    return;
  }

  // 4. 最後一句實際對話已播完，執行尾端可能殘留的音效／音樂指令後處理選項點擊
  finishVNBrightnessNow();
  while (vnIndex + 1 < vnScript.size()) {
    vnIndex++;
    VNLine tail = vnScript.get(vnIndex);
    if ("AUDIO".equals(tail.cmdType)) {
      executeScriptAudioCommand(
        tail.audioKind,
        tail.audioFile,
        tail.audioAction,
        tail.audioVolume,
        tail.audioLoop
      );
    }
  }

  if (vnChoices == null || vnChoices.size() == 0) {
    if (overBtn(GAME_W / 2 - 220, 380, 440, 82)) {
      finishVisualNovel("出發清理宿舍！");
    }
    return;
  }

  int count = vnChoices.size();
  float btnW = 780;
  float btnH = 78;
  float gap = 22;
  float totalH = count * btnH + (count - 1) * gap;
  float startY = 410 - totalH / 2;

  for (int i = 0; i < count; i++) {
    if (overBtn(GAME_W / 2 - btnW / 2, startY + i * (btnH + gap), btnW, btnH)) {
      JSONObject ch = vnChoices.getJSONObject(i);
      applyChoice(ch);
      finishVisualNovel(applyPlayerNameToDialogueText(ch.getString("result_text")));
      return;
    }
  }
}

void finishVisualNovel(String resultMsg) {
  // 離開劇情時立刻停止漸變並把畫面亮度恢復為 1.0 正常
  finishVNBrightnessNow();
  resetVNBrightness(1.0);
  playSFX(SFX_CLICK);
  clearScriptCustomAudio();
  statusLog = resultMsg;
  vnChoices = null;

  if (vnGoToEnding) {
    vnGoToEnding = false;
    openTheEndScreen(); // 播完最終劇情後進入「THE END?」通關畫面
  } else {
    gameState = 0; // 序章或一般樓層劇情結束後回到地圖
  }
}

// 繪製視覺小說立繪（含自動後備與美術佔位符）
void drawVNCharacter(String key, float x, float y, float w, float h, boolean isHighlight) {
  PImage img = getVNImageSafe(key);
  float centerX = x + w / 2.0;
  float bottomY = y + h;

  pushStyle();
  if (img != null) {
    if (!isHighlight) tint(155, 155, 165);
    drawImageFitBottom(img, centerX, bottomY, w, h);
    noTint();
  } else {
    fill(isHighlight ? color(52, 66, 92, 230) : color(32, 38, 52, 190));
    stroke(isHighlight ? color(130, 195, 255) : color(90));
    strokeWeight(3);
    rect(x, bottomY - h, w, h, 14);

    fill(220);
    noStroke();
    textAlign(CENTER, CENTER);
    textSize(22);
    String cleanName = key.replace(".png", "");
    text("[立繪佔位符]\n" + cleanName, centerX, bottomY - h / 2.0);
  }
  popStyle();
}

// 繪製視覺小說背景佔位符
void drawVNBackgroundPlaceholder(String key) {
  pushStyle();
  fill(28, 33, 44);
  noStroke();
  rect(0, 80, GAME_W, GAME_H - 80);

  stroke(50, 58, 76);
  strokeWeight(3);
  line(0, 80, 620, 340);
  line(GAME_W, 80, GAME_W - 620, 340);
  line(0, GAME_H, 620, 680);
  line(GAME_W, GAME_H, GAME_W - 620, 680);
  noFill();
  rect(620, 340, GAME_W - 1240, 340);

  fill(120, 135, 160);
  textAlign(CENTER, TOP);
  textSize(20);
  String cleanBg = key.isEmpty() ? "bg_vn_dorm_hall" : key.replace(".png", "");
  text("[背景佔位符：" + cleanBg + ".png (1920x1080)]", GAME_W / 2, 175);
  popStyle();
}