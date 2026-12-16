// ============================================
// AssetManager.pde - 美術資源熱插拔管理系統
// 負責統一載入 data/ 資料夾內的所有圖片
// 缺失圖片時靜默退回幾何佔位符，絕對不報錯崩潰
// ============================================

// 所有圖片資源宣告
PImage imgPlayerMarker;
PImage imgIconBattle, imgIconElite, imgIconBoss, imgIconEvent, imgIconStory, imgIconShop;
PImage imgCharPlayer;
PImage imgEnemyTissue, imgEnemyCigarette, imgEnemyBottle, imgEnemyCan, imgEnemyElite, imgEnemyBoss;

PImage imgItemDevSword;

// 各樓層守關 BOSS 立繪：imgBossFloor[0] = 第 1 層 … imgBossFloor[4] = 第 5 層
// 對應檔案 data/boss_floor1.png ~ boss_floor5.png
PImage[] imgBossFloor = new PImage[5];

// 場景背景圖（data/bg_battle_dorm.png、bg_map.png、bg_shop.png）
// 建議尺寸 1920×1000（畫在頂部 80px 狀態列下方）；尺寸不同時會等比例放大並置中裁切，不會變形
PImage imgBgBattle, imgBgMap, imgBgShop;

// ============================================
// ★ 背景壓暗程度：圖不用自己調暗，直接改這裡的數字 ★
// 0 = 原圖不壓暗，255 = 全黑。數字越大越暗，建議範圍 0～160。
// 戰鬥、劇情和地圖可以在遊戲中按 [ 和 ] 即時試（見 adjustBackgroundDim），找到喜歡的數字再填回來。
// ============================================
int BG_DIM_BATTLE = 90;        // 戰鬥背景（一般戰鬥與各樓層 BOSS 戰）
int BG_DIM_VN     = 60;        // 劇情（視覺小說）背景；只壓暗背景，角色立繪不受影響
int BG_DIM_MAP    = 70;        // 地圖背景（各地區的風景圖顏色很鮮豔，稍微壓暗讓節點和路線看得清楚）
final int BG_DIM_SHOP   = 90;  // 商店背景
final int BG_DIM_STEP   = 10;  // 按一次 [ 或 ] 改變多少

// ============================================
// ★ 各樓層的地圖與戰鬥背景：依劇情所在的地區指定 ★
// 每一列是一層樓，四個檔名依序是 { 地圖, 一般戰鬥, 菁英戰鬥, BOSS 戰 }，圖放在 data/。
// 填 "" 或檔案不存在時用預設圖：地圖 = bg_map.png，戰鬥 = bg_battle_dorm.png。
// 多個位置可以填同一個檔名共用一張圖。
// ============================================
String[][] FLOOR_BG_FILES = {
  // 第 0 層（教學戰）：序章結尾主角掉到坎浦爾港口
  { "k_port.png",   "k_battle1.png", "k_battle1.png", "k_battle1.png" },
  // 第 1 層 坎浦爾：BOSS「堆積如山的回收箱」在蘭貝爾堡
  { "k_port.png",   "k_battle1.png", "k_battle2.png", "k_lan_battle.png" },
  // 第 2 層 烏爾巴拉：BOSS「發霉的浴室排水孔」在鎮東邊的破屋浴室
  { "u_street.png", "u_battle1.png", "u_battle2.png", "u_bathroom_battle.png" },
  // 第 3 層 魯米肯塔：BOSS 在一整片傾倒的房子
  { "l_town.png",   "l_battle1.png", "l_battle2.png", "l_debris_battle.png" },
  // 第 4 層：還沒有專屬背景，用預設圖
  { "", "", "", "" },
  // 第 5 層（隱藏層）：還沒有專屬背景，用預設圖
  { "", "", "", "" }
};
final int BG_COL_MAP = 0, BG_COL_BATTLE = 1, BG_COL_ELITE = 2, BG_COL_BOSS = 3;

