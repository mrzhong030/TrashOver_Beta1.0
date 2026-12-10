// ============================================
// MainMenu.pde - 封面（主選單）與 ESC 暫停選單
// 封面圖：data/bg_mainmenu.png（會等比例填滿整個 1920×1080 畫面）
// 標題圖：data/LOGO.png
// ============================================

final int STATE_MAIN_MENU = 6;      // gameState 的新狀態：封面
final int MENU_BGM_INDEX = 0;       // 封面播放的背景音樂：0 = 地圖、2 = 劇情、3 = 商店、4 = 結局（見 AudioSystem 的 bgmFiles）

PImage imgBgMainMenu, imgLogo;
HashMap<PImage, PImage> logoOutlineCache = new HashMap<PImage, PImage>();

// 封面排版（以 1920×1080 為準）
final float LOGO_W = 900;            // LOGO 顯示寬度（高度依圖片比例自動計算）
final float LOGO_TOP = 40;           // LOGO 上緣位置
final float MENU_BTN_W = 420;
final float MENU_BTN_H = 86;
final float MENU_BTN_GAP = 24;       // 兩個按鈕之間的距離
final float MENU_BTN_TOP = 560;      // 第一個按鈕的上緣位置

// ESC 暫停選單
boolean pauseMenuOpen = false;

// 在 setup() 裡、loadAll() 之後呼叫
void loadMainMenuAssets() {
  imgBgMainMenu = loadImageSafe("bg_mainmenu.png");
  imgLogo = loadImageSafe("LOGO.png");
}

// ---------------------------------------------- 封面

void openMainMenu() {
  pauseMenuOpen = false;
  clearScriptCustomAudio();   // 若是從劇情中回到封面，停掉劇情指定的音樂與音效，改播封面音樂
  gameState = STATE_MAIN_MENU;
}

float menuBtnX() { return (GAME_W - MENU_BTN_W) / 2; }
float menuBtnY(int i) { return MENU_BTN_TOP + i * (MENU_BTN_H + MENU_BTN_GAP); }

void drawMainMenu() {
  // 背景：有圖就填滿整個畫面，沒圖用深色底
  if (imgBgMainMenu != null) {
    drawImageCover(imgBgMainMenu, 0, 0, GAME_W, GAME_H, 0);
  } else {
    noStroke();
    fill(28, 24, 46);
    rect(0, 0, GAME_W, GAME_H);
  }

  // LOGO：加白色外框讓它在深色的雲上也清楚，並緩慢上下浮動
  if (imgLogo != null) {
    float logoH = LOGO_W * imgLogo.height / imgLogo.width;
    float bob = sin(frameCount * 0.03) * 6;
    pushStyle();
    imageMode(CORNER);
    drawSpriteOutlined(imgLogo, (GAME_W - LOGO_W) / 2, LOGO_TOP + bob, LOGO_W, logoH, #FFFFFF, logoOutlineCache);
    popStyle();
  } else {
    fill(255);
    textAlign(CENTER, CENTER);
    textSize(44);
    text("TrashOver", GAME_W / 2, 260);
  }

  drawMenuButton("開始遊戲", menuBtnX(), menuBtnY(0), MENU_BTN_W, MENU_BTN_H);
  drawMenuButton("離開遊戲", menuBtnX(), menuBtnY(1), MENU_BTN_W, MENU_BTN_H);

  // 右下角小字
  pushStyle();
  fill(255, 220);
  textAlign(RIGHT, BOTTOM);
  textSize(20);
  text("按 ESC 可在遊戲中開啟選單", GAME_W - 30, GAME_H - 22);
  popStyle();
}

// 封面與暫停選單共用的按鈕：深色半透明底、白框；滑鼠移上去變黃框並稍微放大
void drawMenuButton(String label, float x, float y, float w, float h) {
  boolean hover = overBtn(x, y, w, h);
  float grow = hover ? 6 : 0;
  pushStyle();
  rectMode(CORNER);
  stroke(hover ? color(255, 220, 100) : color(255));
  strokeWeight(hover ? 5 : 4);
  fill(24, 18, 44, hover ? 235 : 210);
  rect(x - grow, y - grow / 2, w + grow * 2, h + grow, 14);
  fill(hover ? color(255, 230, 130) : color(255));
  textAlign(CENTER, CENTER);
  textSize(38);
  text(label, x + w / 2, y + h / 2 - 4);
  popStyle();
}

void handleMainMenuMousePressed() {
  if (mouseButton != LEFT) return;
  if (overBtn(menuBtnX(), menuBtnY(0), MENU_BTN_W, MENU_BTN_H)) {
    playSFX(SFX_CLICK);
    restartNewRun();          // 全部重置並播放序章（會把 gameState 設為 5）
  } else if (overBtn(menuBtnX(), menuBtnY(1), MENU_BTN_W, MENU_BTN_H)) {
    exit();
  }
}

// ---------------------------------------------- ESC 暫停選單

// 按下 ESC 時呼叫。封面上按 ESC 沒有反應；遊戲中按 ESC 開啟或關閉暫停選單。
void handleEscKey() {
  if (gameState == STATE_MAIN_MENU) return;
  pauseMenuOpen = !pauseMenuOpen;
  playSFX(SFX_CLICK);
}

final float PAUSE_PANEL_W = 620;
final float PAUSE_PANEL_H = 500;

float pauseBtnX() { return (GAME_W - MENU_BTN_W) / 2; }
float pauseBtnY(int i) { return (GAME_H - PAUSE_PANEL_H) / 2 + 130 + i * (MENU_BTN_H + MENU_BTN_GAP); }

void drawPauseMenu() {
  if (!pauseMenuOpen) return;
  pushStyle();
  noStroke();
  fill(0, 0, 0, 170);                       // 把後面的遊戲畫面壓暗
  rect(0, 0, GAME_W, GAME_H);

  float px = (GAME_W - PAUSE_PANEL_W) / 2;
  float py = (GAME_H - PAUSE_PANEL_H) / 2;
  stroke(255);
  strokeWeight(5);
  fill(16, 14, 30, 245);
  rect(px, py, PAUSE_PANEL_W, PAUSE_PANEL_H, 16);

  fill(255);
  textAlign(CENTER, CENTER);
  textSize(42);
  text("遊戲暫停", GAME_W / 2, py + 62);
  popStyle();

  drawMenuButton("繼續遊戲", pauseBtnX(), pauseBtnY(0), MENU_BTN_W, MENU_BTN_H);
  drawMenuButton("回到封面", pauseBtnX(), pauseBtnY(1), MENU_BTN_W, MENU_BTN_H);
  drawMenuButton("離開遊戲", pauseBtnX(), pauseBtnY(2), MENU_BTN_W, MENU_BTN_H);
}

// 暫停選單開著時，所有滑鼠點擊都由它處理（不會點到後面的遊戲）
void handlePauseMenuMousePressed() {
  if (mouseButton != LEFT) return;
  if (overBtn(pauseBtnX(), pauseBtnY(0), MENU_BTN_W, MENU_BTN_H)) {
    playSFX(SFX_CLICK);
    pauseMenuOpen = false;
  } else if (overBtn(pauseBtnX(), pauseBtnY(1), MENU_BTN_W, MENU_BTN_H)) {
    playSFX(SFX_CLICK);
    openMainMenu();           // 這一局的進度不保留；在封面按「開始遊戲」會從頭開始
  } else if (overBtn(pauseBtnX(), pauseBtnY(2), MENU_BTN_W, MENU_BTN_H)) {
    exit();
  }
}
