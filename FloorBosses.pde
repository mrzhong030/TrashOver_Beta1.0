// ============================================
// FloorBosses.pde - 第 1~4 層關底 BOSS 獨立技能、狀態與專屬特效系統
// 對應：1. 堆積如山的回收箱 / 2. 發霉的浴室排水孔 / 3. 遺忘的冷氣濾網 / 4. 書桌（塞滿便當盒）
// 美術組預留：目前以 Processing 幾何粒子繪製專屬特效，後續可替換貼圖
//   - 第 4 層佔位建議：oil_splash（滷汁水花）、spoiled_bento_gas（發酵沼氣/孢子）、moldy_bento_box（爆開的便當盒）
// 文本組預留：台詞集中於各回合的 logMsg 字串，方便直接修改
// ============================================

// 共通狀態變數
boolean floorBossDefendActive = false;   // 第 1 層：廢紙堆疊減傷 50%
boolean floorBossChargingGlass = false;  // 第 1 層：碎玻璃飛濺蓄力
int floorBossMoldTurns = 0;              // 第 2 層：發霉持續扣血回合
boolean floorBossAtkDown = false;        // 第 3/4 層：降攻 25%
boolean floorBossFrostActive = false;    // 第 3 層：結霜回能減半
boolean floorBossChargingDust = false;   // 第 3/4 層：高傷害大招蓄力
int floorBossTurnCount = 0;

// 專屬特效粒子系統
class FloorBossFXParticle {
  String kind; // "PAPER", "GLASS", "SLIME", "SPORE", "WATER", "DUST", "ICE"
  float x, y, vx, vy, rot, vrot, size;
  color col;
  int life, maxLife;

  FloorBossFXParticle(String kind, float x, float y, float vx, float vy, float size, color col, int maxLife) {
    this.kind = kind;
    this.x = x; this.y = y;
    this.vx = vx; this.vy = vy;
    this.size = size;
    this.col = col;
    this.life = maxLife;
    this.maxLife = maxLife;
    this.rot = random(TWO_PI);
    this.vrot = random(-0.18, 0.18);
  }

  void update() {
    x += vx;
    y += vy;
    rot += vrot;
    if (kind.equals("PAPER")) {
      vx *= 0.96;
      vy += 0.12;
      x += sin(frameCount * 0.18 + rot) * 1.4;
    } else if (kind.equals("GLASS")) {
      vx *= 0.98;
      vy += 0.18;
    } else if (kind.equals("SLIME")) {
      vy += 0.25;
      vx *= 0.94;
    } else if (kind.equals("SPORE")) {
      vx += sin(frameCount * 0.1 + rot) * 0.08;
      vy *= 0.97;
    } else if (kind.equals("WATER")) {
      vy += 0.22;
    } else if (kind.equals("DUST")) {
      vx *= 0.97;
      vy += sin(frameCount * 0.12 + rot) * 0.06;
    } else if (kind.equals("ICE")) {
      vx *= 0.95;
      vy *= 0.95;
    }
    life--;
  }

  void display() {
    float alpha = constrain(map(life, 0, maxLife, 0, 255), 0, 255);
    pushStyle();
    pushMatrix();
    translate(x, y);
    rotate(rot);

    if (kind.equals("PAPER")) {
      // 翻飛的廢紙片
      fill(red(col), green(col), blue(col), alpha);
      stroke(120, 100, 75, alpha * 0.8);
      strokeWeight(1.5);
      rectMode(CENTER);
      rect(0, 0, size, size * 0.72, 2);
      rectMode(CORNER);
    } else if (kind.equals("GLASS")) {
      // 閃亮碎玻璃三角片
      fill(red(col), green(col), blue(col), alpha);
      stroke(255, alpha);
      strokeWeight(1.5);
      triangle(0, -size, size * 0.55, size * 0.6, -size * 0.6, size * 0.3);
    } else if (kind.equals("SLIME") || kind.equals("WATER")) {
      // 黏液／湯汁／水花液滴
      noStroke();
      fill(red(col), green(col), blue(col), alpha);
      ellipse(0, 0, size, size * 1.25);
    } else if (kind.equals("SPORE")) {
      // 飄浮發霉孢子／廚餘沼氣
      noStroke();
      fill(red(col), green(col), blue(col), alpha * 0.45);
      ellipse(0, 0, size * 1.8, size * 1.8);
      fill(red(col), green(col), blue(col), alpha);
      ellipse(0, 0, size, size);
    } else if (kind.equals("DUST")) {
      // 灰塵雲團
      noStroke();
      fill(red(col), green(col), blue(col), alpha * 0.65);
      ellipse(0, 0, size, size * 0.8);
    } else if (kind.equals("ICE")) {
      // 結霜菱形冰晶
      fill(red(col), green(col), blue(col), alpha);
      stroke(255, alpha);
      strokeWeight(1.5);
      beginShape();
      vertex(0, -size);
      vertex(size * 0.5, 0);
      vertex(0, size);
      vertex(-size * 0.5, 0);
      endShape(CLOSE);
    }

    popMatrix();
    popStyle();
  }
}

