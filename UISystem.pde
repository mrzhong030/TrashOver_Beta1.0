// ============================================
// UISystem.pde - 頂部狀態列、按鈕、事件彈窗、「THE END?」畫面、玩家命名畫面與 DEV 傳送選單（1920x1080 適配版）
// ============================================

// ============================================
// 通關「THE END?」專屬畫面（gameState = 7）
// 美術組預留：可載入 data/bg_the_end.png 作為通關背景圖（缺失時自動顯示深色星空質感底色）
// 文本組預留：副標題「(第五章12/24 00:00上線)」可依實際檔期調整
// ============================================
final int STATE_THE_END = 7;
PImage imgBgTheEnd = null;
boolean theEndBgChecked = false;

void openTheEndScreen() {
  if (!theEndBgChecked) {
    imgBgTheEnd = loadImageSafe("bg_the_end.png");
    theEndBgChecked = true;
  }
  clearScriptCustomAudio();
  gameState = STATE_THE_END;
}

void drawTheEndScreen() {
  pushStyle();

  // 1. 背景：若有美術組提供的 bg_the_end.png 則鋪滿，否則繪製深邃暗紫黑背景
  if (imgBgTheEnd != null) {
    drawImageCover(imgBgTheEnd, 0, 0, GAME_W, GAME_H, 110);
  } else {
    noStroke();
    fill(14, 15, 24);
    rect(0, 0, GAME_W, GAME_H);
  }

  // 外框裝飾線
  noFill();
  stroke(255, 220, 110, 90);
  strokeWeight(3);
  rect(60, 110, GAME_W - 120, GAME_H - 170, 16);

  // 2. 主標題：THE END?（帶微幅呼吸光暈感）
  float pulse = sin(frameCount * 0.05) * 6;
  textAlign(CENTER, CENTER);

  // 文字陰影
  fill(0, 180);
  textSize(128);
  text("THE END?", GAME_W / 2.0 + 5, GAME_H * 0.40 + 5 + pulse * 0.3);

  // 主字體
  fill(255, 235, 140);
  text("THE END?", GAME_W / 2.0, GAME_H * 0.40 + pulse * 0.3);

  // 3. 副標題：(第五章12/24 00:00上線)
  fill(210, 220, 240);
  textSize(34);
  text("(第五章12/24 00:00上線)", GAME_W / 2.0, GAME_H * 0.54);

  // 4. 重新遊玩按鈕
  float btnW = 320;
  float btnH = 82;
  float btnX = (GAME_W - btnW) / 2.0;
  float btnY = GAME_H * 0.68;
  drawMenuButton("重新遊玩", btnX, btnY, btnW, btnH);

  popStyle();
}

void handleTheEndMousePressed() {
  if (mouseButton != LEFT) return;
  float btnW = 320;
  float btnH = 82;
  float btnX = (GAME_W - btnW) / 2.0;
  float btnY = GAME_H * 0.68;
  if (overBtn(btnX, btnY, btnW, btnH)) {
    playSFX(SFX_CLICK);
    restartNewRun();
  }
}

// ============================================
// 玩家命名畫面（gameState = 8，位於主選單「開始遊戲」與序章 story_0 之間）
// 美術組預留：可載入 data/bg_name_input.png 作為命名畫面背景（缺失時自動顯示深色質感底色）
// 文本組預留：劇本中說話者為「主角」或台詞包含「OOO」、「{playerName}」、「{玩家名稱}」會自動替換為玩家輸入名稱
// ============================================
final int STATE_NAME_INPUT = 8;
PImage imgBgNameInput = null;
boolean nameInputBgChecked = false;

String nameInputBuffer = "";
String nameInputWarning = "";
final int MAX_PLAYER_NAME_LEN = 12;

void openNameInputScreen() {
  if (!nameInputBgChecked) {
    imgBgNameInput = loadImageSafe("bg_name_input.png");
    nameInputBgChecked = true;
  }
  nameInputBuffer = (playerName != null && !playerName.isEmpty()) ? playerName : "";
  nameInputWarning = "";
  clearScriptCustomAudio();
  gameState = STATE_NAME_INPUT;
}

