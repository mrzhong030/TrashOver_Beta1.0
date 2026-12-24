// ============================================
// ShopKeeperBoss.pde - 福利社神秘阿姨（災厄模組級隱藏 BOSS 完全體・超華麗 11 招＋滿配特效版）
// 含：11 種技能（含 2 種終極奧義）、4 種噁心機制（搶錢/禁道具/通膨減傷/滯納金/二階段回血）
// 特效：條碼雷射、空間裂縫、商品/冰櫃/金幣彈幕、鋸齒閃電、旋轉漩渦、擴散衝擊波、發票雨、處決準星
// God Mode 下：當下輸入立即無敵，完整觀看所有特效與奧義，絕不對敵人造成秒殺傷害
// ============================================

int auntieAttackType = -1;
int auntieAnimTimer = 0;
int auntieAnimDuration = 40;
boolean auntieEnraged = false;
boolean auntieEnrageHealed = false; // 二階段「結帳回血」是否已觸發
int auntiePhaseFlash = 0;
int auntieUltBannerTimer = 0;
String auntieCurrentMoveName = "";
int auntieTurnCount = 0;

// 強化壓迫感：螢幕震動與閃光
float auntieScreenShake = 0;
float auntieScreenFlash = 0;
color auntieFlashCol = color(255, 60, 60);

// 噁心人的 Debuff 狀態
int auntieItemLockTurns = 0;     // 禁止使用背包物品的剩餘回合數
int auntieDebtTurns = 0;         // 滯納金（每回合持續扣血）剩餘回合數
boolean auntieChillActive = false; // 凍傷：本回合能量回復減半

// 常駐飄浮壓迫粒子（金幣光點 / 猩紅碎屑）
class AuntieAmbientParticle {
  float x, y, vy, size, alpha, phase;
  boolean isGold;
  AuntieAmbientParticle() { reset(true); }
  void reset(boolean randomY) {
    x = random(0, GAME_W);
    y = randomY ? random(0, GAME_H) : GAME_H + random(10, 80);
    vy = random(1.0, 3.3);
    size = random(2.5, 7.0);
    alpha = random(70, 185);
    phase = random(TWO_PI);
    isGold = random(1) < 0.55;
  }
  void update(boolean enraged) {
    y -= vy * (enraged ? 2.1 : 1.15);
    x += sin(frameCount * 0.04 + phase) * (enraged ? 2.0 : 0.8);
    if (y < -20) reset(false);
  }
  void display(boolean enraged) {
    float a = alpha * (0.65 + 0.35 * sin(frameCount * 0.1 + phase));
    color c = isGold ? color(255, 215, 70) : (enraged ? color(255, 35, 75) : color(255, 100, 80));
    noStroke();
    fill(red(c), green(c), blue(c), a);
    ellipse(x, y, size, size);
  }
}

ArrayList<AuntieAmbientParticle> auntieAmbient = new ArrayList<AuntieAmbientParticle>();

void initAuntieAmbient() {
  if (auntieAmbient.size() > 0) return;
  for (int i = 0; i < 56; i++) {
    auntieAmbient.add(new AuntieAmbientParticle());
  }
}

void triggerAuntieImpact(float shake, float flashAlpha, color flashCol) {
  auntieScreenShake = max(auntieScreenShake, shake);
  auntieScreenFlash = max(auntieScreenFlash, flashAlpha);
  auntieFlashCol = flashCol;
}

// 飛行中的旋轉商品 / 金幣彈幕
class AuntieProjectile {
  float sx, sy, tx, ty, x, y;
  float arcH, progress, speed, rot, rotSpeed;
  String kind; // "CAN", "BOTTLE", "NOODLE", "COIN", "FRIDGE"
  PImage img;
  boolean impacted = false;

  AuntieProjectile(float sx, float sy, float tx, float ty, float arcH, float spd, String kind, PImage img) {
    this.sx = sx; this.sy = sy; this.tx = tx; this.ty = ty;
    this.x = sx; this.y = sy;
    this.arcH = arcH;
    this.progress = 0;
    this.speed = spd;
    this.rot = random(TWO_PI);
    this.rotSpeed = "COIN".equals(kind) ? 0.62 : ("FRIDGE".equals(kind) ? 0.0 : random(-0.48, 0.48));
    this.kind = kind;
    this.img = img;
  }

  void update() {
    if (impacted) return;
    progress += speed;
    float t = constrain(progress, 0, 1);
    x = lerp(sx, tx, t);
    y = lerp(sy, ty, t) - sin(t * PI) * arcH;
    rot += rotSpeed;
    if (progress >= 1.0) {
      impacted = true;
      playerShakeTimer = max(playerShakeTimer, "FRIDGE".equals(kind) ? 30 : 16);
      if ("FRIDGE".equals(kind)) {
        triggerAuntieImpact(24, 175, color(120, 225, 255));
        auntieWaves.add(new AuntieShockwave(tx, ty, 340, color(110, 225, 255), 26));
      } else {
        triggerAuntieImpact(7, 0, color(255));
      }
      color fxCol = "COIN".equals(kind) ? color(255, 220, 60)
                  : "FRIDGE".equals(kind) ? color(100, 220, 255)
                  : color(255, 190, 70);
      spawnHitFX(tx, ty, fxCol, "FRIDGE".equals(kind) ? 2 : 1, false, 0);
      playSFX(SFX_HIT);
    }
  }

