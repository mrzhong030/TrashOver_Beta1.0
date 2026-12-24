// ============================================
// DormGodBoss.pde - 第 5 層最終 BOSS「傳說中的宿舍神人」（完整電影過場＋擊殺動畫＋雙階段 BGM 版）
// 特色：
//   1. 被動【神律・禁令】：每回合指定禁止一項玩家行為（普攻/技能/物品/觀察），違規即上「虛弱」(降攻 30%，持續 2 回合)
//   2. 雙階段戰鬥：一階段（神聖金光）打死後觸發電影感過場動畫，滑至畫面中央變身並砸下「You should Die!!!」紅字，進入二階段（神吞 DoG 風格・紫青星界光束與空間裂隙）
//   3. 雙階段獨立 BGM：一階段由 AudioSystem.pde 自動淡入 BGM_DormGod_P1.wav，進入二階動畫瞬間切換 BGM_DormGod_P2.wav，擊殺動畫自動停歌
//   4. 二階段擊殺動畫：貫穿光束＋崩解爆裂＋白閃＋金白大字「GOD CLEANED!!」，播完自動進入結局劇情
//   5. 強化壓迫感特效：全螢幕暗角威壓、背景巨型旋轉法陣、動態上升星塵、隨機空間裂隙、雷射螢幕震動與閃光
// 美術組預留：一階段立繪讀取 boss_floor5.png，二階段可選加 boss_floor5_phase2.png
// 文本組預留：所有台詞集中於各招式的 logMsg 字串與過場台詞，方便直接修改
// 音訊組預留：請將 BGM_DormGod_P1.wav 與 BGM_DormGod_P2.wav 放入 data/ 資料夾
// ============================================

int dormGodPhase = 1;                  // 1 = 一階段（神人之影）, 2 = 二階段（神吞・真身）
boolean dormGodTransitionDone = false; // 是否已觸發二階段復活
int dormGodTurnCount = 0;

// 被動【神律・禁令】
// 0=無, 1=禁普攻, 2=禁技能, 3=禁物品, 4=禁觀察
int dormGodForbiddenAction = 0;
int playerWeakTurns = 0;               // 玩家「虛弱」剩餘回合（攻擊力 -30%）

// 狀態旗標
boolean dormGodShieldActive = false;   // 神聖護盾（下次受傷 -50%）
boolean dormGodCharging = false;       // 蓄力大招警告

// 視覺橫幅與全螢幕壓迫特效
int dormGodBannerTimer = 0;
String dormGodBannerText = "";
color dormGodBannerCol = color(255, 225, 110);
float dormGodScreenShake = 0;          // 畫面震動強度
float dormGodScreenFlash = 0;          // 全螢幕閃光透明度
color dormGodFlashCol = color(255, 255, 255);

// ============================================
// 二階段電影感過場動畫狀態
// ============================================
boolean dormGodCutsceneActive = false;
int dormGodCutsceneTimer = 0;
final int DORM_GOD_CUTSCENE_TOTAL = 260; // 約 4.3 秒 (60fps)

// ============================================
// 二階段擊殺動畫狀態
// ============================================
boolean dormGodDeathCutsceneActive = false;
int dormGodDeathCutsceneTimer = 0;
final int DORM_GOD_DEATH_TOTAL = 270; // 約 4.5 秒 (60fps)

// 常駐背景星塵
class DormGodAmbientParticle {
  float x, y, vy, size, alpha, phase;
  DormGodAmbientParticle() {
    reset(true);
  }
  void reset(boolean randomY) {
    x = random(0, GAME_W);
    y = randomY ? random(0, GAME_H) : GAME_H + random(10, 80);
    vy = random(0.8, 2.8);
    size = random(2.5, 6.5);
    alpha = random(60, 170);
    phase = random(TWO_PI);
  }
  void update(int phaseMode) {
    y -= vy * (phaseMode == 2 ? 1.8 : 1.0);
    x += sin(frameCount * 0.03 + phase) * (phaseMode == 2 ? 1.4 : 0.6);
    if (y < -20) reset(false);
  }
  void display(color c) {
    float a = alpha * (0.65 + 0.35 * sin(frameCount * 0.08 + phase));
    noStroke();
    fill(red(c), green(c), blue(c), a);
    ellipse(x, y, size, size);
  }
}

ArrayList<DormGodAmbientParticle> dormGodAmbient = new ArrayList<DormGodAmbientParticle>();

// DoG 神吞風格粒子系統
class DormGodFX {
  String kind; // "BEAM", "STAR", "RING", "RIFT", "FEATHER"
  float x, y, vx, vy, size, angle, endX, endY;
  color col;
  int life, maxLife;

  DormGodFX(String kind, float x, float y, float vx, float vy, float size, float angle, color col, int maxLife) {
    this.kind = kind;
    this.x = x; this.y = y;
    this.vx = vx; this.vy = vy;
    this.size = size;
    this.angle = angle;
    this.col = col;
    this.life = maxLife;
    this.maxLife = maxLife;
  }

  void update() {
    x += vx;
    y += vy;
    if (kind.equals("STAR") || kind.equals("FEATHER")) {
      vx *= 0.96;
      vy *= 0.96;
      angle += 0.09;
    }
    life--;
  }

