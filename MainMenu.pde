// ============================================
// MainMenu.pde - 封面（主選單）與 ESC 暫停選單
// 封面圖：data/bg_mainmenu.png（會等比例填滿整個 1920×1080 畫面）
// 標題圖：data/LOGO.png
// ============================================

// ============================================
// ★ About Us 的內容：直接改這裡 ★
// 每一行是一位成員，依序是 { "負責工作", "系所", "名稱" }。
// 要增加成員就多加一行（最後一行後面不用逗號），最多大約放得下 10 位。
// ============================================
String ABOUT_TITLE = "About Us";
String[] ABOUT_HEADERS = { "負責工作", "系所", "名稱" };
String[][] ABOUT_MEMBERS = {
  { "企劃", "X", "共同討論" },
  { "開發", "資工118", "張家維" },
  { "開發", "資工118", "曾振豪" },
  { "開發", "資工118", "張芮恩" },
  { "開發", "光電118", "許均睿" },
  { "美術", "資工118", "張家維" },
  { "美術", "資工118", "張芮恩" },
  { "音樂音效", "資工118", "蘇奕帆" },
  { "音樂音效", "資工118", "張家維" },
  { "劇情", "電機117", "莊子毅" },
  { "劇情", "地理118", "胡承佑" },
  { "劇情", "電機117", "莊子毅" }
};
String ABOUT_FOOTER = "遊戲程式設計與AI輔助開發 B組 · 115學年度 · 指導老師 : 劉建成";   // 表格下方的一行小字；不需要就改成 ""

final int STATE_MAIN_MENU = 6;      // gameState 的新狀態：封面
final int MENU_BGM_INDEX = 0;       // 封面播放的背景音樂：0 = 地圖、2 = 劇情、3 = 商店、4 = 結局（見 AudioSystem 的 bgmFiles）

PImage imgBgMainMenu, imgLogo;
HashMap<PImage, PImage> logoOutlineCache = new HashMap<PImage, PImage>();

// 封面排版（以 1920×1080 為準）
final float LOGO_W = 900;            // LOGO 顯示寬度（高度依圖片比例自動計算）
final float LOGO_TOP = 40;           // LOGO 上緣位置
final float MENU_BTN_W = 420;
final float MENU_BTN_H = 86;
final float MENU_BTN_GAP = 24;       // 暫停選單按鈕之間的距離
final String[] MENU_LABELS = { "開始遊戲", "設定", "About Us", "離開遊戲" };
final float MENU_BTN_STEP = 96;      // 封面按鈕的間距（按鈕高度 76 + 空隙 20）
final float MENU_BTN_TOP = 540;      // 封面第一個按鈕的上緣位置

// 封面目前顯示哪一頁：0 = 主畫面、1 = 設定、2 = About Us
int menuPage = 0;
int menuDragChannel = -1;            // 設定頁正在拖曳哪一條音量（-1 = 沒有）
boolean menuNextUseP2D = true;       // 設定頁選的繪圖模式（下次開啟遊戲才生效）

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
  menuPage = 0;
  menuDragChannel = -1;
  menuNextUseP2D = USE_P2D;
  clearScriptCustomAudio();   // 若是從劇情中回到封面，停掉劇情指定的音樂與音效，改播封面音樂
  gameState = STATE_MAIN_MENU;
}

float menuBtnX() { return (GAME_W - MENU_BTN_W) / 2; }
float menuBtnY(int i) { return MENU_BTN_TOP + i * MENU_BTN_STEP; }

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

  if (menuPage == 0) {
    for (int i = 0; i < MENU_LABELS.length; i++) {
      drawMenuButton(MENU_LABELS[i], menuBtnX(), menuBtnY(i), MENU_BTN_W, MENU_BTN_STEP - 20);
    }
    // 右下角小字
    pushStyle();
    fill(255, 220);
    textAlign(RIGHT, BOTTOM);
    textSize(20);
    text("按 ESC 可在遊戲中開啟選單", GAME_W - 30, GAME_H - 22);
    popStyle();
  } else if (menuPage == 1) {
    drawMenuSettings();
  } else {
    drawMenuAbout();
  }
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
  if (menuPage == 1) { handleMenuSettingsMousePressed(); return; }
  if (menuPage == 2) { handleMenuAboutMousePressed(); return; }

  float h = MENU_BTN_STEP - 20;
  if (overBtn(menuBtnX(), menuBtnY(0), MENU_BTN_W, h)) {
    playSFX(SFX_CLICK);
    restartNewRun();          // 全部重置並播放序章（會把 gameState 設為 5）
  } else if (overBtn(menuBtnX(), menuBtnY(1), MENU_BTN_W, h)) {
    playSFX(SFX_CLICK);
    menuPage = 1;
  } else if (overBtn(menuBtnX(), menuBtnY(2), MENU_BTN_W, h)) {
    playSFX(SFX_CLICK);
    menuPage = 2;
  } else if (overBtn(menuBtnX(), menuBtnY(3), MENU_BTN_W, h)) {
    exit();
  }
}