  void display() {
    if (impacted) return;
    pushMatrix();
    translate(x, y);
    rotate(rot);
    if (img != null && !"COIN".equals(kind) && !"FRIDGE".equals(kind)) {
      imageMode(CENTER);
      image(img, 0, 0, 68, 68);
      imageMode(CORNER);
    } else {
      pushStyle();
      stroke(255);
      strokeWeight(2.5);
      rectMode(CENTER);
      if ("COIN".equals(kind)) {
        fill(255, 220, 50);
        ellipse(0, 0, 30, 30);
        fill(180, 120, 10);
        noStroke();
        textAlign(CENTER, CENTER);
        textSize(17);
        text("$", 0, 1);
      } else if ("FRIDGE".equals(kind)) {
        fill(80, 190, 255);
        rect(0, 0, 140, 200, 10);
        fill(200, 240, 255);
        rect(0, -42, 116, 74, 6);
        rect(0, 44, 116, 74, 6);
      } else if ("BOTTLE".equals(kind)) {
        fill(80, 240, 150);
        rect(0, 5, 28, 46, 6);
        rect(0, -21, 12, 14, 3);
      } else if ("NOODLE".equals(kind)) {
        fill(255, 100, 65);
        rect(0, 0, 48, 38, 8);
      } else {
        fill(255, 210, 60);
        rect(0, 0, 34, 48, 6);
      }
      popStyle();
    }
    popMatrix();
  }
}

// 災厄風條碼雷射
class AuntieLaser {
  float x1, y1, x2, y2;
  int telegraphTime, activeTime, totalTime, timer;
  color col;
  float maxThick;

  AuntieLaser(float x1, float y1, float x2, float y2, int telegraph, int active, color col, float maxThick) {
    this.x1 = x1; this.y1 = y1; this.x2 = x2; this.y2 = y2;
    this.telegraphTime = telegraph;
    this.activeTime = active;
    this.totalTime = telegraph + active;
    this.timer = totalTime;
    this.col = col;
    this.maxThick = maxThick;
  }

  boolean isDead() { return timer <= 0; }

  void update() {
    timer--;
    int elapsed = totalTime - timer;
    if (elapsed == telegraphTime) {
      playerShakeTimer = max(playerShakeTimer, 24);
      triggerAuntieImpact(20, 150, col);
      spawnHitFX(x2, y2, col, 2, false, 0);
      playSFX(SFX_SKILL);
    }
  }

  void display() {
    int elapsed = totalTime - timer;
    pushStyle();
    strokeCap(ROUND);
    if (elapsed < telegraphTime) {
      float blink = (elapsed / 3) % 2 == 0 ? 235 : 95;
      stroke(255, 70, 70, blink);
      strokeWeight(4.5);
      line(x1, y1, x2, y2);
      noFill();
      stroke(255, 90, 90, blink);
      strokeWeight(3);
      float r = map(elapsed, 0, telegraphTime, 130, 36);
      ellipse(x2, y2, r, r);
    } else {
      float p = (float)(elapsed - telegraphTime) / max(1, activeTime);
      float fade = 1.0 - p * p;
      stroke(red(col), green(col), blue(col), 235 * fade);
      strokeWeight(maxThick * fade);
      line(x1, y1, x2, y2);
      stroke(255, 255, 255, 255 * fade);
      strokeWeight(maxThick * 0.45 * fade);
      line(x1, y1, x2, y2);
    }
    popStyle();
  }
}

// 空間裂縫線
class AuntieRift {
  float x, y, angle, len;
  int delay, life, maxLife;
  boolean popped = false;
  color col;

  AuntieRift(float x, float y, float angle, float len, int delay, color col) {
    this.x = x; this.y = y; this.angle = angle; this.len = len;
    this.delay = delay;
    this.maxLife = 22;
    this.life = maxLife;
    this.col = col;
  }

  boolean isDead() { return delay <= 0 && life <= 0; }

  void update() {
    if (delay > 0) {
      delay--;
      if (delay == 0 && !popped) {
        popped = true;
        spawnHitFX(x, y, col, 2, true, 0);
        playerShakeTimer = max(playerShakeTimer, 18);
        triggerAuntieImpact(14, 105, col);
        playSFX(SFX_HIT);
      }
      return;
    }
    life--;
  }

  void display() {
    pushMatrix();
    translate(x, y);
    rotate(angle);
    pushStyle();
    if (delay > 0) {
      stroke(col, 220);
      strokeWeight(3.5);
      line(-len / 2, 0, len / 2, 0);
    } else {
      float t = (float)life / maxLife;
      noStroke();
      fill(col, 230 * t);
      ellipse(0, 0, len * 1.2, 30 * t);
      fill(255, 255 * t);
      ellipse(0, 0, len * 0.88, 12 * t);
    }
    popStyle();
    popMatrix();
  }
}

// 新增特效 1：鋸齒閃電天罰
class AuntieLightning {
  float x1, y1, x2, y2;
  int delay, life, maxLife;
  color col;
  float[] jx, jy;

  AuntieLightning(float x1, float y1, float x2, float y2, int delay, color col, int maxLife) {
    this.x1 = x1; this.y1 = y1; this.x2 = x2; this.y2 = y2;
    this.delay = delay; this.col = col; this.maxLife = maxLife; this.life = maxLife;
    int segs = 7;
    jx = new float[segs + 1];
    jy = new float[segs + 1];
    for (int i = 0; i <= segs; i++) {
      float t = i / (float)segs;
      jx[i] = lerp(x1, x2, t) + (i == 0 || i == segs ? 0 : random(-38, 38));
      jy[i] = lerp(y1, y2, t) + (i == 0 || i == segs ? 0 : random(-18, 18));
    }
  }

  boolean isDead() { return delay <= 0 && life <= 0; }

  void update() {
    if (delay > 0) { delay--; return; }
    if (life == maxLife) {
      triggerAuntieImpact(15, 110, col);
      playSFX(SFX_HIT);
    }
    life--;
  }

