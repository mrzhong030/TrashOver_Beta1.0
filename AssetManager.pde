// ============================================
// AssetManager.pde - 美術資源熱插拔管理系統
// 負責統一載入 data/ 資料夾內的所有圖片
// 缺失圖片時靜默退回幾何佔位符，絕對不報錯崩潰
// ============================================

PImage imgPlayerMarker;
PImage imgIconBattle, imgIconElite, imgIconBoss, imgIconEvent, imgIconStory, imgIconShop;
PImage imgCharPlayer;
PImage imgEnemyTissue, imgEnemyCigarette, imgEnemyBottle, imgEnemyCan, imgEnemyElite, imgEnemyBoss;

PImage imgItemDevSword;

PImage[] imgBossFloor = new PImage[5];

PImage imgBgBattle, imgBgMap, imgBgShop;

int BG_DIM_BATTLE = 90;
int BG_DIM_VN     = 60;
int BG_DIM_MAP    = 70;
final int BG_DIM_SHOP   = 90;
final int BG_DIM_STEP   = 10;

String[][] FLOOR_BG_FILES = {
  { "k_port.png",   "k_battle1.png", "k_battle1.png", "k_battle1.png" },
  { "k_port.png",   "k_battle1.png", "k_battle2.png", "k_lan_battle.png" },
  { "u_street.png", "u_battle1.png", "u_battle2.png", "u_bathroom_battle.png" },
  { "l_town.png",   "l_battle1.png", "l_battle2.png", "l_debris_battle.png" },
  { "", "", "", "" },
  { "", "", "", "" }
};
final int BG_COL_MAP = 0, BG_COL_BATTLE = 1, BG_COL_ELITE = 2, BG_COL_BOSS = 3;

final boolean SPRITE_OUTLINE = true;
final int OUTLINE_PX = 6;
final color OUTLINE_PLAYER = #FFFFFF;
final color OUTLINE_ENEMY  = #E62828;

final int PLAYER_ATTACK_FRAMES = 7;
PImage[] imgPlayerAttack = new PImage[PLAYER_ATTACK_FRAMES];

final int PLAYER_DEFEND_FRAMES = 7;
PImage[] imgPlayerDefend = new PImage[PLAYER_DEFEND_FRAMES];

boolean assetsLoaded = false;

PImage imgNpcMerchant;
PImage imgShopItemDefault;

void loadAll() {
  imgPlayerMarker = loadImageSafe("player_marker.png");
  imgNpcMerchant = loadImageSafe("npc_merchant.png");
  imgShopItemDefault = loadImageSafe("shop_item_default.png");

  imgIconBattle   = loadImageSafe("icon_battle.png");
  imgIconElite    = loadImageSafe("icon_elite.png");
  imgIconBoss     = loadImageSafe("icon_boss.png");
  imgIconEvent    = loadImageSafe("icon_event.png");
  imgIconStory    = loadImageSafe("icon_story.png");
  imgIconShop     = loadImageSafe("icon_shop.png");

  imgCharPlayer   = loadImageSafe("char_player.png");
  imgEnemyTissue  = loadImageSafe("enemy_tissue.png");
  imgEnemyCigarette = loadImageSafe("enemy_cigarette.png");
  imgEnemyBottle  = loadImageSafe("enemy_bottle.png");
  imgEnemyCan     = loadImageSafe("enemy_can.png");
  imgEnemyElite   = loadImageSafe("enemy_elite.png");
  imgEnemyBoss    = loadImageSafe("enemy_boss.png");

  for (int i = 0; i < imgBossFloor.length; i++) {
    imgBossFloor[i] = loadImageSafe("boss_floor" + (i + 1) + ".png");
  }

  for (int i = 0; i < PLAYER_ATTACK_FRAMES; i++) {
    imgPlayerAttack[i] = loadImageSafe("char_player_attack" + (i + 1) + ".png");
  }

  for (int i = 0; i < PLAYER_DEFEND_FRAMES; i++) {
    imgPlayerDefend[i] = loadImageSafe("char_player_def" + (i + 1) + ".png");
  }

  imgBgBattle = loadImageSafe("bg_battle_dorm.png");
  imgBgMap    = loadImageSafe("bg_map.png");
  imgBgShop   = loadImageSafe("bg_shop.png");

  assetsLoaded = true;
  println("AssetManager: 載入完成（缺失圖片將使用幾何佔位符）");
}

PImage loadImageSafe(String filename) {
  String path = "data/" + filename;
  PImage img = loadImage(path);
  if (img == null || img.width == 0) {
    println("AssetManager: 找不到圖片 " + path + "，將使用幾何佔位符");
    return null;
  }
  return img;
}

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

void drawPlaceholder(String type, float x, float y, float w, float h) {
  pushMatrix();
  translate(x, y);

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

  fill(255);
  textAlign(CENTER, CENTER);
  textSize(10);
  text(type, w/2, h/2);

  popMatrix();
}