// 戰鬥立繪外框：主角白色、敵人紅色
final boolean SPRITE_OUTLINE = true;       // false = 關閉外框
final int OUTLINE_PX = 6;                  // 外框粗細（以原圖像素計；立繪是 512×512，6 大約是畫面上 3~4 像素）
final color OUTLINE_PLAYER = #FFFFFF;      // 主角外框顏色
final color OUTLINE_ENEMY  = #E62828;      // 敵人外框顏色

// 主角攻擊動畫：data/char_player_attack1.png ~ char_player_attack7.png
final int PLAYER_ATTACK_FRAMES = 7;
PImage[] imgPlayerAttack = new PImage[PLAYER_ATTACK_FRAMES];

// 主角防禦動畫（「觀察敵情」時播放）：data/char_player_def1.png ~ char_player_def7.png
final int PLAYER_DEFEND_FRAMES = 7;
PImage[] imgPlayerDefend = new PImage[PLAYER_DEFEND_FRAMES];

// 在 loadAll() 中加入：
//imgItemDevSword = loadImageSafe("item_dev_sword.png");

// 在 get(String key) 中加入：
//if (key.equals("item_dev_sword")) return imgItemDevSword;

// 是否已完成載入
boolean assetsLoaded = false;

// 商人立繪
PImage imgNpcMerchant;

// 商品圖示
PImage imgShopItemDefault;

void loadAll() {
  // 玩家標記
  imgPlayerMarker = loadImageSafe("player_marker.png");
  
  // 商人立繪
  imgNpcMerchant = loadImageSafe("npc_merchant.png");
  
  // 商品圖示
  imgShopItemDefault = loadImageSafe("shop_item_default.png");
  
  // 地圖節點圖示
  imgIconBattle   = loadImageSafe("icon_battle.png");
  imgIconElite    = loadImageSafe("icon_elite.png");
  imgIconBoss     = loadImageSafe("icon_boss.png");
  imgIconEvent    = loadImageSafe("icon_event.png");
  imgIconStory    = loadImageSafe("icon_story.png");
  imgIconShop     = loadImageSafe("icon_shop.png");
  
  // 戰鬥立繪
  imgCharPlayer   = loadImageSafe("char_player.png");
  imgEnemyTissue  = loadImageSafe("enemy_tissue.png");
  imgEnemyCigarette = loadImageSafe("enemy_cigarette.png");
  imgEnemyBottle  = loadImageSafe("enemy_bottle.png");
  imgEnemyCan     = loadImageSafe("enemy_can.png");
  imgEnemyElite   = loadImageSafe("enemy_elite.png");
  imgEnemyBoss    = loadImageSafe("enemy_boss.png");   // 通用 BOSS 圖（樓層圖缺失時的備用）

  // 各樓層 BOSS 立繪
  for (int i = 0; i < imgBossFloor.length; i++) {
    imgBossFloor[i] = loadImageSafe("boss_floor" + (i + 1) + ".png");
  }

  // 主角攻擊動畫格
  for (int i = 0; i < PLAYER_ATTACK_FRAMES; i++) {
    imgPlayerAttack[i] = loadImageSafe("char_player_attack" + (i + 1) + ".png");
  }

  // 主角防禦動畫格
  for (int i = 0; i < PLAYER_DEFEND_FRAMES; i++) {
    imgPlayerDefend[i] = loadImageSafe("char_player_def" + (i + 1) + ".png");
  }

  // 場景背景
  imgBgBattle = loadImageSafe("bg_battle_dorm.png");
  imgBgMap    = loadImageSafe("bg_map.png");
  imgBgShop   = loadImageSafe("bg_shop.png");
  
  assetsLoaded = true;
  println("AssetManager: 載入完成（缺失圖片將使用幾何佔位符）");
}

// 安全載入圖片：檔案不存在時回傳 null，不報錯
PImage loadImageSafe(String filename) {
  String path = "data/" + filename;
  PImage img = loadImage(path);
  if (img == null || img.width == 0) {
    println("AssetManager: 找不到圖片 " + path + "，將使用幾何佔位符");
    return null;
  }
  return img;
}