  void display() {
    if (delay > 0 || life <= 0) return;
    float a = 255 * (life / (float)maxLife);
    pushStyle();
    strokeCap(ROUND);
    stroke(red(col), green(col), blue(col), a * 0.65);
    strokeWeight(14 * (life / (float)maxLife));
    for (int i = 0; i < jx.length - 1; i++) line(jx[i], jy[i], jx[i + 1], jy[i + 1]);
    stroke(255, 255, 255, a);
    strokeWeight(5 * (life / (float)maxLife));
    for (int i = 0; i < jx.length - 1; i++) line(jx[i], jy[i], jx[i + 1], jy[i + 1]);
    popStyle();
  }
}

// 新增特效 2：旋轉毒霧/次元漩渦
class AuntieVortex {
  float x, y, maxR;
  int life, maxLife;
  color col;

  AuntieVortex(float x, float y, float maxR, color col, int maxLife) {
    this.x = x; this.y = y; this.maxR = maxR; this.col = col; this.maxLife = maxLife; this.life = maxLife;
  }

  boolean isDead() { return life <= 0; }
  void update() { life--; }

  void display() {
    float p = 1.0 - (life / (float)maxLife);
    float a = 230 * sin(p * PI);
    pushMatrix();
    translate(x, y);
    rotate(frameCount * 0.24);
    pushStyle();
    noFill();
    for (int i = 0; i < 4; i++) {
      float r = maxR * (0.25 + i * 0.22) * (0.7 + 0.3 * sin(p * PI));
      stroke(red(col), green(col), blue(col), a * (1.0 - i * 0.18));
      strokeWeight(5 - i * 0.8);
      arc(0, 0, r, r, i * HALF_PI, i * HALF_PI + PI * 1.25);
    }
    popStyle();
    popMatrix();
  }
}

// 新增特效 3：擴散衝擊波
class AuntieShockwave {
  float x, y, maxD;
  int life, maxLife;
  color col;

  AuntieShockwave(float x, float y, float maxD, color col, int maxLife) {
    this.x = x; this.y = y; this.maxD = maxD; this.col = col; this.maxLife = maxLife; this.life = maxLife;
  }

  boolean isDead() { return life <= 0; }
  void update() { life--; }

  void display() {
    float p = 1.0 - (life / (float)maxLife);
    float d = lerp(30, maxD, 1 - pow(1 - p, 3));
    float a = 240 * (1 - p);
    pushStyle();
    noFill();
    stroke(red(col), green(col), blue(col), a);
    strokeWeight(12 * (1 - p) + 2);
    ellipse(x, y, d, d * 0.72);
    popStyle();
  }
}

// 新增特效 4：飄落發票雨
class AuntieReceipt {
  float x, y, vy, vx, rot, vrot;
  int life, maxLife;

  AuntieReceipt() {
    x = random(120, GAME_W - 120);
    y = random(-180, 60);
    vy = random(7, 15);
    vx = random(-2.2, 2.2);
    rot = random(TWO_PI);
    vrot = random(-0.18, 0.18);
    maxLife = 55;
    life = maxLife;
  }

  boolean isDead() { return life <= 0 || y > GAME_H + 80; }

  void update() {
    x += vx;
    y += vy;
    rot += vrot;
    life--;
  }

  void display() {
    float a = constrain(map(life, 0, 15, 0, 235), 0, 235);
    pushMatrix();
    translate(x, y);
    rotate(rot);
    pushStyle();
    fill(255, 250, 225, a);
    stroke(255, 195, 55, a);
    strokeWeight(2);
    rectMode(CENTER);
    rect(0, 0, 34, 54, 3);
    fill(220, 45, 55, a);
    noStroke();
    textAlign(CENTER, CENTER);
    textSize(14);
    text("NT$", 0, -4);
    popStyle();
    popMatrix();
  }
}

// 新增特效 5：處決鎖定十字準星
class AuntieCrosshair {
  float x, y;
  int life, maxLife;
  color col;

  AuntieCrosshair(float x, float y, color col, int maxLife) {
    this.x = x; this.y = y; this.col = col; this.maxLife = maxLife; this.life = maxLife;
  }

  boolean isDead() { return life <= 0; }
  void update() { life--; }

  void display() {
    float p = 1.0 - (life / (float)maxLife);
    float r = lerp(180, 42, p);
    float a = 240 * (1 - p * 0.5);
    pushStyle();
    noFill();
    stroke(red(col), green(col), blue(col), a);
    strokeWeight(3.5);
    ellipse(x, y, r * 2, r * 2);
    line(x - r * 1.4, y, x - r * 0.4, y);
    line(x + r * 0.4, y, x + r * 1.4, y);
    line(x, y - r * 1.4, x, y - r * 0.4);
    line(x, y + r * 0.4, x, y + r * 1.4);
    popStyle();
  }
}

ArrayList<AuntieProjectile> auntieProjectiles = new ArrayList<AuntieProjectile>();
ArrayList<AuntieLaser> auntieLasers = new ArrayList<AuntieLaser>();
ArrayList<AuntieRift> auntieRifts = new ArrayList<AuntieRift>();
ArrayList<AuntieLightning> auntieLightnings = new ArrayList<AuntieLightning>();
ArrayList<AuntieVortex> auntieVortexes = new ArrayList<AuntieVortex>();
ArrayList<AuntieShockwave> auntieWaves = new ArrayList<AuntieShockwave>();
ArrayList<AuntieReceipt> auntieReceipts = new ArrayList<AuntieReceipt>();
ArrayList<AuntieCrosshair> auntieCrosshairs = new ArrayList<AuntieCrosshair>();