// ---------------------------------------------- 封面：設定頁
// 音量沿用 AudioSystem 的畫法與 setAudioVolume()，另外可以選下次開啟遊戲用的繪圖模式。

final float SET_PANEL_H = 760;
float setPanelX() { return (GAME_W - AUDIO_PANEL_W) / 2; }
float setPanelY() { return (GAME_H - SET_PANEL_H) / 2; }

// 共用的面板底：把封面壓暗，畫一個深色白框的面板和標題
void drawMenuPanel(float px, float py, float pw, float ph, String title) {
  pushStyle();
  noStroke();
  fill(0, 0, 0, 150);
  rect(0, 0, GAME_W, GAME_H);
  stroke(255);
  strokeWeight(5);
  fill(16, 14, 30, 245);
  rect(px, py, pw, ph, 16);
  noStroke();
  fill(255, 220, 100);
  textAlign(LEFT, TOP);
  textSize(36);
  text(title, px + 50, py + 30);
  popStyle();
}

void drawMenuSettings() {
  float px = setPanelX(), py = setPanelY();
  drawMenuPanel(px, py, AUDIO_PANEL_W, SET_PANEL_H, "設定");

  pushStyle();
  drawAudioVolumeRow(BGM_CHANNEL, "背景音樂 BGM", px, py + 100);
  drawAudioVolumeRow(SFX_CHANNEL, "操作音效 SFX", px, py + 290);

  // 繪圖模式
  float my = py + 490;
  fill(220);
  noStroke();
  textAlign(LEFT, TOP);
  textSize(24);
  text("繪圖模式（下次開啟遊戲時生效）", px + 50, my);
  drawModeChoice("P2D", px + 50, my + 45, 200, 60, menuNextUseP2D);
  drawModeChoice("JAVA2D", px + 270, my + 45, 200, 60, !menuNextUseP2D);
  fill(170);
  textAlign(LEFT, TOP);
  textSize(18);
  text("P2D 用顯示卡、最流暢；黑畫面或當掉時改用 JAVA2D。", px + 50, my + 118);
  popStyle();

  drawMenuButton("返回", px + AUDIO_PANEL_W - 250, py + SET_PANEL_H - 96, 200, 66);
}

// 二選一的小按鈕：選中的那個是黃底黑字
void drawModeChoice(String label, float x, float y, float w, float h, boolean selected) {
  boolean hover = overBtn(x, y, w, h);
  pushStyle();
  stroke(selected ? color(255, 220, 100) : (hover ? color(255) : color(150)));
  strokeWeight(3);
  fill(selected ? color(255, 220, 100) : color(40, 44, 58));
  rect(x, y, w, h, 10);
  fill(selected ? color(30) : color(235));
  textAlign(CENTER, CENTER);
  textSize(26);
  text(label, x + w / 2, y + h / 2 - 3);
  popStyle();
}

void handleMenuSettingsMousePressed() {
  float px = setPanelX(), py = setPanelY();

  if (overBtn(px + AUDIO_PANEL_W - 250, py + SET_PANEL_H - 96, 200, 66)) {
    playSFX(SFX_CLICK);
    menuPage = 0;
    return;
  }

  // 音量（按鈕位置和 drawAudioVolumeRow 畫的一樣）
  for (int channel = BGM_CHANNEL; channel <= SFX_CHANNEL; channel++) {
    float y = py + 100 + 190 * channel;
    float volume = audioVolume[channel];
    if (overBtn(px + 42, y + 32, AUDIO_PANEL_W - 84, 56)) {
      menuDragChannel = channel;            // 按在滑桿上：開始拖曳
      handleMainMenuMouseDragged();
    } else if (overBtn(px + 50, y + 95, 175, 60)) {
      setAudioVolume(channel, volume > 0 ? 0 : lastNonZeroVolume[channel]);
    } else if (overBtn(px + 245, y + 95, 165, 60)) {
      setAudioVolume(channel, (round(volume * 100) - 10) / 100.0);
    } else if (overBtn(px + 425, y + 95, 165, 60)) {
      setAudioVolume(channel, (round(volume * 100) + 10) / 100.0);
    } else {
      continue;
    }
    playSFX(SFX_CLICK);
    return;
  }

  // 繪圖模式
  float my = py + 490;
  if (overBtn(px + 50, my + 45, 200, 60)) {
    setNextRenderMode(true);
  } else if (overBtn(px + 270, my + 45, 200, 60)) {
    setNextRenderMode(false);
  }
}

