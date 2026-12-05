// 遊戲狀態：0=地圖探索, 1=戰鬥中, 2=事件/劇情, 3=商店, 4=勝利/失敗, 5=視覺小說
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

int playerHP = 150;
int maxHP = 150;
int playerEnergy = 120;
int maxEnergy = 120;
int money = 40; // 回收金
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

// 繪圖模式
// true  = P2D：用顯示卡繪圖，預設全螢幕（按 ESC 離開遊戲）。效能最好。
// false = JAVA2D：原本的 CPU 繪圖，視窗最大化、可調整大小。某台電腦 P2D 無法執行（黑畫面、當掉）時改成 false。
final boolean USE_P2D = true;

void settings() {
  if (USE_P2D) {
    fullScreen(P2D);   // P2D 在 Windows 上執行中改變視窗大小容易出現 GLException，所以一開始就全螢幕、不再改變大小
    smooth(4);         // 反鋸齒等級提高（預設 2），文字與圖形邊緣更平滑
  } else {
    size(1280, 720);
  }
}

void setup() {
  surface.setTitle("TrashOver");
  if (!USE_P2D) {
    // JAVA2D：開啟後自動最大化，並允許拖曳調整視窗大小（這段寫法只適用 JAVA2D）
    surface.setResizable(true);
    java.awt.Frame frame = ((processing.awt.PSurfaceAWT.SmoothCanvas) surface.getNative()).getFrame();
    frame.setExtendedState(java.awt.Frame.MAXIMIZED_BOTH);
  }

  // P2D 會以字型「建立時的大小」為底圖再縮放，小字型畫大字會糊，所以 P2D 用 48 號建立（程式中最大字為 44 號）
  textFont(createFont("Microsoft JhengHei", USE_P2D ? 48 : 22));
  initAudioSystem();
  loadAll();
  loadStoryData();
  generateFloorMap(1);
  initPlayerInventory();
  startVisualNovel(getMainStory("story_0"), true); // 開局先播放序章視覺小說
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
  if (gameState == 0) {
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
  drawTopUI();

  // 畫背包系統與音訊設定按鈕／面板
  drawBackpackOverlay();
  drawAudioSettingsOverlay();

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
  if (handleAudioSettingsMouseDragged()) return;
  if (gameState == 0) {
    handleMapMouseDragged();
  }
}

void mouseReleased() {
  updateViewportTransform();
  if (handleAudioSettingsMouseReleased()) return;
  if (gameState == 0) {
    handleMapMouseReleased();
  }
}

void mouseWheel(MouseEvent event) {
  if (backpackOpen) return;
  if (gameState == 0) {
    handleMapMouseWheel(event.getCount());
  }
}

void keyPressed() {
  if (key == CODED) return; // 忽略 Shift / Ctrl / 方向鍵等控制鍵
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