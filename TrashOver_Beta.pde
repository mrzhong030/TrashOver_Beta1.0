// 遊戲狀態：0=地圖探索, 1=戰鬥中, 2=事件/劇情, 3=商店, 4=勝利/失敗, 5=視覺小說, 6=封面（主選單，見 MainMenu.pde）, 7=THE END? 通關畫面, 8=玩家命名畫面
int gameState = 0;

// 固定 16:9 標準邏輯解析度
final int GAME_W = 1920;
final int GAME_H = 1080;

// 縮放與置中偏移變數
float uiScale = 1.0;
float offsetX = 0;
float offsetY = 0;

// 虛擬滑鼠座標
float vMouseX = 0;
float vMouseY = 0;

ArrayList<Node> nodes = new ArrayList<Node>();
Node currentNode;

int playerHP = 70;
int maxHP = 70;
int playerEnergy = 100;
int maxEnergy = 100;
int money = 20; // 回收金
boolean godMode = false; // 開發者無敵模式
String cheatInputBuffer = "";
String statusLog = "歡迎來到《TrashOver》！";
String playerName = "清潔勇者"; // 玩家自訂名稱（預設值）

// ============================================
// 世界地圖檢視功能（右下角設定按鈕左邊，按按鈕或 M 鍵開關）
// 美術組預留：圖片放置於 data/map.png（缺失時自動顯示佔位提示）
// ============================================
PImage imgWorldMap = null;
boolean worldMapChecked = false;
boolean worldMapOpen = false;

// 各樓層在 data/map.png 上的像素座標 {x, y}（以原始圖片大小為準）
// 對應：Ch.0 坎浦爾市 -> Ch.1 蘭貝爾堡 -> Ch.2 烏爾巴拉 -> Ch.3 魯米肯塔 -> Ch.4 蘇拉格勒
// （第 5 層為 2010 現實宿舍，不在異世界地圖上，以特殊提示條顯示）
final float[][] WORLD_MAP_POS = {
  {813, 763},    // 0: 坎浦爾市 (Kampunur)
  {1231, 997},   // 1: 蘭貝爾堡 ★暫放在坎浦爾和烏爾巴拉中間，請換成正確座標
  {1649, 1231},  // 2: 烏爾巴拉 (Urbara)
  {2286, 276},   // 3: 魯米肯塔 (Lumikentta)
  {1835, 619}    // 4: 蘇拉格勒 (利雅烏波帝國北邊)
};

final String[] WORLD_MAP_LABELS = {
  "第 0 層：坎浦爾市",
  "第 1 層：蘭貝爾堡",
  "第 2 層：烏爾巴拉",
  "第 3 層：魯米肯塔",
  "第 4 層：蘇拉格勒"
};

// 樓層系統（0 = 教學層，1~4 = 正式樓層，5 = 隱藏最終層）
int currentFloor = 0;
int totalFloors = 5;

// 當前房間資訊
String currentEventTitle = "";
String currentEventDesc = "";
JSONArray currentEventChoices = null;
boolean eventResultShown = false;
String currentEventResultText = "";
String enemyName = "";
int enemyHP = 0;
int enemyMaxHP = 0;

// 繪圖模式：每次開啟遊戲時會跳出小視窗讓玩家選擇，並記住上次的選擇當作預設
boolean USE_P2D = true;                              // 由 askRenderMode() 在 settings() 裡決定
final String RENDER_PREF_FILE = "render_mode.txt";   // 記住上次選擇的檔案（各人電腦各自一份，不進 git）
final boolean ASK_RENDER_MODE = true;                // false = 不跳視窗，直接用上次的選擇（沒有紀錄時用 P2D）
final float WINDOW_SCREEN_RATIO = 0.8;               // 視窗佔螢幕的比例（維持 16:9）
final boolean JAVA2D_START_MAXIMIZED = false;        // JAVA2D：true = 開啟時自動最大化