// 過濾只保留中文字、英文字母與數字
String sanitizePlayerName(String raw) {
  if (raw == null) return "";
  StringBuilder sb = new StringBuilder();
  for (int i = 0; i < raw.length(); i++) {
    char ch = raw.charAt(i);
    boolean isAsciiAlphaNum = (ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z') || (ch >= '0' && ch <= '9');
    boolean isCJK = (ch >= '\u4E00' && ch <= '\u9FFF') || (ch >= '\u3400' && ch <= '\u4DBF');
    if (isAsciiAlphaNum || isCJK) {
      sb.append(ch);
      if (sb.length() >= MAX_PLAYER_NAME_LEN) break;
    }
  }
  return sb.toString();
}

void drawNameInputScreen() {
  pushStyle();

  // 1. 背景（美術組預留 bg_name_input.png）
  if (imgBgNameInput != null) {
    drawImageCover(imgBgNameInput, 0, 0, GAME_W, GAME_H, 120);
  } else if (imgBgMainMenu != null) {
    drawImageCover(imgBgMainMenu, 0, 0, GAME_W, GAME_H, 165);
  } else {
    noStroke();
    fill(18, 20, 32);
    rect(0, 0, GAME_W, GAME_H);
  }

  // 2. 中央面板
  float pw = 920;
  float ph = 560;
  float px = (GAME_W - pw) / 2.0;
  float py = (GAME_H - ph) / 2.0;

  fill(16, 18, 28, 242);
  stroke(255, 215, 90);
  strokeWeight(4);
  rect(px, py, pw, ph, 18);

  // 標題與說明
  fill(255, 225, 110);
  noStroke();
  textAlign(CENTER, TOP);
  textSize(42);
  text("請輸入你的角色名稱", GAME_W / 2.0, py + 48);

  fill(195, 205, 225);
  textSize(22);
  text("支援中文、英文與數字（最多 " + MAX_PLAYER_NAME_LEN + " 個字元）", GAME_W / 2.0, py + 108);

  // 3. 文字輸入框
  float boxW = 660;
  float boxH = 86;
  float boxX = (GAME_W - boxW) / 2.0;
  float boxY = py + 172;

  fill(28, 32, 46);
  stroke(110, 200, 255);
  strokeWeight(3.5);
  rect(boxX, boxY, boxW, boxH, 12);

  // 顯示輸入文字與閃爍游標
  String cursor = ((frameCount / 25) % 2 == 0) ? "|" : "";
  noStroke();
  textAlign(CENTER, CENTER);
  textSize(34);
  if (nameInputBuffer.isEmpty()) {
    fill(120, 130, 150);
    text("請直接輸入或點下方中文輸入框" + cursor, GAME_W / 2.0, boxY + boxH / 2.0 - 2);
  } else {
    fill(255);
    text(nameInputBuffer + cursor, GAME_W / 2.0, boxY + boxH / 2.0 - 2);
  }

  // 字數統計與提示訊息
  fill(160, 175, 195);
  textAlign(RIGHT, TOP);
  textSize(19);
  text(nameInputBuffer.length() + " / " + MAX_PLAYER_NAME_LEN, boxX + boxW - 8, boxY + boxH + 10);

  if (!nameInputWarning.isEmpty()) {
    fill(255, 110, 110);
    textAlign(LEFT, TOP);
    textSize(20);
    text("※ " + nameInputWarning, boxX + 8, boxY + boxH + 10);
  }

  // 4. 輔助按鈕列：系統中文輸入框 / 清空
  float subBtnY = py + 312;
  drawUTButton("使用中文輸入法視窗", boxX, subBtnY, 320, 62, color(110, 200, 255));
  drawUTButton("清空重填", boxX + boxW - 210, subBtnY, 210, 62, color(180));

  // 5. 底部確認與返回按鈕
  float mainBtnY = py + ph - 115;
  drawMenuButton("返回封面", px + 90, mainBtnY, 280, 74);
  drawMenuButton("確認出發 ▶", px + pw - 370, mainBtnY, 280, 74);

  popStyle();
}

void openSystemChineseInputDialog() {
  try {
    javax.swing.UIManager.setLookAndFeel(javax.swing.UIManager.getSystemLookAndFeelClassName());
  } catch (Exception e) {
  }
  Object res = javax.swing.JOptionPane.showInputDialog(
    null,
    "請輸入玩家名稱（支援中文、英文與數字，最多 " + MAX_PLAYER_NAME_LEN + " 字）：",
    "輸入玩家名稱",
    javax.swing.JOptionPane.PLAIN_MESSAGE,
    null,
    null,
    nameInputBuffer
  );
  if (res != null) {
    String raw = res.toString();
    String clean = sanitizePlayerName(raw);
    nameInputBuffer = clean;
    if (!raw.trim().equals(clean)) {
      nameInputWarning = "已自動過濾不支援的符號或超出長度部分";
    } else {
      nameInputWarning = "";
    }
  }
}

void confirmPlayerNameAndStartPrologue() {
  String finalName = sanitizePlayerName(nameInputBuffer.trim());
  if (finalName.isEmpty()) {
    nameInputWarning = "名稱不能為空，請至少輸入 1 個中文字、英文字母或數字！";
    playSFX(SFX_ERROR);
    return;
  }
  playerName = finalName;
  playSFX(SFX_CLICK);
  startVisualNovel(getMainStory("story_0"), true); // 確認名稱後正式進入序章
}

void handleNameInputMousePressed() {
  if (mouseButton != LEFT) return;

  float pw = 920;
  float ph = 560;
  float px = (GAME_W - pw) / 2.0;
  float py = (GAME_H - ph) / 2.0;
  float boxW = 660;
  float boxH = 86;
  float boxX = (GAME_W - boxW) / 2.0;
  float boxY = py + 172;
  float subBtnY = py + 312;
  float mainBtnY = py + ph - 115;

  // 點擊輸入框本體或「使用中文輸入法視窗」按鈕皆可叫出原生中文輸入對話框
  if (overBtn(boxX, boxY, boxW, boxH) || overBtn(boxX, subBtnY, 320, 62)) {
    playSFX(SFX_CLICK);
    openSystemChineseInputDialog();
    return;
  }

  // 清空按鈕
  if (overBtn(boxX + boxW - 210, subBtnY, 210, 62)) {
    playSFX(SFX_CLICK);
    nameInputBuffer = "";
    nameInputWarning = "";
    return;
  }

  // 返回封面
  if (overBtn(px + 90, mainBtnY, 280, 74)) {
    playSFX(SFX_CLICK);
    openMainMenu();
    return;
  }

  // 確認出發（進入序章）
  if (overBtn(px + pw - 370, mainBtnY, 280, 74)) {
    confirmPlayerNameAndStartPrologue();
  }
}

void handleNameInputKeyPressed() {
  if (key == ESC) {
    key = 0;
    playSFX(SFX_CLICK);
    openMainMenu();
    return;
  }
  if (keyCode == BACKSPACE || key == '\b') {
    if (nameInputBuffer.length() > 0) {
      nameInputBuffer = nameInputBuffer.substring(0, nameInputBuffer.length() - 1);
      nameInputWarning = "";
    }
    return;
  }
  if (key == ENTER || key == RETURN) {
    confirmPlayerNameAndStartPrologue();
  }
}

void handleNameInputKeyTyped() {
  if (key == CODED || key == '\b' || key == '\n' || key == '\r' || key == ESC) return;
  boolean isAsciiAlphaNum = (key >= 'a' && key <= 'z') || (key >= 'A' && key <= 'Z') || (key >= '0' && key <= '9');
  boolean isCJK = (key >= '\u4E00' && key <= '\u9FFF') || (key >= '\u3400' && key <= '\u4DBF');

  if (isAsciiAlphaNum || isCJK) {
    if (nameInputBuffer.length() < MAX_PLAYER_NAME_LEN) {
      nameInputBuffer += key;
      nameInputWarning = "";
    } else {
      nameInputWarning = "已達字數上限（最多 " + MAX_PLAYER_NAME_LEN + " 字）";
    }
  } else {
    nameInputWarning = "僅支援中文、英文與數字（若使用注音請點「使用中文輸入法視窗」）";
  }
}

void drawTopUI() {
  fill(35, 38, 45);
  noStroke();
  rect(0, 0, GAME_W, 80);

  textSize(24);
  fill(godMode ? color(255, 215, 0) : color(255));
  textAlign(LEFT, CENTER);
  String hpLabel = godMode ? "HP: ∞ (無敵)" : ("HP: " + playerHP + "/" + maxHP);
  text(hpLabel, 40, 40);

  // 能量文字與迷你能量條
  fill(100, 210, 255);
  text("能量: " + playerEnergy + "/" + maxEnergy, 260, 26);

  float eBarX = 260;
  float eBarY = 50;
  float eBarW = 190;
  float eBarH = 12;
  fill(55, 65, 80);
  rect(eBarX, eBarY, eBarW, eBarH, 6);
  fill(70, 195, 255);
  float eRatio = constrain((float)playerEnergy / maxEnergy, 0, 1);
  rect(eBarX, eBarY, eBarW * eRatio, eBarH, 6);

  fill(255);
  text("回收金: $" + money, 495, 40);
  if (currentFloor == 0) {
    text("第 0 層 (教學)", 715, 40);
  } else if (currentFloor < 5) {
    text("第 " + currentFloor + " / 4 層", 715, 40);
  } else {
    text("第 ??? / 4 層", 715, 40);
  }

  fill(255, 220, 100);
  text(statusLog, 920, 40);
}

boolean overBtn(float x, float y, float w, float h) {
  return vMouseX > x && vMouseX < x + w && vMouseY > y && vMouseY < y + h;
}

// ============================================
// 自適應按鈕與文字排版輔助函式
// ============================================

// 計算文字在指定 maxW 寬度下自動換行後的行數（考慮 \n 與中英文逐字寬度）
int countWrappedLines(String str, float maxW, float fontSize) {
  if (str == null || str.isEmpty()) return 1;
  pushStyle();
  textSize(fontSize);
  int lines = 0;
  String[] paragraphs = split(str, '\n');
  for (String p : paragraphs) {
    if (p.isEmpty()) {
      lines++;
      continue;
    }
    float currW = 0;
    int lineCountInPara = 1;
    for (int i = 0; i < p.length(); i++) {
      float cw = textWidth(p.charAt(i));
      if (currW + cw > maxW && currW > 0) {
        lineCountInPara++;
        currW = cw;
      } else {
        currW += cw;
      }
    }
    lines += lineCountInPara;
  }
  popStyle();
  return max(1, lines);
}

// 計算自適應標題最適合的字級（若超過 2 行，自動縮小到 minSize 並保留換行）
float fitPopupTitleSize(String title, float maxW, float baseSize, float minSize) {
  float sz = baseSize;
  while (sz > minSize && countWrappedLines(title, maxW, sz) > 2) {
    sz -= 2;
  }
  return sz;
}

void drawButton(String label, float x, float y, float w, float h) {
  drawButtonWrapped(label, x, y, w, h, 22);
}

// 支援自動換行與左右內距的按鈕繪製（避免長選項衝出按鈕邊界）
void drawButtonWrapped(String label, float x, float y, float w, float h, float fontSize) {
  boolean hover = overBtn(x, y, w, h);
  pushStyle();
  fill(hover ? color(70, 130, 220) : color(50, 100, 180));
  noStroke();
  rect(x, y, w, h, 10);

  fill(255);
  textAlign(CENTER, CENTER);
  textSize(fontSize);
  textLeading(fontSize * 1.32);

  float padX = 24;
  float padY = 8;
  rectMode(CORNER);
  text(label, x + padX, y + padY, max(40, w - padX * 2), max(20, h - padY * 2));
  popStyle();
}

// 計算每個事件選項按鈕的動態尺寸與位置：[i][0]=x, [i][1]=y, [i][2]=w, [i][3]=h
float[][] computeEventChoiceRects(float popupW, float choicesTopY) {
  if (currentEventChoices == null || currentEventChoices.size() == 0) {
    float[][] single = new float[1][4];
    single[0][2] = 280;
    single[0][3] = 65;
    single[0][0] = GAME_W / 2.0 - single[0][2] / 2.0;
    single[0][1] = choicesTopY;
    return single;
  }

  int n = currentEventChoices.size();
  float[][] rects = new float[n][4];
  float minBtnW = 420;
  float maxBtnW = popupW - 140; // 留左右安全邊距，絕不超出白框
  float fontSize = 22;
  float lineH = fontSize * 1.35;
  float padX = 28;
  float padY = 16;
  float gap = 16;

  // 1. 先找出所有選項中最寬需要多寬（讓同組選項按鈕對齊等寬，視覺更整齊）
  pushStyle();
  textSize(fontSize);
  float unifiedW = minBtnW;
  for (int i = 0; i < n; i++) {
    String label = currentEventChoices.getJSONObject(i).getString("text");
    float rawW = textWidth(label) + padX * 2;
    unifiedW = max(unifiedW, rawW);
  }
  unifiedW = constrain(unifiedW, minBtnW, maxBtnW);
  popStyle();

  // 2. 依統一寬度計算每個選項換行後的各自高度與 Y 座標
  float currY = choicesTopY;
  for (int i = 0; i < n; i++) {
    String label = currentEventChoices.getJSONObject(i).getString("text");
    int lines = countWrappedLines(label, unifiedW - padX * 2, fontSize);
    float btnH = max(62, lines * lineH + padY * 2);

    rects[i][0] = GAME_W / 2.0 - unifiedW / 2.0;
    rects[i][1] = currY;
    rects[i][2] = unifiedW;
    rects[i][3] = btnH;
    currY += btnH + gap;
  }

  return rects;
}

void drawRoomPopup() {
  if (gameState == 1) {
    drawBattleUI();
    return;
  } else if (gameState == 3) {
    drawShopUI();
    return;
  }

  float popupW = 960; // 1920 畫布的一半寬度，長標題與長選項更舒適
  float contentW = popupW - 120;
  float topPad = 42;
  float bottomPad = 42;

  // --- 狀態 A：事件結果畫面 ---
  if (gameState == 2 && eventResultShown) {
    String fullTitle = currentEventTitle + " - 結果";
    float titleSize = fitPopupTitleSize(fullTitle, contentW, 32, 24);
    int titleLines = countWrappedLines(fullTitle, contentW, titleSize);
    float titleH = titleLines * (titleSize * 1.35);

    String bodyText = (currentEventResultText != null && !currentEventResultText.isEmpty())
      ? currentEventResultText
      : "事情就這樣告一段落了。";
    float bodySize = 24;
    int bodyLines = countWrappedLines(bodyText, contentW, bodySize);
    float bodyH = max(90, bodyLines * (bodySize * 1.45));

    float btnW = 260;
    float btnH = 65;
    float popupH = constrain(topPad + titleH + 26 + bodyH + 34 + btnH + bottomPad, 440, GAME_H - 140);
    float centerY = GAME_H / 2.0 + 30;
    float topY = centerY - popupH / 2.0;

    pushStyle();
    fill(255);
    stroke(50);
    strokeWeight(4);
    rectMode(CENTER);
    rect(GAME_W / 2.0, centerY, popupW, popupH, 18);
    rectMode(CORNER);

    // 自動換行標題
    fill(30);
    textAlign(CENTER, TOP);
    textSize(titleSize);
    textLeading(titleSize * 1.35);
    text(fullTitle, GAME_W / 2.0 - contentW / 2.0, topY + topPad, contentW, titleH + 12);

    // 自動換行結果內文
    fill(50);
    textAlign(CENTER, TOP);
    textSize(bodySize);
    textLeading(bodySize * 1.45);
    text(bodyText, GAME_W / 2.0 - contentW / 2.0, topY + topPad + titleH + 26, contentW, bodyH + 12);

    drawButton("繼續前進", GAME_W / 2.0 - btnW / 2.0, topY + popupH - bottomPad - btnH, btnW, btnH);
    popStyle();
    return;
  }

  // --- 狀態 B：事件題目＋選項畫面（或結局畫面） ---
  float titleSize = fitPopupTitleSize(currentEventTitle, contentW, 32, 24);
  int titleLines = countWrappedLines(currentEventTitle, contentW, titleSize);
  float titleH = titleLines * (titleSize * 1.35);

  float descSize = 22;
  int descLines = countWrappedLines(currentEventDesc, contentW, descSize);
  float descH = max(80, descLines * (descSize * 1.45));

  // 先試算選項區總高度，讓外框高度一起自適應
  float choicesTotalH = 65;
  if (gameState == 2) {
    float[][] choiceRects = computeEventChoiceRects(popupW, 0);
    choicesTotalH = choiceRects[choiceRects.length - 1][1] + choiceRects[choiceRects.length - 1][3];
  }

  float popupH = constrain(topPad + titleH + 22 + descH + 30 + choicesTotalH + bottomPad, 500, GAME_H - 130);
  float centerY = GAME_H / 2.0 + 30;
  float topY = centerY - popupH / 2.0;

  pushStyle();
  fill(255);
  stroke(50);
  strokeWeight(4);
  rectMode(CENTER);
  rect(GAME_W / 2.0, centerY, popupW, popupH, 18);
  rectMode(CORNER);

  // 1. 自動換行標題（保證不左右溢出）
  fill(30);
  textAlign(CENTER, TOP);
  textSize(titleSize);
  textLeading(titleSize * 1.35);
  text(currentEventTitle, GAME_W / 2.0 - contentW / 2.0, topY + topPad, contentW, titleH + 12);

  // 2. 自動換行事件敘述
  float descTopY = topY + topPad + titleH + 22;
  fill(80);
  textAlign(CENTER, TOP);
  textSize(descSize);
  textLeading(descSize * 1.45);
  text(currentEventDesc, GAME_W / 2.0 - contentW / 2.0, descTopY, contentW, descH + 12);

// 3. 繪製自適應選項按鈕
  float choicesTopY = descTopY + descH + 28;
  if (gameState == 2) {
    drawEventChoices(popupW, choicesTopY);
  } else if (gameState == 4) {
    float endBtnW = 280;
    float endBtnH = 68;
    float endGap = 40;
    float endStartX = GAME_W / 2.0 - (endBtnW * 2 + endGap) / 2.0;
    float endBtnY = topY + popupH - bottomPad - endBtnH;
    drawButton("重新戰鬥", endStartX, endBtnY, endBtnW, endBtnH);
    drawButton("重新開始整局", endStartX + endBtnW + endGap, endBtnY, endBtnW, endBtnH);
  }
  popStyle();
}

void drawEventChoices(float popupW, float choicesTopY) {
  float[][] rects = computeEventChoiceRects(popupW, choicesTopY);

  if (currentEventChoices == null || currentEventChoices.size() == 0) {
    drawButtonWrapped("繼續前進", rects[0][0], rects[0][1], rects[0][2], rects[0][3], 22);
    return;
  }

  for (int i = 0; i < currentEventChoices.size(); i++) {
    String label = currentEventChoices.getJSONObject(i).getString("text");
    drawButtonWrapped(label, rects[i][0], rects[i][1], rects[i][2], rects[i][3], 22);
  }
}

void handleEventMousePressed() {
  float popupW = 960;
  float contentW = popupW - 120;
  float topPad = 42;
  float bottomPad = 42;

  if (eventResultShown) {
    String fullTitle = currentEventTitle + " - 結果";
    float titleSize = fitPopupTitleSize(fullTitle, contentW, 32, 24);
    float titleH = countWrappedLines(fullTitle, contentW, titleSize) * (titleSize * 1.35);

    String bodyText = (currentEventResultText != null && !currentEventResultText.isEmpty())
      ? currentEventResultText
      : "事情就這樣告一段落了。";
    float bodySize = 24;
    float bodyH = max(90, countWrappedLines(bodyText, contentW, bodySize) * (bodySize * 1.45));

    float btnW = 260;
    float btnH = 65;
    float popupH = constrain(topPad + titleH + 26 + bodyH + 34 + btnH + bottomPad, 440, GAME_H - 140);
    float centerY = GAME_H / 2.0 + 30;
    float topY = centerY - popupH / 2.0;

    if (overBtn(GAME_W / 2.0 - btnW / 2.0, topY + popupH - bottomPad - btnH, btnW, btnH)) {
      playSFX(SFX_CLICK);
      eventResultShown = false;
      currentEventResultText = "";
      currentEventChoices = null;
      gameState = 0;
    }
    return;
  }

  // 同步計算與 drawRoomPopup 完全一致的按鈕座標
  float titleSize = fitPopupTitleSize(currentEventTitle, contentW, 32, 24);
  float titleH = countWrappedLines(currentEventTitle, contentW, titleSize) * (titleSize * 1.35);
  float descSize = 22;
  float descH = max(80, countWrappedLines(currentEventDesc, contentW, descSize) * (descSize * 1.45));

  float[][] probeRects = computeEventChoiceRects(popupW, 0);
  float choicesTotalH = probeRects[probeRects.length - 1][1] + probeRects[probeRects.length - 1][3];
  float popupH = constrain(topPad + titleH + 22 + descH + 30 + choicesTotalH + bottomPad, 500, GAME_H - 130);
  float centerY = GAME_H / 2.0 + 30;
  float topY = centerY - popupH / 2.0;
  float choicesTopY = topY + topPad + titleH + 22 + descH + 28;

  float[][] rects = computeEventChoiceRects(popupW, choicesTopY);

  if (currentEventChoices == null || currentEventChoices.size() == 0) {
    if (overBtn(rects[0][0], rects[0][1], rects[0][2], rects[0][3])) {
      playSFX(SFX_CLICK);
      currentEventChoices = null;
      gameState = 0;
    }
    return;
  }

  for (int i = 0; i < currentEventChoices.size(); i++) {
    if (overBtn(rects[i][0], rects[i][1], rects[i][2], rects[i][3])) {
      JSONObject choice = currentEventChoices.getJSONObject(i);
      playSFX(SFX_CLICK);
      applyChoice(choice);
      String resText = choice.isNull("result_text") ? "" : choice.getString("result_text");
      statusLog = resText;
      currentEventResultText = resText;
      currentEventChoices = null;
      eventResultShown = true;
      return;
    }
  }
}

// 完整重置回到第 0 層（進入序章前先開啟玩家命名畫面）
void restartNewRun() {
  currentFloor = 0;
  maxHP = 70;
  playerHP = maxHP;
  maxEnergy = 100;
  playerEnergy = maxEnergy;
  money = 20;

  // 重置背包道具與分頁／面板狀態
  initPlayerInventory();
  backpackOpen = false;
  backpackPage = 0;
  backpackMsg = "";
  itemPage = 0;

  // 重置事件彈窗與狀態列提示
  eventResultShown = false;
  currentEventResultText = "";
  currentEventChoices = null;
  statusLog = "歡迎來到《TrashOver》！";

  // 清除作弊與無敵狀態、重置戰鬥與第 0 層地圖
  godMode = false;
  cheatInputBuffer = "";
  resetBattle();
  generateFloorMap(0);
  openNameInputScreen(); // 先讓玩家填入名稱，確認後再播放序章 story_0
}

void handleEndingMousePressed() {
  float popupW = 960;
  float contentW = popupW - 120;
  float topPad = 42;
  float bottomPad = 42;

  float titleSize = fitPopupTitleSize(currentEventTitle, contentW, 32, 24);
  float titleH = countWrappedLines(currentEventTitle, contentW, titleSize) * (titleSize * 1.35);
  float descSize = 22;
  float descH = max(80, countWrappedLines(currentEventDesc, contentW, descSize) * (descSize * 1.45));
  float choicesTotalH = 68;

  float popupH = constrain(topPad + titleH + 22 + descH + 30 + choicesTotalH + bottomPad, 500, GAME_H - 130);
  float centerY = GAME_H / 2.0 + 30;
  float topY = centerY - popupH / 2.0;

  float endBtnW = 280;
  float endBtnH = 68;
  float endGap = 40;
  float endStartX = GAME_W / 2.0 - (endBtnW * 2 + endGap) / 2.0;
  float endBtnY = topY + popupH - bottomPad - endBtnH;

  // 1. 重新戰鬥（保留目前樓層與地圖進度，還原戰前狀態重打本場敵人）
  if (overBtn(endStartX, endBtnY, endBtnW, endBtnH)) {
    playSFX(SFX_CLICK);
    retryCurrentBattle();
    return;
  }

  // 2. 重新開始整局（回到第 0 層重新命名）
  if (overBtn(endStartX + endBtnW + endGap, endBtnY, endBtnW, endBtnH)) {
    playSFX(SFX_CLICK);
    restartNewRun();
  }
}
// ============================================
// DEV 測試面板：輸入 "Zhong67" 開啟樓層與劇情快速跳轉
// 方便檢視各層地圖 Bug、美術組驗收背景立繪、文本組預覽劇情
// ============================================
boolean floorWarpOpen = false;

void openFloorWarpMenu() {
  floorWarpOpen = true;
  backpackOpen = false;
  audioSettingsOpen = false;
  playSFX(SFX_CLICK);
  statusLog = "【DEV】已開啟樓層與劇情快速傳送選單（按 ESC 或點關閉離開）";
}

void warpToFloorForDebug(int targetFloor) {
  floorWarpOpen = false;

  // 清理目前可能進行中的戰鬥、事件、視覺小說與音訊狀態
  resetBattle();
  clearScriptCustomAudio();
  finishVNBrightnessNow();
  resetVNBrightness(1.0);
  eventResultShown = false;
  currentEventResultText = "";
  currentEventChoices = null;

  currentFloor = constrain(targetFloor, 0, totalFloors);
  generateFloorMap(currentFloor);

  // 若玩家當前 HP 歸零則先補滿，避免傳送後處於瀕死狀態
  if (playerHP <= 0) playerHP = maxHP;

  gameState = 0;
  playSFX(SFX_CLICK);
  statusLog = "【DEV 傳送】已前往第 " + currentFloor + " 層地圖！";
}

void playStoryForDebug(String storyId, boolean isPrologue, boolean goToEnding) {
  floorWarpOpen = false;
  resetBattle();
  eventResultShown = false;
  currentEventResultText = "";
  currentEventChoices = null;
  playSFX(SFX_CLICK);
  startVisualNovel(getMainStory(storyId), isPrologue, goToEnding);
}

void warpToStoryNodeForDebug(int targetFloor) {
  floorWarpOpen = false;
  resetBattle();
  clearScriptCustomAudio();
  finishVNBrightnessNow();
  resetVNBrightness(1.0);
  eventResultShown = false;
  currentEventResultText = "";
  currentEventChoices = null;

  currentFloor = constrain(targetFloor, 1, totalFloors);
  generateFloorMap(currentFloor);
  if (playerHP <= 0) playerHP = maxHP;

  // 尋找該層地圖的 "STORY"（主線格）節點並直接踏入
  Node storyNode = null;
  for (Node n : nodes) {
    if ("STORY".equals(n.type)) {
      storyNode = n;
      break;
    }
  }

  playSFX(SFX_CLICK);
  if (storyNode != null) {
    enterNode(storyNode);
    statusLog = "【DEV 傳送】已跳轉至第 " + currentFloor + " 層主線格（STORY）！";
  } else {
    startVisualNovel(getMainStory("story_" + currentFloor), false, false);
  }
}

void drawFloorWarpOverlay() {
  if (!floorWarpOpen) return;

  pushStyle();
  noStroke();
  fill(0, 185);
  rect(0, 0, GAME_W, GAME_H);

  float px = 220;
  float py = 120;
  float pw = GAME_W - 440;
  float ph = 840;

  fill(14, 17, 24);
  stroke(255, 210, 75);
  strokeWeight(4);
  rect(px, py, pw, ph, 14);

  fill(255, 220, 90);
  noStroke();
  textAlign(LEFT, TOP);
  textSize(32);
  text("【DEV 測試選單】樓層與劇情快速傳送 (Zhong67)", px + 45, py + 30);

  fill(185, 200, 220);
  textSize(20);
  text("點選目標樓層可直接切換地圖；右側「關前」會直接傳送到該層主線格 (STORY)：", px + 45, py + 76);

  // 左半部：直接傳送到第 0 ~ 5 層地圖
  fill(120, 210, 255);
  textSize(24);
  text("1. 傳送至指定樓層地圖", px + 45, py + 125);

  String[] floorLabels = {
    "第 0 層（教學熱身層）",
    "第 1 層（正式樓層 1）",
    "第 2 層（正式樓層 2）",
    "第 3 層（正式樓層 3）",
    "第 4 層（正式樓層 4）",
    "第 5 層（隱藏最終層）"
  };

  float leftBtnW = 560;
  float btnH = 74;
  float gapY = 18;
  for (int f = 0; f <= 5; f++) {
    float by = py + 170 + f * (btnH + gapY);
    color accent = (f == currentFloor) ? color(90, 235, 130) : color(110, 195, 255);
    String tag = (f == currentFloor) ? "  ◀ 目前所在" : "";
    drawUTButton(floorLabels[f] + tag, px + 45, by, leftBtnW, btnH, accent);
  }

  // 右半部：快速播放各層主線劇情（方便文本組／美術組驗收）
  float rightX = px + 655;
  float rightBtnW = pw - 700;
  fill(255, 190, 90);
  textAlign(LEFT, TOP);
  textSize(24);
  text("2. 直接播放主線劇情（驗收文本／亮度／立繪）", rightX, py + 125);

  drawUTButton("序章劇情 (story_0)", rightX, py + 170, rightBtnW, 64, color(255, 180, 70));

  float smallW = (rightBtnW - 18) / 2.0;
  for (int f = 1; f <= 5; f++) {
    float ry = py + 170 + f * 78;
    drawUTButton("第 " + f + " 層進場 (story_" + f + "_start)", rightX, ry, smallW, 62, color(160, 200, 255));
    drawUTButton("第 " + f + " 層關前主線格 (story_" + f + ")", rightX + smallW + 18, ry, smallW, 62, color(255, 160, 110));
  }

  float bottomRowY = py + 170 + 6 * 78;
  drawUTButton("最終結局劇情 (story_ending)", rightX, bottomRowY, smallW, 64, color(255, 215, 80));
  drawUTButton("直接看 THE END? 畫面", rightX + smallW + 18, bottomRowY, smallW, 64, color(210, 150, 255));

  // 底部關閉按鈕
  drawUTButton("關閉選單 (ESC)", px + pw - 260, py + ph - 88, 215, 62, color(160));
  popStyle();
}

boolean handleFloorWarpMousePressed() {
  if (!floorWarpOpen) return false;
  if (mouseButton != LEFT) return true;

  float px = 220;
  float py = 120;
  float pw = GAME_W - 440;
  float ph = 840;

  // 關閉按鈕
  if (overBtn(px + pw - 260, py + ph - 88, 215, 62)) {
    floorWarpOpen = false;
    playSFX(SFX_CLICK);
    return true;
  }

  // 左半部：傳送至第 0 ~ 5 層
  float leftBtnW = 560;
  float btnH = 74;
  float gapY = 18;
  for (int f = 0; f <= 5; f++) {
    float by = py + 170 + f * (btnH + gapY);
    if (overBtn(px + 45, by, leftBtnW, btnH)) {
      warpToFloorForDebug(f);
      return true;
    }
  }

  // 右半部：直接播放主線劇情
  float rightX = px + 655;
  float rightBtnW = pw - 700;
  if (overBtn(rightX, py + 170, rightBtnW, 64)) {
    playStoryForDebug("story_0", true, false);
    return true;
  }

  float smallW = (rightBtnW - 18) / 2.0;
  for (int f = 1; f <= 5; f++) {
    float ry = py + 170 + f * 78;
    if (overBtn(rightX, ry, smallW, 62)) {
      currentFloor = f;
      generateFloorMap(f);
      playStoryForDebug("story_" + f + "_start", false, false);
      return true;
    }
    if (overBtn(rightX + smallW + 18, ry, smallW, 62)) {
      warpToStoryNodeForDebug(f);
      return true;
    }
  }

  float bottomRowY = py + 170 + 6 * 78;
  if (overBtn(rightX, bottomRowY, smallW, 64)) {
    playStoryForDebug("story_ending", false, true);
    return true;
  }
  if (overBtn(rightX + smallW + 18, bottomRowY, smallW, 64)) {
    floorWarpOpen = false;
    playSFX(SFX_CLICK);
    openTheEndScreen();
    return true;
  }

  return true; // 點在面板空白處也吃掉點擊，避免誤觸底層地圖
}