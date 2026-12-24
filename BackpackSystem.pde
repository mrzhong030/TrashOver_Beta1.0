// ============================================
// BackpackSystem.pde - 背包覆蓋層（B 鍵 / 右下角圖示開啟）
// ============================================

boolean backpackOpen = false;
int backpackPage = 0;
String backpackMsg = "";

// 戰鬥(1)與結束畫面(4)不可開背包
boolean canOpenBackpack() {
  return gameState == 0 || gameState == 2 || gameState == 3 || gameState == STATE_INNER;
}

void toggleBackpack() {
  if (!backpackOpen && !canOpenBackpack()) return;
  backpackOpen = !backpackOpen;
  playSFX(SFX_CLICK);
  backpackPage = 0;
  backpackMsg = "";
}

// 在 draw() 最後呼叫（要蓋在所有畫面上方）
void drawBackpackOverlay() {
  if (!canOpenBackpack()) {
    backpackOpen = false;
    return;
  }
  drawBackpackIcon();
  if (backpackOpen) drawBackpackPanel();
}

float[] backpackIconRect() {
  return new float[]{GAME_W - 78, GAME_H - 78, 64, 64};
}

void drawBackpackIcon() {
  float[] r = backpackIconRect();
  float x = r[0], y = r[1], s = r[2];
  boolean hover = overBtn(x, y, s, s);

  pushStyle();
  // 底座
  fill(hover ? color(60, 66, 84) : color(30, 33, 42));
  stroke(hover ? color(255, 200, 70) : color(200));
  strokeWeight(hover ? 3.5 : 2.5);
  rect(x, y, s, s, 12);

  // 背包本體
  fill(255, 160, 40);
  stroke(40);
  strokeWeight(2);
  rect(x + 14, y + 20, s - 28, s - 28, 8);
  // 背包提把
  noFill();
  arc(x + s / 2, y + 20, 18, 16, PI, TWO_PI);
  // 前口袋
  fill(235, 130, 20);
  rect(x + 20, y + 36, s - 40, 16, 4);
  popStyle();
}

void drawBackpackPanel() {
  pushStyle();
  // 半透明遮罩
  noStroke();
  fill(0, 170);
  rect(0, 0, GAME_W, GAME_H);

  float px = 120, py = 140, pw = GAME_W - 240, ph = 800;
  fill(12, 14, 18);
  stroke(255);
  strokeWeight(5);
  rect(px, py, pw, ph, 8);

  fill(120, 200, 255);
  noStroke();
  textAlign(LEFT, TOP);
  textSize(34);
  text("背包  (按 B 或點「關閉」離開)", px + 55, py + 35);

  int total = playerInventory.size();
  if (total == 0) {
    fill(180);
    textSize(28);
    text("* 你的背包裡空無一物...", px + 60, py + 130);
  } else {
    int maxPage = max(0, (total - 1) / ITEMS_PER_PAGE);
    backpackPage = constrain(backpackPage, 0, maxPage);
    int start = backpackPage * ITEMS_PER_PAGE;
    int end = min(total, start + ITEMS_PER_PAGE);

    float btnW = 460, btnH = 98;
    float gridX = px + (pw - (btnW * 3 + 45 * 2)) / 2;
    for (int i = start; i < end; i++) {
      Item it = playerInventory.get(i);
      int slot = i - start;
      float bx = gridX + (slot % 3) * (btnW + 45);
      float by = py + 120 + (slot / 3) * (btnH + 22);
      color c = it.type.equals("dev_sword") ? color(255, 215, 0) : color(80, 180, 255);
      drawUTButton(it.name + " x" + it.quantity + "\n" + it.description, bx, by, btnW, btnH, c);
    }

    if (maxPage > 0) {
      float by = py + ph - 105;
      if (backpackPage > 0) drawUTButton("上一頁", px + 60, by, 210, 72, color(160));
      if (backpackPage < maxPage) drawUTButton("下一頁", px + 390, by, 210, 72, color(160));
      fill(255);
      textAlign(CENTER, CENTER);
      textSize(24);
      text((backpackPage + 1) + " / " + (maxPage + 1), px + 330, by + 36);
    }
  }

  // 提示訊息
  fill(255, 220, 100);
  textAlign(LEFT, CENTER);
  textSize(26);
  text(backpackMsg, px + 55, py + 100 + 3 * 0 + 480);

  drawUTButton("關閉", px + pw - 260, py + ph - 105, 210, 72, color(160));
  popStyle();
}

// 回傳 true 代表這次點擊被背包吃掉，主程式不要再處理
boolean handleBackpackMousePressed() {
  if (mouseButton != LEFT) return false;
  if (!canOpenBackpack()) return false;

  // 1. 背包沒開：只檢查圖示
  if (!backpackOpen) {
    float[] r = backpackIconRect();
    if (overBtn(r[0], r[1], r[2], r[3])) {
      toggleBackpack();
      return true;
    }
    return false;
  }

  // 2. 背包已開：所有點擊都由背包處理
  float px = 120, py = 140, pw = GAME_W - 240, ph = 800;

  if (overBtn(px + pw - 260, py + ph - 105, 210, 72)) {
    toggleBackpack();
    return true;
  }
  // 再點一次圖示也能關閉
  float[] r = backpackIconRect();
  if (overBtn(r[0], r[1], r[2], r[3])) {
    toggleBackpack();
    return true;
  }

  int total = playerInventory.size();
  int maxPage = max(0, (total - 1) / ITEMS_PER_PAGE);
  backpackPage = constrain(backpackPage, 0, maxPage);

  float navY = py + ph - 105;
  if (backpackPage > 0 && overBtn(px + 60, navY, 210, 72)) { backpackPage--; playSFX(SFX_CLICK); return true; }
  if (backpackPage < maxPage && overBtn(px + 390, navY, 210, 72)) { backpackPage++; playSFX(SFX_CLICK); return true; }

  int start = backpackPage * ITEMS_PER_PAGE;
  int end = min(total, start + ITEMS_PER_PAGE);
  float btnW = 460, btnH = 98;
  float gridX = px + (pw - (btnW * 3 + 45 * 2)) / 2;
  for (int i = start; i < end; i++) {
    int slot = i - start;
    float bx = gridX + (slot % 3) * (btnW + 45);
    float by = py + 120 + (slot / 3) * (btnH + 22);
    if (overBtn(bx, by, btnW, btnH)) {
      useItemInBackpack(i);
      break;
    }
  }
  return true;
}

void useItemInBackpack(int idx) {
  if (idx < 0 || idx >= playerInventory.size()) return;
  Item it = playerInventory.get(idx);
  int previousHP = playerHP;

  if (it.type.equals("heal")) {
    playerHP = min(maxHP, playerHP + it.value);
    backpackMsg = "* 使用了「" + it.name + "」，恢復 " + it.value + " 點 HP！";
  } else if (it.type.equals("energy")) {
    playerEnergy = min(maxEnergy, playerEnergy + it.value);
    backpackMsg = "* 使用了「" + it.name + "」，恢復 " + it.value + " 點能量！";
  } else {
    backpackMsg = "* 「" + it.name + "」只能在戰鬥中使用。";
    playSFX(SFX_ERROR);
    return; // 不消耗
  }

  playSFX(SFX_ITEM);
  playHealSFX(previousHP);
  it.quantity--;
  if (it.quantity <= 0) playerInventory.remove(idx);
}

void handleBackpackKey() {
  if (key == 'b' || key == 'B') toggleBackpack();
}