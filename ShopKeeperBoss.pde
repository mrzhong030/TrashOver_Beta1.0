// ============================================
// ShopKeeperBoss.pde - 福利社神秘阿姨（災厄模組級隱藏 BOSS 完全體）
// 含：8 招華麗攻擊、4 種噁心機制（收銀機搶錢/封鎖道具/通膨減傷/滯納金/二階段回血）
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

// 噁心人的 Debuff 狀態
int auntieItemLockTurns = 0;   // 禁止使用背包物品的剩餘回合數
int auntieDebtTurns = 0;       // 滯納金（每回合持續扣血）剩餘回合數
boolean auntieChillActive = false; // 凍傷：本回合能量回復減半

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
    this.rotSpeed = "COIN".equals(kind) ? 0.55 : ("FRIDGE".equals(kind) ? 0.0 : random(-0.42, 0.42));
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
      playerShakeTimer = max(playerShakeTimer, "FRIDGE".equals(kind) ? 28 : 16);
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
      image(img, 0, 0, 64, 64);
      imageMode(CORNER);
    } else {
      pushStyle();
      stroke(255);
      strokeWeight(2.5);
      rectMode(CENTER);
      if ("COIN".equals(kind)) {
        fill(255, 220, 50);
        ellipse(0, 0, 28, 28);
        fill(180, 120, 10);
        noStroke();
        textAlign(CENTER, CENTER);
        textSize(16);
        text("$", 0, 1);
      } else if ("FRIDGE".equals(kind)) {
        fill(80, 190, 255);
        rect(0, 0, 130, 190, 10);
        fill(200, 240, 255);
        rect(0, -40, 108, 70, 6);
        rect(0, 42, 108, 70, 6);
      } else if ("BOTTLE".equals(kind)) {
        fill(80, 240, 150);
        rect(0, 5, 26, 44, 6);
        rect(0, -20, 12, 14, 3);
      } else if ("NOODLE".equals(kind)) {
        fill(255, 100, 65);
        rect(0, 0, 46, 36, 8);
      } else {
        fill(255, 210, 60);
        rect(0, 0, 32, 46, 6);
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
      playerShakeTimer = max(playerShakeTimer, 22);
      spawnHitFX(x2, y2, col, 2, false, 0);
      playSFX(SFX_SKILL);
    }
  }

  void display() {
    int elapsed = totalTime - timer;
    pushStyle();
    strokeCap(ROUND);
    if (elapsed < telegraphTime) {
      float blink = (elapsed / 3) % 2 == 0 ? 220 : 90;
      stroke(255, 70, 70, blink);
      strokeWeight(4);
      line(x1, y1, x2, y2);
      noFill();
      stroke(255, 90, 90, blink);
      strokeWeight(3);
      float r = map(elapsed, 0, telegraphTime, 120, 38);
      ellipse(x2, y2, r, r);
    } else {
      float p = (float)(elapsed - telegraphTime) / max(1, activeTime);
      float fade = 1.0 - p * p;
      stroke(red(col), green(col), blue(col), 230 * fade);
      strokeWeight(maxThick * fade);
      line(x1, y1, x2, y2);
      stroke(255, 255, 255, 255 * fade);
      strokeWeight(maxThick * 0.42 * fade);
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
    this.maxLife = 20;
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
        playerShakeTimer = max(playerShakeTimer, 16);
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
      stroke(col, 200);
      strokeWeight(3);
      line(-len / 2, 0, len / 2, 0);
    } else {
      float t = (float)life / maxLife;
      noStroke();
      fill(col, 220 * t);
      ellipse(0, 0, len * 1.15, 26 * t);
      fill(255, 255 * t);
      ellipse(0, 0, len * 0.85, 10 * t);
    }
    popStyle();
    popMatrix();
  }
}

ArrayList<AuntieProjectile> auntieProjectiles = new ArrayList<AuntieProjectile>();
ArrayList<AuntieLaser> auntieLasers = new ArrayList<AuntieLaser>();
ArrayList<AuntieRift> auntieRifts = new ArrayList<AuntieRift>();

void resetShopKeeperBossFX() {
  auntieAttackType = -1;
  auntieAnimTimer = 0;
  auntieEnraged = false;
  auntieEnrageHealed = false;
  auntiePhaseFlash = 0;
  auntieUltBannerTimer = 0;
  auntieCurrentMoveName = "";
  auntieItemLockTurns = 0;
  auntieDebtTurns = 0;
  auntieChillActive = false;
  auntieProjectiles.clear();
  auntieLasers.clear();
  auntieRifts.clear();
}