  void display() {
    float t = 1.0 - (float)life / max(1, maxLife);
    float a = constrain(255 * (1.0 - t), 0, 255);
    pushStyle();
    if (kind.equals("BEAM")) {
      float w = size * (1.0 - t * 0.68);
      strokeCap(ROUND);
      stroke(red(col), green(col), blue(col), a * 0.35);
      strokeWeight(w * 2.8);
      line(x, y, endX, endY);
      stroke(red(col), green(col), blue(col), a * 0.85);
      strokeWeight(w * 1.15);
      line(x, y, endX, endY);
      stroke(255, 255, 255, a);
      strokeWeight(max(2, w * 0.38));
      line(x, y, endX, endY);
    } else if (kind.equals("STAR")) {
      pushMatrix();
      translate(x, y);
      rotate(angle);
      noStroke();
      fill(red(col), green(col), blue(col), a);
      beginShape();
      for (int i = 0; i < 8; i++) {
        float r = (i % 2 == 0) ? size : size * 0.28;
        float ang = i * PI / 4.0;
        vertex(cos(ang) * r, sin(ang) * r);
      }
      endShape(CLOSE);
      popMatrix();
    } else if (kind.equals("RING")) {
      noFill();
      stroke(red(col), green(col), blue(col), a);
      strokeWeight(max(2, 12 * (1.0 - t)));
      float d = size * (0.18 + 1.55 * sqrt(t));
      ellipse(x, y, d, d);
    } else if (kind.equals("RIFT")) {
      pushMatrix();
      translate(x, y);
      rotate(angle);
      noFill();
      stroke(red(col), green(col), blue(col), a * 0.55);
      strokeWeight(size * 2.2 * (1.0 - t * 0.45));
      beginShape();
      vertex(-140, 0);
      vertex(-48, -22 * (1.0 - t));
      vertex(48, 22 * (1.0 - t));
      vertex(140, 0);
      endShape();
      stroke(255, 255, 255, a);
      strokeWeight(max(1.5, size * 0.6 * (1.0 - t * 0.5)));
      beginShape();
      vertex(-140, 0);
      vertex(-48, -22 * (1.0 - t));
      vertex(48, 22 * (1.0 - t));
      vertex(140, 0);
      endShape();
      popMatrix();
    } else if (kind.equals("FEATHER")) {
      pushMatrix();
      translate(x, y);
      rotate(angle);
      noStroke();
      fill(red(col), green(col), blue(col), a);
      ellipse(0, 0, size * 1.8, size * 0.45);
      popMatrix();
    }
    popStyle();
  }
}

ArrayList<DormGodFX> dormGodFXList = new ArrayList<DormGodFX>();

void initDormGodAmbient() {
  if (dormGodAmbient.size() > 0) return;
  for (int i = 0; i < 42; i++) {
    dormGodAmbient.add(new DormGodAmbientParticle());
  }
}

void resetDormGodState() {
  dormGodPhase = 1;
  dormGodTransitionDone = false;
  dormGodTurnCount = 0;
  dormGodForbiddenAction = 0;
  playerWeakTurns = 0;
  dormGodShieldActive = false;
  dormGodCharging = false;
  dormGodBannerTimer = 0;
  dormGodBannerText = "";
  dormGodScreenShake = 0;
  dormGodScreenFlash = 0;
  dormGodCutsceneActive = false;
  dormGodCutsceneTimer = 0;
  dormGodDeathCutsceneActive = false;
  dormGodDeathCutsceneTimer = 0;
  dormGodFXList.clear();
  initDormGodAmbient();
}

boolean isDormGodBoss() {
  if (isShopStealBattle || currentNode == null || !currentNode.type.equals("BOSS")) return false;
  return currentFloor == 5 || (enemyName != null && enemyName.contains("宿舍神人"));
}

void triggerDormGodBanner(String txt, color col) {
  dormGodBannerText = txt;
  dormGodBannerCol = col;
  dormGodBannerTimer = 95;
}

void triggerDormGodImpact(float shake, float flashAlpha, color flashCol) {
  dormGodScreenShake = max(dormGodScreenShake, shake);
  dormGodScreenFlash = max(dormGodScreenFlash, flashAlpha);
  dormGodFlashCol = flashCol;
}

String getDormGodForbiddenLabel() {
  if (dormGodForbiddenAction == 1) return "禁止【普攻：揮舞掃把】";
  if (dormGodForbiddenAction == 2) return "禁止【技能：狂暴吸塵器】";
  if (dormGodForbiddenAction == 3) return "禁止【使用背包物品】";
  if (dormGodForbiddenAction == 4) return "禁止【觀察敵情】";
  return "";
}

void rollDormGodForbiddenAction() {
  dormGodForbiddenAction = (int)random(1, 5);
}

String checkDormGodPassiveViolation(int actionCode) {
  if (!isDormGodBoss() || dormGodForbiddenAction == 0) return "";
  if (actionCode == dormGodForbiddenAction) {
    playerWeakTurns = 2;
    triggerDormGodBanner("⚡ 觸犯神律！獲得【虛弱】2回合", color(255, 110, 230));
    triggerDormGodImpact(12, 110, color(255, 80, 220));
    spawnDormGodRing(260 + 140, 120 + 155, 280, color(255, 95, 220));
    spawnDormGodStars(260 + 140, 120 + 155, 22, color(255, 120, 240));
    return "\n* 【神律・禁令懲罰】你違背了「" + getDormGodForbiddenLabel() + "」！被施加【虛弱】（攻擊力 -30%，持續 2 回合）！";
  }
  return "";
}

