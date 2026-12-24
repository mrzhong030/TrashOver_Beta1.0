// ============================================
// Mirror.pde - 裡世界最深處的敵人「鏡中的自己」與技能「鏡中斬」
// 完整強化版：
// 1. 移除兩點紅眼，改為暗紫殘影與旋轉破碎鏡片光環
// 2. 《邊獄巴士》風格：暗幕壓迫 + 頓幀 (Hitstop) + 集中線 + 酌飲巨型弧形斬 + 全螢幕空間切線
// 3. 難度強化：基礎 HP 1200、半血強制鎖血進二階段、4 招緊湊循環（必看得到大招）
// ★ 想調強度改下面幾個數字
// ============================================
final String MIRROR_NAME = "鏡中的自己";
final int MIRROR_BASE_HP = 1200;         // 另外每層 +150
final int MIRROR_CUT_GAIN = 12;          // 每次斬殺召喚物，攻擊永久 +12（碎鏡後 +18）
final int MIRROR_INTERRUPT = 180;        // 召喚後對本體打出這麼多傷害即可打斷

boolean mirrorFight = false;
int mirrorAtk = 0, mirrorStep = 0, mirrorHPMark = 0;
boolean mirrorShattered = false;
String mirrorSummon = "";                // 目前場上的召喚物
int mirrorSummonAge = 0;
boolean mirrorGuardActive = false;       // 鏡面反彈護盾（反彈傷害）

// 畫面震動、閃白與頓幀 (Hitstop)
float mirrorShake = 0;
float mirrorFlash = 0;
color mirrorFlashCol = color(200, 120, 255);
int mirrorHitstop = 0;         // 頓幀計數：>0 時刀光凝結在最亮的一瞬間
float mirrorDarken = 0;        // 戰鬥暗幕濃度 (0~210)
int mirrorSpeedlineTimer = 0;  // 集中線持續時間

// 玩家版「鏡中斬」
int mirrorDmgBonus = 0;                  // 永久增傷 %（整局有效）
boolean vacuumDestroyed = false;
boolean sacrificeMode = false;
int sacrificeTimer = 0;
final int SACRIFICE_TOTAL = 190;
MonsterSkill sacrificeTarget = null;     // null 代表吸塵器
float[] sacrificeRect;
String sacrificeName = "";

boolean mirrorIntroActive = false, mirrorDeathActive = false;
int mirrorCutTimer = 0;

// ---------- 1. 空間斬裂縫 ----------
class SlashFX {
  float x, y, a, len;
  int delay, age = 0;
  color glowCol;
  SlashFX(float x, float y, float a, float len, int delay) {
    this(x, y, a, len, delay, color(190, 40, 255));
  }
  SlashFX(float x, float y, float a, float len, int delay, color glowCol) {
    this.x = x; this.y = y; this.a = a; this.len = len;
    this.delay = delay; this.glowCol = glowCol;
  }
  void draw() {
    if (delay > 0) { delay--; return; }
    if (age == 0) {
      playSFX(SFX_HIT);
      mirrorShake = max(mirrorShake, 18);
      mirrorDarken = max(mirrorDarken, 165);
    }
    if (mirrorHitstop <= 0) age++;

    float grow = min(1, age / 3.0);
    float fade = age < 14 ? 1 : max(0, 1 - (age - 14) / 20.0);
    float dx = cos(a) * len / 2, dy = sin(a) * len / 2;
    float ex = x - dx + 2 * dx * grow, ey = y - dy + 2 * dy * grow;

    stroke(red(glowCol), green(glowCol), blue(glowCol), 110 * fade);
    strokeWeight(68 * fade + 6);
    line(x - dx, y - dy, ex, ey);
    stroke(0, 0, 0, 255 * fade);
    strokeWeight(28 * fade + 2);
    line(x - dx, y - dy, ex, ey);
    stroke(255, 255, 255, 255 * fade);
    strokeWeight(7 * fade + 1);
    line(x - dx, y - dy, ex, ey);

    noStroke();
    for (int i = 0; i < 14; i++) {
      float p = (i + 0.5) / 14.0;
      float side = (i % 2 == 0) ? 1 : -1;
      float px = x - dx + 2 * dx * p - sin(a) * side * age * (3.5 + i % 5);
      float py = y - dy + 2 * dy * p + cos(a) * side * age * (3.5 + i % 5) + age * age * 0.1;
      fill(i % 3 == 0 ? color(255) : glowCol, 255 * fade);
      triangle(px, py - 14, px + 11, py + 7, px - 8, py + 9);
    }
  }
  boolean dead() { return delay <= 0 && age > 34; }
}