void drawPlayerMarker(float x, float y) {
  float bob = sin(frameCount * 0.1) * 7;

  PImage img = get("player_marker");
  if (img != null) {
    float markerSize = 68;
    drawImageCachedCenter(img, x, y - 72 + bob, markerSize, markerSize);
    return;
  }

  pushMatrix();
  translate(x, y - 76 + bob);
  scale(1.85);

  fill(255);
  stroke(35, 130, 75);
  strokeWeight(2.2);
  ellipse(0, -14, 15, 15);

  line(0, -6, 0, 8);
  line(0, -2, -7, 3);
  line(0, -2, 7, 3);
  line(0, 8, -6, 17);
  line(0, 8, 6, 17);

  noStroke();
  fill(35, 150, 85);
  triangle(-4, 21, 4, 21, 0, 26);

  textAlign(CENTER, BOTTOM);
  textSize(10);
  text("PLAYER", 0, -24);

  popMatrix();
}

PImage getBossImage(int floor) {
  if (floor >= 1 && floor <= imgBossFloor.length && imgBossFloor[floor - 1] != null) {
    return imgBossFloor[floor - 1];
  }
  return get("enemy_boss");
}

PImage getPlayerAttackFrame() {
  if (animActor != 1 || animTimer <= 0) return null;
  float progress = 1.0 - (float)animTimer / ANIM_DURATION;
  int idx = constrain(int(progress * PLAYER_ATTACK_FRAMES), 0, PLAYER_ATTACK_FRAMES - 1);
  return imgPlayerAttack[idx];
}

PImage getPlayerDefendFrame() {
  if (playerDefendTimer <= 0) return null;
  float progress = 1.0 - (float)playerDefendTimer / DEFEND_ANIM_DURATION;
  int idx = constrain(int(progress * PLAYER_DEFEND_FRAMES), 0, PLAYER_DEFEND_FRAMES - 1);
  return imgPlayerDefend[idx];
}

HashMap<String, PImage> floorBgCache = new HashMap<String, PImage>();
int floorBgCacheFloor = -999;

PImage getFloorBg(int floor, int col) {
  if (floor < 0 || floor >= FLOOR_BG_FILES.length) return null;
  if (col < 0 || col >= FLOOR_BG_FILES[floor].length) return null;
  String f = FLOOR_BG_FILES[floor][col];
  if (f == null || f.trim().isEmpty()) return null;
  f = f.trim();

  if (floor != floorBgCacheFloor) {
    for (PImage old : floorBgCache.values()) {
      if (old != null) { bgScaledCache.remove(old); bgScaledDim.remove(old); }
    }
    floorBgCache.clear();
    floorBgCacheFloor = floor;
  }
  if (!floorBgCache.containsKey(f)) floorBgCache.put(f, loadImageSafe(f));
  return floorBgCache.get(f);
}

PImage getBattleBackground() {
  int col = BG_COL_BATTLE;
  if (currentNode != null && currentNode.type.equals("BOSS")) col = BG_COL_BOSS;
  else if (currentNode != null && currentNode.type.equals("ELITE")) col = BG_COL_ELITE;
  PImage img = getFloorBg(currentFloor, col);
  return img != null ? img : imgBgBattle;
}

PImage getMapBackground() {
  PImage img = getFloorBg(currentFloor, BG_COL_MAP);
  return img != null ? img : imgBgMap;
}

final int OUTLINE_PAD = OUTLINE_PX + 2;
HashMap<PImage, PImage> outlineCachePlayer = new HashMap<PImage, PImage>();
HashMap<PImage, PImage> outlineCacheEnemy  = new HashMap<PImage, PImage>();

