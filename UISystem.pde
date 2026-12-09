// ============================================
// UISystem.pde - 頂部狀態列、按鈕與事件彈窗（1920x1080 適配版）
// ============================================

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
  if (currentFloor < 5)
  {
      text("第 " + currentFloor + " / 4層", 715, 40);
  }
  else
  {
      text("第???/ 4層 ", 715, 40);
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
  if (gameState == 1) { // 戰鬥模式 - 全畫面 Undertale 風格介面
    drawBattleUI();
    return;
  } else if (gameState == 3) { // 商店模式 - 全畫面明日方舟肉鴿商店介面
    drawShopUI();
    return;
  }

  // 事件 / 劇情 / 結局彈窗（1080p 放大版）
  float popupW = 860;
  float popupH = 540;
  float centerY = GAME_H / 2 + 30;

  fill(255);
  stroke(50);
  strokeWeight(4);
  rectMode(CENTER);
  rect(GAME_W/2, centerY, popupW, popupH, 18);
  rectMode(CORNER);

  if (gameState == 2 && eventResultShown) { // 事件結果視窗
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

  if (gameState == 2) { // 事件/劇情介面
    drawEventChoices(centerY + 75);
  } else if (gameState == 4) { // 結局介面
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

// 完整重置回到第 1 層（死亡重開或重頭開始皆可呼叫）
void restartNewRun() {
  currentFloor = 1;
  maxHP = 150;
  playerHP = maxHP;
  maxEnergy = 120;
  playerEnergy = maxEnergy;
  money = 40;

  // 重置背包道具與分頁／面板狀態（不繼承上一局道具或開發者之劍）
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

  // 清除作弊與無敵狀態、重置戰鬥與第 1 層地圖
  godMode = false;
  cheatInputBuffer = "";
  resetBattle();
  generateFloorMap(1);
  startVisualNovel(getMainStory("story_0"), true); // 會把 gameState 設為 5 並播放序章
}

void handleEndingMousePressed() {
  float centerY = GAME_H / 2 + 30;
  if (overBtn(GAME_W/2 - 130, centerY + 110, 260, 65)) {
    playSFX(SFX_CLICK);
    restartNewRun();
  }
}