// 根據 key 取得圖片
PImage get(String key) {
  if (key.equals("player_marker")) return imgPlayerMarker;
  if (key.equals("icon_battle")) return imgIconBattle;
  if (key.equals("icon_elite")) return imgIconElite;
  if (key.equals("icon_boss")) return imgIconBoss;
  if (key.equals("icon_event")) return imgIconEvent;
  if (key.equals("icon_story")) return imgIconStory;
  if (key.equals("icon_shop")) return imgIconShop;
  if (key.equals("char_player")) return imgCharPlayer;
  if (key.equals("enemy_tissue")) return imgEnemyTissue;
  if (key.equals("enemy_cigarette")) return imgEnemyCigarette;
  if (key.equals("enemy_bottle")) return imgEnemyBottle;
  if (key.equals("enemy_can")) return imgEnemyCan;
  if (key.equals("enemy_elite")) return imgEnemyElite;
  if (key.equals("enemy_boss")) return imgEnemyBoss;
  if (key.equals("npc_merchant")) return imgNpcMerchant;
  if (key.equals("shop_item_default")) return imgShopItemDefault;
  return null;
}

// 繪製幾何佔位符（當圖片缺失時呼叫）
// type: "PLAYER", "ENEMY", "BOSS", "ICON_BATTLE", "ICON_ELITE", "ICON_BOSS", 
//       "ICON_EVENT", "ICON_STORY", "ICON_SHOP"
void drawPlaceholder(String type, float x, float y, float w, float h) {
  pushMatrix();
  translate(x, y);
  
  // 背景色塊
  noStroke();
  if (type.equals("PLAYER")) {
    fill(100, 150, 250);
  } else if (type.equals("ENEMY") || type.equals("BOSS")) {
    fill(250, 100, 100);
  } else if (type.equals("ICON_BATTLE")) {
    fill(80, 80, 80);
  } else if (type.equals("ICON_ELITE")) {
    fill(220, 60, 40);
  } else if (type.equals("ICON_BOSS")) {
    fill(220, 40, 30);
  } else if (type.equals("ICON_EVENT")) {
    fill(30, 30, 30);
  } else if (type.equals("ICON_STORY")) {
    fill(100, 100, 200);
  } else if (type.equals("ICON_SHOP")) {
    fill(255, 200, 50);
  } else {
    fill(150);
  }
  rect(0, 0, w, h, 6);
  
  // 標示文字
  fill(255);
  textAlign(CENTER, CENTER);
  textSize(10);
  text(type, w/2, h/2);
  
  popMatrix();
}

// 繪製玩家標記（地圖上方小人）
// 若有圖片則顯示圖片，否則畫浮動火柴人
void drawPlayerMarker(float x, float y) {
  float bob = sin(frameCount * 0.1) * 7;

  PImage img = get("player_marker");
  if (img != null) {
    float markerSize = 68;
    drawImageCachedCenter(img, x, y - 72 + bob, markerSize, markerSize);
    return;
  }

  // 美術佔位符：放大版浮動火柴人（懸浮在節點圓圈上方，不重疊外框）
  pushMatrix();
  translate(x, y - 76 + bob);
  scale(1.85);

  // 頭
  fill(255);
  stroke(35, 130, 75);
  strokeWeight(2.2);
  ellipse(0, -14, 15, 15);

  // 身體
  line(0, -6, 0, 8);

  // 手臂
  line(0, -2, -7, 3);
  line(0, -2, 7, 3);

  // 腿
  line(0, 8, -6, 17);
  line(0, 8, 6, 17);

  // 底部指示小三角 + PLAYER 標籤
  noStroke();
  fill(35, 150, 85);
  triangle(-4, 21, 4, 21, 0, 26);

  textAlign(CENTER, BOTTOM);
  textSize(10);
  text("PLAYER", 0, -24);

  popMatrix();
}

// 取得指定樓層的 BOSS 立繪；該樓層沒有圖時退回通用 enemy_boss.png
PImage getBossImage(int floor) {
  if (floor >= 1 && floor <= imgBossFloor.length && imgBossFloor[floor - 1] != null) {
    return imgBossFloor[floor - 1];
  }
  return get("enemy_boss");
}