ArrayList<FloorBossFXParticle> floorBossFX = new ArrayList<FloorBossFXParticle>();
int floorBossBannerTimer = 0;
String floorBossBannerText = "";
color floorBossBannerColor = color(255, 215, 90);

void resetFloorBossState() {
  floorBossDefendActive = false;
  floorBossChargingGlass = false;
  floorBossMoldTurns = 0;
  floorBossAtkDown = false;
  floorBossFrostActive = false;
  floorBossChargingDust = false;
  floorBossTurnCount = 0;
  floorBossFX.clear();
  floorBossBannerTimer = 0;
  floorBossBannerText = "";
}

boolean isFloor1To3Boss() {
  if (isShopStealBattle || currentNode == null || !currentNode.type.equals("BOSS")) return false;
  return currentFloor >= 1 && currentFloor <= 4;
}

void triggerFloorBossBanner(String text, color col) {
  floorBossBannerText = text;
  floorBossBannerColor = col;
  floorBossBannerTimer = 75;
}

// ============================================
// 特效生成函式（可由技能觸發）
// ============================================
void spawnFloorBossFX_Paper(float cx, float cy) {
  for (int i = 0; i < 24; i++) {
    floorBossFX.add(new FloorBossFXParticle(
      "PAPER", cx + random(-110, 110), cy + random(-120, 60),
      random(-4.5, 4.5), random(-6.0, -1.0), random(14, 24),
      color(235, 215, 175), int(random(55, 95))
    ));
  }
}

void spawnFloorBossFX_Glass(float fromX, float fromY, float toX, float toY) {
  for (int i = 0; i < 26; i++) {
    float vx = (toX - fromX) / random(18, 28) + random(-3, 3);
    float vy = (toY - fromY) / random(18, 28) + random(-6, -1);
    floorBossFX.add(new FloorBossFXParticle(
      "GLASS", fromX + random(-40, 40), fromY + random(-40, 40),
      vx, vy, random(10, 18), color(190, 240, 255), int(random(40, 70))
    ));
  }
}

void spawnFloorBossFX_Slime(float cx, float cy) {
  for (int i = 0; i < 22; i++) {
    floorBossFX.add(new FloorBossFXParticle(
      "SLIME", cx + random(-80, 80), cy + random(-60, 40),
      random(-5.5, 5.5), random(-7.5, -1.5), random(12, 22),
      color(115, 195, 70), int(random(45, 75))
    ));
  }
}

void spawnFloorBossFX_Spores(float cx, float cy) {
  for (int i = 0; i < 28; i++) {
    floorBossFX.add(new FloorBossFXParticle(
      "SPORE", cx + random(-130, 130), cy + random(-110, 90),
      random(-1.8, 1.8), random(-2.2, 0.8), random(8, 15),
      color(145, 225, 85), int(random(70, 115))
    ));
  }
}

void spawnFloorBossFX_Water(float cx, float cy) {
  for (int i = 0; i < 24; i++) {
    floorBossFX.add(new FloorBossFXParticle(
      "WATER", cx + random(-90, 90), cy + random(20, 90),
      random(-4.0, 4.0), random(-9.5, -4.0), random(10, 18),
      color(90, 200, 235), int(random(45, 75))
    ));
  }
}

