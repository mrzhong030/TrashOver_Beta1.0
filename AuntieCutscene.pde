// ============================================
// AuntieCutscene.pde - 福利社阿姨的開場動畫與擊殺動畫
// 播放期間不能操作；想改長度調下面兩個數字（60 = 1 秒）
// ============================================
final int AUNTIE_INTRO_TOTAL = 240;
final int AUNTIE_DEATH_TOTAL = 260;

boolean auntieIntroActive = false;
boolean auntieDeathActive = false;
int auntieCutTimer = 0;

void resetAuntieCutscene() {
  auntieIntroActive = false;
  auntieDeathActive = false;
  auntieCutTimer = 0;
  resetBossCutscene();
}

void startAuntieIntro() {
  auntieIntroActive = true;
  auntieCutTimer = 0;
  playSFX(SFX_ERROR);
}

void startAuntieDeath() {
  auntieDeathActive = true;
  auntieCutTimer = 0;
  playSFX(SFX_SKILL);
}

// 在 drawBattleUI() 最後呼叫；回傳 true 代表正在播放
boolean updateAndDrawAuntieCutscene() {
  if (auntieIntroActive) {
    drawAuntieIntro(++auntieCutTimer);
    if (auntieCutTimer >= AUNTIE_INTRO_TOTAL) auntieIntroActive = false;
    return true;
  }
  if (auntieDeathActive) {
    drawAuntieDeath(++auntieCutTimer);
    if (auntieCutTimer >= AUNTIE_DEATH_TOTAL) {
      auntieDeathActive = false;
      handleBossDefeat();
    }
    return true;
  }
  return false;
}

void drawAuntiePortrait(float cx, float cy, float size, float angle, float alpha) {
  PImage img = getEnemyImage(enemyName);
  pushMatrix();
  pushStyle();
  translate(cx, cy);
  rotate(angle);
  imageMode(CENTER);
  if (img != null) {
    tint(255, alpha);
    image(img, 0, 0, size * 0.9, size);
  } else {
    rectMode(CENTER);
    noStroke();
    fill(150, 50, 60, alpha);
    rect(0, 0, size * 0.9, size, 16);
  }
  popStyle();
  popMatrix();
}

void drawOutlinedTitle(String s, float x, float y, float size, color c, float alpha) {
  textAlign(CENTER, CENTER);
  textSize(size);
  fill(0, alpha);
  text(s, x - 4, y);
  text(s, x + 4, y);
  text(s, x, y - 4);
  text(s, x + 4, y + 6);
  fill(red(c), green(c), blue(c), alpha);
  text(s, x, y);
}

void drawAuntieIntro(int t) {
  float cx = GAME_W / 2.0, cy = 500;
  pushStyle();
  pushMatrix();
  noStroke();
  fill(12, 4, 8, min(240, t * 12));
  rect(0, 80, GAME_W, GAME_H - 80);

  // 第一段：警報條從兩側滑入
  if (t < 100) {
    float slide = constrain(t / 25.0, 0, 1);
    float a = 170 + sin(t * 0.35) * 85;
    fill(200, 25, 45, a);
    rect(-GAME_W * (1 - slide), 300, GAME_W, 90);
    rect(GAME_W * (1 - slide), 700, GAME_W, 90);
    drawOutlinedTitle("⚠ WARNING ⚠", cx, 540, 110, color(255, 80, 80), a);
    fill(255, 225, 120);
    textSize(34);
    text("福利社監視器偵測到可疑行為", cx, 640);
  } else {
    // 第二段：阿姨由遠而近砸下來
    int k = t - 100;
    if (k == 18) {
      playSFX(SFX_HIT);
    }
    float shake = (k >= 18 && k < 55) ? (55 - k) * 0.6 : 0;
    translate(random(-shake, shake), random(-shake, shake));

    // 放射線
    stroke(255, 60, 70, 90);
    strokeWeight(14);
    for (int i = 0; i < 24; i++) {
      float a = i * TWO_PI / 24 + t * 0.008;
      line(cx + cos(a) * 280, cy + sin(a) * 280, cx + cos(a) * 1300, cy + sin(a) * 1300);
    }
    // 衝擊波
    if (k >= 18) {
      noFill();
      for (int i = 0; i < 3; i++) {
        float r = (k - 18 - i * 9) * 26;
        if (r > 0) {
          stroke(255, 215, 80, max(0, 255 - r * 0.2));
          strokeWeight(10);
          ellipse(cx, cy, r, r);
        }
      }
    }
    float p = constrain(k / 18.0, 0, 1);
    drawAuntiePortrait(cx, cy, lerp(1500, 620, p * p), 0, 255 * p);

    if (k >= 40) {
      float a = min(255, (k - 40) * 16);
      noStroke();
      fill(10, 8, 14, a * 0.85);
      rect(0, 760, GAME_W, 220);
      drawOutlinedTitle("【隱藏 BOSS】福利社神秘阿姨", cx, 830, 72, color(255, 215, 80), a);
      drawOutlinedTitle("「敢在福利社伸手？終末清倉，現在開始！」", cx, 925, 36, color(255, 255, 255), a);
    }
    if (k >= 18 && k < 32) {
      noStroke();
      fill(255, 230, 200, map(k, 18, 32, 220, 0));
      rect(0, 80, GAME_W, GAME_H - 80);
    }
  }
  popMatrix();
  popStyle();
}