// 主角攻擊中回傳目前該顯示的動畫格；沒在攻擊或該格缺圖時回傳 null（改用一般立繪）
// 7 格平均分配在整段衝撞動畫（ANIM_DURATION 幀）裡播放
PImage getPlayerAttackFrame() {
  if (animActor != 1 || animTimer <= 0) return null;
  float progress = 1.0 - (float)animTimer / ANIM_DURATION;   // 0 -> 1
  int idx = constrain(int(progress * PLAYER_ATTACK_FRAMES), 0, PLAYER_ATTACK_FRAMES - 1);
  return imgPlayerAttack[idx];
}

// 主角防禦動畫播放中回傳目前該顯示的動畫格；沒在播放或該格缺圖時回傳 null（改用一般立繪）
// 7 格平均分配在 DEFEND_ANIM_DURATION 幀裡播放
PImage getPlayerDefendFrame() {
  if (playerDefendTimer <= 0) return null;
  float progress = 1.0 - (float)playerDefendTimer / DEFEND_ANIM_DURATION;   // 0 -> 1
  int idx = constrain(int(progress * PLAYER_DEFEND_FRAMES), 0, PLAYER_DEFEND_FRAMES - 1);
  return imgPlayerDefend[idx];
}

// 樓層背景只在用到時才載入，而且只保留「目前這一層」的圖，換層時把上一層的釋放掉，避免記憶體越用越多
HashMap<String, PImage> floorBgCache = new HashMap<String, PImage>();
int floorBgCacheFloor = -999;

// 取得 FLOOR_BG_FILES 裡指定樓層、指定欄位的圖；沒填或找不到檔案時回傳 null
PImage getFloorBg(int floor, int col) {
  if (floor < 0 || floor >= FLOOR_BG_FILES.length) return null;
  if (col < 0 || col >= FLOOR_BG_FILES[floor].length) return null;
  String f = FLOOR_BG_FILES[floor][col];
  if (f == null || f.trim().isEmpty()) return null;
  f = f.trim();

  if (floor != floorBgCacheFloor) {
    // 換層了：釋放上一層的原圖與縮放好的快取
    for (PImage old : floorBgCache.values()) {
      if (old != null) { bgScaledCache.remove(old); bgScaledDim.remove(old); }
    }
    floorBgCache.clear();
    floorBgCacheFloor = floor;
  }
  if (!floorBgCache.containsKey(f)) floorBgCache.put(f, loadImageSafe(f));
  return floorBgCache.get(f);
}

// 取得這場戰鬥要用的背景：依樓層與節點種類（一般 / 菁英 / BOSS）；沒有指定時用預設的 bg_battle_dorm.png
PImage getBattleBackground() {
  int col = BG_COL_BATTLE;
  if (currentNode != null && currentNode.type.equals("BOSS")) col = BG_COL_BOSS;
  else if (currentNode != null && currentNode.type.equals("ELITE")) col = BG_COL_ELITE;
  PImage img = getFloorBg(currentFloor, col);
  return img != null ? img : imgBgBattle;
}

// 取得目前樓層的地圖背景；沒有指定時用預設的 bg_map.png
PImage getMapBackground() {
  PImage img = getFloorBg(currentFloor, BG_COL_MAP);
  return img != null ? img : imgBgMap;
}

// ============================================
// 戰鬥立繪外框
// 每張立繪只在第一次用到時計算一次「加好外框的圖」並存起來，之後每幀直接畫那張圖，不影響效能。
// ============================================
final int OUTLINE_PAD = OUTLINE_PX + 2;    // 外框會超出原圖範圍，所以四周多留一圈空間
HashMap<PImage, PImage> outlineCachePlayer = new HashMap<PImage, PImage>();
HashMap<PImage, PImage> outlineCacheEnemy  = new HashMap<PImage, PImage>();