void resetShopKeeperBossFX() {
  resetAuntieCutscene();
  auntieAttackType = -1;
  auntieAnimTimer = 0;
  auntieEnraged = false;
  auntieEnrageHealed = false;
  auntiePhaseFlash = 0;
  auntieUltBannerTimer = 0;
  auntieCurrentMoveName = "";
  auntieTurnCount = 0;
  auntieScreenShake = 0;
  auntieScreenFlash = 0;
  auntieItemLockTurns = 0;
  auntieDebtTurns = 0;
  auntieChillActive = false;
  auntieProjectiles.clear();
  auntieLasers.clear();
  auntieRifts.clear();
  auntieLightnings.clear();
  auntieVortexes.clear();
  auntieWaves.clear();
  auntieReceipts.clear();
  auntieCrosshairs.clear();
  initAuntieAmbient();
}

void startShopKeeperBattle() {
  resetBattle();
  resetShopKeeperBossFX();
  isShopStealBattle = true;
  shopStealWarning = "";

  enemyName = "【災厄級隱藏 BOSS】福利社神秘阿姨";
  enemyMaxHP = endlessHP(450 + currentFloor * 70);
  enemyHP = enemyMaxHP;

  saveBattleSnapshot();
  gameState = 1;
  startAuntieIntro();
  currentDialogue = "* 「敢在福利社伸手？今天就讓你見識什麼叫做真正的『終末清倉』！」\n* 【極高難度隱藏戰】阿姨身上散發著令人窒息的資本壓迫感…";
  statusLog = "觸發災厄級隱藏 BOSS 戰：福利社神秘阿姨（HP " + enemyMaxHP + "）！";
}

// 噁心機制：你錢越多，阿姨的「通膨護盾」減傷越高（最多 35%）
int applyAuntieInflationShield(int rawDmg) {
  if (!isShopStealBattle) return rawDmg;
  float dr = constrain(money * 0.005, 0, 0.35);
  return max(1, int(rawDmg * (1.0 - dr)));
}