// ---------- 2. 酌飲揮刀：巨型血紅/暗紫弧形斬擊 ----------
class ArcSlashFX {
  float x, y, r, startAng, sweepAng;
  int delay, age = 0, maxAge = 24;
  color col;
  ArcSlashFX(float x, float y, float r, float startAng, float sweepAng, int delay, color col) {
    this.x = x; this.y = y; this.r = r;
    this.startAng = startAng; this.sweepAng = sweepAng;
    this.delay = delay; this.col = col;
  }
  void draw() {
    if (delay > 0) { delay--; return; }
    if (age == 0) {
      playSFX(SFX_SKILL);
      mirrorShake = max(mirrorShake, 24);
      mirrorDarken = max(mirrorDarken, 185);
      mirrorSpeedlineTimer = 18;
    }
    if (mirrorHitstop <= 0) age++;
    float t = (float)age / maxAge;
    float prog = min(1, t * 2.8);
    float fade = t < 0.35 ? 1 : max(0, 1 - (t - 0.35) / 0.65);

    pushMatrix();
    translate(x, y);
    noFill();
    stroke(0, 0, 0, 230 * fade);
    strokeWeight(85 * fade + 10);
    arc(0, 0, r * 2, r * 2, startAng, startAng + sweepAng * prog);
    stroke(red(col), green(col), blue(col), 240 * fade);
    strokeWeight(52 * fade + 6);
    arc(0, 0, r * 2, r * 2, startAng, startAng + sweepAng * prog);
    stroke(255, 255, 255, 255 * fade);
    strokeWeight(12 * fade + 2);
    arc(0, 0, r * 2 + 12, r * 2 + 12, startAng + sweepAng * (prog * 0.25), startAng + sweepAng * prog);
    popMatrix();
  }
  boolean dead() { return delay <= 0 && age >= maxAge; }
}

// ---------- 3. 全螢幕空間切線 ----------
class ScreenSliceFX {
  float y, angle;
  int age = 0, maxAge = 26;
  color col;
  ScreenSliceFX(float y, float angle, color col) {
    this.y = y; this.angle = angle; this.col = col;
  }
  void draw() {
    if (mirrorHitstop <= 0) age++;
    float t = (float)age / maxAge;
    float fade = 1 - t;
    pushMatrix();
    translate(GAME_W / 2.0, y);
    rotate(angle);
    noStroke();
    fill(0, 240 * fade);
    rectMode(CENTER);
    rect(0, 0, GAME_W * 1.8, (26 * (1 - t * 0.5)));
    fill(255, 255 * fade);
    rect(0, 0, GAME_W * 1.8, 5 * fade + 1);
    fill(red(col), green(col), blue(col), 170 * fade);
    rect(0, -10 * fade, GAME_W * 1.8, 6 * fade);
    rect(0,  10 * fade, GAME_W * 1.8, 6 * fade);
    rectMode(CORNER);
    popMatrix();
  }
  boolean dead() { return age >= maxAge; }
}

// ---------- 4. 碎鏡飛片 / 能量粒子 ----------
class MirrorShardFX {
  float x, y, vx, vy, rot, vrot, sz;
  color col;
  int life, maxLife;
  MirrorShardFX(float x, float y, float vx, float vy, float sz, color col, int maxLife) {
    this.x = x; this.y = y; this.vx = vx; this.vy = vy;
    this.rot = random(TWO_PI); this.vrot = random(-0.25, 0.25);
    this.sz = sz; this.col = col; this.life = maxLife; this.maxLife = maxLife;
  }
  void updateAndDraw() {
    if (mirrorHitstop <= 0) {
      x += vx; y += vy;
      vy += 0.25;
      vx *= 0.96;
      rot += vrot;
      life--;
    }
    float a = map(life, 0, maxLife, 0, 255);
    pushMatrix();
    translate(x, y);
    rotate(rot);
    noStroke();
    fill(red(col), green(col), blue(col), a);
    triangle(0, -sz, sz * 0.7, sz * 0.6, -sz * 0.6, sz * 0.8);
    fill(255, a * 0.7);
    triangle(0, -sz * 0.6, sz * 0.3, sz * 0.2, -sz * 0.2, sz * 0.2);
    popMatrix();
  }
  boolean dead() { return life <= 0; }
}

// ---------- 5. 衝擊波環 ----------
class MirrorRingFX {
  float x, y, maxR;
  color col;
  int age = 0, maxAge;
  MirrorRingFX(float x, float y, float maxR, color col, int maxAge) {
    this.x = x; this.y = y; this.maxR = maxR; this.col = col; this.maxAge = maxAge;
  }
  void updateAndDraw() {
    if (mirrorHitstop <= 0) age++;
    float t = (float)age / maxAge;
    float r = maxR * sqrt(t);
    noFill();
    stroke(red(col), green(col), blue(col), 240 * (1 - t));
    strokeWeight(max(1.5, 16 * (1 - t)));
    ellipse(x, y, r * 2, r * 2);
  }
  boolean dead() { return age >= maxAge; }
}