// 在 (x, y, w, h) 畫立繪並加上外框（位置與大小和原本的 image(img, x, y, w, h) 完全相同，外框畫在外圍）
void drawSpriteOutlined(PImage img, float x, float y, float w, float h, color col, HashMap<PImage, PImage> cache) {
  if (!SPRITE_OUTLINE) { image(img, x, y, w, h); return; }
  PImage outlined = cache.get(img);
  if (outlined == null) {
    outlined = makeOutlinedImage(img, col);
    cache.put(img, outlined);
  }
  if (outlined == img) { image(img, x, y, w, h); return; }   // 沒有透明區域的圖不加外框
  float px = OUTLINE_PAD * w / img.width;
  float py = OUTLINE_PAD * h / img.height;
  image(outlined, x - px, y - py, w + px * 2, h + py * 2);
}

PImage makeOutlinedImage(PImage src, color col) {
  src.loadPixels();
  int[] px = buildOutlinePixels(src.pixels, src.width, src.height, src.format != RGB, OUTLINE_PAD, OUTLINE_PX, col);
  if (px == null) return src;
  PImage out = createImage(src.width + OUTLINE_PAD * 2, src.height + OUTLINE_PAD * 2, ARGB);
  out.loadPixels();
  arrayCopy(px, out.pixels);
  out.updatePixels();
  return out;
}

// ============================================
// 受擊閃爍：照著立繪的形狀蓋一層半透明的顏色（只有角色本身變色，透明背景不受影響）
// 每張立繪的「剪影圖」只在第一次用到時做一次並存起來。
// ============================================
HashMap<PImage, PImage> flashCachePlayer = new HashMap<PImage, PImage>();
HashMap<PImage, PImage> flashCacheEnemy  = new HashMap<PImage, PImage>();

// alpha：閃爍的濃度，0 = 看不到，255 = 整個角色變成純色
void drawSpriteFlash(PImage img, float x, float y, float w, float h, color col, int alpha, HashMap<PImage, PImage> cache) {
  PImage flash = cache.get(img);
  if (flash == null) {
    flash = makeSilhouetteImage(img, col, alpha);
    cache.put(img, flash);
  }
  image(flash, x, y, w, h);
}

// 做出和原圖同形狀的單色半透明圖：原圖不透明的地方塗上顏色，透明的地方維持透明
PImage makeSilhouetteImage(PImage src, color col, int alpha) {
  src.loadPixels();
  PImage out = createImage(src.width, src.height, ARGB);
  out.loadPixels();
  int rgb = col & 0xFFFFFF;
  boolean hasAlpha = src.format != RGB;
  for (int i = 0; i < src.pixels.length; i++) {
    int a = hasAlpha ? (src.pixels[i] >>> 24) : 255;
    out.pixels[i] = ((a * alpha / 255) << 24) | rgb;
  }
  out.updatePixels();
  return out;
}