void spawnFloorBossFX_DustStorm(float fromX, float toX, float cy) {
  for (int i = 0; i < 36; i++) {
    floorBossFX.add(new FloorBossFXParticle(
      "DUST", fromX + random(-60, 120), cy + random(-130, 110),
      random(-16, -8), random(-1.8, 1.8), random(18, 36),
      color(185, 180, 165), int(random(50, 85))
    ));
  }
}

void spawnFloorBossFX_Ice(float cx, float cy) {
  for (int i = 0; i < 22; i++) {
    float a = random(TWO_PI);
    float sp = random(2.5, 6.5);
    floorBossFX.add(new FloorBossFXParticle(
      "ICE", cx, cy, cos(a) * sp, sin(a) * sp,
      random(12, 22), color(155, 230, 255), int(random(45, 75))
    ));
  }
}

// ============================================
// 每幀繪製特效、狀態光圈與蓄力警告（在 drawBattleUI 呼叫）
// ============================================
void updateAndDrawFloorBossFX() {
  if (!isFloor1To3Boss()) return;

  float cardW = 280;
  float cardH = 310;
  float stageY = 120;
  float pX = 260;
  float eX = GAME_W - 260 - cardW;
  float pulse = sin(frameCount * 0.14) * 6;

  pushStyle();

  // 1. Boss 廢紙護盾光圈（第 1 層）
  if (floorBossDefendActive) {
    noFill();
    stroke(235, 205, 140, 180);
    strokeWeight(5);
    rect(eX - 12 - pulse * 0.5, stageY - 12 - pulse * 0.5, cardW + 24 + pulse, cardH + 24 + pulse, 16);
  }

  // 2. Boss 蓄力紅框警告（第 1 層碎玻璃 / 第 3 層積垢爆發 / 第 4 層陳年便當盒爆發）
  if (floorBossChargingGlass || floorBossChargingDust) {
    noFill();
    stroke(255, 75, 65, 170 + sin(frameCount * 0.35) * 75);
    strokeWeight(6);
    rect(eX - 16 - pulse, stageY - 16 - pulse, cardW + 32 + pulse * 2, cardH + 32 + pulse * 2, 18);
    fill(255, 95, 85);
    noStroke();
    textAlign(CENTER, BOTTOM);
    textSize(24);
    String warnText = (currentFloor == 1) ? "⚠ 蓄力：碎玻璃飛濺"
                    : (currentFloor == 4) ? "⚠ 蓄力：陳年便當盒爆發"
                    : "⚠ 蓄力：陳年積垢爆發";
    text(warnText, eX + cardW / 2, stageY - 24);
  }

  // 3. 玩家「發霉」環境微光（第 2 層）
  if (floorBossMoldTurns > 0) {
    noFill();
    stroke(135, 215, 80, 145);
    strokeWeight(4);
    rect(pX - 10, stageY - 10, cardW + 20, cardH + 20, 14);
    if (frameCount % 8 == 0) {
      floorBossFX.add(new FloorBossFXParticle(
        "SPORE", pX + random(20, cardW - 20), stageY + random(20, cardH - 20),
        random(-0.8, 0.8), random(-1.6, -0.5), random(6, 11),
        color(145, 225, 85), 45
      ));
    }
  }

  // 4. 玩家「結霜」寒氣外框（第 3 層）
  if (floorBossFrostActive) {
    noFill();
    stroke(110, 220, 255, 175);
    strokeWeight(4.5);
    rect(pX - 12, stageY - 12, cardW + 24, cardH + 24, 14);
  }

  // 5. 更新與繪製所有粒子
  for (int i = floorBossFX.size() - 1; i >= 0; i--) {
    FloorBossFXParticle p = floorBossFX.get(i);
    p.update();
    p.display();
    if (p.life <= 0) floorBossFX.remove(i);
  }

  // 6. 招式名稱橫幅（上方中央浮現淡出）
  if (floorBossBannerTimer > 0 && !floorBossBannerText.isEmpty()) {
    floorBossBannerTimer--;
    float a = constrain(map(floorBossBannerTimer, 0, 20, 0, 255), 0, 255);
    float bw = 540;
    float bh = 56;
    float bx = (GAME_W - bw) / 2.0;
    float by = 102;
    fill(14, 16, 24, a * 0.88);
    stroke(red(floorBossBannerColor), green(floorBossBannerColor), blue(floorBossBannerColor), a);
    strokeWeight(3);
    rect(bx, by, bw, bh, 12);
    fill(red(floorBossBannerColor), green(floorBossBannerColor), blue(floorBossBannerColor), a);
    noStroke();
    textAlign(CENTER, CENTER);
    textSize(28);
    text(floorBossBannerText, GAME_W / 2.0, by + bh / 2.0 - 2);
  }

  popStyle();
}