int applyDormGodIncomingDmg(int rawDmg) {
  int dmg = rawDmg;
  if (playerWeakTurns > 0) {
    dmg = max(1, round(dmg * 0.70));
  }
  if (dormGodShieldActive) {
    dmg = max(1, round(dmg * 0.50));
    dormGodShieldActive = false;
  }
  return dmg;
}

boolean tryTriggerDormGodPhase2() {
  if (!isDormGodBoss() || dormGodTransitionDone) return false;

  dormGodTransitionDone = true;
  dormGodPhase = 2;
  dormGodShieldActive = false;
  dormGodCharging = false;
  enemyMaxHP = endlessHP(280);   // 無限模式二階段也跟著成長
  enemyHP = enemyMaxHP;
  battleWon = false;

  dormGodCutsceneActive = true;
  dormGodCutsceneTimer = 0;

  // 進入二階動畫瞬間切換為 BGM_DormGod_P2.wav
  switchBGMInstant(DORM_GOD_P2_BGM_INDEX);

  triggerDormGodImpact(10, 0, color(255));
  playSFX(SFX_SKILL);
  return true;
}

boolean tryTriggerDormGodDeathCutscene() {
  if (!isDormGodBoss() || !dormGodTransitionDone || dormGodDeathCutsceneActive) return false;
  dormGodDeathCutsceneActive = true;
  dormGodDeathCutsceneTimer = 0;
  dormGodShieldActive = false;
  dormGodCharging = false;
  dormGodForbiddenAction = 0;

  // 擊殺瞬間停止 BGM，強化爆裂音效與淨化氛圍
  stopBGM();

  triggerDormGodImpact(20, 120, color(120, 240, 255));
  playSFX(SFX_SKILL);
  return true;
}

// ============================================
// 特效生成函式
// ============================================
void spawnDormGodBeam(float x1, float y1, float x2, float y2, float thickness, color col) {
  DormGodFX b = new DormGodFX("BEAM", x1, y1, 0, 0, thickness, 0, col, 30);
  b.endX = x2;
  b.endY = y2;
  dormGodFXList.add(b);
}

void spawnDormGodStars(float cx, float cy, int count, color col) {
  for (int i = 0; i < count; i++) {
    float a = random(TWO_PI);
    float sp = random(4, 17);
    dormGodFXList.add(new DormGodFX("STAR", cx, cy, cos(a) * sp, sin(a) * sp,
      random(10, 26), random(TWO_PI), (i % 3 == 0) ? color(255) : col, int(random(35, 70))));
  }
}

void spawnDormGodRing(float cx, float cy, float size, color col) {
  dormGodFXList.add(new DormGodFX("RING", cx, cy, 0, 0, size, 0, col, 34));
}

void spawnDormGodRift(float cx, float cy, int count, color col) {
  for (int i = 0; i < count; i++) {
    dormGodFXList.add(new DormGodFX("RIFT", cx + random(-180, 180), cy + random(-130, 130),
      0, 0, random(5, 11), random(-PI / 3, PI / 3), col, 38));
  }
}

