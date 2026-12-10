// ============================================
// VNSystem.pde - 獨立視覺小說演出系統（序章 & 主線專用）
// 支援：全螢幕背景、左右角色立繪、打字機逐字特效、點擊快轉、選項分支與音樂音效指令
// ============================================

class VNLine {
  String cmdType; // "DIALOGUE" 或 "AUDIO"
  String speaker, text, bgKey, leftKey, rightKey;
  String focus;

  // 音樂／音效指令欄位
  String audioKind;   // "BGM" 或 "SFX"
  String audioFile;
  String audioAction; // "START" 或 "STOP"
  float audioVolume;  // -1 表示沿用目前音量
  boolean audioLoop;

  VNLine(String speaker, String text, String bgKey, String leftKey, String rightKey, String focus) {
    this.cmdType = "DIALOGUE";
    this.speaker = speaker;
    this.text = text;
    this.bgKey = bgKey;
    this.leftKey = leftKey;
    this.rightKey = rightKey;
    this.focus = focus;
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

// 完整版（goToEnding = true 時，播完該段劇情會切到 gameState = 4 結局畫面）
void startVisualNovel(JSONObject storyObj, boolean isPrologue, boolean goToEnding) {
  clearScriptCustomAudio();
  vnScript.clear();
  vnIndex = 0;
  vnCharProgress = 0;
  vnIsPrologue = isPrologue;
  vnGoToEnding = goToEnding;

  if (storyObj != null) {
    vnTitle = storyObj.isNull("title") ? "主線劇情" : storyObj.getString("title");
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
          vnScript.add(new VNLine(
            d.getString("speaker"),
            d.getString("text"),
            d.getString("bg"),
            d.getString("left"),
            d.getString("right"),
            d.isNull("focus") ? "N" : normalizeVNFocus(d.getString("focus"))
          ));
        }
      }
    }

    if (vnScript.size() == 0) {
      String desc = storyObj.isNull("description") ? "劇情載入中..." : storyObj.getString("description");
      vnScript.add(new VNLine("旁白", desc, "bg_vn_dorm_hall", "vn_player_normal", "", "L"));
    }
  } else {
    vnTitle = isPrologue ? "序章宿舍淨化作戰" : "主線劇情";
    vnScript.add(new VNLine("旁白", "（文本組尚未填寫此段劇情，點擊畫面繼續）", "bg_vn_dorm_hall", "vn_player_normal", "", "L"));
    vnChoices = null;
  }

  gameState = 5;
  processLeadingAudioCommands();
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
    gameState = 0;
    return;
  }

  VNLine curr = getDisplayVNLine();

  // 1. 繪製全畫面背景（扣除頂部 80px 狀態列）
  PImage bgImg = getVNImageSafe(curr.bgKey);
  if (bgImg != null) {
    image(bgImg, 0, 80, GAME_W, GAME_H - 80);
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

  // 3. 頂部章節標題條 + 右上角「跳過劇情」按鈕
  noStroke();
  fill(15, 18, 25, 200);
  rect(40, 105, 680, 54, 8);
  fill(255, 215, 90);
  textAlign(LEFT, CENTER);
  textSize(24);
  text("" + vnTitle, 65, 132);

  drawUTButton("跳過演出 ", GAME_W - 240, 105, 200, 54, color(160));

  // 4. 下方視覺小說專用對話框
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
    String label = ch.getString("text");
    drawUTButton(" " + label, GAME_W / 2 - btnW / 2, startY + i * (btnH + gap), btnW, btnH, color(255, 195, 60));
  }
}

void handleVNMousePressed() {
  // 1. 右上角「跳過演出」按鈕：直接跳到最後一句實際對話並顯示選項
  if (overBtn(GAME_W - 240, 105, 200, 54)) {
    if (vnScript.size() > 0) {
      int lastDialogueIdx = getLastDialogueIndex();
      VNLine lastDisplay = vnScript.get(lastDialogueIdx);
      if (vnIndex < lastDialogueIdx || vnCharProgress < lastDisplay.text.length()) {
        playSFX(SFX_CLICK);
        vnIndex = lastDialogueIdx;
        vnCharProgress = lastDisplay.text.length();
      }
    }
    return;
  }

  if (vnScript.size() == 0) {
    gameState = 0;
    return;
  }

  VNLine curr = getDisplayVNLine();
  boolean isLastDialogue = isAtLastDialogue();
  boolean textFinished = (int(vnCharProgress) >= curr.text.length());

  // 2. 若文字還沒跑完，點擊立刻補滿整句
  if (!textFinished) {
    playSFX(SFX_CLICK);
    vnCharProgress = curr.text.length();
    return;
  }

  // 3. 若不是最後一句實際對話，點擊進入下一句並執行沿途的音樂／音效指令
  if (!isLastDialogue) {
    playSFX(SFX_CLICK);
    vnIndex++;
    vnCharProgress = 0;
    processLeadingAudioCommands();
    return;
  }

  // 4. 最後一句實際對話已播完，執行尾端可能殘留的音效／音樂指令後處理選項點擊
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
      finishVisualNovel(ch.getString("result_text"));
      return;
    }
  }
}

void finishVisualNovel(String resultMsg) {
  playSFX(SFX_CLICK);
  clearScriptCustomAudio();
  statusLog = resultMsg;
  vnChoices = null;

  if (vnGoToEnding) {
    vnGoToEnding = false;
    gameState = 4; // 播完最終劇情後進入勝利結局彈窗
    currentEventTitle = "宿舍淨化成功！";
    currentEventDesc = "你擊敗了所有樓層的污染源，宿舍終於重見天日。";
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