// 把選擇寫進 render_mode.txt，下次開啟遊戲時的選擇視窗會以它為預設
void setNextRenderMode(boolean useP2D) {
  menuNextUseP2D = useP2D;
  playSFX(SFX_CLICK);
  try {
    java.io.File pref = new java.io.File(sketchPath(RENDER_PREF_FILE));
    java.nio.file.Files.write(pref.toPath(), (useP2D ? "P2D" : "JAVA2D").getBytes("UTF-8"));
  } catch (Exception e) {
    println("無法寫入 " + RENDER_PREF_FILE + "（不影響遊戲）");
  }
}

// 設定頁拖曳音量滑桿（由 TrashOver_Beta.pde 的 mouseDragged / mouseReleased 呼叫）
void handleMainMenuMouseDragged() {
  if (menuPage != 1 || menuDragChannel < 0) return;
  float sliderX = setPanelX() + 60;
  setAudioVolume(menuDragChannel, (vMouseX - sliderX) / (AUDIO_PANEL_W - 120));
}

void handleMainMenuMouseReleased() {
  menuDragChannel = -1;
}

// ---------------------------------------------- 封面：About Us 頁
// 內容在這個檔案最上面的 ABOUT_MEMBERS，一行一位成員，三欄：負責工作、系所、名稱。

final float ABOUT_PANEL_W = 1100;
final float ABOUT_ROW_H = 58;
final float[] ABOUT_COL_X = { 70, 400, 760 };   // 三欄文字的起點（從面板左邊算起）

float aboutPanelH() { return 150 + ABOUT_ROW_H * (ABOUT_MEMBERS.length + 1) + 150; }
float aboutPanelX() { return (GAME_W - ABOUT_PANEL_W) / 2; }
float aboutPanelY() { return (GAME_H - aboutPanelH()) / 2; }

void drawMenuAbout() {
  float px = aboutPanelX(), py = aboutPanelY(), ph = aboutPanelH();
  drawMenuPanel(px, py, ABOUT_PANEL_W, ph, ABOUT_TITLE);

  pushStyle();
  float ty = py + 120;
  // 表頭
  noStroke();
  fill(255, 220, 100, 40);
  rect(px + 40, ty, ABOUT_PANEL_W - 80, ABOUT_ROW_H, 8);
  fill(255, 220, 100);
  textAlign(LEFT, CENTER);
  textSize(28);
  for (int c = 0; c < ABOUT_HEADERS.length && c < ABOUT_COL_X.length; c++) {
    text(ABOUT_HEADERS[c], px + ABOUT_COL_X[c], ty + ABOUT_ROW_H / 2 - 3);
  }
  // 每位成員一列
  textSize(28);
  for (int r = 0; r < ABOUT_MEMBERS.length; r++) {
    float ry = ty + ABOUT_ROW_H * (r + 1);
    if (r % 2 == 1) {
      fill(255, 255, 255, 14);
      rect(px + 40, ry, ABOUT_PANEL_W - 80, ABOUT_ROW_H, 8);
    }
    fill(240);
    for (int c = 0; c < ABOUT_MEMBERS[r].length && c < ABOUT_COL_X.length; c++) {
      text(ABOUT_MEMBERS[r][c], px + ABOUT_COL_X[c], ry + ABOUT_ROW_H / 2 - 3);
    }
  }
  // 表格下方小字
  if (ABOUT_FOOTER != null && !ABOUT_FOOTER.isEmpty()) {
    fill(170);
    textAlign(LEFT, CENTER);
    textSize(20);
    text(ABOUT_FOOTER, px + 70, py + ph - 64);
  }
  popStyle();

  drawMenuButton("返回", px + ABOUT_PANEL_W - 250, py + ph - 96, 200, 66);
}

void handleMenuAboutMousePressed() {
  float px = aboutPanelX(), py = aboutPanelY(), ph = aboutPanelH();
  if (overBtn(px + ABOUT_PANEL_W - 250, py + ph - 96, 200, 66)) {
    playSFX(SFX_CLICK);
    menuPage = 0;
  }
}

// ---------------------------------------------- ESC 暫停選單

// 按下 ESC 時呼叫。封面上按 ESC 沒有反應；遊戲中按 ESC 開啟或關閉暫停選單。
void handleEscKey() {
  if (gameState == STATE_MAIN_MENU) {
    // 封面：在設定或 About Us 頁按 ESC 回到主畫面；主畫面按 ESC 沒有反應
    if (menuPage != 0) { menuPage = 0; menuDragChannel = -1; playSFX(SFX_CLICK); }
    return;
  }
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