// 核心演算法（只處理像素陣列）：回傳加上外框後的像素（大小為 (w+2*pad)×(h+2*pad)）；
// 圖片完全沒有透明區域時回傳 null（代表不需要外框）。
// 做法：先算出每個透明像素「離角色最近的距離」，距離在 thick 以內的就塗上外框色，再把原圖疊在上面。
int[] buildOutlinePixels(int[] src, int w, int h, boolean hasAlpha, int pad, int thick, int col) {
  if (!hasAlpha) return null;
  int W = w + pad * 2, H = h + pad * 2;
  int BIG = 1 << 20;
  int[] dist = new int[W * H];
  boolean anyClear = false;
  for (int i = 0; i < dist.length; i++) dist[i] = BIG;
  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      if ((src[y * w + x] >>> 24) >= 128) dist[(y + pad) * W + (x + pad)] = 0;
      else anyClear = true;
    }
  }
  if (!anyClear) return null;

  // 兩次掃描的距離轉換（直向、橫向一步算 3，斜向一步算 4，外框轉角會是圓的）
  for (int y = 0; y < H; y++) {
    for (int x = 0; x < W; x++) {
      int i = y * W + x, d = dist[i];
      if (d == 0) continue;
      if (x > 0) d = min(d, dist[i - 1] + 3);
      if (y > 0) {
        d = min(d, dist[i - W] + 3);
        if (x > 0) d = min(d, dist[i - W - 1] + 4);
        if (x < W - 1) d = min(d, dist[i - W + 1] + 4);
      }
      dist[i] = d;
    }
  }
  for (int y = H - 1; y >= 0; y--) {
    for (int x = W - 1; x >= 0; x--) {
      int i = y * W + x, d = dist[i];
      if (d == 0) continue;
      if (x < W - 1) d = min(d, dist[i + 1] + 3);
      if (y < H - 1) {
        d = min(d, dist[i + W] + 3);
        if (x < W - 1) d = min(d, dist[i + W + 1] + 4);
        if (x > 0) d = min(d, dist[i + W - 1] + 4);
      }
      dist[i] = d;
    }
  }

  int cr = (col >> 16) & 0xFF, cg = (col >> 8) & 0xFF, cb = col & 0xFF;
  int[] out = new int[W * H];
  for (int y = 0; y < H; y++) {
    for (int x = 0; x < W; x++) {
      int i = y * W + x;
      // 外框在這個像素的濃度（0~1）；最外緣漸淡，避免鋸齒
      float cov = constrain((thick * 3 - dist[i]) / 3.0 + 0.5, 0, 1);
      int sx = x - pad, sy = y - pad;
      int s = (sx >= 0 && sx < w && sy >= 0 && sy < h) ? src[sy * w + sx] : 0;
      float sa = (s >>> 24) / 255.0;
      float oa = sa + cov * (1 - sa);                 // 原圖疊在外框上面
      if (oa <= 0) { out[i] = 0; continue; }
      float k = cov * (1 - sa);
      int r = round((((s >> 16) & 0xFF) * sa + cr * k) / oa);
      int g = round((((s >> 8) & 0xFF) * sa + cg * k) / oa);
      int b = round(((s & 0xFF) * sa + cb * k) / oa);
      out[i] = (round(oa * 255) << 24) | (r << 16) | (g << 8) | b;
    }
  }
  return out;
}

// 遊戲中即時調整背景壓暗：戰鬥中調戰鬥背景、劇情中調劇情背景。
// direction：+1 = 更暗（按 ]），-1 = 更亮（按 [）。回傳 true 代表這個按鍵有被用掉。
// 這裡改的數字只在這次執行有效；要永久套用，把狀態列顯示的數字填回上面的 BG_DIM_BATTLE / BG_DIM_VN。
boolean adjustBackgroundDim(int direction) {
  if (gameState == 1) {
    BG_DIM_BATTLE = constrain(BG_DIM_BATTLE + direction * BG_DIM_STEP, 0, 255);
    statusLog = "戰鬥背景壓暗：" + BG_DIM_BATTLE + "（[ 變亮、] 變暗；填入 BG_DIM_BATTLE 可永久套用）";
    return true;
  }
  if (gameState == 0) {
    BG_DIM_MAP = constrain(BG_DIM_MAP + direction * BG_DIM_STEP, 0, 255);
    statusLog = "地圖背景壓暗：" + BG_DIM_MAP + "（[ 變亮、] 變暗；填入 BG_DIM_MAP 可永久套用）";
    return true;
  }
  if (gameState == 5) {
    BG_DIM_VN = constrain(BG_DIM_VN + direction * BG_DIM_STEP, 0, 255);
    statusLog = "劇情背景壓暗：" + BG_DIM_VN + "（[ 變亮、] 變暗；填入 BG_DIM_VN 可永久套用）";
    return true;
  }
  return false;
}

// 繪製場景背景（範圍：狀態列以下的整個畫面）
// 有圖：等比例填滿並置中裁切，並依 dimAlpha 變暗；沒圖：塗 fallback 純色（維持原本樣子）
void drawSceneBackground(PImage img, color fallback, int dimAlpha) {
  float x = 0, y = 80, w = GAME_W, h = GAME_H - 80;
  if (img == null) {
    pushStyle();
    noStroke();
    fill(fallback);
    rect(x, y, w, h);
    popStyle();
  } else {
    drawImageCover(img, x, y, w, h, dimAlpha);
  }
}

