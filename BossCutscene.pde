// ============================================
// BossCutscene.pde - 第 1~4 層關底的入場／擊殺動畫，宿舍神人的入場動畫
// 播放期間不能操作（60 = 約 1 秒）
// ============================================
final int BOSS_INTRO_TOTAL = 210;
final int BOSS_DEATH_TOTAL = 210;
final int GOD_INTRO_TOTAL = 300;

boolean bossIntroActive = false;
boolean bossDeathActive = false;
int bossCutTimer = 0;

// 依序對應第 1~5 層（索引 = currentFloor - 1）
final String[] BOSS_INTRO_LINES = {
  "紙箱山開始搖晃……有東西醒過來了",
  "排水孔深處傳來咕嚕咕嚕的聲音",
  "塵封多年的濾網，吐出了第一口寒氣",
  "便當盒一個接一個打開了蓋子",
  "「凡塵俗物，也敢打擾本座躺平？」"
};
final String[] BOSS_DEATH_LINES = {
  "全部壓扁、分類、回收！",
  "水流通了！",
  "濾網煥然一新！",
  "書桌重見天日！"
};

void resetBossCutscene() {
  bossIntroActive = false;
  bossDeathActive = false;
  bossCutTimer = 0;
}

boolean isFloorBossNode() {
  return !isShopStealBattle && currentNode != null && currentNode.type.equals("BOSS")
    && currentFloor >= 1 && currentFloor <= 4;
}

void startBossIntro() {
  bossIntroActive = true;
  bossCutTimer = 0;
  playSFX(SFX_ERROR);
}

void startBossDeath() {
  bossDeathActive = true;
  bossCutTimer = 0;
  playSFX(SFX_SKILL);
}

boolean updateAndDrawBossCutscene() {
  if (bossIntroActive) {
    bossCutTimer++;
    if (currentFloor == 5) drawGodIntro(bossCutTimer);
    else drawFloorBossIntro(bossCutTimer);
    if (bossCutTimer >= (currentFloor == 5 ? GOD_INTRO_TOTAL : BOSS_INTRO_TOTAL)) bossIntroActive = false;
    return true;
  }
  if (bossDeathActive) {
    drawFloorBossDeath(++bossCutTimer);
    if (bossCutTimer >= BOSS_DEATH_TOTAL) {
      bossDeathActive = false;
      handleBossDefeat();
    }
    return true;
  }
  return false;
}

color bossThemeColor() {
  if (currentFloor == 1) return color(235, 205, 135);
  if (currentFloor == 2) return color(120, 220, 150);
  if (currentFloor == 3) return color(130, 215, 255);
  if (currentFloor == 4) return color(240, 165, 70);
  return color(255, 230, 130);
}

// 各層主題碎片：紙屑、黏液泡、冰晶、湯汁與飯粒
void drawBossDebris(float x, float y, float s, float spin) {
  color c = bossThemeColor();
  pushMatrix();
  translate(x, y);
  rotate(spin);
  if (currentFloor == 1) {
    noStroke();
    fill(c);
    rect(-s, -s * 0.6, s * 2, s * 1.2);
    fill(160, 120, 70);
    rect(-s, -2, s * 2, 4);
  } else if (currentFloor == 2) {
    noStroke();
    fill(red(c), green(c), blue(c), 210);
    ellipse(0, 0, s * 1.8, s * 1.8);
    fill(255, 180);
    ellipse(-s * 0.3, -s * 0.3, s * 0.5, s * 0.5);
  } else if (currentFloor == 3) {
    stroke(c);
    strokeWeight(4);
    for (int i = 0; i < 3; i++) {
      line(-s, 0, s, 0);
      rotate(PI / 3);
    }
  } else {
    noStroke();
    fill(c);
    ellipse(0, 0, s * 2.2, s * 1.3);
    fill(250, 245, 225);
    ellipse(s * 0.9, -s * 0.5, s * 0.8, s * 0.5);
  }
  popMatrix();
}

void drawFloorBossIntro(int t) {
  float cx = GAME_W / 2.0, cy = 500;
  color c = bossThemeColor();
  pushStyle();
  pushMatrix();
  noStroke();
  fill(8, 8, 12, min(240, t * 14));
  rect(0, 80, GAME_W, GAME_H - 80);

  if (t == 80) playSFX(SFX_HIT);
  float shake = (t >= 80 && t < 115) ? (115 - t) * 0.6 : (t < 80 ? t * 0.06 : 0);
  translate(random(-shake, shake), random(-shake, shake));

  // 主題碎片由下往上飄
  for (int i = 0; i < 45; i++) {
    float x = (i * 397) % GAME_W;
    float y = GAME_H - ((t * (3 + i % 5) + i * 131) % (GAME_H - 80));
    drawBossDebris(x, y, 10 + i % 4 * 4, t * 0.04 + i);
  }

  if (t >= 40) {
    // 由地面升起，80 幀時定位
    float p = constrain((t - 40) / 40.0, 0, 1);
    noFill();
    for (int i = 0; i < 3 && t >= 80; i++) {
      float r = (t - 80 - i * 10) * 24;
      if (r > 0) {
        stroke(red(c), green(c), blue(c), max(0, 255 - r * 0.2));
        strokeWeight(10);
        ellipse(cx, cy, r, r);
      }
    }
    drawAuntiePortrait(cx, lerp(GAME_H + 300, cy, p * p * (3 - 2 * p)), 580, 0, 255);
  }

  if (t >= 90) {
    float a = min(255, (t - 90) * 14);
    noStroke();
    fill(10, 8, 14, a * 0.85);
    rect(0, 790, GAME_W, 200);
    drawOutlinedTitle("第 " + currentFloor + " 層守關者　" + enemyName, cx, 850, 68, c, a);
    drawOutlinedTitle(BOSS_INTRO_LINES[currentFloor - 1], cx, 940, 34, color(255), a);
  }
  popMatrix();
  popStyle();
}