// 玩家攻擊命中 Boss 時套用（減傷 / 降攻）
int applyFloorBossIncomingDmg(int rawDmg) {
  int dmg = rawDmg;
  if (floorBossAtkDown) {
    dmg = max(1, round(dmg * 0.75));
    floorBossAtkDown = false;
  }
  if (floorBossDefendActive) {
    dmg = max(1, round(dmg * 0.50));
    floorBossDefendActive = false;
  }
  return dmg;
}

// 玩家回能時套用（第 3 層結霜減半）
int applyFloorBossEnergyGain(int gain) {
  if (floorBossFrostActive) {
    floorBossFrostActive = false;
    return max(1, gain / 2);
  }
  return gain;
}

// 結算敵方回合
void executeFloorBossTurn() {
  floorBossTurnCount++;
  float cardW = 280;
  float stageY = 120;
  float basePlayerX = 260;
  float baseEnemyX = GAME_W - 260 - cardW;
  float pCX = basePlayerX + cardW / 2;
  float pCY = stageY + 155;
  float eCX = baseEnemyX + cardW / 2;
  float eCY = stageY + 155;

  String logMsg = "";
  int dmg = 0;
  boolean triggerLunge = true;

  // 先結算玩家身上的「發霉」DoT（第 2 層 Boss 專屬）
  String moldNote = "";
  if (floorBossMoldTurns > 0) {
    floorBossMoldTurns--;
    if (!godMode) {
      playerHP = max(0, playerHP - 3);
      spawnDamagePopup(pCX, stageY + 25, 3, color(155, 220, 90));
      moldNote = "\n* （發霉孢子侵蝕：受到 3 點持續傷害，剩餘 " + floorBossMoldTurns + " 回合）";
    } else {
      moldNote = "\n* （God Mode 免疫了發霉傷害）";
    }
  }

  // ==================== 第 1 層：堆積如山的回收箱 ====================
  if (currentFloor == 1) {
    if (floorBossChargingGlass) {
      floorBossChargingGlass = false;
      dmg = 18;
      triggerFloorBossBanner("【碎玻璃飛濺】", color(180, 235, 255));
      spawnFloorBossFX_Glass(eCX, eCY, pCX, pCY);
      spawnHitFX(pCX, pCY, color(180, 235, 255), 2, true, HIT_FX_DELAY);
      logMsg = "* 【碎玻璃飛濺】回收箱猛然傾倒，大量碎玻璃朝你飛射！\n* 造成了 " + (godMode ? 0 : dmg) + " 點傷害！";
    } else {
      int roll = floorBossTurnCount % 3;
      if (roll == 1) {
        dmg = (int)random(10, 15);
        triggerFloorBossBanner("【紙箱坍塌】", color(235, 200, 130));
        spawnFloorBossFX_Paper(pCX, pCY);
        logMsg = "* 【紙箱坍塌】「" + enemyName + "」的紙箱堆砸了下來！\n* 造成了 " + (godMode ? 0 : dmg) + " 點傷害！";
      } else if (roll == 2) {
        triggerLunge = false;
        floorBossDefendActive = true;
        triggerFloorBossBanner("【廢紙堆疊】減傷 50%", color(240, 215, 145));
        spawnFloorBossFX_Paper(eCX, eCY);
        spawnBuffArrowEffects(eCX, eCY, cardW, 310);
        logMsg = "* 【廢紙堆疊】「" + enemyName + "」把廢紙塞滿四周！\n* 下一次受到的傷害將減半（50%）。";
      } else {
        triggerLunge = false;
        floorBossChargingGlass = true;
        triggerFloorBossBanner("⚠ 碎玻璃蓄力中！", color(255, 110, 90));
        logMsg = "* 「" + enemyName + "」發出刺耳的玻璃摩擦聲……\n* （警告：下回合將發動高傷害的【碎玻璃飛濺】！）";
      }
    }
  }
  // ==================== 第 2 層：發霉的浴室排水孔 ====================
  else if (currentFloor == 2) {
    int roll = floorBossTurnCount % 3;
    if (roll == 1) {
      dmg = (int)random(10, 15);
      int enLoss = 15;
      if (!godMode) playerEnergy = max(0, playerEnergy - enLoss);
      triggerFloorBossBanner("【黏液纏繞】", color(120, 210, 75));
      spawnFloorBossFX_Slime(pCX, pCY);
      logMsg = "* 【黏液纏繞】「" + enemyName + "」湧出滑膩的污垢纏住你的腳！\n* 造成 " + (godMode ? 0 : dmg) + " 點傷害，並消耗了 " + (godMode ? 0 : enLoss) + " 點能量！";
    } else if (roll == 2) {
      dmg = (int)random(6, 10);
      floorBossMoldTurns = 2;
      triggerFloorBossBanner("【孢子擴散】", color(145, 225, 85));
      spawnFloorBossFX_Spores(pCX, pCY);
      spawnHitFX(pCX, pCY, color(120, 200, 80), 1, false, HIT_FX_DELAY);
      logMsg = "* 【孢子擴散】「" + enemyName + "」噴出濃密的黑色黴菌！\n* 造成 " + (godMode ? 0 : dmg) + " 點傷害，並附加「發霉」（每回合 -3 HP，持續 2 回合）！";
    } else {
      dmg = (int)random(8, 12);
      int heal = min(20, enemyMaxHP - enemyHP);
      enemyHP += heal;
      triggerFloorBossBanner("【積水回湧】+" + heal + " HP", color(90, 205, 235));
      spawnFloorBossFX_Water(eCX, eCY);
      spawnHealPlusEffects(eCX, eCY, cardW, 310, color(100, 220, 160));
      logMsg = "* 【積水回湧】「" + enemyName + "」捲起髒水反撲並趁機滋長！\n* 造成 " + (godMode ? 0 : dmg) + " 點傷害，Boss 回復了 " + heal + " 點 HP！";
    }
  }
  // ==================== 第 3 層：遺忘的冷氣濾網 ====================
  else if (currentFloor == 3) {
    if (floorBossChargingDust) {
      floorBossChargingDust = false;
      dmg = (int)random(26, 31);
      triggerFloorBossBanner("【陳年積垢爆發】", color(255, 160, 80));
      spawnFloorBossFX_DustStorm(eCX, pCX, pCY);
      spawnHitFX(pCX, pCY, color(160, 200, 255), 2, true, HIT_FX_DELAY);
      logMsg = "* 【陳年積垢爆發】積累的灰塵伴隨冷風炸裂！\n* 造成了 " + (godMode ? 0 : dmg) + " 點極高傷害！";
    } else {
      int roll = floorBossTurnCount % 3;
      if (roll == 1) {
        dmg = (int)random(14, 19);
        floorBossAtkDown = true;
        triggerFloorBossBanner("【灰塵風暴】降攻 25%", color(195, 190, 175));
        spawnFloorBossFX_DustStorm(eCX, pCX, pCY);
        logMsg = "* 【灰塵風暴】「" + enemyName + "」吹出令人窒息的灰塵！\n* 造成 " + (godMode ? 0 : dmg) + " 點傷害，你下回合攻擊力下降 25%！";
      } else if (roll == 2) {
        dmg = (int)random(10, 14);
        floorBossFrostActive = true;
        triggerFloorBossBanner("【過載冷氣】結霜", color(110, 225, 255));
        spawnFloorBossFX_Ice(pCX, pCY);
        spawnHitFX(pCX, pCY, color(100, 210, 255), 1, false, HIT_FX_DELAY);
        logMsg = "* 【過載冷氣】「" + enemyName + "」散發出刺骨寒氣！\n* 造成 " + (godMode ? 0 : dmg) + " 點傷害，你下次回復的能量減半！";
      } else {
        triggerLunge = false;
        floorBossChargingDust = true;
        triggerFloorBossBanner("⚠ 積垢爆發蓄力中！", color(255, 100, 85));
        logMsg = "* 「" + enemyName + "」的馬達發出轟隆隆的震動聲……\n* （警告：下回合將發動【陳年積垢爆發】26~30 傷害！）";
      }
    }
  }
  // ==================== 第 4 層：書桌（塞滿便當盒） ====================
  else if (currentFloor == 4) {
    if (floorBossChargingDust) {
      floorBossChargingDust = false;
      dmg = (int)random(30, 37);
      triggerFloorBossBanner("【陳年便當盒爆發】", color(195, 225, 85));
      spawnFloorBossFX_Slime(pCX, pCY);
      spawnFloorBossFX_Spores(pCX, pCY);
      spawnHitFX(pCX, pCY, color(185, 215, 75), 2, true, HIT_FX_DELAY);
      logMsg = "* 【陳年便當盒爆發】「" + enemyName + "」掀開壓在最底層的三週前便當盒，酸腐臭氣炸裂！\n* 造成了 " + (godMode ? 0 : dmg) + " 點衛生精神爆擊！";
    } else {
      int roll = floorBossTurnCount % 3;
      if (roll == 1) {
        dmg = (int)random(16, 22);
        floorBossAtkDown = true;
        triggerFloorBossBanner("【油膩湯汁潑灑】降攻 25%", color(220, 175, 75));
        spawnFloorBossFX_Water(pCX, pCY);
        logMsg = "* 【油膩湯汁潑灑】「" + enemyName + "」抽屜傾倒，冷掉的便當滷汁濺到你的武器上！\n* 造成 " + (godMode ? 0 : dmg) + " 點傷害，你下回合攻擊力下降 25%！";
      } else if (roll == 2) {
        dmg = (int)random(12, 17);
        int enLoss = 20;
        if (!godMode) playerEnergy = max(0, playerEnergy - enLoss);
        triggerFloorBossBanner("【廚餘沼氣】-" + enLoss + " 能量", color(145, 200, 90));
        spawnFloorBossFX_Spores(pCX, pCY);
        spawnHitFX(pCX, pCY, color(145, 200, 90), 1, false, HIT_FX_DELAY);
        logMsg = "* 【廚餘沼氣】「" + enemyName + "」飄出說不出名字的發酵味道，讓你頭暈目眩！\n* 造成 " + (godMode ? 0 : dmg) + " 點傷害，並消耗了 " + (godMode ? 0 : enLoss) + " 點能量！";
      } else {
        triggerLunge = false;
        floorBossChargingDust = true;
        triggerFloorBossBanner("⚠ 陳年便當盒蓄力中！", color(255, 115, 75));
        logMsg = "* 「" + enemyName + "」的抽屜卡著幾個長滿毛的便當盒，蓋子正在微微鼓起……\n* （警告：下回合將發動【陳年便當盒爆發】30~36 傷害！）";
      }
    }
  }

  // 結算動畫與傷害
  if (triggerLunge) {
    triggerAttackAnim(2);
    playerShakeTimer = 18;
    playSFX(SFX_HIT);
    if (godMode) {
      playerHP = maxHP;
      playerEnergy = maxEnergy;
      spawnDamagePopup(pCX, stageY + 60, 0, color(255, 215, 0));
      spawnPlayerHurtFX(pCX, pCY, HIT_FX_DELAY);
    } else {
      dmg = applySkillDefense(dmg);
      playerHP = max(0, playerHP - dmg);
      spawnDamagePopup(pCX, stageY + 60, dmg, color(255, 75, 75));
      spawnPlayerHurtFX(pCX, pCY, HIT_FX_DELAY);
    }
  } else {
    playSFX(SFX_SKILL);
  }

  currentDialogue = logMsg + moldNote;
  if (playerHP <= 0) {
    currentDialogue += "\n* 你的體力耗盡了...";
  }
  battleState = BattleState.ENEMY_MSG;
}