// 等比例放大到蓋滿 (x, y, w, h)，超出的部分從中間裁掉，圖不會被拉伸
// 效能：整個畫面有 uiScale 縮放，若每幀直接畫大圖，等於每幀都在縮放一張 1920×1000 的圖，非常慢。
// 所以第一次畫時先依「螢幕上的實際像素大小」縮放好、並把變暗效果直接做進圖裡存起來，
// 之後每幀 1:1 直接貼上；視窗大小改變時才重算。
HashMap<PImage, PImage> bgScaledCache = new HashMap<PImage, PImage>();
HashMap<PImage, Integer> bgScaledDim = new HashMap<PImage, Integer>();   // 每張快取圖是用多少壓暗做的
final int BG_CACHE_MAX = 6;

void drawImageCover(PImage img, float x, float y, float w, float h, int dimAlpha) {
  int pw = max(1, round(w * uiScale));
  int ph = max(1, round(h * uiScale));
  PImage cached = bgScaledCache.get(img);
  Integer cachedDim = bgScaledDim.get(img);
  // 視窗大小改變，或壓暗程度改變時才重新製作
  if (cached == null || cached.width != pw || cached.height != ph || cachedDim == null || cachedDim.intValue() != dimAlpha) {
    // 快取最多留 BG_CACHE_MAX 張，超過就全部清掉重來（重做一張只要幾十毫秒），避免劇情換很多背景後記憶體不足
    if (cached == null && bgScaledCache.size() >= BG_CACHE_MAX) {
      bgScaledCache.clear();
      bgScaledDim.clear();
    }
    cached = makeCoverImage(img, pw, ph, dimAlpha);
    bgScaledCache.put(img, cached);
    bgScaledDim.put(img, dimAlpha);
  }
  pushMatrix();
  scale(1.0 / uiScale);   // 抵銷整體縮放，讓預先縮好的圖以原尺寸貼上
  pushStyle();
  imageMode(CORNER);
  noTint();
  image(cached, round(x * uiScale), round(y * uiScale));
  popStyle();
  popMatrix();
}

// 裁切 + 縮放成剛好 pw×ph 的背景圖，並套用變暗（只在第一次或視窗大小改變時執行）
PImage makeCoverImage(PImage img, int pw, int ph, int dimAlpha) {
  float s = max((float)pw / img.width, (float)ph / img.height);
  int srcW = min(img.width, round(pw / s));
  int srcH = min(img.height, round(ph / s));
  int sx = (img.width - srcW) / 2;
  int sy = (img.height - srcH) / 2;
  PImage out = img.get(sx, sy, srcW, srcH);
  out.resize(pw, ph);
  float keep = 1.0 - constrain(dimAlpha, 0, 255) / 255.0;   // 等同蓋一層 dimAlpha 的半透明黑
  out.loadPixels();
  for (int i = 0; i < out.pixels.length; i++) {
    int c = out.pixels[i];
    int r = round(((c >> 16) & 0xFF) * keep);
    int g = round(((c >> 8) & 0xFF) * keep);
    int b = round((c & 0xFF) * keep);
    out.pixels[i] = 0xFF000000 | (r << 16) | (g << 8) | b;
  }
  out.updatePixels();
  out.format = RGB;       // 背景不需要透明度，用 RGB 格式貼圖更快
  return out;
}

// 以 (cx, cy) 為中心畫一張縮放成 w×h 的小圖（地圖圖示、玩家標記用）
// 效能：跟背景一樣，第一次先縮放成螢幕上的實際像素大小存起來，之後每幀直接貼上，不再每幀縮放。
HashMap<PImage, PImage> spriteScaledCache = new HashMap<PImage, PImage>();

