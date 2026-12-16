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
  if (gameState != STATE_MAIN_MENU && gameState != STATE_NAME_INPUT && gameState != STATE_THE_END) drawTopUI();

  // 畫背包系統與音訊設定按鈕／面板
  drawBackpackOverlay();
  drawAudioSettingsOverlay();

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
  if (handleAudioSettingsMousePressed()) return;
  if (handleBackpackMousePressed()) return;
  if (gameState == 0) {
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
  if (pauseMenuOpen || floorWarpOpen) return;
  if (gameState == STATE_MAIN_MENU) { handleMainMenuMouseDragged(); return; }
  if (handleAudioSettingsMouseDragged()) return;
  if (gameState == 0) {
    handleMapMouseDragged();
  }
}

void mouseReleased() {
  updateViewportTransform();
  if (pauseMenuOpen || floorWarpOpen) return;
  if (gameState == STATE_MAIN_MENU) { handleMainMenuMouseReleased(); return; }
  if (handleAudioSettingsMouseReleased()) return;
  if (gameState == 0) {
    handleMapMouseReleased();
  }
}

void mouseWheel(MouseEvent event) {
  if (pauseMenuOpen || floorWarpOpen || backpackOpen) return;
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
  handleBackpackKey();

  char c = Character.toLowerCase(key);
  if ((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')) {
    cheatInputBuffer += c;
    if (cheatInputBuffer.length() > 16) {
      cheatInputBuffer = cheatInputBuffer.substring(cheatInputBuffer.length() - 16);
    }

    if (cheatInputBuffer.endsWith("xciskk")) {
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
      "使用後開啟永久無敵並秒殺敵怪",
      "dev_sword",
      999999,
      99
    ));
  }

  statusLog = "【DEV】已獲得「★開發者之劍」（戰鬥中打開背包使用即可無敵秒殺）！";
  if (gameState == 1) {
    currentDialogue = "* 【系統後門已觸發】「★開發者之劍」已放入你的背包！\n* 打開 [ 背包物品 ] 使用它即可開啟無敵並秒殺敵人。";
  }
}