void startShopKeeperBattle() {
  resetBattle();
  resetShopKeeperBossFX();
  isShopStealBattle = true;
  shopStealWarning = "";

  enemyName = "【災厄級隱藏 BOSS】福利社神秘阿姨";
  enemyMaxHP = 450 + currentFloor * 70;
  enemyHP = enemyMaxHP;

  saveBattleSnapshot();
  gameState = 1;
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

  if (auntieAnimTimer > 0) {
    auntieAnimTimer--;
    if (auntieAnimTimer == 0) auntieAttackType = -1;
  }

  if (auntiePhaseFlash > 0) {
    pushStyle();
    noStroke();
    fill(180, 20, 30, map(auntiePhaseFlash, 0, 35, 0, 125));
    rect(0, 80, GAME_W, GAME_H - 80);
    popStyle();
    auntiePhaseFlash--;
  }

  // 二階段氣場
  if (auntieEnraged) {
    pushStyle();
    float pulse = 0.5 + 0.5 * sin(frameCount * 0.14);
    noFill();
    stroke(255, 40, 60, 130 + pulse * 120);
    strokeWeight(7);
    float cardW = 280;
    float baseEnemyX = GAME_W - 260 - cardW;
    rect(baseEnemyX - 14, 106, cardW + 28, 338, 16);
    stroke(255, 210, 80, 90 + pulse * 100);
    strokeWeight(3);
    rect(baseEnemyX - 24, 96, cardW + 48, 358, 20);
    popStyle();
  }

  // 監視器封鎖道具提示框（畫在玩家身上）
  if (auntieItemLockTurns > 0) {
    pushStyle();
    noFill();
    stroke(255, 70, 70, 180 + sin(frameCount * 0.2) * 60);
    strokeWeight(4);
    rect(250, 110, 300, 330, 12);
    fill(255, 90, 90);
    noStroke();
    textAlign(CENTER, BOTTOM);
    textSize(18);
    text("【監視器鎖定：禁道具 " + auntieItemLockTurns + " 回合】", 400, 106);
    popStyle();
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

  if (auntieUltBannerTimer > 0 && !auntieCurrentMoveName.isEmpty()) {
    pushStyle();
    float alpha = constrain(map(auntieUltBannerTimer, 0, 15, 0, 235), 0, 235);
    noStroke();
    fill(10, 10, 18, alpha * 0.85);
    rect(0, 105, GAME_W, 56);
    stroke(255, 70, 70, alpha);
    strokeWeight(2.5);
    line(0, 105, GAME_W, 105);
    line(0, 161, GAME_W, 161);
    fill(255, 225, 110, alpha);
    textAlign(CENTER, CENTER);
    textSize(28);
    text(auntieCurrentMoveName, GAME_W / 2.0, 133);
    popStyle();
    auntieUltBannerTimer--;
  }
}

void executeShopKeeperBossTurn() {
  float cardW = 280;
  float stageY = 120;
  float basePlayerX = 260;
  float baseEnemyX = GAME_W - 260 - cardW;
  float pCenterX = basePlayerX + cardW / 2;
  float pCenterY = stageY + 155;
  float eCenterX = baseEnemyX + cardW / 2;
  float eCenterY = stageY + 155;

  // 先結算滯納金（噁心持續扣血）
  int debtDmg = 0;
  if (auntieDebtTurns > 0) {
    auntieDebtTurns--;
    debtDmg = 6 + currentFloor * 2;
    if (!godMode) playerHP = max(0, playerHP - debtDmg);
  }
  if (auntieItemLockTurns > 0) auntieItemLockTurns--;

  // 二階段轉場：當場「結帳回血」15%
  boolean justEnraged = false;
  if (!auntieEnraged && enemyHP <= enemyMaxHP * 0.5) {
    auntieEnraged = true;
    justEnraged = true;
    auntiePhaseFlash = 35;
    if (!auntieEnrageHealed) {
      auntieEnrageHealed = true;
      int healAmt = int(enemyMaxHP * 0.15);
      enemyHP = min(enemyMaxHP, enemyHP + healAmt);
      spawnHealPlusEffects(eCenterX, eCenterY, cardW, 310, color(255, 215, 70));
    }
    playSFX(SFX_SKILL);
  }

  // 抽招
  if (justEnraged) {
    auntieAttackType = 7;
  } else {
    float roll = random(100);
    if (auntieEnraged && roll < 22) auntieAttackType = 7;
    else if (roll < 15) auntieAttackType = 0;
    else if (roll < 30) auntieAttackType = 1;
    else if (roll < 45) auntieAttackType = 2;
    else if (roll < 60) auntieAttackType = 3;
    else if (roll < 75) auntieAttackType = 4;
    else if (roll < 89) auntieAttackType = 5;
    else auntieAttackType = 6;
  }

  float enrageMult = auntieEnraged ? 1.32 : 1.0;
  int totalDmg = 0;
  String moveText = "";

  if (auntieAttackType == 0) {
    auntieCurrentMoveName = "◆ 光束掃描・條碼雷射 ◆";
    auntieUltBannerTimer = 55;
    auntieAnimTimer = 46;
    auntieLasers.add(new AuntieLaser(eCenterX - 30, eCenterY - 25, pCenterX, pCenterY, 20, 22, color(255, 65, 85), 54));
    totalDmg = int((28 + currentFloor * 5) * enrageMult * random(0.92, 1.15));
    moveText = "* 福利社阿姨舉起條碼掃描槍，白熱雷射貫穿全場！\n* 造成了 " + (godMode ? 0 : totalDmg) + " 點貫穿傷害！";
  } else if (auntieAttackType == 1) {
    auntieCurrentMoveName = "◆ 貨架崩解・EX 弧光連斬 ◆";
    auntieUltBannerTimer = 50;
    auntieAnimTimer = 34;
    triggerAttackAnim(2);
    playerShakeTimer = 26;
    for (int i = 0; i < 5; i++) {
      spawnHitFX(pCenterX + random(-65, 65), pCenterY + random(-55, 55), (i % 2 == 0) ? color(255, 70, 70) : color(255, 210, 80), 2, true, i * 4);
    }
    totalDmg = int((26 + currentFloor * 5) * enrageMult * random(0.95, 1.15));
    moveText = "* 阿姨的竹掃把化作殘影，連續拉出 5 道猩紅與金色的弧光斬擊！\n* 造成了 " + (godMode ? 0 : totalDmg) + " 點撕裂傷害！";
  } else if (auntieAttackType == 2) {
    auntieCurrentMoveName = "◆ 商品風暴・螺旋彈幕 ◆";
    auntieUltBannerTimer = 55;
    auntieAnimTimer = 50;
    String[] kinds = {"BOTTLE", "NOODLE", "CAN"};
    String[] keys  = {"item_insecticide", "item_wet_wipe", "item_coffee"};
    for (int i = 0; i < 8; i++) {
      auntieProjectiles.add(new AuntieProjectile(
        eCenterX - 20, eCenterY + random(-60, 60),
        pCenterX + random(-45, 45), pCenterY + random(-45, 45),
        80 + (i % 4) * 55, 0.028 + i * 0.004, kinds[i % 3], getShopItemImage(keys[i % 3])
      ));
    }
    totalDmg = int((24 + currentFloor * 4) * enrageMult * random(0.9, 1.2));
    moveText = "* 8 件旋轉商品如災厄彈幕般朝你砸來！\n* 造成了 " + (godMode ? 0 : totalDmg) + " 點亂擊傷害！";
  } else if (auntieAttackType == 3) {
    auntieCurrentMoveName = "◆ 碎瓶穿刺・時空裂縫 ◆";
    auntieUltBannerTimer = 52;
    auntieAnimTimer = 44;
    for (int i = 0; i < 3; i++) {
      auntieRifts.add(new AuntieRift(pCenterX + random(-60, 60), pCenterY + random(-55, 55), random(TWO_PI), 260, 12 + i * 8, color(110, 255, 165)));
    }
    totalDmg = int((30 + currentFloor * 5) * enrageMult * random(0.92, 1.12));
    int enLoss = min(playerEnergy, 20);
    if (!godMode) playerEnergy = max(0, playerEnergy - enLoss);
    moveText = "* 空間被碎玻璃瓶撕開 3 道裂縫並同時爆裂！\n* 造成了 " + (godMode ? 0 : totalDmg) + " 點傷害" + (godMode ? "（God Mode 免疫）！" : ("，並震散 " + enLoss + " 點能量！"));
  } else if (auntieAttackType == 4) {
    // 新招：星神隕落・冰櫃壓頂
    auntieCurrentMoveName = "◆ 星神隕落・冷凍櫃壓頂 ◆";
    auntieUltBannerTimer = 58;
    auntieAnimTimer = 44;
    auntieProjectiles.add(new AuntieProjectile(pCenterX, -140, pCenterX, pCenterY, 0, 0.055, "FRIDGE", null));
    auntieChillActive = true;
    totalDmg = int((32 + currentFloor * 5) * enrageMult);
    moveText = "* 巨大的福利社藍色冰櫃從天而降直接砸在你頭上！\n* 造成 " + (godMode ? 0 : totalDmg) + " 點重創，並附加【凍傷（能量回復減半）】！";
  } else if (auntieAttackType == 5) {
    // 新招：收銀機審判・零錢風暴（搶錢！）
    auntieCurrentMoveName = "◆ 收銀機審判・零錢風暴 ◆";
    auntieUltBannerTimer = 55;
    auntieAnimTimer = 48;
    for (int i = 0; i < 12; i++) {
      auntieProjectiles.add(new AuntieProjectile(
        eCenterX, eCenterY + random(-40, 40),
        pCenterX + random(-35, 35), pCenterY + random(-35, 35),
        40 + (i % 5) * 35, 0.036 + i * 0.003, "COIN", null
      ));
    }
    int stolen = min(money, randInt(15, 30));
    if (!godMode) money = max(0, money - stolen);
    auntieDebtTurns = 3;
    totalDmg = int((22 + currentFloor * 4) * enrageMult);
    moveText = "* 收銀機暴走射出 12 枚閃耀金幣！阿姨直接搶走你 $" + (godMode ? 0 : stolen) + " 回收金！\n* 並附加 3 回合【滯納金（每回合持續扣血）】！";
  } else if (auntieAttackType == 6) {
    // 新招：監視器鎖定・強制結帳（禁道具！）
    auntieCurrentMoveName = "◆ 監視器鎖定・強制結帳 ◆";
    auntieUltBannerTimer = 58;
    auntieAnimTimer = 36;
    auntieItemLockTurns = 2;
    spawnHitFX(pCenterX, pCenterY, color(255, 60, 60), 1, false, 6);
    totalDmg = int((20 + currentFloor * 4) * enrageMult);
    moveText = "* 紅色監視器鎖定了你！「別想偷吃道具回血！」\n* 造成 " + (godMode ? 0 : totalDmg) + " 點傷害，並【封鎖背包物品 2 回合】！";
  } else {
    // 終極奧義：福利社・終末清倉
    auntieCurrentMoveName = "★ 終極奧義：福利社・終末清倉 ★";
    auntieUltBannerTimer = 78;
    auntiePhaseFlash = 35;
    auntieAnimTimer = 60;
    auntieLasers.add(new AuntieLaser(eCenterX, eCenterY - 90, pCenterX, pCenterY, 22, 26, color(255, 45, 75), 62));
    auntieLasers.add(new AuntieLaser(eCenterX, eCenterY + 90, pCenterX, pCenterY, 26, 22, color(255, 195, 55), 48));
    String[] kinds = {"BOTTLE", "NOODLE", "CAN"};
    String[] keys  = {"item_insecticide", "item_wet_wipe", "item_coffee"};
    for (int i = 0; i < 6; i++) {
      auntieProjectiles.add(new AuntieProjectile(
        eCenterX - 10, eCenterY + random(-80, 80),
        pCenterX + random(-40, 40), pCenterY + random(-40, 40),
        100 + i * 32, 0.028 + i * 0.005, kinds[i % 3], getShopItemImage(keys[i % 3])
      ));
    }
    for (int i = 0; i < 3; i++) {
      spawnHitFX(pCenterX + random(-50, 50), pCenterY + random(-50, 50), color(255, 80, 100), 2, true, 14 + i * 6);
    }
    totalDmg = int((38 + currentFloor * 6) * random(0.95, 1.15));
    moveText = "* 【終極奧義】雙重交叉雷射＋商品彈幕＋連環斬擊同時落下！\n* 毀滅性的「終末清倉」造成了 " + (godMode ? 0 : totalDmg) + " 點巨額傷害！";
  }

  if (godMode) {
    playerHP = maxHP;
    playerEnergy = maxEnergy;
    spawnDamagePopup(pCenterX, stageY + 60, 0, color(255, 215, 0));
    moveText += "\n* （God Mode 已完整承受所有災厄特效與 Debuff，0 傷害）";
  } else {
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