// ============================================
// 每幀繪製全螢幕壓迫光暈、神聖法陣、星塵、禁令 HUD 與粒子
// ============================================
void updateAndDrawDormGodFX() {
  if (!isDormGodBoss()) return;
  initDormGodAmbient();

  float cardW = 280;
  float cardH = 310;
  float stageY = 120;
  float pX = 260;
  float eX = GAME_W - 260 - cardW;
  float eCX = eX + cardW / 2.0;
  float eCY = stageY + cardH / 2.0;
  float pulse = sin(frameCount * (dormGodPhase == 2 ? 0.20 : 0.12)) * 10;

  color auraCol = (dormGodPhase == 1) ? color(255, 220, 100) : color(110, 235, 255);
  color auraCol2 = (dormGodPhase == 1) ? color(255, 150, 45) : color(205, 80, 255);

  pushStyle();

  // 0. 震動偏移（僅影響特效層視覺衝擊，不跑版按鈕）
  pushMatrix();
  if (dormGodScreenShake > 0.2) {
    translate(random(-dormGodScreenShake, dormGodScreenShake), random(-dormGodScreenShake, dormGodScreenShake));
    dormGodScreenShake *= 0.86;
  } else {
    dormGodScreenShake = 0;
  }

  // 1. 全螢幕四周壓迫暗角 + 神威呼吸光
  float vigAlpha = (dormGodPhase == 1 ? 65 : 105) + sin(frameCount * 0.08) * 18;
  noFill();
  stroke(dormGodPhase == 1 ? color(40, 24, 6, vigAlpha) : color(24, 6, 48, vigAlpha));
  strokeWeight(120);
  rect(0, 0, GAME_W, GAME_H);

  // 2. 常駐上升星塵粒子
  for (DormGodAmbientParticle p : dormGodAmbient) {
    p.update(dormGodPhase);
    p.display(dormGodPhase == 2 && random(1) < 0.5 ? auraCol2 : auraCol);
  }

  // 3. 偶發背景空間裂隙（二階段頻率更高）
  int riftChance = (dormGodPhase == 2) ? 45 : 95;
  if (frameCount % riftChance == 0) {
    spawnDormGodRift(eCX + random(-220, 120), eCY + random(-120, 120), 1, auraCol2);
  }

  // 4. Boss 背後巨型雙層反向旋轉神聖／神吞魔法陣
  pushMatrix();
  translate(eCX, eCY);

  // 外層大環
  pushMatrix();
  rotate(frameCount * (dormGodPhase == 2 ? -0.022 : -0.009));
  noFill();
  stroke(red(auraCol), green(auraCol), blue(auraCol), 95);
  strokeWeight(4);
  ellipse(0, 0, 480 + pulse, 480 + pulse);
  stroke(red(auraCol2), green(auraCol2), blue(auraCol2), 75);
  strokeWeight(2);
  for (int i = 0; i < 12; i++) {
    float ang = i * TWO_PI / 12.0;
    line(cos(ang) * 210, sin(ang) * 210, cos(ang) * 245, sin(ang) * 245);
  }
  popMatrix();

  // 內層六芒星陣
  pushMatrix();
  rotate(frameCount * (dormGodPhase == 2 ? 0.032 : 0.015));
  noFill();
  stroke(red(auraCol), green(auraCol), blue(auraCol), 145);
  strokeWeight(3);
  ellipse(0, 0, 360 + pulse * 0.8, 360 + pulse * 0.8);
  stroke(red(auraCol2), green(auraCol2), blue(auraCol2), 140);
  strokeWeight(3);
  for (int k = 0; k < 2; k++) {
    beginShape();
    for (int i = 0; i < 3; i++) {
      float ang = i * TWO_PI / 3.0 + k * PI / 3.0;
      vertex(cos(ang) * 172, sin(ang) * 172);
    }
    endShape(CLOSE);
  }
  popMatrix();

  popMatrix();

  // 5. 神聖護盾
  if (dormGodShieldActive) {
    noFill();
    stroke(255, 230, 120, 210);
    strokeWeight(6);
    rect(eX - 16 - pulse * 0.4, stageY - 16 - pulse * 0.4, cardW + 32 + pulse * 0.8, cardH + 32 + pulse * 0.8, 18);
  }

  // 6. 蓄力大招警告框
  if (dormGodCharging) {
    color wc = (dormGodPhase == 1) ? color(255, 180, 60) : color(220, 75, 255);
    noFill();
    stroke(red(wc), green(wc), blue(wc), 190 + sin(frameCount * 0.42) * 65);
    strokeWeight(7.5);
    rect(eX - 20 - pulse * 0.8, stageY - 20 - pulse * 0.8, cardW + 40 + pulse * 1.6, cardH + 40 + pulse * 1.6, 20);
    fill(wc);
    noStroke();
    textAlign(CENTER, BOTTOM);
    textSize(26);
    text(dormGodPhase == 1 ? "⚠ 蓄力：裂隙審判" : "⚠ 蓄力：宇宙大掃除", eCX, stageY - 28);
  }

  // 7. 玩家虛弱提示框
  if (playerWeakTurns > 0) {
    noFill();
    stroke(230, 90, 220, 185);
    strokeWeight(4.5);
    rect(pX - 10, stageY - 10, cardW + 20, cardH + 20, 14);
  }

  // 8. 招式粒子特效繪製
  for (int i = dormGodFXList.size() - 1; i >= 0; i--) {
    DormGodFX fx = dormGodFXList.get(i);
    fx.update();
    fx.display();
    if (fx.life <= 0) dormGodFXList.remove(i);
  }

  popMatrix();

  // 9. 全螢幕閃光
  if (dormGodScreenFlash > 2) {
    noStroke();
    fill(red(dormGodFlashCol), green(dormGodFlashCol), blue(dormGodFlashCol), dormGodScreenFlash);
    rect(0, 0, GAME_W, GAME_H);
    dormGodScreenFlash *= 0.84;
  } else {
    dormGodScreenFlash = 0;
  }

  // 10. 頂部【神律・禁令】常駐 HUD
  if (dormGodForbiddenAction > 0) {
    float bw = 480;
    float bh = 46;
    float bx = (GAME_W - bw) / 2.0;
    float by = 86;
    fill(18, 12, 32, 235);
    stroke(dormGodPhase == 1 ? color(255, 215, 95) : color(115, 240, 255));
    strokeWeight(3);
    rect(bx, by, bw, bh, 10);
    fill(255, 235, 165);
    noStroke();
    textAlign(CENTER, CENTER);
    textSize(21);
    text("✦ 神律禁令：" + getDormGodForbiddenLabel(), GAME_W / 2.0, by + bh / 2.0 - 1);
  }

  // 11. 招式大字橫幅
  if (dormGodBannerTimer > 0 && !dormGodBannerText.isEmpty()) {
    dormGodBannerTimer--;
    float a = constrain(map(dormGodBannerTimer, 0, 22, 0, 255), 0, 255);
    float bw = 640;
    float bh = 62;
    float bx = (GAME_W - bw) / 2.0;
    float by = 142;
    fill(12, 12, 24, a * 0.92);
    stroke(red(dormGodBannerCol), green(dormGodBannerCol), blue(dormGodBannerCol), a);
    strokeWeight(3.5);
    rect(bx, by, bw, bh, 12);
    fill(red(dormGodBannerCol), green(dormGodBannerCol), blue(dormGodBannerCol), a);
    noStroke();
    textAlign(CENTER, CENTER);
    textSize(29);
    text(dormGodBannerText, GAME_W / 2.0, by + bh / 2.0 - 2);
  }

  popStyle();
}

