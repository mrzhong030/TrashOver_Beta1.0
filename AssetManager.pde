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

// 背景上方覆蓋的半透明黑色，讓 UI 與文字更清楚：0 = 不覆蓋，255 = 全黑
final int BG_DIM_BATTLE = 90;
final int BG_DIM_MAP    = 0;
final int BG_DIM_SHOP   = 90;

// 主角攻擊動畫：data/char_player_attack1.png ~ char_player_attack7.png
final int PLAYER_ATTACK_FRAMES = 7;
PImage[] imgPlayerAttack = new PImage[PLAYER_ATTACK_FRAMES];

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

void drawImageCover(PImage img, float x, float y, float w, float h, int dimAlpha) {
  int pw = max(1, round(w * uiScale));
  int ph = max(1, round(h * uiScale));
  PImage cached = bgScaledCache.get(img);
  if (cached == null || cached.width != pw || cached.height != ph) {
    cached = makeCoverImage(img, pw, ph, dimAlpha);
    bgScaledCache.put(img, cached);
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