void drawAuntieDeath(int t) {
  float cx = GAME_W / 2.0, cy = 480;
  pushStyle();
  pushMatrix();
  noStroke();
  fill(10, 6, 12, min(230, t * 10));
  rect(0, 80, GAME_W, GAME_H - 80);

  if (t == 70 || t == 100 || t == 125) playSFX(SFX_HIT);
  if (t == 150) playSFX(SFX_BUY);

  // 第一段：顫抖、身上接連爆開
  if (t < 150) {
    float shake = 3 + t * 0.14;
    drawAuntiePortrait(cx + random(-shake, shake), cy + random(-shake, shake), 600, 0, 255);
    for (int i = 0; i < 8; i++) {
      int age = t - 30 - i * 14;
      if (age < 0 || age > 24) continue;
      float bx = cx + cos(i * 2.4) * 170;
      float by = cy + sin(i * 2.4) * 210;
      noFill();
      stroke(255, 220, 90, 255 - age * 10);
      strokeWeight(12);
      ellipse(bx, by, age * 14, age * 14);
      stroke(255, 255 - age * 10);
      strokeWeight(5);
      for (int j = 0; j < 8; j++) {
        float a = j * PI / 4;
        line(bx + cos(a) * age * 4, by + sin(a) * age * 4, bx + cos(a) * age * 11, by + sin(a) * age * 11);
      }
    }
  } else {
    int k = t - 150;
    // 第二段：被打飛旋轉離場
    float p = constrain(k / 55.0, 0, 1);
    if (p < 1) drawAuntiePortrait(cx + p * 900, cy - sin(p * PI * 0.8) * 420, 600 * (1 - p * 0.85), p * TWO_PI * 2, 255);
    if (p >= 1 && k < 80) {
      // 天邊一閃
      stroke(255, 255 - (k - 55) * 10);
      strokeWeight(6);
      float r = (k - 55) * 3;
      line(cx + 900 - r, cy - 247, cx + 900 + r, cy - 247);
      line(cx + 900, cy - 247 - r, cx + 900, cy - 247 + r);
    }
    // 金幣噴發
    for (int i = 0; i < 60; i++) {
      float a = i * 2.39996;
      float sp = 8 + (i % 7) * 2.2;
      float x = cx + cos(a) * sp * k;
      float y = cy + sin(a) * sp * k + 0.22 * k * k;
      stroke(150, 100, 10);
      strokeWeight(3);
      fill(255, 210, 60);
      ellipse(x, y, 16 + abs(sin(k * 0.2 + i)) * 22, 38);
    }
    if (k >= 35) {
      float a = min(255, (k - 35) * 12);
      drawOutlinedTitle("清倉完畢！", cx, 500, 130, color(255, 230, 120), a);
      drawOutlinedTitle("「算你狠…阿姨今天提早下班啦！」", cx, 660, 40, color(255, 255, 255), a);
    }
    if (k < 18) {
      noStroke();
      fill(255, map(k, 0, 18, 255, 0));
      rect(0, 80, GAME_W, GAME_H - 80);
    }
  }
  popMatrix();
  popStyle();
}