// ============================================
// 結算宿舍神人回合
// ============================================
void executeDormGodTurn() {
  dormGodTurnCount++;
  if (playerWeakTurns > 0) playerWeakTurns--;

  float cardW = 280;
  float stageY = 120;
  float pCX = 260 + cardW / 2.0;
  float pCY = stageY + 155;
  float eCX = GAME_W - 260 - cardW / 2.0;
  float eCY = stageY + 155;

  String logMsg = "";
  int dmg = 0;
  boolean triggerLunge = true;

  if (dormGodPhase == 1) {
    if (dormGodCharging) {
      dormGodCharging = false;
      dmg = (int)random(26, 33);
      triggerDormGodBanner("【裂隙審判】", color(255, 215, 90));
      triggerDormGodImpact(18, 165, color(255, 220, 110));
      spawnDormGodBeam(eCX, eCY, pCX, pCY, 48, color(255, 210, 80));
      spawnDormGodRift(pCX, pCY, 5, color(255, 220, 110));
      spawnDormGodStars(pCX, pCY, 30, color(255, 235, 140));
      logMsg = "* 【裂隙審判】「" + enemyName + "」舉起金色馬桶刷劈開空氣，聖光如雷霆落下！\n* 造成了 " + (godMode ? 0 : dmg) + " 點神聖傷害！";
    } else {
      int roll = dormGodTurnCount % 4;
      if (roll == 1) {
        dmg = (int)random(14, 19);
        triggerDormGodBanner("【聖刷洗禮】", color(255, 225, 120));
        triggerDormGodImpact(8, 70, color(255, 230, 120));
        spawnDormGodStars(pCX, pCY, 22, color(255, 230, 120));
        spawnHitFX(pCX, pCY, color(255, 220, 100), 2, true, HIT_FX_DELAY);
        logMsg = "* 【聖刷洗禮】神聖的光芒附著在馬桶刷上，橫掃而來！\n* 造成了 " + (godMode ? 0 : dmg) + " 點傷害！";
      } else if (roll == 2) {
        dmg = (int)random(12, 16);
        int enLoss = 18;
        if (!godMode) playerEnergy = max(0, playerEnergy - enLoss);
        triggerDormGodBanner("【秩序裁決】-" + enLoss + " 能量", color(255, 195, 85));
        triggerDormGodImpact(10, 95, color(255, 200, 80));
        spawnDormGodBeam(pCX, 40, pCX, pCY + 80, 32, color(255, 200, 75));
        logMsg = "* 【秩序裁決】天降神聖光柱制裁你的雜念！\n* 造成 " + (godMode ? 0 : dmg) + " 點傷害，並剝奪了 " + (godMode ? 0 : enLoss) + " 點能量！";
      } else if (roll == 3) {
        triggerLunge = false;
        dormGodShieldActive = true;
        triggerDormGodBanner("【聖潔庇護】減傷 50%", color(255, 235, 150));
        spawnDormGodRing(eCX, eCY, 380, color(255, 225, 110));
        logMsg = "* 【聖潔庇護】「" + enemyName + "」展開金色六芒星屏障！\n* 下一次受到的傷害將減半（50%）。";
      } else {
        triggerLunge = false;
        dormGodCharging = true;
        triggerDormGodBanner("⚠ 蓄力：裂隙審判", color(255, 150, 75));
        triggerDormGodImpact(8, 60, color(255, 180, 60));
        spawnDormGodRift(eCX, eCY, 4, color(255, 210, 80));
        logMsg = "* 「" + enemyName + "」的身影開始與空間重疊，金光劇烈匯聚……\n* （警告：下回合將發動【裂隙審判】26~32 傷害！）";
      }
    }
  } else {
    if (dormGodCharging) {
      dormGodCharging = false;
      dmg = (int)random(34, 43);
      triggerDormGodBanner("✦【宇宙大掃除】✦", color(90, 245, 255));
      triggerDormGodImpact(26, 200, color(120, 240, 255));
      spawnDormGodBeam(GAME_W, pCY - 50, 0, pCY + 50, 62, color(190, 85, 255));
      spawnDormGodBeam(0, pCY - 130, GAME_W, pCY + 130, 38, color(80, 245, 255));
      spawnDormGodRing(pCX, pCY, 560, color(90, 245, 255));
      spawnDormGodStars(pCX, pCY, 48, color(140, 245, 255));
      logMsg = "* 【宇宙大掃除】紫青色的次元光網吞沒了整個走廊！\n* 造成了 " + (godMode ? 0 : dmg) + " 點神吞級毀滅傷害！";
    } else {
      int roll = dormGodTurnCount % 4;
      if (roll == 1) {
        dmg = (int)random(18, 24);
        triggerDormGodBanner("【星界貫穿雷射】", color(85, 240, 255));
        triggerDormGodImpact(14, 120, color(85, 240, 255));
        spawnDormGodBeam(eCX, eCY, 0, pCY, 44, color(85, 240, 255));
        spawnDormGodRift(pCX, pCY, 4, color(210, 90, 255));
        logMsg = "* 【星界貫穿雷射】神吞級別的紫青能量束直擊而來！\n* 造成了 " + (godMode ? 0 : dmg) + " 點傷害！";
      } else if (roll == 2) {
        dmg = (int)random(15, 21);
        int enLoss = 20;
        if (!godMode) playerEnergy = max(0, playerEnergy - enLoss);
        triggerDormGodBanner("【萬物歸墟・馬桶刷風暴】", color(210, 95, 255));
        triggerDormGodImpact(12, 100, color(210, 95, 255));
        spawnDormGodStars(pCX, pCY, 32, color(210, 105, 255));
        spawnHitFX(pCX, pCY, color(180, 90, 255), 2, true, HIT_FX_DELAY);
        logMsg = "* 【萬物歸墟】無數殘影揮舞神聖馬桶刷席捲而過！\n* 造成 " + (godMode ? 0 : dmg) + " 點傷害，並吞噬了 " + (godMode ? 0 : enLoss) + " 點能量！";
      } else if (roll == 3) {
        triggerLunge = false;
        int heal = min(25, enemyMaxHP - enemyHP);
        enemyHP += heal;
        dormGodShieldActive = true;
        triggerDormGodBanner("【禁忌宣判】+" + heal + " HP & 護盾", color(195, 110, 255));
        spawnDormGodRing(eCX, eCY, 440, color(200, 95, 255));
        logMsg = "* 【禁忌宣判】「" + enemyName + "」改寫了戰鬥規則，回復 " + heal + " HP 並獲得神聖護盾！";
      } else {
        triggerLunge = false;
        dormGodCharging = true;
        triggerDormGodBanner("⚠ 蓄力：宇宙大掃除", color(255, 85, 225));
        triggerDormGodImpact(10, 80, color(255, 85, 225));
        spawnDormGodRift(GAME_W / 2.0, stageY + 150, 9, color(90, 245, 255));
        logMsg = "* 整座宿舍的現實開始崩解，紫青色的光網正在鎖定你……\n* （警告：下回合將發動【宇宙大掃除】34~42 毀滅傷害！）";
      }
    }
  }

  rollDormGodForbiddenAction();
  logMsg += "\n* ✦ 新的神律禁令已生效：" + getDormGodForbiddenLabel() + "！";

  if (triggerLunge) {
    triggerAttackAnim(2);
    playerShakeTimer = 22;
    playSFX(SFX_HIT);
    if (godMode) {
      playerHP = maxHP;
      playerEnergy = maxEnergy;
      spawnDamagePopup(pCX, stageY + 60, 0, color(255, 215, 0));
      spawnPlayerHurtFX(pCX, pCY, HIT_FX_DELAY);
    } else {
      dmg = applySkillDefense(dmg);
      playerHP = max(0, playerHP - dmg);
      spawnDamagePopup(pCX, stageY + 60, dmg, dormGodPhase == 2 ? color(135, 240, 255) : color(255, 95, 95));
      spawnPlayerHurtFX(pCX, pCY, HIT_FX_DELAY);
    }
  } else {
    playSFX(SFX_SKILL);
  }

  currentDialogue = logMsg;
  if (playerHP <= 0) {
    currentDialogue += "\n* 你的體力耗盡了...";
  }
  battleState = BattleState.ENEMY_MSG;
}

