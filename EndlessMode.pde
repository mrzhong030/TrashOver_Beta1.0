// ============================================
// EndlessMode.pde - 通關後的無限模式
// 每一輪是一張和 1~5 層相同格式的地圖，關底 Boss 隨機
// 保留主線的技能、金錢、背包、最大 HP；主線打贏阿姨就不會再有阿姨和商店格
// ============================================
final int STATE_CLEAR = 10;

boolean endlessMode = false;
int endlessWave = 1;        // 第幾輪
int endlessBossPick = -1;   // 0~3 = 第 1~4 層關底，4 = 宿舍神人，5 = 福利社阿姨

// 難度成長（想調整改這三個數字）
final float ENDLESS_HP_GROWTH = 0.15;   // 每輪敵人 HP +15%
final float ENDLESS_DMG_GROWTH = 0.08;  // 每輪敵人傷害 +8%
final int ENDLESS_REWARD = 60;          // 關底獎勵，每輪再 +5

int endlessHP(int base) {
  return endlessMode ? round(base * (1 + ENDLESS_HP_GROWTH * (endlessWave - 1))) : base;
}

void startEndlessMode() {
  endlessMode = true;
  endlessWave = 1;
  endlessBossPick = -1;
  playerHP = maxHP;
  playerEnergy = maxEnergy;
  nextEndlessMap();
  statusLog = "進入無限模式！";
}

void nextEndlessMap() {
  int pool = shopKeeperDefeated ? 5 : 6;
  int pick = (int)random(pool);
  while (pick == endlessBossPick) pick = (int)random(pool);
  endlessBossPick = pick;
  currentFloor = (pick == 5) ? (int)random(1, 5) : pick + 1;
  resetBattle();
  generateFloorMap(currentFloor);
  gameState = 0;
}

// enterNode() 結束時呼叫：放大敵人血量，必要時換成阿姨
void applyEndlessNode(Node n) {
  if (n.type.equals("BATTLE") || n.type.equals("ELITE")) {
    enemyMaxHP = endlessHP(enemyMaxHP);
    enemyHP = enemyMaxHP;
  } else if (n.type.equals("BOSS")) {
    // 同一張地圖裡已經在商店打贏阿姨的話，改打該層原本的關底
    if (endlessBossPick == 5 && !shopKeeperDefeated) {
      startShopKeeperBattle();
    } else {
      enemyMaxHP = endlessHP(enemyMaxHP);
      enemyHP = enemyMaxHP;
    }
  }
}

// 無限模式的主線格改成休息格，不重播劇情
void enterEndlessRest() {
  int previousHP = playerHP;
  maxHP += 25;
  playerHP = maxHP;
  playerEnergy = maxEnergy;
  playHealSFX(previousHP);
  statusLog = "休息完畢：最大 HP +25，HP 與能量全滿！";
}

void finishEndlessBoss() {
  if (isShopStealBattle) {
    isShopStealBattle = false;
    shopKeeperDefeated = true;
    shopStealCount = 0;
    shopStealWarning = "";
  }
  int reward = ENDLESS_REWARD + endlessWave * 5;
  money += reward;
  playerHP = min(maxHP, playerHP + maxHP * 3 / 10);
  playerEnergy = min(maxEnergy, playerEnergy + 40);
  playSFX(SFX_HEAL);
  String beaten = enemyName;
  endlessWave++;
  nextEndlessMap();
  statusLog = "擊敗 " + beaten + "！獲得 $" + reward + "，前往下一輪";
}

// ---------- 通關選擇畫面 ----------
void openClearScreen() {
  clearScriptCustomAudio();
  gameState = STATE_CLEAR;
}

void drawClearScreen() {
  pushStyle();
  noStroke();
  fill(14, 15, 24);
  rect(0, 0, GAME_W, GAME_H);
  textAlign(CENTER, CENTER);
  fill(255, 235, 140);
  textSize(96);
  text("通關！", GAME_W / 2.0, 340);
  fill(220, 225, 240);
  textSize(28);
  text("無限模式會保留目前的技能、金錢和背包", GAME_W / 2.0, 470);
  drawMenuButton("無限模式（Boss 隨機）", GAME_W / 2.0 - 210, 600, 420, 82);
  drawMenuButton("重新遊玩", GAME_W / 2.0 - 210, 710, 420, 82);
  popStyle();
}

void handleClearScreenMousePressed() {
  if (mouseButton != LEFT) return;
  if (overBtn(GAME_W / 2.0 - 210, 600, 420, 82)) {
    playSFX(SFX_CLICK);
    startEndlessMode();
  } else if (overBtn(GAME_W / 2.0 - 210, 710, 420, 82)) {
    playSFX(SFX_CLICK);
    restartNewRun();
  }
}