void updateAndDrawShopKeeperBossFX() {
  if (!isShopStealBattle) return;
  initAuntieAmbient();

  if (auntieAnimTimer > 0) {
    auntieAnimTimer--;
    if (auntieAnimTimer == 0) auntieAttackType = -1;
  }

  float cardW = 280;
  float cardH = 310;
  float stageY = 120;
  float baseEnemyX = GAME_W - 260 - cardW;
  float eCX = baseEnemyX + cardW / 2.0;
  float eCY = stageY + cardH / 2.0;
  float pulse = sin(frameCount * (auntieEnraged ? 0.24 : 0.13)) * 12;

  color auraCol = auntieEnraged ? color(255, 40, 75) : color(255, 200, 65);
  color auraCol2 = auntieEnraged ? color(195, 70, 255) : color(215, 55, 65);

  pushStyle();

  // 0. 全螢幕震動偏移
  pushMatrix();
  if (auntieScreenShake > 0.2) {
    translate(random(-auntieScreenShake, auntieScreenShake), random(-auntieScreenShake, auntieScreenShake));
    auntieScreenShake *= 0.86;
  } else {
    auntieScreenShake = 0;
  }

  // 1. 全螢幕暗紅資本壓迫暗角 + 呼吸光
  float vigAlpha = (auntieEnraged ? 130 : 75) + sin(frameCount * (auntieEnraged ? 0.14 : 0.08)) * 22;
  noFill();
  stroke(auntieEnraged ? color(60, 4, 14, vigAlpha) : color(32, 12, 8, vigAlpha));
  strokeWeight(130);
  rect(0, 0, GAME_W, GAME_H);

  // 2. 常駐飄浮金幣光點與猩紅碎屑
  for (AuntieAmbientParticle p : auntieAmbient) {
    p.update(auntieEnraged);
    p.display(auntieEnraged);
  }

  // 3. 阿姨背後巨型雙層反向旋轉「資本法陣」+ 掃描線
  pushMatrix();
  translate(eCX, eCY);

  pushMatrix();
  rotate(frameCount * (auntieEnraged ? -0.028 : -0.011));
  noFill();
  stroke(red(auraCol), green(auraCol), blue(auraCol), auntieEnraged ? 145 : 95);
  strokeWeight(4.5);
  ellipse(0, 0, 490 + pulse, 490 + pulse);
  stroke(red(auraCol2), green(auraCol2), blue(auraCol2), 110);
  strokeWeight(2.5);
  for (int i = 0; i < 16; i++) {
    float ang = i * TWO_PI / 16.0;
    line(cos(ang) * 212, sin(ang) * 212, cos(ang) * 248, sin(ang) * 248);
  }
  popMatrix();

  pushMatrix();
  rotate(frameCount * (auntieEnraged ? 0.04 : 0.018));
  noFill();
  stroke(red(auraCol2), green(auraCol2), blue(auraCol2), auntieEnraged ? 185 : 125);
  strokeWeight(3.5);
  for (int k = 0; k < 2; k++) {
    beginShape();
    for (int i = 0; i < 4; i++) {
      float ang = i * HALF_PI + k * PI / 4.0;
      vertex(cos(ang) * 182, sin(ang) * 182);
    }
    endShape(CLOSE);
  }
  popMatrix();

  popMatrix();

  // 4. 二階段猩紅金邊氣場框
  if (auntieEnraged) {
    float p = 0.5 + 0.5 * sin(frameCount * 0.18);
    noFill();
    stroke(255, 40, 65, 155 + p * 100);
    strokeWeight(8);
    rect(baseEnemyX - 14, 106, cardW + 28, 338, 16);
    stroke(255, 215, 80, 115 + p * 110);
    strokeWeight(3.5);
    rect(baseEnemyX - 26, 94, cardW + 52, 362, 22);
  }

  // 5. 監視器封鎖道具提示框（畫在玩家身上）
  if (auntieItemLockTurns > 0) {
    noFill();
    stroke(255, 65, 65, 195 + sin(frameCount * 0.24) * 60);
    strokeWeight(4.5);
    rect(250, 110, 300, 330, 12);
    fill(255, 90, 90);
    noStroke();
    textAlign(CENTER, BOTTOM);
    textSize(19);
    text("【監視器鎖定：禁道具 " + auntieItemLockTurns + " 回合】", 400, 106);
  }

  // 6. 所有特效層繪製
  for (int i = auntieVortexes.size() - 1; i >= 0; i--) {
    AuntieVortex v = auntieVortexes.get(i);
    v.update(); v.display();
    if (v.isDead()) auntieVortexes.remove(i);
  }
  for (int i = auntieWaves.size() - 1; i >= 0; i--) {
    AuntieShockwave w = auntieWaves.get(i);
    w.update(); w.display();
    if (w.isDead()) auntieWaves.remove(i);
  }
  for (int i = auntieLightnings.size() - 1; i >= 0; i--) {
    AuntieLightning l = auntieLightnings.get(i);
    l.update(); l.display();
    if (l.isDead()) auntieLightnings.remove(i);
  }
  for (int i = auntieCrosshairs.size() - 1; i >= 0; i--) {
    AuntieCrosshair c = auntieCrosshairs.get(i);
    c.update(); c.display();
    if (c.isDead()) auntieCrosshairs.remove(i);
  }
  for (int i = auntieLasers.size() - 1; i >= 0; i--) {
    AuntieLaser l = auntieLasers.get(i);
    l.update(); l.display();
    if (l.isDead()) auntieLasers.remove(i);
  }
  for (int i = auntieRifts.size() - 1; i >= 0; i--) {
    AuntieRift r = auntieRifts.get(i);
    r.update(); r.display();
    if (r.isDead()) auntieRifts.remove(i);
  }
  for (int i = auntieProjectiles.size() - 1; i >= 0; i--) {
    AuntieProjectile p = auntieProjectiles.get(i);
    p.update(); p.display();
    if (p.impacted) auntieProjectiles.remove(i);
  }
  for (int i = auntieReceipts.size() - 1; i >= 0; i--) {
    AuntieReceipt rc = auntieReceipts.get(i);
    rc.update(); rc.display();
    if (rc.isDead()) auntieReceipts.remove(i);
  }

  popMatrix();

  // 7. 全螢幕衝擊閃光
  if (auntieScreenFlash > 2) {
    noStroke();
    fill(red(auntieFlashCol), green(auntieFlashCol), blue(auntieFlashCol), auntieScreenFlash);
    rect(0, 0, GAME_W, GAME_H);
    auntieScreenFlash *= 0.84;
  } else {
    auntieScreenFlash = 0;
  }

  // 8. 轉場紅光閃爍
  if (auntiePhaseFlash > 0) {
    noStroke();
    fill(180, 20, 30, map(auntiePhaseFlash, 0, 35, 0, 145));
    rect(0, 80, GAME_W, GAME_H - 80);
    auntiePhaseFlash--;
  }

  // 9. 頂部資本壓迫狀態 HUD
  int drPct = round(constrain(money * 0.005, 0, 0.35) * 100);
  String hudTxt = "✦ 通膨護盾 -" + drPct + "%";
  if (auntieDebtTurns > 0) hudTxt += "  ｜  滯納金 " + auntieDebtTurns + " 回合";
  if (auntieItemLockTurns > 0) hudTxt += "  ｜  禁道具 " + auntieItemLockTurns + " 回合";
  if (auntieChillActive) hudTxt += "  ｜  凍傷減能";

  float hw = 660;
  float hh = 42;
  float hx = (GAME_W - hw) / 2.0;
  float hy = 84;
  fill(24, 8, 12, 235);
  stroke(auntieEnraged ? color(255, 65, 80) : color(255, 205, 75));
  strokeWeight(2.5);
  rect(hx, hy, hw, hh, 8);
  fill(255, 230, 140);
  noStroke();
  textAlign(CENTER, CENTER);
  textSize(19);
  text(hudTxt, GAME_W / 2.0, hy + hh / 2.0 - 1);

  // 10. 招式大字橫幅
  if (auntieUltBannerTimer > 0 && !auntieCurrentMoveName.isEmpty()) {
    float alpha = constrain(map(auntieUltBannerTimer, 0, 15, 0, 245), 0, 245);
    noStroke();
    fill(10, 10, 18, alpha * 0.9);
    rect(0, 134, GAME_W, 58);
    stroke(255, 70, 70, alpha);
    strokeWeight(2.5);
    line(0, 134, GAME_W, 134);
    line(0, 192, GAME_W, 192);
    fill(255, 225, 110, alpha);
    textAlign(CENTER, CENTER);
    textSize(29);
    text(auntieCurrentMoveName, GAME_W / 2.0, 163);
    auntieUltBannerTimer--;
  }

  popStyle();
}