void drawImageCachedCenter(PImage img, float cx, float cy, float w, float h) {
  int pw = max(1, round(w * uiScale));
  int ph = max(1, round(h * uiScale));
  PImage cached = spriteScaledCache.get(img);
  if (cached == null || cached.width != pw || cached.height != ph) {
    cached = img.copy();
    cached.resize(pw, ph);
    spriteScaledCache.put(img, cached);
  }
  pushMatrix();
  translate(cx, cy);
  scale(1.0 / uiScale);   // 抵銷整體縮放，以預先縮好的尺寸貼上
  pushStyle();
  imageMode(CORNER);
  image(cached, -pw / 2, -ph / 2);
  popStyle();
  popMatrix();
}

// 取得商店商品圖：data/<imageKey>.png；沒有專屬圖時退回 shop_item_default.png，再沒有就回傳 null（畫佔位方塊）
// 每張圖只在第一次用到時載入一次，之後從快取拿
HashMap<String, PImage> shopItemImageCache = new HashMap<String, PImage>();

PImage getShopItemImage(String imageKey) {
  if (imageKey == null || imageKey.isEmpty()) return get("shop_item_default");
  if (!shopItemImageCache.containsKey(imageKey)) {
    shopItemImageCache.put(imageKey, loadImageSafe(imageKey + ".png"));
  }
  PImage img = shopItemImageCache.get(imageKey);
  return img != null ? img : get("shop_item_default");
}

// 根據敵人類型取得對應立繪圖片
PImage getEnemyImage(String enemyName) {
  // BOSS 節點依「樓層」挑圖，不依名字比對，文本組改 BOSS 名稱也不會失效
  if (currentNode != null && currentNode.type.equals("BOSS")) return getBossImage(currentFloor);
  if (enemyName.contains("油膩") || enemyName.contains("衛生紙")) return get("enemy_tissue");
  if (enemyName.contains("菸蒂")) return get("enemy_cigarette");
  if (enemyName.contains("寶特瓶")) return get("enemy_bottle");
  if (enemyName.contains("鋁罐")) return get("enemy_can");
  if (enemyName.contains("精英")) return get("enemy_elite");
  if (enemyName.contains("宿舍神人") || enemyName.contains("BOSS")) return get("enemy_boss");
  return null;
}

// 根據節點類型取得對應圖示圖片
PImage getIconByType(String type) {
  if (type.equals("BATTLE")) return get("icon_battle");
  if (type.equals("ELITE")) return get("icon_elite");
  if (type.equals("BOSS")) return get("icon_boss");
  if (type.equals("EVENT")) return get("icon_event");
  if (type.equals("STORY")) return get("icon_story");
  if (type.equals("SHOP")) return get("icon_shop");
  return null;
}
// 視覺小說專用圖片載入（若專屬 VN 圖檔尚未放入，自動退回既有角色立繪或佔位符）
HashMap<String, PImage> vnImageCache = new HashMap<String, PImage>();

PImage getVNImageSafe(String rawKey) {
  if (rawKey == null || rawKey.trim().isEmpty()) return null;
  String filename = rawKey.trim();
  if (!filename.endsWith(".png")) filename += ".png";

  if (vnImageCache.containsKey(filename)) {
    return vnImageCache.get(filename);
  }

  PImage img = loadImageSafe(filename);
  // 若專屬 VN 檔不存在，嘗試退回既有通用立繪
  if (img == null) {
    if (filename.contains("player")) img = get("char_player");
    else if (filename.contains("auntie") || filename.contains("merchant")) img = get("npc_merchant");
    else if (filename.contains("boss")) img = get("enemy_boss");
  }
  vnImageCache.put(filename, img);
  return img;
}
// 等比例繪製立繪（水平置中於 centerX、底部對齊 bottomY，絕不變形）
void drawImageFitBottom(PImage img, float centerX, float bottomY, float maxW, float maxH) {
  if (img == null || img.width <= 0 || img.height <= 0) return;
  float scale = min(maxW / (float)img.width, maxH / (float)img.height);
  float drawW = img.width * scale;
  float drawH = img.height * scale;

  imageMode(CORNER);
  image(img, centerX - drawW / 2.0, bottomY - drawH, drawW, drawH);
}