ArrayList<SlashFX> slashList = new ArrayList<SlashFX>();
ArrayList<ArcSlashFX> arcSlashList = new ArrayList<ArcSlashFX>();
ArrayList<ScreenSliceFX> screenSliceList = new ArrayList<ScreenSliceFX>();
ArrayList<MirrorShardFX> mirrorShards = new ArrayList<MirrorShardFX>();
ArrayList<MirrorRingFX> mirrorRings = new ArrayList<MirrorRingFX>();

void triggerMirrorImpact(float shake, float flash, color c) {
  mirrorShake = max(mirrorShake, shake);
  mirrorFlash = max(mirrorFlash, flash);
  mirrorFlashCol = c;
}

void spawnSlashes(float x, float y, int n, float spread, float len, int startDelay, int gap) {
  for (int i = 0; i < n; i++) {
    color c = (i % 3 == 0) ? color(255, 50, 120) : color(185, 50, 255);
    slashList.add(new SlashFX(x + random(-spread, spread), y + random(-spread, spread),
      i * 2.39996 + random(-0.3, 0.3), len * random(0.75, 1.25), startDelay + i * gap, c));
  }
}

void spawnArcSlash(float x, float y, float r, float startAng, float sweepAng, int delay, color col) {
  arcSlashList.add(new ArcSlashFX(x, y, r, startAng, sweepAng, delay, col));
}

void spawnScreenSlice(float y, float angle, color col) {
  screenSliceList.add(new ScreenSliceFX(y, angle, col));
  mirrorHitstop = max(mirrorHitstop, 5);
  mirrorDarken = max(mirrorDarken, 195);
  mirrorShake = max(mirrorShake, 28);
}

void spawnMirrorShards(float x, float y, int count, float speedMin, float speedMax, color col) {
  for (int i = 0; i < count; i++) {
    float a = random(TWO_PI);
    float sp = random(speedMin, speedMax);
    mirrorShards.add(new MirrorShardFX(x, y, cos(a) * sp, sin(a) * sp - random(2, 6),
      random(7, 18), (i % 4 == 0) ? color(255) : col, int(random(28, 55))));
  }
}

void drawSpeedLines(float alpha) {
  pushStyle();
  stroke(255, alpha * 0.35);
  float cx = GAME_W / 2.0, cy = GAME_H / 2.0;
  for (int i = 0; i < 36; i++) {
    float a = i * TWO_PI / 36.0 + random(-0.04, 0.04);
    float r1 = random(280, 480);
    float r2 = 1300;
    strokeWeight(random(2, 6));
    line(cx + cos(a) * r1, cy + sin(a) * r1, cx + cos(a) * r2, cy + sin(a) * r2);
  }
  popStyle();
}

void updateAndDrawSlashes() {
  if (mirrorHitstop > 0) mirrorHitstop--;

  pushStyle();
  if (mirrorDarken > 2) {
    noStroke();
    fill(6, 0, 12, mirrorDarken);
    rect(0, 80, GAME_W, GAME_H - 80);
    if (mirrorHitstop <= 0) mirrorDarken *= 0.90;
  }

  if (mirrorSpeedlineTimer > 0) {
    mirrorSpeedlineTimer--;
    drawSpeedLines(map(mirrorSpeedlineTimer, 0, 18, 0, 255));
  }

  for (int i = mirrorRings.size() - 1; i >= 0; i--) {
    mirrorRings.get(i).updateAndDraw();
    if (mirrorRings.get(i).dead()) mirrorRings.remove(i);
  }
  for (int i = arcSlashList.size() - 1; i >= 0; i--) {
    arcSlashList.get(i).draw();
    if (arcSlashList.get(i).dead()) arcSlashList.remove(i);
  }
  for (int i = slashList.size() - 1; i >= 0; i--) {
    slashList.get(i).draw();
    if (slashList.get(i).dead()) slashList.remove(i);
  }
  for (int i = screenSliceList.size() - 1; i >= 0; i--) {
    screenSliceList.get(i).draw();
    if (screenSliceList.get(i).dead()) screenSliceList.remove(i);
  }
  for (int i = mirrorShards.size() - 1; i >= 0; i--) {
    mirrorShards.get(i).updateAndDraw();
    if (mirrorShards.get(i).dead()) mirrorShards.remove(i);
  }
  popStyle();
}