void drawSpriteOutlined(PImage img, float x, float y, float w, float h, color col, HashMap<PImage, PImage> cache) {
  if (!SPRITE_OUTLINE) { image(img, x, y, w, h); return; }
  PImage outlined = cache.get(img);
  if (outlined == null) {
    outlined = makeOutlinedImage(img, col);
    cache.put(img, outlined);
  }
  if (outlined == img) { image(img, x, y, w, h); return; }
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

HashMap<PImage, PImage> flashCachePlayer = new HashMap<PImage, PImage>();
HashMap<PImage, PImage> flashCacheEnemy  = new HashMap<PImage, PImage>();

void drawSpriteFlash(PImage img, float x, float y, float w, float h, color col, int alpha, HashMap<PImage, PImage> cache) {
  PImage flash = cache.get(img);
  if (flash == null) {
    flash = makeSilhouetteImage(img, col, alpha);
    cache.put(img, flash);
  }
  image(flash, x, y, w, h);
}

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
      float cov = constrain((thick * 3 - dist[i]) / 3.0 + 0.5, 0, 1);
      int sx = x - pad, sy = y - pad;
      int s = (sx >= 0 && sx < w && sy >= 0 && sy < h) ? src[sy * w + sx] : 0;
      float sa = (s >>> 24) / 255.0;
      float oa = sa + cov * (1 - sa);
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

HashMap<PImage, PImage> bgScaledCache = new HashMap<PImage, PImage>();
HashMap<PImage, Integer> bgScaledDim = new HashMap<PImage, Integer>();
final int BG_CACHE_MAX = 6;

void drawImageCover(PImage img, float x, float y, float w, float h, int dimAlpha) {
  int pw = max(1, round(w * uiScale));
  int ph = max(1, round(h * uiScale));
  PImage cached = bgScaledCache.get(img);
  Integer cachedDim = bgScaledDim.get(img);
  if (cached == null || cached.width != pw || cached.height != ph || cachedDim == null || cachedDim.intValue() != dimAlpha) {
    if (cached == null && bgScaledCache.size() >= BG_CACHE_MAX) {
      bgScaledCache.clear();
      bgScaledDim.clear();
    }
    cached = makeCoverImage(img, pw, ph, dimAlpha);
    bgScaledCache.put(img, cached);
    bgScaledDim.put(img, dimAlpha);
  }
  pushMatrix();
  scale(1.0 / uiScale);
  pushStyle();
  imageMode(CORNER);
  noTint();
  image(cached, round(x * uiScale), round(y * uiScale));
  popStyle();
  popMatrix();
}

PImage makeCoverImage(PImage img, int pw, int ph, int dimAlpha) {
  float s = max((float)pw / img.width, (float)ph / img.height);
  int srcW = min(img.width, round(pw / s));
  int srcH = min(img.height, round(ph / s));
  int sx = (img.width - srcW) / 2;
  int sy = (img.height - srcH) / 2;
  PImage out = img.get(sx, sy, srcW, srcH);
  out.resize(pw, ph);
  float keep = 1.0 - constrain(dimAlpha, 0, 255) / 255.0;
  out.loadPixels();
  for (int i = 0; i < out.pixels.length; i++) {
    int c = out.pixels[i];
    int r = round(((c >> 16) & 0xFF) * keep);
    int g = round(((c >> 8) & 0xFF) * keep);
    int b = round((c & 0xFF) * keep);
    out.pixels[i] = 0xFF000000 | (r << 16) | (g << 8) | b;
  }
  out.updatePixels();
  out.format = RGB;
  return out;
}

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
  scale(1.0 / uiScale);
  pushStyle();
  imageMode(CORNER);
  image(cached, -pw / 2, -ph / 2);
  popStyle();
  popMatrix();
}

HashMap<String, PImage> shopItemImageCache = new HashMap<String, PImage>();

PImage getShopItemImage(String imageKey) {
  if (imageKey == null || imageKey.isEmpty()) return get("shop_item_default");
  if (!shopItemImageCache.containsKey(imageKey)) {
    shopItemImageCache.put(imageKey, loadImageSafe(imageKey + ".png"));
  }
  PImage img = shopItemImageCache.get(imageKey);
  return img != null ? img : get("shop_item_default");
}

PImage getEnemyImage(String enemyName) {
  // 福利社阿姨特殊戰鬥立繪（美術組預留：data/shop_keeper_boss.png）
  if (enemyName.contains("福利社")) {
    PImage bossAunt = loadImageSafe("shop_keeper_boss.png");
    return bossAunt != null ? bossAunt : get("npc_merchant");
  }
  if (currentNode != null && currentNode.type.equals("BOSS")) return getBossImage(currentFloor);
  if (enemyName.contains("油膩") || enemyName.contains("衛生紙")) return get("enemy_tissue");
  if (enemyName.contains("菸蒂")) return get("enemy_cigarette");
  if (enemyName.contains("寶特瓶")) return get("enemy_bottle");
  if (enemyName.contains("鋁罐")) return get("enemy_can");
  if (enemyName.contains("精英")) return get("enemy_elite");
  if (enemyName.contains("宿舍神人") || enemyName.contains("BOSS")) return get("enemy_boss");
  return null;
}

PImage getIconByType(String type) {
  if (type.equals("BATTLE")) return get("icon_battle");
  if (type.equals("ELITE")) return get("icon_elite");
  if (type.equals("BOSS")) return get("icon_boss");
  if (type.equals("EVENT")) return get("icon_event");
  if (type.equals("STORY")) return get("icon_story");
  if (type.equals("SHOP")) return get("icon_shop");
  return null;
}

HashMap<String, PImage> vnImageCache = new HashMap<String, PImage>();

PImage getVNImageSafe(String rawKey) {
  if (rawKey == null || rawKey.trim().isEmpty()) return null;
  String filename = rawKey.trim();
  if (!filename.endsWith(".png")) filename += ".png";

  if (vnImageCache.containsKey(filename)) {
    return vnImageCache.get(filename);
  }

  PImage img = loadImageSafe(filename);
  if (img == null) {
    if (filename.contains("player")) img = get("char_player");
    else if (filename.contains("auntie") || filename.contains("merchant")) img = get("npc_merchant");
    else if (filename.contains("boss")) img = get("enemy_boss");
  }
  vnImageCache.put(filename, img);
  return img;
}

void drawImageFitBottom(PImage img, float centerX, float bottomY, float maxW, float maxH) {
  if (img == null || img.width <= 0 || img.height <= 0) return;
  float scale = min(maxW / (float)img.width, maxH / (float)img.height);
  float drawW = img.width * scale;
  float drawH = img.height * scale;

  imageMode(CORNER);
  image(img, centerX - drawW / 2.0, bottomY - drawH, drawW, drawH);
}
