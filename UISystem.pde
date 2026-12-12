// ============================================
// UISystem.pde - 頂部狀態列、按鈕、事件彈窗、「THE END?」畫面與 DEV 傳送選單（1920x1080 適配版）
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

void drawButton(String label, float x, float y, float w, float h) {
  boolean hover = overBtn(x, y, w, h);
  fill(hover ? color(70, 130, 220) : color(50, 100, 180));
  noStroke();
  rect(x, y, w, h, 10);
  fill(255);
  textAlign(CENTER, CENTER);
  textSize(22);
  text(label, x + w/2, y + h/2);
}

void drawRoomPopup() {
  if (gameState == 1) {
    drawBattleUI();
    return;
  } else if (gameState == 3) {
    drawShopUI();
    return;
  }

  float popupW = 860;
  float popupH = 540;
  float centerY = GAME_H / 2 + 30;

  fill(255);
  stroke(50);
  strokeWeight(4);
  rectMode(CENTER);
  rect(GAME_W/2, centerY, popupW, popupH, 18);
  rectMode(CORNER);

  if (gameState == 2 && eventResultShown) {
    fill(30);
    textAlign(CENTER, TOP);
    textSize(34);
    text(currentEventTitle + " - 結果", GAME_W/2, centerY - popupH/2 + 45);

    textSize(24);
    fill(50);
    textAlign(CENTER, TOP);
    String bodyText = (currentEventResultText != null && !currentEventResultText.isEmpty())
      ? currentEventResultText
      : "事情就這樣告一段落了。";
    text(bodyText, GAME_W/2 - (popupW - 120)/2, centerY - popupH/2 + 125, popupW - 120, 210);

    drawButton("繼續前進", GAME_W/2 - 130, centerY + 115, 260, 65);
    return;
  }

  fill(30);
  textAlign(CENTER, TOP);
  textSize(34);
  text(currentEventTitle, GAME_W/2, centerY - popupH/2 + 45);

  textSize(22);
  fill(80);
  textAlign(CENTER, TOP);
  text(currentEventDesc, GAME_W/2 - (popupW - 120)/2, centerY - popupH/2 + 115, popupW - 120, 150);

  if (gameState == 2) {
    drawEventChoices(centerY + 75);
  } else if (gameState == 4) {
    drawButton("重新挑戰", GAME_W/2 - 130, centerY + 110, 260, 65);
  }
}

void drawEventChoices(float areaCenterY) {
  if (currentEventChoices == null) {
    drawButton("繼續前進", GAME_W/2 - 130, areaCenterY, 260, 65);
    return;
  }

  int btnW = 360;
  int btnH = 62;
  int gap = 20;
  int totalH = currentEventChoices.size() * btnH + (currentEventChoices.size() - 1) * gap;
  float startY = areaCenterY - totalH/2;

  for (int i = 0; i < currentEventChoices.size(); i++) {
    JSONObject choice = currentEventChoices.getJSONObject(i);
    String label = choice.getString("text");
    float btnX = GAME_W/2 - btnW/2;
    float btnY = startY + i * (btnH + gap);
    drawButton(label, btnX, btnY, btnW, btnH);
  }
}

void handleEventMousePressed() {
  if (eventResultShown) {
    float centerY = GAME_H / 2 + 30;
    if (overBtn(GAME_W/2 - 130, centerY + 115, 260, 65)) {
      playSFX(SFX_CLICK);
      eventResultShown = false;
      currentEventResultText = "";
      currentEventChoices = null;
      gameState = 0;
    }
    return;
  }

  if (currentEventChoices == null || currentEventChoices.size() == 0) {
    if (overBtn(GAME_W/2 - 130, GAME_H/2 + 105, 260, 65)) {
      playSFX(SFX_CLICK);
      currentEventChoices = null;
      gameState = 0;
    }
    return;
  }

  float areaCenterY = GAME_H / 2 + 30 + 75;
  int btnW = 360;
  int btnH = 62;
  int gap = 20;
  int totalH = currentEventChoices.size() * btnH + (currentEventChoices.size() - 1) * gap;
  float startY = areaCenterY - totalH/2;
  float btnX = GAME_W/2 - btnW/2;

  for (int i = 0; i < currentEventChoices.size(); i++) {
    float btnY = startY + i * (btnH + gap);
    if (overBtn(btnX, btnY, btnW, btnH)) {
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

// 完整重置回到第 0 層（死亡重開或重頭開始皆可呼叫）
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
  statusLog = "點擊發亮的相鄰節點開始痛扁敵人 6767！";

  // 清除作弊與無敵狀態、重置戰鬥與第 0 層地圖
  godMode = false;
  cheatInputBuffer = "";
  resetBattle();
  generateFloorMap(0);
  startVisualNovel(getMainStory("story_0"), true); // 播完序章後進入第 0 層地圖
}

void handleEndingMousePressed() {
  float centerY = GAME_H / 2 + 30;
  if (overBtn(GAME_W/2 - 130, centerY + 110, 260, 65)) {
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