// ---------- 外觀：主角的暗色鏡像（已移除紅眼，改為暗紫殘影與旋轉鏡片光環） ----------
void drawMirrorSprite(float cx, float cy, float size, float alpha) {
  PImage img = get("char_player");
  pushMatrix();
  pushStyle();
  translate(cx, cy);

  noStroke();
  int shardCount = mirrorShattered ? 10 : 6;
  for (int i = 0; i < shardCount; i++) {
    float ang = frameCount * (mirrorShattered ? 0.045 : 0.025) + i * TWO_PI / shardCount;
    float rx = cos(ang) * size * 0.42;
    float ry = sin(ang) * size * 0.24 - size * 0.06;
    pushMatrix();
    translate(rx, ry);
    rotate(ang + HALF_PI);
    fill(mirrorShattered ? color(255, 90, 150, alpha * 0.55) : color(170, 90, 255, alpha * 0.45));
    triangle(0, -14, 9, 8, -8, 10);
    popMatrix();
  }

  if (mirrorGuardActive) {
    noFill();
    stroke(180, 120, 255, alpha * (0.65 + 0.3 * sin(frameCount * 0.16)));
    strokeWeight(5);
    ellipse(0, 0, size * 0.95, size * 1.05);
  }

  scale(-1, 1);
  imageMode(CENTER);
  if (img != null) {
    float k = min(size / img.width, size / img.height);
    float w = img.width * k;
    float h = img.height * k;
    for (int i = 0; i < 4; i++) {
      float a = i * HALF_PI + frameCount * 0.06;
      tint(mirrorShattered ? color(255, 60, 130) : color(170, 50, 255), alpha * 0.32);
      image(img, cos(a) * 10, sin(a) * 10, w, h);
    }
    tint(mirrorShattered ? color(75, 55, 110) : color(95, 75, 130), alpha);
    image(img, 0, 0, w, h);
  } else {
    noStroke();
    fill(60, 30, 90, alpha);
    rectMode(CENTER);
    rect(0, 0, size * 0.6, size, 20);
  }
  popStyle();
  popMatrix();
}

// ---------- 開戰 / 重置 ----------
void startMirrorFight() {
  innerReturnNode = currentNode;
  resetBattle();
  currentNode = new Node(0, 0, 0, "MIRROR");
  enemyName = MIRROR_NAME;
  enemyMaxHP = endlessHP(MIRROR_BASE_HP + max(1, currentFloor) * 150);
  enemyHP = enemyMaxHP;
  mirrorFight = true;
  mirrorHPMark = enemyHP;
  gameState = 1;
  mirrorIntroActive = true;
  mirrorCutTimer = 0;
  playSFX(SFX_ERROR);
}

void resetMirrorBattle() {
  mirrorAtk = 0;
  mirrorStep = 0;
  mirrorShattered = false;
  mirrorSummon = "";
  mirrorGuardActive = false;
  mirrorHPMark = enemyMaxHP;
  mirrorShake = 0;
  mirrorFlash = 0;
  mirrorHitstop = 0;
  mirrorDarken = 0;
  mirrorSpeedlineTimer = 0;
  sacrificeMode = false;
  sacrificeTimer = 0;
  mirrorIntroActive = mirrorDeathActive = false;
  slashList.clear();
  arcSlashList.clear();
  screenSliceList.clear();
  mirrorShards.clear();
  mirrorRings.clear();
}

void finishMirrorFight() {
  mirrorFight = false;
  currentNode = innerReturnNode;
  money += 100;
  resetBattle();
  gameState = STATE_INNER;
  ensureSkillData();
  for (MonsterSkill s : monsterSkills) {
    if (s.fx.equals("SACRIFICE")) s.owned = true;
  }
  iwFinish("鏡子碎了。獲得 $100\n習得主動技能「鏡中斬」！");
}

// ---------- 敵方回合 ----------
void mirrorHit(int raw, String move) {
  triggerAttackAnim(2);
  if (godMode) {
    playerEnergy = maxEnergy;
    currentDialogue += "\n* 「" + move + "」被無敵模式擋下了。";
    return;
  }
  int dmg = applySkillDefense(raw);
  playerHP = max(0, playerHP - dmg);
  playerShakeTimer = 20;
  spawnDamagePopup(400, 180, dmg, color(255, 80, 120));
  currentDialogue += "\n* 「" + move + "」造成 " + dmg + " 點傷害！";
}

