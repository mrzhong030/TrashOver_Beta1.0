// 遊戲狀態：0=地圖探索, 1=戰鬥中, 2=事件/劇情, 3=商店, 4=勝利/失敗, 5=視覺小說, 6=封面（主選單，見 MainMenu.pde）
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
String statusLog = "點擊發亮的相鄰節點開始痛扁敵人 6767！";

// 樓層系統
int currentFloor = 1;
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
// P2D    ：用顯示卡繪圖，效能最好。固定大小的視窗（P2D 執行中改變視窗大小或全螢幕在部分電腦會出錯，所以不提供）。
// JAVA2D ：原本的 CPU 繪圖，可拖曳調整視窗大小。P2D 黑畫面或當掉的電腦選這個。
// 兩種模式開啟時都是螢幕正中間的視窗。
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
// 繪圖模式必須在視窗建立前決定，遊戲執行中無法切換，所以放在最一開始問。
boolean askRenderMode() {
  // 1. 讀取上次的選擇（沒有紀錄就預設 P2D）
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

  // 2. 跳出選擇視窗（直接按 Enter 或關掉視窗 = 沿用上次的選擇）
  if (ASK_RENDER_MODE) {
    try {
      // 外觀：改用作業系統本身的視窗樣式與微軟正黑體，不用 Java 預設的舊式外觀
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
        "<b>P2D</b>　使用顯示卡，畫面最流暢（建議）<br>" +
        "<b>JAVA2D</b>　相容模式，P2D 黑畫面或當掉時選這個<br><br>" +
        "<span style='color:#777777'>上次的選擇：" + (useP2D ? "P2D" : "JAVA2D") + "　·　直接按 Enter 沿用</span>" +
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

  // 3. 記住這次的選擇
  try {
    java.nio.file.Files.write(pref.toPath(), (useP2D ? "P2D" : "JAVA2D").getBytes("UTF-8"));
  } catch (Exception e) {
    println("無法寫入 " + RENDER_PREF_FILE + "（不影響遊戲）");
  }
  return useP2D;
}

void setup() {
  surface.setTitle("TrashOver");
  // 視窗開在螢幕正中間（兩種模式都適用）
  surface.setLocation((displayWidth - width) / 2, (displayHeight - height) / 2);
  if (!USE_P2D) {
    // JAVA2D：允許拖曳調整視窗大小（這段寫法只適用 JAVA2D；P2D 改變視窗大小容易出現 GLException）
    surface.setResizable(true);
    if (JAVA2D_START_MAXIMIZED) {
      java.awt.Frame frame = ((processing.awt.PSurfaceAWT.SmoothCanvas) surface.getNative()).getFrame();
      frame.setExtendedState(java.awt.Frame.MAXIMIZED_BOTH);
    }
  }

  // P2D 會以字型「建立時的大小」為底圖再縮放，小字型畫大字會糊，所以 P2D 用 48 號建立（程式中最大字為 44 號）
  textFont(createFont("Microsoft JhengHei", USE_P2D ? 48 : 22));
  initAudioSystem();
  loadAll();
  loadMainMenuAssets();
  loadStoryData();
  generateFloorMap(1);
  initPlayerInventory();
  openMainMenu(); // 開啟遊戲先進封面；按「開始遊戲」後才播放序章視覺小說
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

  // 外部邊框底色（與頂部狀態列同色系）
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
    drawMainMenu(); // 封面：蓋滿整個畫面，不顯示上方狀態列
  } else if (gameState == 0) {
    drawMap();
  } else if (gameState == 5) {
    drawVisualNovelUI(); // 獨立視覺小說全畫面 UI
  } else if (gameState == 1 || gameState == 3) {
    drawRoomPopup(); // 戰鬥、商店是全畫面介面，會完全蓋住地圖，所以不再先畫地圖（大幅減少卡頓）
  } else {
    drawMap();
    fill(0, 0, 0, 150);
    rect(0, 80, GAME_W, GAME_H - 80);
    drawRoomPopup();
  }

  // 3. 在縮放矩陣內最後繪製頂部狀態列（高度 80px，比例一致且蓋住上方溢出）
  if (gameState != STATE_MAIN_MENU) drawTopUI();

  // 畫背包系統與音訊設定按鈕／面板
  drawBackpackOverlay();
  drawAudioSettingsOverlay();

  // ESC 暫停選單（蓋在所有東西上面）
  drawPauseMenu();

  popMatrix();

  // 4. 用左右兩側實心遮罩蓋住橫向捲動超出 1920 寬度的地圖元素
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
  if (gameState == STATE_MAIN_MENU) { handleMainMenuMousePressed(); return; }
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
  }
}

void mouseDragged() {
  updateViewportTransform();
  if (pauseMenuOpen) return;
  if (gameState == STATE_MAIN_MENU) { handleMainMenuMouseDragged(); return; }
  if (handleAudioSettingsMouseDragged()) return;
  if (gameState == 0) {
    handleMapMouseDragged();
  }
}

void mouseReleased() {
  updateViewportTransform();
  if (pauseMenuOpen) return;
  if (gameState == STATE_MAIN_MENU) { handleMainMenuMouseReleased(); return; }
  if (handleAudioSettingsMouseReleased()) return;
  if (gameState == 0) {
    handleMapMouseReleased();
  }
}

void mouseWheel(MouseEvent event) {
  if (pauseMenuOpen || backpackOpen) return;
  if (gameState == 0) {
    handleMapMouseWheel(event.getCount());
  }
}

void keyPressed() {
  // 攔截 ESC：Processing 預設按 ESC 會直接關閉遊戲，把 key 改成 0 就不會關閉，改成開啟暫停選單
  if (key == ESC) {
    key = 0;
    handleEscKey();
    return;
  }
  if (key == CODED) return; // 忽略 Shift / Ctrl / 方向鍵等控制鍵
  if (pauseMenuOpen || gameState == STATE_MAIN_MENU) return; // 暫停中或封面上不處理其他按鍵
  handleBackpackKey();
  char c = Character.toLowerCase(key);
  if (c >= 'a' && c <= 'z') {
    cheatInputBuffer += c;
    if (cheatInputBuffer.length() > 12) {
      cheatInputBuffer = cheatInputBuffer.substring(cheatInputBuffer.length() - 12);
    }

    if (cheatInputBuffer.endsWith("xciskk")) {
      cheatInputBuffer = "";
      activateDevCheat();
    }
  }
}

void activateDevCheat() {
  // 1. 將「開發者之劍」加入戰鬥背包（若已有則確保數量至少為 1）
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