void drawFloorBossDeath(int t) {
  float cx = GAME_W / 2.0, cy = 500;
  color c = bossThemeColor();
  pushStyle();
  pushMatrix();
  noStroke();
  fill(8, 8, 12, min(230, t * 12));
  rect(0, 80, GAME_W, GAME_H - 80);

  if (t == 40 || t == 70) playSFX(SFX_HIT);
  if (t == 110) playSFX(SFX_BUY);

  if (t < 110) {
    float shake = 3 + t * 0.18;
    drawAuntiePortrait(cx + random(-shake, shake), cy + random(-shake, shake), 580, 0, 255);
    for (int i = 0; i < 8; i++) {
      int age = t - 20 - i * 11;
      if (age < 0 || age > 22) continue;
      float bx = cx + cos(i * 2.4) * 180;
      float by = cy + sin(i * 2.4) * 200;
      noFill();
      stroke(red(c), green(c), blue(c), 255 - age * 11);
      strokeWeight(12);
      ellipse(bx, by, age * 15, age * 15);
    }
  } else {
    int k = t - 110;
    // 壓扁下沉並淡出
    float p = constrain(k / 30.0, 0, 1);
    if (p < 1) {
      pushMatrix();
      translate(cx, cy + 290);
      scale(1 + p * 0.8, 1 - p * 0.9);
      drawAuntiePortrait(0, -290, 580, 0, 255 * (1 - p));
      popMatrix();
    }
    for (int i = 0; i < 70; i++) {
      float a = i * 2.39996;
      float sp = 7 + (i % 7) * 2.4;
      drawBossDebris(cx + cos(a) * sp * k, cy + sin(a) * sp * k + 0.2 * k * k, 14 + i % 3 * 6, k * 0.15 + i);
    }
    if (k >= 25) {
      float a = min(255, (k - 25) * 14);
      drawOutlinedTitle("清理完畢！", cx, 500, 130, c, a);
      drawOutlinedTitle(BOSS_DEATH_LINES[currentFloor - 1], cx, 660, 40, color(255), a);
    }
    if (k < 16) {
      noStroke();
      fill(255, map(k, 0, 16, 240, 0));
      rect(0, 80, GAME_W, GAME_H - 80);
    }
  }
  popMatrix();
  popStyle();
}

void drawGodIntro(int t) {
  float cx = GAME_W / 2.0, cy = 500;
  color gold = color(255, 230, 130);
  pushStyle();
  pushMatrix();
  noStroke();
  fill(4, 4, 10, min(250, t * 10));
  rect(0, 80, GAME_W, GAME_H - 80);

  if (t == 60) playSFX(SFX_SKILL);
  if (t == 150) playSFX(SFX_HIT);
  float shake = (t >= 150 && t < 195) ? (195 - t) * 0.6 : 0;
  translate(random(-shake, shake), random(-shake, shake));

  // 聖光柱從天而降
  if (t >= 45) {
    float w = min(520, (t - 45) * 9);
    noStroke();
    for (int i = 3; i >= 1; i--) {
      fill(255, 235, 160, 28);
      rect(cx - w * i / 3.0, 80, w * i / 1.5, GAME_H - 80);
    }
  }
  // 光點上升
  noStroke();
  for (int i = 0; i < 60; i++) {
    float x = (i * 613) % GAME_W;
    float y = GAME_H - ((t * (2 + i % 4) + i * 97) % (GAME_H - 80));
    fill(255, 240, 180, 120 + sin(t * 0.2 + i) * 100);
    ellipse(x, y, 4 + i % 3 * 3, 4 + i % 3 * 3);
  }
  // 旋轉光環
  if (t >= 70) {
    float a = min(200, (t - 70) * 4);
    stroke(255, 220, 110, a);
    strokeWeight(7);
    noFill();
    ellipse(cx, cy, 700, 700);
    ellipse(cx, cy, 800, 800);
    for (int i = 0; i < 16; i++) {
      float r = i * TWO_PI / 16 + t * 0.012;
      line(cx + cos(r) * 400, cy + sin(r) * 400, cx + cos(r) * 520, cy + sin(r) * 520);
    }
    float p = constrain((t - 70) / 80.0, 0, 1);
    drawAuntiePortrait(cx, lerp(-200, cy + sin(t * 0.06) * 12, p * (2 - p)), 620, 0, 255 * p);
  }
  if (t >= 150) {
    noFill();
    for (int i = 0; i < 4; i++) {
      float r = (t - 150 - i * 9) * 28;
      if (r > 0) {
        stroke(255, 240, 170, max(0, 255 - r * 0.18));
        strokeWeight(12);
        ellipse(cx, cy, r, r);
      }
    }
    float a = min(255, (t - 150) * 10);
    noStroke();
    fill(10, 8, 14, a * 0.85);
    rect(0, 790, GAME_W, 200);
    drawOutlinedTitle("【最終 BOSS】傳說中的宿舍神人", cx, 850, 74, gold, a);
    drawOutlinedTitle(BOSS_INTRO_LINES[4], cx, 942, 36, color(255), a);
    if (t < 168) {
      fill(255, 245, 200, map(t, 150, 168, 240, 0));
      rect(0, 80, GAME_W, GAME_H - 80);
    }
  }
  popMatrix();
  popStyle();
}