void mirrorEnemyTurn() {
  float pX = 400, eX = GAME_W - 400, y = 275;
  int dealt = max(0, mirrorHPMark - enemyHP);
  battleState = BattleState.ENEMY_MSG;

  // 強制鎖血進二階段：確保玩家一定看得到二階段與大招
  if (!mirrorShattered && enemyHP <= enemyMaxHP / 2) {
    enemyHP = enemyMaxHP / 2;
    mirrorShattered = true;
    mirrorAtk += 12;
    spawnSlashes(eX, y, 14, 110, 620, 0, 3);
    spawnArcSlash(eX, y, 320, -PI * 0.8, PI * 1.6, 0, color(255, 45, 110));
    spawnScreenSlice(y, -0.15, color(255, 45, 110));
    spawnMirrorShards(eX, y, 50, 8, 22, color(255, 90, 150));
    mirrorRings.add(new MirrorRingFX(eX, y, 520, color(255, 90, 150), 34));
    triggerMirrorImpact(26, 190, color(255, 90, 150));
    currentDialogue = "* 【鏡面碎裂】致命的傷害被鏡片吞噬了！\n* 它強制穩住身形，攻擊永久 +12，解鎖二階段奧義！";
    mirrorHPMark = enemyHP;
    return;
  }

  // 若上一回合開著鏡面護盾，結算反彈
  if (mirrorGuardActive && dealt > 0) {
    int refDmg = max(8, dealt / 4);
    mirrorGuardActive = false;
    currentDialogue = "* 【鏡面反彈】它把你剛才的攻擊倒映了回來！";
    mirrorHit(refDmg, "倒影反噬");
    spawnMirrorShards(pX, y, 22, 6, 15, color(190, 120, 255));
    mirrorRings.add(new MirrorRingFX(eX, y, 280, color(190, 120, 255), 24));
    mirrorHPMark = enemyHP;
    return;
  }
  mirrorGuardActive = false;

  if (mirrorSummon.length() > 0) {
    if (dealt >= MIRROR_INTERRUPT) {
      spawnMirrorShards(eX - 260, y + 40, 24, 5, 13, color(170, 220, 255));
      currentDialogue = "* 你的猛攻打斷了它！召喚出的「" + mirrorSummon + "」消散了。";
    } else {
      int gain = mirrorShattered ? MIRROR_CUT_GAIN + 6 : MIRROR_CUT_GAIN;
      mirrorAtk += gain;
      spawnArcSlash(eX - 180, y + 40, 260, -PI * 0.8, PI * 1.35, 0, color(255, 35, 85));
      spawnScreenSlice(y + 40, -0.18, color(255, 35, 85));
      spawnSlashes(eX - 260, y + 40, 16, 60, 500, 0, 3);
      spawnMirrorShards(eX - 260, y + 40, 36, 7, 19, color(255, 80, 140));
      mirrorRings.add(new MirrorRingFX(eX - 260, y + 40, 340, color(200, 90, 255), 26));
      triggerMirrorImpact(22, 160, color(255, 45, 100));
      currentDialogue = "* 「鏡中的自己」把「" + mirrorSummon + "」斬成碎片！\n* 它的攻擊永久 +" + gain + "（目前 +" + mirrorAtk + "）";
      mirrorHit(10 + mirrorAtk / 2, "斬擊餘波");
    }
    mirrorSummon = "";
  } else {
    // 緊湊的 4 招循環：讓所有招牌技與大招都能在開戰前幾回合內登場
    int move = mirrorStep++ % 4;
    if (move == 0) {
      String[] mobs = {"油膩的衛生紙團", "發臭的菸蒂怪", "扁掉的寶特瓶", "生鏽的鋁罐"};
      mirrorSummon = mobs[(int)random(mobs.length)];
      mirrorSummonAge = 0;
      currentDialogue = "* 「鏡中的自己」召喚了「" + mirrorSummon + "」……它舉起了刀。\n* 下回合前對本體造成 " + MIRROR_INTERRUPT + " 傷害可打斷！";
      mirrorRings.add(new MirrorRingFX(eX - 260, y + 40, 260, color(170, 70, 255), 28));
      spawnMirrorShards(eX - 260, y + 40, 18, 3, 9, color(170, 70, 255));
    } else if (move == 1) {
      currentDialogue = "* 它舉起漆黑的吸塵器吞噬光線，並降下碎鏡暴雨！";
      mirrorRings.add(new MirrorRingFX(pX, y, 340, color(150, 70, 255), 30));
      spawnMirrorShards(pX, y, 42, 8, 22, color(205, 175, 255));
      triggerMirrorImpact(16, 110, color(190, 150, 255));
      if (!godMode) playerEnergy = max(0, playerEnergy - 15);
      mirrorHit(22 + mirrorAtk, "黑洞吸塵・碎鏡暴雨");
      enemyHP = min(enemyMaxHP, enemyHP + 30);
    } else if (move == 2) {
      mirrorGuardActive = true;
      currentDialogue = "* 「鏡中的自己」立起了漆黑的鏡面。\n* 下回合攻擊它將會觸發【倒影反噬】！";
      mirrorRings.add(new MirrorRingFX(eX, y, 320, color(180, 120, 255), 28));
      spawnMirrorShards(eX, y, 20, 4, 10, color(210, 170, 255));
    } else {
      if (mirrorShattered) {
        currentDialogue = "* 【終末鏡碎・千裂斬】整個空間被斬得支離破碎！";
        spawnArcSlash(pX, y, 360, -PI * 0.9, PI * 1.7, 0, color(255, 30, 80));
        spawnScreenSlice(y - 80, -0.22, color(190, 50, 255));
        spawnScreenSlice(y + 60,  0.16, color(255, 40, 100));
        spawnSlashes(pX, y, 16, 130, 720, 0, 3);
        spawnMirrorShards(pX, y, 50, 9, 25, color(255, 80, 140));
        mirrorRings.add(new MirrorRingFX(pX, y, 480, color(255, 80, 140), 34));
        triggerMirrorImpact(30, 220, color(255, 40, 100));
        mirrorHit(36 + mirrorAtk, "終末鏡碎・千裂斬");
      } else {
        currentDialogue = "* 它劃開了空間。";
        spawnScreenSlice(y, -0.16, color(190, 50, 255));
        spawnArcSlash(pX, y, 280, -PI * 0.75, PI * 1.4, 0, color(200, 60, 255));
        spawnSlashes(pX, y, 8, 80, 560, 0, 4);
        triggerMirrorImpact(20, 140, color(190, 90, 255));
        mirrorHit(28 + mirrorAtk, "空間裂斬");
      }
    }
  }
  playSFX(SFX_SKILL);
  mirrorHPMark = enemyHP;
}