void settings() {
  USE_P2D = askRenderMode();

  // 視窗大小：螢幕的 80%，維持 16:9；取不到螢幕大小時用 1280×720
  int winW = 1280, winH = 720;
  try {
    java.awt.Dimension screen = java.awt.Toolkit.getDefaultToolkit().getScreenSize();
    float fit = min(screen.width * WINDOW_SCREEN_RATIO / 1280.0, screen.height * WINDOW_SCREEN_RATIO / 720.0);
    winW = max(640, round(1280 * fit));
    winH = max(360, round(720 * fit));
  } catch (Exception e) {
  }

  if (USE_P2D) {
    size(winW, winH, P2D);   // 固定大小的視窗，不使用全螢幕
    smooth(4);               // 反鋸齒等級提高（預設 2），文字與圖形邊緣更平滑
  } else {
    size(winW, winH);
  }
}

// 開場的繪圖模式選擇視窗。回傳 true = P2D，false = JAVA2D。
boolean askRenderMode() {
  boolean useP2D = true;
  java.io.File pref = new java.io.File(sketchPath(RENDER_PREF_FILE));
  try {
    if (pref.exists()) {
      String saved = new String(java.nio.file.Files.readAllBytes(pref.toPath()), "UTF-8").trim();
      useP2D = !saved.equalsIgnoreCase("JAVA2D");
    }
  } catch (Exception e) {
    println("讀取 " + RENDER_PREF_FILE + " 失敗，使用預設的 P2D");
  }

  if (ASK_RENDER_MODE) {
    try {
      try {
        javax.swing.UIManager.setLookAndFeel(javax.swing.UIManager.getSystemLookAndFeelClassName());
      } catch (Exception e) {
      }
      java.awt.Font uiFont = new java.awt.Font("Microsoft JhengHei", java.awt.Font.PLAIN, 15);
      javax.swing.UIManager.put("OptionPane.messageFont", uiFont);
      javax.swing.UIManager.put("OptionPane.buttonFont", uiFont);

      String message =
        "<html><div style='width:340px; padding:6px 4px'>" +
        "<div style='font-size:16pt'><b>選擇繪圖模式</b></div><br>" +
        "<b>P2D</b> 使用顯示卡，畫面最流暢（建議）<br>" +
        "<b>JAVA2D</b> 相容模式，P2D 黑畫面或當掉時選這個<br><br>" +
        "<span style='color:#777777'>上次的選擇：" + (useP2D ? "P2D" : "JAVA2D") + " · 直接按 Enter 沿用</span>" +
        "</div></html>";
      String[] options = { "P2D", "JAVA2D" };
      int pick = javax.swing.JOptionPane.showOptionDialog(
        null, message, "TrashOver",
        javax.swing.JOptionPane.DEFAULT_OPTION, javax.swing.JOptionPane.PLAIN_MESSAGE,
        null, options, options[useP2D ? 0 : 1]);
      if (pick == 0) useP2D = true;
      else if (pick == 1) useP2D = false;
    } catch (Exception e) {
      println("無法顯示繪圖模式選擇視窗，使用 " + (useP2D ? "P2D" : "JAVA2D"));
    }
  }

  try {
    java.nio.file.Files.write(pref.toPath(), (useP2D ? "P2D" : "JAVA2D").getBytes("UTF-8"));
  } catch (Exception e) {
    println("無法寫入 " + RENDER_PREF_FILE + "（不影響遊戲）");
  }
  return useP2D;
}

void setup() {
  surface.setTitle("TrashOver");
  surface.setLocation((displayWidth - width) / 2, (displayHeight - height) / 2);
  if (!USE_P2D) {
    surface.setResizable(true);
    if (JAVA2D_START_MAXIMIZED) {
      java.awt.Frame frame = ((processing.awt.PSurfaceAWT.SmoothCanvas) surface.getNative()).getFrame();
      frame.setExtendedState(java.awt.Frame.MAXIMIZED_BOTH);
    }
  }

  textFont(createFont("Microsoft JhengHei", USE_P2D ? 48 : 22));
  initAudioSystem();
  loadAll();
  loadMainMenuAssets();
  loadStoryData();
  currentFloor = 0;
  generateFloorMap(0);
  initPlayerInventory();
  ensureSkillData();
  openMainMenu(); // 開啟遊戲先進封面；按「開始遊戲」後先命名再播放序章視覺小說
}

// 穩定的 16:9 等比例縮放與置中反推
void updateViewportTransform() {
  uiScale = min((float)width / GAME_W, (float)height / GAME_H);
  offsetX = (width - GAME_W * uiScale) / 2.0;
  offsetY = (height - GAME_H * uiScale) / 2.0;
  vMouseX = (mouseX - offsetX) / uiScale;
  vMouseY = (mouseY - offsetY) / uiScale;
}