// ============================================
// 電影感二階段過場動畫（回傳 true 代表正在播放，需暫停一般戰鬥操作）
// ============================================
boolean updateAndDrawDormGodCutscene() {
  if (!dormGodCutsceneActive) return false;

  dormGodCutsceneTimer++;
  int t = dormGodCutsceneTimer;

  float cardW = 280;
  float cardH = 310;
  float stageY = 120;
  float origX = GAME_W - 260 - cardW;
  float centerX = (GAME_W - cardW) / 2.0;
  float centerY = (GAME_H - cardH) / 2.0 - 40;
  float bossCX = centerX + cardW / 2.0;
  float bossCY = centerY + cardH / 2.0;

  pushStyle();

  // 背景壓暗
  float dimAlpha = constrain(map(t, 0, 35, 0, 215), 0, 215);
  noStroke();
  fill(6, 4, 14, dimAlpha);
  rect(0, 0, GAME_W, GAME_H);

  // 電影感震動偏移
  pushMatrix();
  float shake = 0;
  if (t >= 60 && t < 120) shake = map(t, 60, 120, 2, 11);
  else if (t >= 120 && t < 175) shake = map(t, 120, 175, 22, 6);
  else if (t >= 175 && t < 215) shake = map(t, 175, 215, 16, 2);
  if (shake > 0.2) translate(random(-shake, shake), random(-shake, shake));

  // 計算 Boss 位置：0~60 滑到中央，60~230 停在中央，230~260 滑回右側
  float bx = centerX;
  float by = centerY;
  if (t < 60) {
    float p = t / 60.0;
    float ease = 1 - pow(1 - p, 3);
    bx = lerp(origX, centerX, ease);
    by = lerp(stageY, centerY, ease);
  } else if (t > 230) {
    float p = (t - 230) / 30.0;
    float ease = p * p;
    bx = lerp(centerX, origX, ease);
    by = lerp(centerY, stageY, ease);
  }

  // 階段 2 (60~120)：能量聚集 + 裂隙警告
  if (t >= 60 && t < 120) {
    float r = map(t, 60, 120, 420, 90);
    noFill();
    stroke(195, 85, 255, 180);
    strokeWeight(4);
    ellipse(bossCX, bossCY, r, r);
    stroke(85, 240, 255, 150);
    strokeWeight(2.5);
    ellipse(bossCX, bossCY, r * 0.72, r * 0.72);
    if (t % 12 == 0) spawnDormGodRift(bossCX, bossCY, 2, color(210, 90, 255));
  }

  // 階段 3 (t == 120)：變身瞬間爆發出神吞雷射與星爆
  if (t == 120) {
    playSFX(SFX_SKILL);
    triggerDormGodImpact(24, 240, color(255, 255, 255));
    spawnDormGodRing(bossCX, bossCY, 760, color(195, 90, 255));
    spawnDormGodRing(bossCX, bossCY, 540, color(80, 245, 255));
    spawnDormGodBeam(0, bossCY - 140, GAME_W, bossCY + 140, 42, color(190, 85, 255));
    spawnDormGodBeam(GAME_W, bossCY - 110, 0, bossCY + 110, 32, color(80, 245, 255));
    spawnDormGodStars(bossCX, bossCY, 55, color(120, 240, 255));
    spawnDormGodRift(bossCX, bossCY, 8, color(210, 95, 255));
  }

  // 變身後背後展開紫青色六芒星陣
  if (t >= 120) {
    pushMatrix();
    translate(bossCX, bossCY);
    rotate(frameCount * 0.04);
    noFill();
    stroke(90, 240, 255, 175);
    strokeWeight(4);
    ellipse(0, 0, 420, 420);
    stroke(205, 80, 255, 165);
    strokeWeight(3.5);
    for (int k = 0; k < 2; k++) {
      beginShape();
      for (int i = 0; i < 3; i++) {
        float ang = i * TWO_PI / 3.0 + k * PI / 3.0;
        vertex(cos(ang) * 200, sin(ang) * 200);
      }
      endShape(CLOSE);
    }
    popMatrix();
  }

  // 畫出目前招式粒子
  for (int i = dormGodFXList.size() - 1; i >= 0; i--) {
    DormGodFX fx = dormGodFXList.get(i);
    fx.update();
    fx.display();
    if (fx.life <= 0) dormGodFXList.remove(i);
  }

  // 繪製置中的 Boss 立繪（變身瞬間微微放大）
  float scaleFactor = (t >= 120 && t <= 230) ? 1.18 : 1.0;
  float dw = cardW * scaleFactor;
  float dh = cardH * scaleFactor;
  float dx = bx - (dw - cardW) / 2.0;
  float dy = by - (dh - cardH) / 2.0;
  drawEnemySprite(dx, dy, dw, dh);

  popMatrix();

  // 變身白閃
  if (t >= 120 && t < 150) {
    float flashA = map(t, 120, 150, 245, 0);
    noStroke();
    fill(235, 220, 255, flashA);
    rect(0, 0, GAME_W, GAME_H);
  }

  // 電影上下寬螢幕黑邊
  float barH = 115;
  if (t < 30) barH = map(t, 0, 30, 0, 115);
  else if (t > 230) barH = map(t, 230, 260, 115, 0);
  noStroke();
  fill(0);
  rect(0, 0, GAME_W, barH);
  rect(0, GAME_H - barH, GAME_W, barH);

  // 階段 4 (160~245)：血紅色震撼大字 "You should Die!!!"
  if (t >= 160 && t < 245) {
    float txtAlpha = (t < 225) ? 255 : map(t, 225, 245, 255, 0);
    float popScale = (t < 172) ? map(t, 160, 172, 2.2, 1.0) : 1.0;
    float tx = GAME_W / 2.0 + random(-4, 4);
    float ty = GAME_H / 2.0 + 185 + random(-3, 3);

    pushMatrix();
    translate(tx, ty);
    scale(popScale);
    textAlign(CENTER, CENTER);
    textSize(108);

    // 血紅外發光描邊
    fill(180, 0, 20, txtAlpha * 0.55);
    text("You should Die!!!", -5, 0);
    text("You should Die!!!", 5, 0);
    text("You should Die!!!", 0, -5);
    text("You should Die!!!", 0, 5);

    // 黑色立體陰影
    fill(0, txtAlpha * 0.9);
    text("You should Die!!!", 4, 6);

    // 亮紅主字
    fill(255, 30, 45, txtAlpha);
    text("You should Die!!!", 0, 0);
    popMatrix();
  }

  popStyle();

  // 動畫結束，進入二階段正式對話
  if (t >= DORM_GOD_CUTSCENE_TOTAL) {
    dormGodCutsceneActive = false;
    dormGodCutsceneTimer = 0;
    triggerDormGodBanner("✦ 第二階段覺醒：神吞・宿舍真神 ✦", color(90, 240, 255));
    currentDialogue = "* 「You should Die!!!」\n"
      + "* 空間被紫青色的裂隙撕開——【第二階段：神吞・宿舍真神】降臨！（HP 回復並強化至 " + enemyMaxHP + "）";
    battleState = BattleState.ENEMY_MSG;
  }

  return true;
}