// ---------- 玩家版：鏡中斬 ----------
ArrayList<MonsterSkill> sacrificeList() {
  ArrayList<MonsterSkill> list = new ArrayList<MonsterSkill>();
  if (!vacuumDestroyed) list.add(null);
  for (MonsterSkill s : monsterSkills) {
    if (s.owned && !s.fx.equals("SACRIFICE")) list.add(s);
  }
  return list;
}

int sacrificeGain(MonsterSkill s) {
  return s == null ? 15 : 8 + s.price / 10;
}

void drawSacrificeButtons() {
  ArrayList<MonsterSkill> list = sacrificeList();
  int maxPage = max(0, (list.size() - 1) / SKILLS_PER_PAGE);
  skillPage = constrain(skillPage, 0, maxPage);
  for (int i = skillPage * SKILLS_PER_PAGE; i < min(list.size(), (skillPage + 1) * SKILLS_PER_PAGE); i++) {
    float[] r = battleSkillRect(i % SKILLS_PER_PAGE);
    MonsterSkill s = list.get(i);
    String n = s == null ? "狂暴吸塵器" : s.name + (s.passive ? "（被動）" : "");
    drawUTButton("斬碎：" + n + "\n永久傷害 +" + sacrificeGain(s) + "%", r[0], r[1], r[2], r[3], color(255, 80, 120));
  }
  if (skillPage > 0) drawUTButton("上一頁", 180, 915, 210, 72, color(160));
  if (skillPage < maxPage) drawUTButton("下一頁", 510, 915, 210, 72, color(160));
  drawUTButton("取消鏡中斬", 840, 915, 260, 72, color(255, 200, 90));
}

void handleSacrificeClick() {
  ArrayList<MonsterSkill> list = sacrificeList();
  int maxPage = max(0, (list.size() - 1) / SKILLS_PER_PAGE);
  if (overBtn(840, 915, 260, 72)) { sacrificeMode = false; skillPage = 0; playSFX(SFX_CLICK); return; }
  if (skillPage > 0 && overBtn(180, 915, 210, 72)) { skillPage--; return; }
  if (skillPage < maxPage && overBtn(510, 915, 210, 72)) { skillPage++; return; }
  for (int i = skillPage * SKILLS_PER_PAGE; i < min(list.size(), (skillPage + 1) * SKILLS_PER_PAGE); i++) {
    float[] r = battleSkillRect(i % SKILLS_PER_PAGE);
    if (!overBtn(r[0], r[1], r[2], r[3])) continue;
    sacrificeTarget = list.get(i);
    sacrificeName = sacrificeTarget == null ? "狂暴吸塵器" : sacrificeTarget.name;
    sacrificeRect = r;
    sacrificeTimer = 1;
    float cx = r[0] + r[2] / 2, cy = r[1] + r[3] / 2;
    spawnArcSlash(cx, cy, 340, -PI * 0.75, PI * 1.5, 30, color(255, 40, 95));
    spawnScreenSlice(cy, -0.14, color(210, 60, 255));
    spawnSlashes(cx, cy, 18, 55, 680, 32, 3);
    spawnSlashes(cx, cy, 3, 8, 2400, 98, 4);
    spawnSlashes(GAME_W / 2, GAME_H / 2, 10, 480, 780, 56, 4);
    mirrorRings.add(new MirrorRingFX(cx, cy, 520, color(215, 110, 255), 32));
    playSFX(SFX_SKILL);
    return;
  }
}

void finishSacrifice() {
  MonsterSkill cost = null;
  for (MonsterSkill s : monsterSkills) if (s.fx.equals("SACRIFICE")) cost = s;
  playerEnergy = max(0, playerEnergy - (cost == null ? 0 : cost.energy));
  int gain = sacrificeGain(sacrificeTarget);
  mirrorDmgBonus += gain;
  if (sacrificeTarget == null) vacuumDestroyed = true;
  else {
    sacrificeTarget.owned = false;
    sacrificeTarget.destroyed = true;
  }
  sacrificeMode = false;
  skillPage = 0;
  currentDialogue = "* 你把「" + sacrificeName + "」斬成碎片，永久傷害 +" + gain + "%（目前 +" + mirrorDmgBonus + "%）"
    + checkDormGodPassiveViolation(2);
  advanceAttackBuffTurn();
  battleState = BattleState.PLAYER_MSG;
}