void draw() {
  updateViewportTransform();
  syncBGMState();

  background(24, 26, 32);

  pushMatrix();
  translate(offsetX, offsetY);
  scale(uiScale);

  // 1. 遊戲主舞台淺灰白底
  fill(245, 245, 248);
  noStroke();
  rect(0, 0, GAME_W, GAME_H);

  // 2. 繪製地圖與房間彈窗
  if (gameState == STATE_MAIN_MENU) {
    drawMainMenu();
  } else if (gameState == STATE_NAME_INPUT) {
    drawNameInputScreen();
  } else if (gameState == STATE_THE_END) {
    drawTheEndScreen();
  } else if (gameState == STATE_CLEAR) {
    drawClearScreen();
  } else if (gameState == STATE_INNER) {
    drawInnerWorld();
  } else if (gameState == 0) {
    drawMap();
  } else if (gameState == 5) {
    drawVisualNovelUI();
  } else if (gameState == 1 || gameState == 3) {
    drawRoomPopup();
  } else {
    drawMap();
    fill(0, 0, 0, 150);
    rect(0, 80, GAME_W, GAME_H - 80);
    drawRoomPopup();
  }

  // 3. 頂部狀態列（封面、命名畫面與 THE END? 畫面不顯示頂部狀態列）
  if (gameState != STATE_MAIN_MENU && gameState != STATE_NAME_INPUT && gameState != STATE_THE_END && gameState != STATE_CLEAR) drawTopUI();

  // 左下角技能商店圖示（先畫，讓其他面板的遮罩能蓋住它）
  drawSkillShopIcon();
  drawRelicButton();

  // 畫背包系統、音訊設定按鈕／面板與世界地圖按鈕／面板
  drawBackpackOverlay();
  drawAudioSettingsOverlay();
  drawWorldMapOverlay();
  drawSkillShopPanel();
  if (!canOpenBackpack()) relicBagOpen = false;
  drawRelicBag();

  // DEV 樓層／劇情快速傳送面板（輸入 Zhong67 開啟）
  drawFloorWarpOverlay();

  // ESC 暫停選單
  drawPauseMenu();

  popMatrix();

  // 4. 左右兩側實心遮罩
  if (offsetX > 0) {
    fill(24, 26, 32);
    noStroke();
    rect(0, 0, offsetX, height);
    rect(width - offsetX, 0, offsetX, height);
  }
}

class Item {
  String id;
  String name;
  String description;
  String type;
  int value;
  int quantity;

  Item(String id, String name, String description, String type, int value, int quantity) {
    this.id = id;
    this.name = name;
    this.description = description;
    this.type = type;
    this.value = value;
    this.quantity = quantity;
  }
}

void mousePressed() {
  updateViewportTransform();
  if (pauseMenuOpen) { handlePauseMenuMousePressed(); return; }
  if (handleFloorWarpMousePressed()) return;
  if (gameState == STATE_MAIN_MENU) { handleMainMenuMousePressed(); return; }
  if (gameState == STATE_NAME_INPUT) { handleNameInputMousePressed(); return; }
  if (handleRelicMousePressed()) return;
  if (handleSkillShopMousePressed()) return;
  if (handleWorldMapMousePressed()) return;
  if (handleAudioSettingsMousePressed()) return;
  if (handleBackpackMousePressed()) return;
  if (gameState == STATE_INNER) {
    handleInnerWorldMousePressed();
  } else if (gameState == STATE_CLEAR) {
    handleClearScreenMousePressed();
  } else if (gameState == 0) {
    handleMapMousePressed();
  } else if (gameState == 1) {
    handleBattleMousePressed();
  } else if (gameState == 2) {
    handleEventMousePressed();
  } else if (gameState == 3) {
    handleShopMousePressed();
  } else if (gameState == 4) {
    handleEndingMousePressed();
  } else if (gameState == 5) {
    handleVNMousePressed();
  } else if (gameState == STATE_THE_END) {
    handleTheEndMousePressed();
  }
}