void executeShopKeeperBossTurn() {
  auntieTurnCount++;
  float cardW = 280;
  float stageY = 120;
  float basePlayerX = 260;
  float baseEnemyX = GAME_W - 260 - cardW;
  float pCenterX = basePlayerX + cardW / 2;
  float pCenterY = stageY + 155;
  float eCenterX = baseEnemyX + cardW / 2;
  float eCenterY = stageY + 155;

  // 先結算滯納金
  int debtDmg = 0;
  if (auntieDebtTurns > 0) {
    auntieDebtTurns--;
    debtDmg = 7 + currentFloor * 2;
    if (!godMode) playerHP = max(0, playerHP - debtDmg);
  }
  if (auntieItemLockTurns > 0) auntieItemLockTurns--;

  // 二階段轉場：當場「結帳回血」15% + 釋放衝擊波
  boolean justEnraged = false;
  if (!auntieEnraged && enemyHP <= enemyMaxHP * 0.5) {
    auntieEnraged = true;
    justEnraged = true;
    auntiePhaseFlash = 38;
    triggerAuntieImpact(28, 200, color(255, 50, 75));
    auntieWaves.add(new AuntieShockwave(eCenterX, eCenterY, 760, color(255, 60, 80), 34));
    auntieWaves.add(new AuntieShockwave(eCenterX, eCenterY, 520, color(255, 215, 80), 28));
    if (!auntieEnrageHealed) {
      auntieEnrageHealed = true;
      int healAmt = int(enemyMaxHP * 0.15);
      enemyHP = min(enemyMaxHP, enemyHP + healAmt);
      spawnHealPlusEffects(eCenterX, eCenterY, cardW, 310, color(255, 215, 70));
    }
    playSFX(SFX_SKILL);
  }

  // 抽招（共 11 種：0~6 常规、7 終末清倉、8 發票天罰、9 毒霧漩渦、10 次元斬艦刀、11 二階全館封鎖）
  if (justEnraged) {
    auntieAttackType = 11;
  } else {
    int slot = auntieTurnCount % 11;
    if (auntieEnraged && random(100) < 22) {
      auntieAttackType = (random(100) < 55) ? 11 : 7;
    } else if (slot == 0) auntieAttackType = 0;
    else if (slot == 1) auntieAttackType = 8;
    else if (slot == 2) auntieAttackType = 1;
    else if (slot == 3) auntieAttackType = 2;
    else if (slot == 4) auntieAttackType = 9;
    else if (slot == 5) auntieAttackType = 3;
    else if (slot == 6) auntieAttackType = 4;
    else if (slot == 7) auntieAttackType = 5;
    else if (slot == 8) auntieAttackType = 6;
    else if (slot == 9) auntieAttackType = 10;
    else auntieAttackType = 7;
  }

  float enrageMult = auntieEnraged ? 1.35 : 1.0;
  int totalDmg = 0;
  String moveText = "";

  if (auntieAttackType == 0) {
    auntieCurrentMoveName = "◆ 光束掃描・條碼雷射 ◆";
    auntieUltBannerTimer = 58;
    auntieAnimTimer = 48;
    auntieLasers.add(new AuntieLaser(eCenterX - 30, eCenterY - 25, pCenterX, pCenterY, 18, 24, color(255, 65, 85), 60));
    auntieWaves.add(new AuntieShockwave(pCenterX, pCenterY, 280, color(255, 70, 90), 22));
    totalDmg = int((28 + currentFloor * 5) * enrageMult * random(0.95, 1.18));
    moveText = "* 福利社阿姨舉起條碼掃描槍，白熱雷射貫穿全場！\n* 造成了 " + (godMode ? 0 : totalDmg) + " 點貫穿傷害！";
  } else if (auntieAttackType == 1) {
    auntieCurrentMoveName = "◆ 貨架崩解・EX 弧光連斬 ◆";
    auntieUltBannerTimer = 54;
    auntieAnimTimer = 38;
    triggerAttackAnim(2);
    playerShakeTimer = 28;
    triggerAuntieImpact(18, 110, color(255, 80, 70));
    for (int i = 0; i < 7; i++) {
      spawnHitFX(pCenterX + random(-75, 75), pCenterY + random(-65, 65), (i % 2 == 0) ? color(255, 70, 70) : color(255, 210, 80), 2, true, i * 3);
    }
    totalDmg = int((28 + currentFloor * 5) * enrageMult * random(0.95, 1.18));
    moveText = "* 阿姨的竹掃把化作殘影，連續拉出 7 道猩紅與金色的弧光斬擊！\n* 造成了 " + (godMode ? 0 : totalDmg) + " 點撕裂傷害！";
  } else if (auntieAttackType == 2) {
    auntieCurrentMoveName = "◆ 商品風暴・螺旋彈幕 ◆";
    auntieUltBannerTimer = 58;
    auntieAnimTimer = 54;
    String[] kinds = {"BOTTLE", "NOODLE", "CAN"};
    String[] keys  = {"item_insecticide", "item_wet_wipe", "item_coffee"};
    for (int i = 0; i < 12; i++) {
      auntieProjectiles.add(new AuntieProjectile(
        eCenterX - 20, eCenterY + random(-70, 70),
        pCenterX + random(-55, 55), pCenterY + random(-55, 55),
        80 + (i % 4) * 58, 0.03 + i * 0.004, kinds[i % 3], getShopItemImage(keys[i % 3])
      ));
    }
    totalDmg = int((26 + currentFloor * 4) * enrageMult * random(0.95, 1.2));
    moveText = "* 12 件旋轉商品如災厄彈幕般朝你砸來！\n* 造成了 " + (godMode ? 0 : totalDmg) + " 點亂擊傷害！";
  } else if (auntieAttackType == 3) {
    auntieCurrentMoveName = "◆ 碎瓶穿刺・時空裂縫 ◆";
    auntieUltBannerTimer = 56;
    auntieAnimTimer = 46;
    for (int i = 0; i < 5; i++) {
      auntieRifts.add(new AuntieRift(pCenterX + random(-75, 75), pCenterY + random(-65, 65), random(TWO_PI), 280, 8 + i * 6, color(110, 255, 165)));
    }
    totalDmg = int((32 + currentFloor * 5) * enrageMult * random(0.95, 1.15));
    int enLoss = min(playerEnergy, 22);
    if (!godMode) playerEnergy = max(0, playerEnergy - enLoss);
    moveText = "* 空間被碎玻璃瓶撕開 5 道裂縫並同時爆裂！\n* 造成了 " + (godMode ? 0 : totalDmg) + " 點傷害" + (godMode ? "（God Mode 免疫）！" : ("，並震散 " + enLoss + " 點能量！"));
  } else if (auntieAttackType == 4) {
    auntieCurrentMoveName = "◆ 星神隕落・冷凍櫃壓頂 ◆";
    auntieUltBannerTimer = 60;
    auntieAnimTimer = 46;
    auntieCrosshairs.add(new AuntieCrosshair(pCenterX, pCenterY, color(95, 225, 255), 32));
    auntieProjectiles.add(new AuntieProjectile(pCenterX, -150, pCenterX, pCenterY, 0, 0.055, "FRIDGE", null));
    auntieChillActive = true;
    totalDmg = int((34 + currentFloor * 5) * enrageMult);
    moveText = "* 巨大的福利社藍色冰櫃從天而降直接砸在你頭上！\n* 造成 " + (godMode ? 0 : totalDmg) + " 點重創，並附加【凍傷（能量回復減半）】！";
  } else if (auntieAttackType == 5) {
    auntieCurrentMoveName = "◆ 收銀機審判・零錢風暴 ◆";
    auntieUltBannerTimer = 58;
    auntieAnimTimer = 52;
    triggerAuntieImpact(16, 105, color(255, 220, 70));
    auntieWaves.add(new AuntieShockwave(eCenterX, eCenterY, 540, color(255, 215, 65), 26));
    for (int i = 0; i < 16; i++) {
      auntieProjectiles.add(new AuntieProjectile(
        eCenterX, eCenterY + random(-50, 50),
        pCenterX + random(-45, 45), pCenterY + random(-45, 45),
        45 + (i % 5) * 38, 0.036 + i * 0.003, "COIN", null
      ));
    }
    int stolen = min(money, randInt(18, 35));
    if (!godMode) money = max(0, money - stolen);
    auntieDebtTurns = 3;
    totalDmg = int((24 + currentFloor * 4) * enrageMult);
    moveText = "* 收銀機暴走射出 16 枚閃耀金幣！阿姨直接搶走你 $" + (godMode ? 0 : stolen) + " 回收金！\n* 並附加 3 回合【滯納金（每回合持續扣血）】！";
  } else if (auntieAttackType == 6) {
    auntieCurrentMoveName = "◆ 監視器鎖定・強制結帳 ◆";
    auntieUltBannerTimer = 60;
    auntieAnimTimer = 42;
    auntieItemLockTurns = 2;
    triggerAuntieImpact(14, 130, color(255, 50, 50));
    auntieCrosshairs.add(new AuntieCrosshair(pCenterX, pCenterY, color(255, 55, 55), 38));
    spawnHitFX(pCenterX, pCenterY, color(255, 60, 60), 2, false, 6);
    totalDmg = int((22 + currentFloor * 4) * enrageMult);
    moveText = "* 紅色監視器鎖定了你！「別想偷吃道具回血！」\n* 造成 " + (godMode ? 0 : totalDmg) + " 點傷害，並【封鎖背包物品 2 回合】！";
  } else if (auntieAttackType == 8) {
    // 新招：發票對獎・雷霆天罰
    auntieCurrentMoveName = "◆ 發票對獎・雷霆天罰 ◆";
    auntieUltBannerTimer = 62;
    auntieAnimTimer = 56;
    for (int i = 0; i < 22; i++) auntieReceipts.add(new AuntieReceipt());
    for (int i = 0; i < 5; i++) {
      float tx = pCenterX + random(-140, 140);
      auntieLightnings.add(new AuntieLightning(tx + random(-90, 90), 20, tx, pCenterY + 50, i * 6, color(255, 220, 75), 22));
    }
    totalDmg = int((31 + currentFloor * 5) * enrageMult);
    moveText = "* 漫天發票化作審判雷柱轟下！「沒中獎就給我受死！」\n* 造成了 " + (godMode ? 0 : totalDmg) + " 點天罰傷害！";
  } else if (auntieAttackType == 9) {
    // 新招：過期即期品・毒霧漩渦
    auntieCurrentMoveName = "◆ 過期即期品・毒霧漩渦 ◆";
    auntieUltBannerTimer = 60;
    auntieAnimTimer = 50;
    auntieVortexes.add(new AuntieVortex(pCenterX, pCenterY, 340, color(115, 255, 130), 48));
    auntieVortexes.add(new AuntieVortex(eCenterX, eCenterY, 260, color(210, 85, 255), 44));
    auntieDebtTurns = max(auntieDebtTurns, 2);
    int enLoss = min(playerEnergy, 18);
    if (!godMode) playerEnergy = max(0, playerEnergy - enLoss);
    totalDmg = int((27 + currentFloor * 4) * enrageMult);
    moveText = "* 過期便當與腐蝕漩渦吞沒了你的行動！\n* 造成 " + (godMode ? 0 : totalDmg) + " 點傷害，抽乾 " + (godMode ? 0 : enLoss) + " 能量並附加【滯納金】！";
  } else if (auntieAttackType == 10) {
    // 新招：盤點結算・次元斬艦刀
    auntieCurrentMoveName = "◆ 盤點結算・次元斬艦刀 ◆";
    auntieUltBannerTimer = 64;
    auntieAnimTimer = 52;
    auntieCrosshairs.add(new AuntieCrosshair(pCenterX, pCenterY, color(255, 210, 70), 26));
    auntieRifts.add(new AuntieRift(pCenterX, pCenterY, -0.45, 640, 14, color(255, 225, 95)));
    auntieRifts.add(new AuntieRift(pCenterX, pCenterY, 0.45, 640, 20, color(255, 65, 90)));
    auntieWaves.add(new AuntieShockwave(pCenterX, pCenterY, 460, color(255, 210, 80), 28));
    totalDmg = int((36 + currentFloor * 5) * enrageMult);
    moveText = "* 十字處決準星鎖定！巨型金色斬艦刀一刀劈開全場！\n* 造成了 " + (godMode ? 0 : totalDmg) + " 點巨額斬擊傷害！";
  } else if (auntieAttackType == 11) {
    // 二階專屬終極奧義：資本神罰・全館封鎖
    auntieCurrentMoveName = "★ 二階奧義：資本神罰・全館封鎖 ★";
    auntieUltBannerTimer = 86;
    auntiePhaseFlash = 42;
    auntieAnimTimer = 68;
    triggerAuntieImpact(32, 235, color(255, 45, 90));
    for (int i = 0; i < 28; i++) auntieReceipts.add(new AuntieReceipt());
    auntieVortexes.add(new AuntieVortex(pCenterX, pCenterY, 420, color(210, 75, 255), 58));
    auntieWaves.add(new AuntieShockwave(eCenterX, eCenterY, 840, color(255, 55, 85), 34));
    auntieLasers.add(new AuntieLaser(eCenterX, eCenterY - 110, pCenterX, pCenterY, 18, 28, color(255, 45, 75), 72));
    auntieLasers.add(new AuntieLaser(eCenterX, eCenterY + 110, pCenterX, pCenterY, 22, 26, color(255, 205, 55), 58));
    for (int i = 0; i < 4; i++) {
      auntieRifts.add(new AuntieRift(pCenterX + random(-90, 90), pCenterY + random(-80, 80), random(TWO_PI), 360, 10 + i * 6, color(205, 85, 255)));
    }
    for (int i = 0; i < 6; i++) {
      auntieLightnings.add(new AuntieLightning(pCenterX + random(-180, 180), 0, pCenterX + random(-80, 80), pCenterY, 12 + i * 5, color(110, 240, 255), 24));
    }
    totalDmg = int((44 + currentFloor * 7) * random(0.98, 1.18));
    moveText = "* 【二階奧義】發票雷柱＋次元漩渦＋雙重交叉雷射＋裂縫矩陣齊發！\n* 「資本神罰・全館封鎖」造成了 " + (godMode ? 0 : totalDmg) + " 點毀滅傷害！";
  } else {
    // 終極奧義：福利社・終末清倉
    auntieCurrentMoveName = "★ 終極奧義：福利社・終末清倉 ★";
    auntieUltBannerTimer = 80;
    auntiePhaseFlash = 38;
    auntieAnimTimer = 64;
    triggerAuntieImpact(28, 210, color(255, 45, 75));
    auntieWaves.add(new AuntieShockwave(pCenterX, pCenterY, 620, color(255, 195, 55), 30));
    auntieLasers.add(new AuntieLaser(eCenterX, eCenterY - 90, pCenterX, pCenterY, 20, 26, color(255, 45, 75), 66));
    auntieLasers.add(new AuntieLaser(eCenterX, eCenterY + 90, pCenterX, pCenterY, 24, 24, color(255, 195, 55), 52));
    String[] kinds = {"BOTTLE", "NOODLE", "CAN"};
    String[] keys  = {"item_insecticide", "item_wet_wipe", "item_coffee"};
    for (int i = 0; i < 9; i++) {
      auntieProjectiles.add(new AuntieProjectile(
        eCenterX - 10, eCenterY + random(-85, 85),
        pCenterX + random(-50, 50), pCenterY + random(-50, 50),
        100 + i * 32, 0.029 + i * 0.005, kinds[i % 3], getShopItemImage(keys[i % 3])
      ));
    }
    for (int i = 0; i < 5; i++) {
      spawnHitFX(pCenterX + random(-65, 65), pCenterY + random(-65, 65), color(255, 80, 100), 2, true, 10 + i * 5);
    }
    totalDmg = int((39 + currentFloor * 6) * random(0.95, 1.18));
    moveText = "* 【終極奧義】雙重交叉雷射＋商品彈幕＋連環斬擊同時落下！\n* 毀滅性的「終末清倉」造成了 " + (godMode ? 0 : totalDmg) + " 點巨額傷害！";
  }

  if (godMode) {
    playerHP = maxHP;
    playerEnergy = maxEnergy;
    spawnDamagePopup(pCenterX, stageY + 60, 0, color(255, 215, 0));
    moveText += "\n* （God Mode 已完整承受所有災厄特效與 Debuff，0 傷害）";
  } else {
    totalDmg = applySkillDefense(totalDmg);
    playerHP = max(0, playerHP - totalDmg);
    spawnDamagePopup(pCenterX, stageY + 60, totalDmg, color(255, 65, 65));
    if (debtDmg > 0) moveText += "\n* 【滯納金】額外扣除了 " + debtDmg + " 點 HP！";
  }

  if (justEnraged) {
    moveText = "【二階段轉場】阿姨從收銀機抓了一把錢當場回血，爆發出災厄氣場！\n" + moveText;
  }
  currentDialogue = moveText;
  if (playerHP <= 0) {
    currentDialogue += "\n* 你在「終末清倉」的光束中化為了灰燼...";
  }
  battleState = BattleState.ENEMY_MSG;
}