void drawSacrificeAnim() {
  int t = sacrificeTimer;
  float[] r = sacrificeRect;
  float cx = r[0] + r[2] / 2, cy = r[1] + r[3] / 2;
  noStroke();
  fill(8, 0, 18, min(185, t * 8));
  rect(0, 80, GAME_W, GAME_H - 80);

  if (t < 115) {
    float j = t > 34 ? random(-9, 9) : 0;
    fill(45, 18, 60);
    stroke(255, 80, 120);
    strokeWeight(4);
    rect(r[0] + j, r[1] + j, r[2], r[3], 8);
    fill(255);
    textAlign(CENTER, CENTER);
    textSize(28);
    text(sacrificeName, cx + j, cy + j);
  } else {
    if (t == 115) {
      spawnMirrorShards(cx, cy, 65, 10, 28, color(255, 80, 140));
      mirrorRings.add(new MirrorRingFX(cx, cy, 720, color(255, 255, 255), 36));
      spawnScreenSlice(GAME_H / 2.0, -0.09, color(255, 60, 120));
      triggerMirrorImpact(32, 240, color(230, 140, 255));
    }
    int k = t - 115;
    for (int i = 0; i < 40; i++) {
      float bx = r[0] + (i % 8) * r[2] / 8, by = r[1] + (i / 8) * r[3] / 5;
      float vx = (bx - cx) * 0.08 + (i % 5 - 2) * 2.5, vy = -11 + (i * 7) % 13;
      pushMatrix();
      translate(bx + vx * k, by + vy * k + 0.52 * k * k);
      rotate(k * 0.14 * ((i % 2 == 0) ? 1 : -1));
      noStroke();
      fill(i % 3 == 0 ? color(255, 80, 120) : color(110, 55, 155), 255 - k * 3.5);
      triangle(0, 0, r[2] / 8, 4, 6, r[3] / 5);
      popMatrix();
    }
  }

  PImage img = get("char_player");
  float p = constrain(t / 28.0, 0, 1);
  p = p * p * (3 - 2 * p);
  for (int i = 5; i >= 0; i--) {
    float q = max(0, p - i * 0.065);
    float x = lerp(400, cx - 290, q), y = lerp(275, cy - 40, q);
    pushStyle();
    imageMode(CENTER);
    if (img != null) {
      float s = min(240.0 / img.width, 240.0 / img.height);
      tint(i == 0 ? color(255) : color(190, 100, 255), i == 0 ? 255 : 120 - i * 18);
      image(img, x, y, img.width * s, img.height * s);
    } else {
      noStroke();
      fill(120, 220, 160, i == 0 ? 255 : 60);
      ellipse(x, y, 110, 160);
    }
    popStyle();
  }
  updateAndDrawSlashes();
  if (t >= 120) {
    float a = min(255, (t - 120) * 14);
    drawOutlinedTitle("鏡中斬", GAME_W / 2.0, 460, 132, color(220, 150, 255), a);
    drawOutlinedTitle("永久傷害 +" + sacrificeGain(sacrificeTarget) + "%", GAME_W / 2.0, 585, 52, color(255), a);
  }
}

// ---------- 進場 / 退場 ----------
void drawMirrorIntro(int t) {
  float cx = GAME_W / 2.0, cy = 480;
  noStroke();
  fill(3, 0, 8, min(250, t * 12));
  rect(0, 80, GAME_W, GAME_H - 80);
  if (t < 140) {
    fill(40, 40, 70);
    stroke(200, 190, 255);
    strokeWeight(14);
    ellipse(cx, cy, 520, 720);
    PImage img = get("char_player");
    if (img != null && t < 70) {
      pushStyle();
      imageMode(CENTER);
      float s = min(460.0 / img.width, 460.0 / img.height);
      tint(150, 160, 220, 170);
      image(img, cx, cy, img.width * s, img.height * s);
      popStyle();
    } else {
      drawMirrorSprite(cx, cy, 460 + max(0, t - 100) * 3, 255);
    }
    int cracks = constrain((t - 50) / 6, 0, 12);
    stroke(255, 230);
    strokeWeight(3);
    for (int i = 0; i < cracks; i++) {
      float a = i * 2.39996;
      float mx = cx + cos(a) * 130, my = cy + sin(a) * 180;
      line(cx, cy, mx, my);
      line(mx, my, cx + cos(a + 0.22) * 250, cy + sin(a + 0.22) * 345);
    }
  } else {
    int k = t - 140;
    if (k == 1) {
      playSFX(SFX_SKILL);
      spawnArcSlash(cx, cy, 420, -PI * 0.85, PI * 1.6, 0, color(200, 60, 255));
      spawnScreenSlice(cy, -0.14, color(215, 100, 255));
      spawnSlashes(cx, cy, 10, 130, 960, 0, 3);
      spawnMirrorShards(cx, cy, 65, 10, 26, color(195, 140, 255));
      mirrorRings.add(new MirrorRingFX(cx, cy, 680, color(215, 150, 255), 36));
      triggerMirrorImpact(26, 200, color(215, 150, 255));
    }
    drawMirrorSprite(cx, cy, 620, 255);
    float al = min(255, k * 8);
    fill(8, 2, 16, al * 0.85);
    rect(0, 790, GAME_W, 200);
    drawOutlinedTitle("【裡世界最深處】鏡中的自己", cx, 850, 72, color(215, 150, 255), al);
    drawOutlinedTitle("「你捨不得丟的，我全都斬掉了。」", cx, 942, 36, color(255), al);
  }
  updateAndDrawSlashes();
}