void mouseDragged() {
  updateViewportTransform();
  if (pauseMenuOpen || floorWarpOpen || worldMapOpen || skillShopOpen || relicBagOpen) return;
  if (gameState == STATE_MAIN_MENU) { handleMainMenuMouseDragged(); return; }
  if (handleAudioSettingsMouseDragged()) return;
  if (gameState == 0) {
    handleMapMouseDragged();
  }
}

void mouseReleased() {
  updateViewportTransform();
  if (pauseMenuOpen || floorWarpOpen || worldMapOpen || skillShopOpen || relicBagOpen) return;
  if (gameState == STATE_MAIN_MENU) { handleMainMenuMouseReleased(); return; }
  if (handleAudioSettingsMouseReleased()) return;
  if (gameState == 0) {
    handleMapMouseReleased();
  }
}

void mouseWheel(MouseEvent event) {
  if (pauseMenuOpen || floorWarpOpen || backpackOpen || worldMapOpen || skillShopOpen || relicBagOpen) return;
  if (gameState == 0) {
    handleMapMouseWheel(event.getCount());
  }
}

void keyPressed() {
  if (gameState == STATE_NAME_INPUT) {
    handleNameInputKeyPressed();
    return;
  }
  if (key == ESC) {
    key = 0;
    if (relicBagOpen) {
      relicBagOpen = false;
      return;
    }
    if (skillShopOpen) {
      toggleSkillShop();
      return;
    }
    if (worldMapOpen) {
      worldMapOpen = false;
      playSFX(SFX_CLICK);
      return;
    }
    if (floorWarpOpen) {
      floorWarpOpen = false;
      playSFX(SFX_CLICK);
      return;
    }
    handleEscKey();
    return;
  }
  if (key == CODED) return;
  if (pauseMenuOpen || gameState == STATE_MAIN_MENU) return;
  // [ 和 ]：即時調整目前場景（戰鬥或劇情）的背景壓暗程度
  if (key == '[' && adjustBackgroundDim(-1)) return;
  if (key == ']' && adjustBackgroundDim(1)) return;
  if (relicBagOpen) return;
  if (!skillShopOpen) handleBackpackKey();
  if ((key == 'm' || key == 'M') && canOpenBackpack() && !skillShopOpen && !cheatInputBuffer.endsWith("qq")) {
    toggleWorldMap();
    return;
  }

  char c = Character.toLowerCase(key);
  if ((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')) {
    cheatInputBuffer += c;
    if (cheatInputBuffer.length() > 16) {
      cheatInputBuffer = cheatInputBuffer.substring(cheatInputBuffer.length() - 16);
    }

    if (cheatInputBuffer.endsWith("qqmouse")) {
      cheatInputBuffer = "";
      activateMirrorCheat();
    } else if (cheatInputBuffer.endsWith("tth")) {
      cheatInputBuffer = "";
      activateSkillCheat();
    } else if (cheatInputBuffer.endsWith("xciskk")) {
      cheatInputBuffer = "";
      activateDevCheat();
    } else if (cheatInputBuffer.endsWith("zhong67")) {
      cheatInputBuffer = "";
      openFloorWarpMenu();
    } else if (cheatInputBuffer.endsWith("zhong89")) {
      cheatInputBuffer = "";
      if (gameState == 1) {
        triggerDevDeathCheat();
      } else {
        statusLog = "【DEV】「Zhong89」僅限在戰鬥中使用！";
      }
    }
  }
}

void keyTyped() {
  if (gameState == STATE_NAME_INPUT) {
    handleNameInputKeyTyped();
  }
}

void activateDevCheat() {
  // 輸入 xciskk 當下立即獲得無敵並補滿 HP / 能量，不對敵人造成傷害
  godMode = true;
  playerHP = maxHP;
  playerEnergy = maxEnergy;

  boolean hasSword = false;
  for (Item it : playerInventory) {
    if (it.id.equals("item_dev_sword")) {
      it.quantity = max(1, it.quantity);
      hasSword = true;
      break;
    }
  }
  if (!hasSword) {
    playerInventory.add(0, new Item(
      "item_dev_sword",
      "★開發者之劍",
      "使用後對敵怪造成一擊秒殺",
      "dev_sword",
      999999,
      99
    ));
  }

  statusLog = "【DEV】已啟動無敵模式（God Mode），並獲得「★開發者之劍」（使用道具才秒殺）！";
  if (gameState == 1) {
    currentDialogue = "* 【系統後門已觸發】已立即獲得無敵模式（God Mode）且血量／能量全滿！\n* 「★開發者之劍」已放入背包，想秒殺敵人時再打開 [ 背包物品 ] 使用即可。";
  }
}


// ============================================
// 世界地圖檢視介面（右下角設定按鈕左側）
// ============================================
float[] worldMapIconRect() {
  // 背包在 GAME_W - 78，設定在 GAME_W - 154，世界地圖放在設定左邊 GAME_W - 230
  return new float[]{GAME_W - 230, GAME_H - 78, 64, 64};
}

void toggleWorldMap() {
  if (!worldMapChecked) {
    imgWorldMap = loadImageSafe("map.png");
    worldMapChecked = true;
  }
  worldMapOpen = !worldMapOpen;
  if (worldMapOpen) {
    backpackOpen = false;
    audioSettingsOpen = false;
  }
  playSFX(SFX_CLICK);
}

void drawWorldMapOverlay() {
  if (!canOpenBackpack()) {
    worldMapOpen = false;
    return;
  }
  drawWorldMapIcon();
  if (worldMapOpen) drawWorldMapPanel();
}

void drawWorldMapIcon() {
  float[] r = worldMapIconRect();
  float x = r[0], y = r[1], s = r[2];
  boolean hover = overBtn(x, y, s, s) || worldMapOpen;

  pushStyle();
  fill(hover ? color(60, 66, 84) : color(30, 33, 42));
  stroke(hover ? color(255, 220, 100) : color(200));
  strokeWeight(hover ? 3.5 : 2.5);
  rect(x, y, s, s, 12);

  // 簡易摺疊地圖圖示
  stroke(hover ? color(255, 220, 100) : color(230));
  strokeWeight(2.5);
  fill(hover ? color(85, 95, 115) : color(45, 50, 62));
  beginShape();
  vertex(x + 14, y + 18);
  vertex(x + 26, y + 14);
  vertex(x + 38, y + 18);
  vertex(x + 50, y + 14);
  vertex(x + 50, y + 46);
  vertex(x + 38, y + 50);
  vertex(x + 26, y + 46);
  vertex(x + 14, y + 50);
  endShape(CLOSE);
  line(x + 26, y + 14, x + 26, y + 46);
  line(x + 38, y + 18, x + 38, y + 50);
  popStyle();
}

void drawWorldMapPanel() {
  pushStyle();
  noStroke();
  fill(0, 185);
  rect(0, 0, GAME_W, GAME_H);

  float maxW = GAME_W - 180;
  float maxH = GAME_H - 180;
  float cx = GAME_W / 2.0;
  float cy = GAME_H / 2.0 - 10;

  if (imgWorldMap != null && imgWorldMap.width > 0 && imgWorldMap.height > 0) {
    float scale = min(maxW / (float)imgWorldMap.width, maxH / (float)imgWorldMap.height);
    float drawW = imgWorldMap.width * scale;
    float drawH = imgWorldMap.height * scale;
    float mapLeft = cx - drawW / 2.0;
    float mapTop  = cy - drawH / 2.0;

    // 外框底板
    fill(20, 22, 28);
    stroke(255, 220, 110);
    strokeWeight(4);
    rectMode(CENTER);
    rect(cx, cy, drawW + 16, drawH + 16, 12);
    rectMode(CORNER);

    // 繪製地圖圖片
    imageMode(CENTER);
    image(imgWorldMap, cx, cy, drawW, drawH);
    imageMode(CORNER);

    // --- 繪製已走過路線（虛線）與各層地標 ---
    int maxShownFloor = min(currentFloor, WORLD_MAP_POS.length - 1);
    for (int f = 0; f < maxShownFloor; f++) {
      float x1 = mapLeft + WORLD_MAP_POS[f][0] * scale;
      float y1 = mapTop  + WORLD_MAP_POS[f][1] * scale;
      float x2 = mapLeft + WORLD_MAP_POS[f + 1][0] * scale;
      float y2 = mapTop  + WORLD_MAP_POS[f + 1][1] * scale;
      drawDashedMapLine(x1, y1, x2, y2, color(255, 110, 60, 210));
    }

    // 畫已探索的舊點
    for (int f = 0; f < min(currentFloor, WORLD_MAP_POS.length); f++) {
      float px = mapLeft + WORLD_MAP_POS[f][0] * scale;
      float py = mapTop  + WORLD_MAP_POS[f][1] * scale;
      fill(70, 70, 80, 220);
      stroke(255);
      strokeWeight(2.5);
      ellipse(px, py, 16, 16);
    }

    // 畫目前所在位置（呼吸紅圈 + 標籤）
    if (currentFloor >= 0 && currentFloor < WORLD_MAP_POS.length) {
      float px = mapLeft + WORLD_MAP_POS[currentFloor][0] * scale;
      float py = mapTop  + WORLD_MAP_POS[currentFloor][1] * scale;
      float pulse = sin(frameCount * 0.12) * 6;

      // 外擴呼吸光圈
      noFill();
      stroke(255, 70, 50, 170);
      strokeWeight(3.5);
      ellipse(px, py, 34 + pulse, 34 + pulse);

      // 中心圖釘圓點
      fill(235, 50, 40);
      stroke(255);
      strokeWeight(3);
      ellipse(px, py, 18, 18);

      // 地點標籤氣泡
      String tag = "目前位置｜" + WORLD_MAP_LABELS[currentFloor];
      textSize(19);
      float tagW = textWidth(tag) + 28;
      float tagH = 38;
      float tagX = constrain(px - tagW / 2.0, mapLeft + 10, mapLeft + drawW - tagW - 10);
      float tagY = (py - 56 > mapTop + 8) ? (py - 56) : (py + 22);

      fill(20, 24, 34, 235);
      stroke(255, 220, 100);
      strokeWeight(2.5);
      rect(tagX, tagY, tagW, tagH, 8);

      fill(255, 230, 120);
      noStroke();
      textAlign(CENTER, CENTER);
      text(tag, tagX + tagW / 2.0, tagY + tagH / 2.0 - 1);
    } else {
      // 第 5 層（2010 現實宿舍）：不在異世界地圖內，顯示提示條
      String tag = "目前位置：第 5 層（2010 年的宿舍 — 異世界以外）";
      textSize(22);
      float tagW = textWidth(tag) + 40;
      float tagH = 48;
      fill(20, 24, 34, 235);
      stroke(255, 110, 110);
      strokeWeight(3);
      rectMode(CENTER);
      rect(cx, mapTop + 44, tagW, tagH, 10);
      rectMode(CORNER);

      fill(255, 190, 190);
      noStroke();
      textAlign(CENTER, CENTER);
      text(tag, cx, mapTop + 43);
    }
  } else {
    fill(24, 28, 36);
    stroke(255, 220, 110);
    strokeWeight(4);
    rectMode(CENTER);
    rect(cx, cy, 900, 520, 14);
    rectMode(CORNER);

    fill(255, 220, 110);
    textAlign(CENTER, CENTER);
    textSize(30);
    text("找不到世界地圖圖片 (data/map.png)", cx, cy);
  }

  // 底部關閉按鈕
  float btnW = 200;
  float btnH = 56;
  drawUTButton("關閉地圖 (ESC)", cx - btnW / 2.0, GAME_H - 84, btnW, btnH, color(160));
  popStyle();
}

// 輔助函式：繪製地圖上的路線虛線
void drawDashedMapLine(float x1, float y1, float x2, float y2, color c) {
  float d = dist(x1, y1, x2, y2);
  int steps = max(1, int(d / 16.0));
  pushStyle();
  stroke(c);
  strokeWeight(4);
  for (int i = 0; i < steps; i += 2) {
    float t1 = (float)i / steps;
    float t2 = min(1.0, (float)(i + 1) / steps);
    line(lerp(x1, x2, t1), lerp(y1, y2, t1), lerp(x1, x2, t2), lerp(y1, y2, t2));
  }
  popStyle();
}

boolean handleWorldMapMousePressed() {
  if (mouseButton != LEFT || !canOpenBackpack()) return false;

  float[] r = worldMapIconRect();
  if (overBtn(r[0], r[1], r[2], r[3])) {
    toggleWorldMap();
    return true;
  }
  if (!worldMapOpen) return false;

  // 地圖開啟時，點擊任何地方（包含關閉按鈕或空白處）都關閉地圖並吃掉點擊
  worldMapOpen = false;
  playSFX(SFX_CLICK);
  return true;
}