// ============================================
// 電影感擊殺動畫（回傳 true 代表正在播放）
// ============================================
boolean updateAndDrawDormGodDeathCutscene() {
  if (!dormGodDeathCutsceneActive) return false;

  dormGodDeathCutsceneTimer++;
  int t = dormGodDeathCutsceneTimer;

  float cardW = 280;
  float cardH = 310;
  float stageY = 120;
  float bossX = GAME_W - 260 - cardW;
  float bossCX = bossX + cardW / 2.0;
  float bossCY = stageY + cardH / 2.0;

  pushStyle();

  // 背景壓暗
  float dimAlpha = constrain(map(t, 0, 35, 0, 200), 0, 200);
  noStroke();
  fill(6, 4, 14, dimAlpha);
  rect(0, 0, GAME_W, GAME_H);

  // 震動偏移
  pushMatrix();
  float shake = 0;
  if (t < 60) shake = map(t, 0, 60, 4, 18);
  else if (t < 140) shake = map(t, 60, 140, 24, 10);
  else if (t < 190) shake = map(t, 140, 190, 16, 2);
  if (shake > 0.2) translate(random(-shake, shake), random(-shake, shake));

  // 階段 1~2 (t < 140)：持續爆發空間裂隙與貫穿光束
  if (t < 135) {
    if (t % 10 == 0) {
      spawnDormGodRift(bossCX + random(-90, 90), bossCY + random(-90, 90), 2, color(210, 95, 255));
    }
    if (t == 65 || t == 85 || t == 105 || t == 125) {
      float rx = random(0, GAME_W);
      float ry = random(0, GAME_H);
      color bc = (t % 20 == 0) ? color(85, 245, 255) : color(205, 85, 255);
      spawnDormGodBeam(rx, ry, bossCX + random(-40, 40), bossCY + random(-40, 40), 28, bc);
      spawnDormGodStars(bossCX, bossCY, 18, bc);
      playSFX(SFX_HIT);
    }
  }

  // 階段 3 (t == 140)：終極淨化爆裂
  if (t == 140) {
    playSFX(SFX_SKILL);
    triggerDormGodImpact(28, 255, color(255, 255, 255));
    spawnDormGodRing(bossCX, bossCY, 820, color(255, 235, 140));
    spawnDormGodRing(bossCX, bossCY, 580, color(90, 245, 255));
    spawnDormGodStars(bossCX, bossCY, 65, color(255, 240, 170));
  }

  // 繪製 Boss 崩解（0~140 劇烈抖動，140 後縮小消散）
  if (t < 165) {
    float scaleF = (t < 140) ? 1.0 : map(t, 140, 165, 1.0, 0.1);
    float dw = cardW * scaleF;
    float dh = cardH * scaleF;
    float dx = bossCX - dw / 2.0 + (t < 140 ? random(-8, 8) : 0);
    float dy = bossCY - dh / 2.0 + (t < 140 ? random(-6, 6) : 0);
    if (t < 140 && (t / 3) % 2 == 0) {
      tint(255, 140, 255, 210);
    } else if (t >= 140) {
      tint(255, 255, 255, map(t, 140, 165, 220, 0));
    }
    drawEnemySprite(dx, dy, dw, dh);
    noTint();
  }

  // 粒子特效繪製
  for (int i = dormGodFXList.size() - 1; i >= 0; i--) {
    DormGodFX fx = dormGodFXList.get(i);
    fx.update();
    fx.display();
    if (fx.life <= 0) dormGodFXList.remove(i);
  }

  popMatrix();

  // 終極白閃
  if (t >= 140 && t < 175) {
    float flashA = map(t, 140, 175, 255, 0);
    noStroke();
    fill(255, 250, 230, flashA);
    rect(0, 0, GAME_W, GAME_H);
  }

  // 電影上下寬螢幕黑邊
  float barH = 115;
  if (t < 30) barH = map(t, 0, 30, 0, 115);
  else if (t > 240) barH = map(t, 240, 270, 115, 0);
  noStroke();
  fill(0);
  rect(0, 0, GAME_W, barH);
  rect(0, GAME_H - barH, GAME_W, barH);

  // 終極擊殺大字 "GOD CLEANED!!"
  if (t >= 155 && t < 255) {
    float txtAlpha = (t < 235) ? 255 : map(t, 235, 255, 255, 0);
    float popScale = (t < 168) ? map(t, 155, 168, 2.1, 1.0) : 1.0;

    pushMatrix();
    translate(GAME_W / 2.0, GAME_H / 2.0);
    scale(popScale);
    textAlign(CENTER, CENTER);
    textSize(104);

    // 金色外發光
    fill(255, 185, 40, txtAlpha * 0.55);
    text("GOD CLEANED!!", -5, 0);
    text("GOD CLEANED!!", 5, 0);
    text("GOD CLEANED!!", 0, -5);
    text("GOD CLEANED!!", 0, 5);

    // 黑色陰影
    fill(0, txtAlpha * 0.9);
    text("GOD CLEANED!!", 4, 6);

    // 純白亮金主字
    fill(255, 250, 210, txtAlpha);
    text("GOD CLEANED!!", 0, 0);
    popMatrix();
  }

  popStyle();

  // 動畫結束 -> 自動結算勝利並進入結局
  if (t >= DORM_GOD_DEATH_TOTAL) {
    dormGodDeathCutsceneActive = false;
    dormGodDeathCutsceneTimer = 0;
    battleWon = true;
    handleBossDefeat();
  }

  return true;
}