void drawMirrorDeath(int t) {
  float cx = GAME_W / 2.0, cy = 480;
  noStroke();
  fill(3, 0, 8, min(240, t * 12));
  rect(0, 80, GAME_W, GAME_H - 80);
  if (t == 20) {
    spawnSlashes(cx, cy, 18, 160, 860, 0, 4);
    spawnScreenSlice(cy - 60, 0.14, color(255, 70, 130));
    spawnScreenSlice(cy + 60, -0.14, color(190, 70, 255));
  }
  if (t < 120) {
    float j = t * 0.16;
    drawMirrorSprite(cx + random(-j, j), cy + random(-j, j), 620, 255);
  } else {
    int k = t - 120;
    if (k == 1) {
      playSFX(SFX_BUY);
      spawnMirrorShards(cx, cy, 90, 6, 24, color(200, 140, 255));
      mirrorRings.add(new MirrorRingFX(cx, cy, 780, color(255), 40));
      triggerMirrorImpact(28, 235, color(255));
    }
    float al = min(255, max(0, k - 25) * 8);
    drawOutlinedTitle("「……原來，留下來的才是你。」", cx, 500, 56, color(230, 200, 255), al);
  }
  updateAndDrawSlashes();
}

void startMirrorDeath() {
  mirrorDeathActive = true;
  mirrorCutTimer = 0;
  mirrorSummon = "";
  mirrorGuardActive = false;
  slashList.clear();
  arcSlashList.clear();
  screenSliceList.clear();
}

boolean updateAndDrawMirror() {
  pushStyle();
  pushMatrix();
  if (mirrorShake > 0.2) {
    translate(random(-mirrorShake, mirrorShake), random(-mirrorShake, mirrorShake));
    mirrorShake *= 0.86;
  }

  boolean busy = true;
  if (mirrorIntroActive) {
    drawMirrorIntro(++mirrorCutTimer);
    if (mirrorCutTimer >= 290) {
      mirrorIntroActive = false;
      slashList.clear();
      arcSlashList.clear();
      screenSliceList.clear();
    }
  } else if (mirrorDeathActive) {
    drawMirrorDeath(++mirrorCutTimer);
    if (mirrorCutTimer >= 260) {
      mirrorDeathActive = false;
      popMatrix();
      popStyle();
      handleBossDefeat();
      return true;
    }
  } else if (sacrificeTimer > 0) {
    drawSacrificeAnim();
    if (++sacrificeTimer > SACRIFICE_TOTAL) {
      sacrificeTimer = 0;
      slashList.clear();
      arcSlashList.clear();
      screenSliceList.clear();
      finishSacrifice();
    }
  } else {
    busy = false;
    if (mirrorSummon.length() > 0) {
      float x = GAME_W - 660, y = 315 + sin(frameCount * 0.1) * 8;
      float s = min(1, ++mirrorSummonAge / 20.0);
      noFill();
      stroke(170, 70, 255, 190);
      strokeWeight(5);
      ellipse(x, y + 70, 170 * s, 46 * s);
      PImage m = getEnemyImage(mirrorSummon);
      imageMode(CENTER);
      if (m != null) {
        tint(170, 130, 220);
        image(m, x, y, 140 * s, 140 * s);
      } else {
        noStroke();
        fill(120, 70, 170);
        ellipse(x, y, 100 * s, 100 * s);
      }
    }
    updateAndDrawSlashes();
  }
  popMatrix();

  if (mirrorFlash > 2) {
    noStroke();
    fill(red(mirrorFlashCol), green(mirrorFlashCol), blue(mirrorFlashCol), mirrorFlash);
    rect(0, 80, GAME_W, GAME_H - 80);
    mirrorFlash *= 0.84;
  }
  popStyle();
  return busy;
}

// ---------- QQmouse 指令 ----------
void activateMirrorCheat() {
  if (gameState != 0 && gameState != STATE_INNER) {
    statusLog = "【DEV】QQmouse 請在地圖或裡世界使用！";
    return;
  }
  ensureSkillData();
  if (gameState != STATE_INNER) enterInnerWorld();
  iwRevealAll = true;
  iwType[iwMirrorCell()] = R_MIRROR;
  iwDone[iwMirrorCell()] = false;
  iwCell = -1;
  statusLog = "【DEV】裡世界已點亮，點最右側的鏡子即可挑戰。";
}
