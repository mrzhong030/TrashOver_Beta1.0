// ============================================
// BattleSystem.pde - Undertale 風格回合制戰鬥系統（含待機律動、衝撞攻擊與粒子特效）
// ============================================

enum BattleState { MENU, SKILL_SELECT, ITEM_SELECT, PLAYER_MSG, ENEMY_MSG }
BattleState battleState = BattleState.MENU;

ArrayList<Item> playerInventory = new ArrayList<Item>();
String currentDialogue = "";
boolean battleWon = false;

int playerAttackBuff = 0;
int buffTurnsRemaining = 0;

final int VACUUM_ENERGY_COST = 25;

String[] playerSkills = {
  "普攻：揮舞掃把（回復 20 能量）",
  "技能：狂暴吸塵器（消耗 25 能量）"
};

String[] skillDescs = {
  "穩定造成 22~34 點清潔傷害，並調整呼吸回復 20 能量。",
  "消耗 25 點能量，造成 45~62 點強力清潔傷害。"
};

// 物品頁面
int itemPage = 0;
final int ITEMS_PER_PAGE = 6;

// ============================================
// 戰鬥動畫與視覺特效系統變數
// ============================================
int animActor = 0;          // 0=無衝撞, 1=玩家衝撞敵人, 2=敵人衝撞玩家
int animTimer = 0;
final int ANIM_DURATION = 26; // 衝撞總幀數（約 0.43 秒）
int playerShakeTimer = 0;
int enemyShakeTimer = 0;

// 主角防禦動畫（「觀察敵情」時播放，原地播放、不會衝出去）
int playerDefendTimer = 0;
final int DEFEND_ANIM_DURATION = 42; // 防禦動畫總幀數（7 格 × 每格 6 幀，約 0.7 秒）；數字越大播得越慢

class BattleVFX {
  float x, y;
  float vx, vy;
  String kind;      // "DAMAGE", "HEAL_PLUS", "BUFF_ARROW"
  String text;
  color col;
  int life;
  int maxLife;
  float size;

  BattleVFX(float x, float y, float vx, float vy, String kind, String text, color col, int maxLife, float size) {
    this.x = x;
    this.y = y;
    this.vx = vx;
    this.vy = vy;
    this.kind = kind;
    this.text = text;
    this.col = col;
    this.life = maxLife;
    this.maxLife = maxLife;
    this.size = size;
  }

  void update() {
    x += vx;
    y += vy;
    if (kind.equals("DAMAGE")) {
      vy *= 0.94; // 傷害數字先快後慢上浮
    }
    life--;
  }

  void display() {
    float alpha = map(life, 0, maxLife, 0, 255);
    alpha = constrain(alpha, 0, 255);

    pushStyle();
    if (kind.equals("DAMAGE")) {
      textAlign(CENTER, CENTER);
      textSize(size);
      // 黑色描邊讓數字在任何背景都清晰
      fill(0, alpha);
      text(text, x - 3, y);
      text(text, x + 3, y);
      text(text, x, y - 3);
      text(text, x, y + 3);
      fill(red(col), green(col), blue(col), alpha);
      text(text, x, y);
    } else if (kind.equals("HEAL_PLUS")) {
      // 綠色加號（雙層描邊十字）
      rectMode(CENTER);
      noStroke();
      fill(20, 60, 30, alpha * 0.75);
      rect(x, y, size + 6, size * 0.34 + 6, 4);
      rect(x, y, size * 0.34 + 6, size + 6, 4);

      fill(red(col), green(col), blue(col), alpha);
      rect(x, y, size, size * 0.34, 3);
      rect(x, y, size * 0.34, size, 3);
      rectMode(CORNER);
    } else if (kind.equals("BUFF_ARROW")) {
      // 橙色向上強化箭頭
      pushMatrix();
      translate(x, y);
      stroke(60, 25, 0, alpha * 0.85);
      strokeWeight(3);
      fill(red(col), green(col), blue(col), alpha);
      beginShape();
      vertex(0, -size * 0.65);                 // 箭頭頂端
      vertex(size * 0.55, 0);                  // 右翼尖
      vertex(size * 0.22, 0);                  // 右內角
      vertex(size * 0.22, size * 0.55);        // 右下底
      vertex(-size * 0.22, size * 0.55);       // 左下底
      vertex(-size * 0.22, 0);                 // 左內角
      vertex(-size * 0.55, 0);                 // 左翼尖
      endShape(CLOSE);
      popMatrix();
    }
    popStyle();
  }
}

ArrayList<BattleVFX> battleVFXList = new ArrayList<BattleVFX>();

void triggerAttackAnim(int actor) {
  animActor = actor;
  animTimer = ANIM_DURATION;
}

void spawnDamagePopup(float cx, float cy, int dmg, color c) {
  String label = (dmg <= 0) ? "0" : ("-" + dmg);
  battleVFXList.add(new BattleVFX(
    cx + random(-25, 25),
    cy,
    random(-0.6, 0.6),
    -3.2,
    "DAMAGE",
    label,
    c,
    95, // 約 1.6 秒漸隱
    46
  ));
}

void spawnHealPlusEffects(float centerX, float centerY, float areaW, float areaH, color c) {
  for (int i = 0; i < 8; i++) {
    float px = centerX + random(-areaW * 0.42, areaW * 0.42);
    float py = centerY + random(-areaH * 0.25, areaH * 0.35);
    float vx = random(-0.4, 0.4);
    float vy = random(-1.8, -1.0);
    int life = int(random(95, 130)); // 約 1.6 ~ 2.1 秒漸隱
    float sz = random(22, 34);
    battleVFXList.add(new BattleVFX(px, py, vx, vy, "HEAL_PLUS", "", c, life, sz));
  }
}

void spawnBuffArrowEffects(float centerX, float centerY, float areaW, float areaH) {
  for (int i = 0; i < 8; i++) {
    float px = centerX + random(-areaW * 0.42, areaW * 0.42);
    float py = centerY + random(-areaH * 0.2, areaH * 0.38);
    float vx = random(-0.3, 0.3);
    float vy = random(-2.2, -1.3);
    int life = int(random(95, 130)); // 約 1.6 ~ 2.1 秒漸隱
    float sz = random(26, 38);
    battleVFXList.add(new BattleVFX(px, py, vx, vy, "BUFF_ARROW", "", color(255, 155, 30), life, sz));
  }
}

// ============================================
// 命中特效：斬擊、衝擊波、火花、受擊紅光
// 全部用程式畫出來，不需要圖片。特效會等衝撞動畫真的碰到對方的那一刻才出現。
// ============================================
final boolean HIT_FX_ENABLED = true;   // false = 關閉命中特效
final int HIT_FX_DELAY = 10;           // 衝撞動畫開始後第幾幀碰到對方（ANIM_DURATION 26 幀的 42% 左右）

class HitFX {
  String kind;        // "SLASH" 斬擊, "RING" 衝擊波, "SPARK" 火花, "FLASH" 整個畫面閃一下
  float x, y, vx, vy;
  float size, angle;
  color col;
  int delay;          // 還要等幾幀才出現
  int life, maxLife;

  HitFX(String kind, float x, float y, float vx, float vy, float size, float angle, color col, int delay, int maxLife) {
    this.kind = kind;
    this.x = x;
    this.y = y;
    this.vx = vx;
    this.vy = vy;
    this.size = size;
    this.angle = angle;
    this.col = col;
    this.delay = delay;
    this.life = maxLife;
    this.maxLife = maxLife;
  }

  boolean isDead() {
    return delay <= 0 && life <= 0;
  }

  void update() {
    if (delay > 0) { delay--; return; }
    x += vx;
    y += vy;
    vx *= 0.88;   // 火花越飛越慢
    vy *= 0.88;
    life--;
  }

  void display() {
    if (delay > 0 || life <= 0) return;
    float t = 1.0 - (float)life / maxLife;   // 0（剛出現）-> 1（消失）
    float alpha = 255 * (1.0 - t);
    pushStyle();
    if (kind.equals("SLASH")) {
      // 斬擊：一道很快劃過去、再慢慢變細消失的月牙
      float len = size * constrain(t * 4.0, 0, 1);
      float thick = size * 0.13 * (1.0 - t);
      pushMatrix();
      translate(x, y);
      rotate(angle);
      noStroke();
      fill(col, alpha);
      beginShape();
      vertex(-len / 2, 0);
      quadraticVertex(0, -thick * 2.2, len / 2, 0);
      quadraticVertex(0, -thick * 0.5, -len / 2, 0);
      endShape(CLOSE);
      fill(255, alpha);                        // 中間一道白色亮芯
      beginShape();
      vertex(-len * 0.42, 0);
      quadraticVertex(0, -thick * 1.5, len * 0.42, 0);
      quadraticVertex(0, -thick * 0.9, -len * 0.42, 0);
      endShape(CLOSE);
      popMatrix();
    } else if (kind.equals("RING")) {
      // 衝擊波：往外擴散並變細的圓環
      noFill();
      stroke(col, alpha);
      strokeWeight(max(1.5, size * 0.09 * (1.0 - t)));
      float d = size * (0.25 + 0.95 * sqrt(t));
      ellipse(x, y, d, d);
    } else if (kind.equals("SPARK")) {
      // 火花：往外飛的短線
      stroke(col, alpha);
      strokeWeight(size);
      line(x, y, x - vx * 2.6, y - vy * 2.6);
    } else if (kind.equals("FLASH")) {
      // 整個戰鬥畫面閃一下顏色（被打到時用）
      noStroke();
      fill(col, 110 * (1.0 - t));
      rect(0, 80, GAME_W, GAME_H - 80);
    }
    popStyle();
  }
}

ArrayList<HitFX> hitFXList = new ArrayList<HitFX>();

// 在 (cx, cy) 產生一組命中特效
// power：1 = 一般、2 = 強力（更大、更多火花、兩道交叉斬擊）
// slash：true = 有斬擊；false = 只有衝擊波和火花（噴霧、護盾彈開等）
void spawnHitFX(float cx, float cy, color col, int power, boolean slash, int delay) {
  if (!HIT_FX_ENABLED) return;
  float big = (power >= 2) ? 1.35 : 1.0;
  if (slash) {
    hitFXList.add(new HitFX("SLASH", cx, cy, 0, 0, 300 * big, -PI / 4 + random(-0.2, 0.2), col, delay, 14));
    if (power >= 2) {
      hitFXList.add(new HitFX("SLASH", cx, cy, 0, 0, 300 * big, PI / 4 + random(-0.2, 0.2), col, delay + 4, 14));
    }
  }
  hitFXList.add(new HitFX("RING", cx, cy, 0, 0, 210 * big, 0, col, delay, 16));
  if (power >= 2) {
    hitFXList.add(new HitFX("RING", cx, cy, 0, 0, 300 * big, 0, color(255), delay + 4, 18));
  }
  int sparks = (power >= 2) ? 18 : 10;
  for (int i = 0; i < sparks; i++) {
    float a = random(TWO_PI);
    float sp = random(9, 20) * big;
    hitFXList.add(new HitFX("SPARK", cx + cos(a) * 20, cy + sin(a) * 20, cos(a) * sp, sin(a) * sp,
      random(3, 6), 0, (i % 3 == 0) ? color(255) : col, delay, int(random(14, 24))));
  }
}

// 玩家被打到：紅色衝擊波與火花，加上整個畫面閃一下紅光
void spawnPlayerHurtFX(float cx, float cy, int delay) {
  if (!HIT_FX_ENABLED) return;
  spawnHitFX(cx, cy, color(255, 70, 70), 1, false, delay);
  hitFXList.add(new HitFX("FLASH", 0, 0, 0, 0, 0, 0, color(255, 30, 30), delay, 12));
}

// ============================================
// 背包與戰鬥核心邏輯
// ============================================

void initPlayerInventory() {
  playerInventory.clear();
  int itemCount = 3;

  if (itemDefinitions != null && itemDefinitions.size() > 0) {
    for (int i = 0; i < itemCount; i++) {
      int idx = (int)random(itemDefinitions.size());
      JSONObject def = itemDefinitions.get(idx);
      if (def != null) {
        playerInventory.add(new Item(
          def.getString("id"),
          def.getString("name"),
          def.getString("description"),
          def.getString("type"),
          def.getInt("value"),
          2
        ));
      }
    }
  } else {
    playerInventory.add(new Item("item_wet_wipe", "酒精濕紙巾", "恢復 40 HP", "heal", 40, 2));
    playerInventory.add(new Item("item_coffee", "罐裝黑咖啡", "恢復 60 能量", "energy", 60, 2));
    playerInventory.add(new Item("item_insecticide", "強力殺蟲劑", "造成 50 傷害", "damage", 50, 2));
  }
}

void addItemToInventory(String itemId) {
  JSONObject def = getItemDef(itemId);
  if (def == null) {
    if (itemId.equals("酒精濕紙巾")) {
      playerInventory.add(new Item("item_wet_wipe", "酒精濕紙巾", "恢復 40 HP", "heal", 40, 1));
    } else if (itemId.equals("強力殺蟲劑")) {
      playerInventory.add(new Item("item_insecticide", "強力殺蟲劑", "造成 50 傷害", "damage", 50, 1));
    } else if (itemId.equals("能量飲料")) {
      playerInventory.add(new Item("item_energy_drink", "能量飲料", "攻擊力 +15", "buff_attack", 15, 1));
    } else if (itemId.equals("罐裝黑咖啡")) {
      playerInventory.add(new Item("item_coffee", "罐裝黑咖啡", "恢復 60 能量", "energy", 60, 1));
    }
    return;
  }
  String id = def.getString("id");
  for (Item it : playerInventory) {
    if (it.id.equals(id)) {
      it.quantity++;
      return;
    }
  }
  playerInventory.add(new Item(
    id, def.getString("name"), def.getString("description"),
    def.getString("type"), def.getInt("value"), 1
  ));
}

void resetBattle() {
  battleState = BattleState.MENU;
  battleWon = false;
  playerAttackBuff = 0;
  buffTurnsRemaining = 0;
  currentDialogue = "";
  animActor = 0;
  animTimer = 0;
  playerShakeTimer = 0;
  enemyShakeTimer = 0;
  playerDefendTimer = 0;
  battleVFXList.clear();
  hitFXList.clear();
}

void drawBattleUI() {
  drawSceneBackground(getBattleBackground(), color(22, 24, 30), BG_DIM_BATTLE); // 戰鬥背景：BOSS 戰可依樓層指定（缺圖時為原本的深色底）

  if (currentDialogue.equals("")) {
    currentDialogue = "* 「" + enemyName + "」擋住了你的去路！\n* 準備開始清理作業。";
  }

  float stageY = 120;
  float cardW = 280;
  float cardH = 310;
  float basePlayerX = 260;
  float baseEnemyX = GAME_W - 260 - cardW;

  // 1. 待機緩慢上下浮動（Breath / Idle Bobbing）
  float playerIdleY = sin(frameCount * 0.055) * 9.0;
  float enemyIdleY  = sin(frameCount * 0.055 + PI * 0.8) * 9.0;

  // 2. 計算衝撞位移與受擊震動
  float pOffsetX = 0, pOffsetY = playerIdleY;
  float eOffsetX = 0, eOffsetY = enemyIdleY;
  float lungeDist = (baseEnemyX - basePlayerX) - cardW * 0.55; // 衝撞到對方身前交疊

  if (animTimer > 0) {
    float progress = 1.0 - (float)animTimer / ANIM_DURATION; // 0 -> 1
    float lungeCurve;
    if (progress < 0.42) {
      // 快速前衝（Ease-in）
      float t = progress / 0.42;
      lungeCurve = t * t;
    } else {
      // 平滑退回原位（Ease-out）
      float t = 1.0 - (progress - 0.42) / 0.58;
      lungeCurve = t * t;
    }

    if (animActor == 1) {
      pOffsetX = lungeCurve * lungeDist;
      pOffsetY = -sin(progress * PI) * 18; // 衝撞時微幅躍起
    } else if (animActor == 2) {
      eOffsetX = -lungeCurve * lungeDist;
      eOffsetY = -sin(progress * PI) * 18;
    }

    animTimer--;
    if (animTimer <= 0) {
      animActor = 0;
    }
  }

  if (playerShakeTimer > 0) {
    pOffsetX += random(-12, 12);
    pOffsetY += random(-6, 6);
    playerShakeTimer--;
  }
  if (enemyShakeTimer > 0) {
    eOffsetX += random(-12, 12);
    eOffsetY += random(-6, 6);
    enemyShakeTimer--;
  }

  // 3. 繪製血條與能量條（固定在基準位置，不隨立繪亂晃）
  drawHPBar(basePlayerX, stageY + cardH + 34, cardW, playerHP, maxHP, color(80, 210, 110), "玩家 HP");
  drawHPBar(basePlayerX, stageY + cardH + 92, cardW, playerEnergy, maxEnergy, color(70, 195, 255), "能量 EN");
  drawHPBar(baseEnemyX, stageY + cardH + 34, cardW, enemyHP, enemyMaxHP, color(230, 80, 80), enemyName);

  // 4. 繪製角色立繪（根據誰在衝撞決定繪製前後順序，讓攻擊方疊在上方）
  if (animActor == 2) {
    drawPlayerSprite(basePlayerX + pOffsetX, stageY + pOffsetY, cardW, cardH);
    drawEnemySprite(baseEnemyX + eOffsetX, stageY + eOffsetY, cardW, cardH);
  } else {
    drawEnemySprite(baseEnemyX + eOffsetX, stageY + eOffsetY, cardW, cardH);
    drawPlayerSprite(basePlayerX + pOffsetX, stageY + pOffsetY, cardW, cardH);
  }

  // 5. 命中特效（斬擊、衝擊波、火花、受擊紅光），畫在立繪上面、傷害數字下面
  for (int i = hitFXList.size() - 1; i >= 0; i--) {
    HitFX fx = hitFXList.get(i);
    fx.update();
    fx.display();
    if (fx.isDead()) {
      hitFXList.remove(i);
    }
  }

  // 5-2. 更新並繪製所有浮動特效（傷害數字、綠色加號、橙色強化箭頭）
  for (int i = battleVFXList.size() - 1; i >= 0; i--) {
    BattleVFX vfx = battleVFXList.get(i);
    vfx.update();
    vfx.display();
    if (vfx.life <= 0) {
      battleVFXList.remove(i);
    }
  }

  // 6. 下方對話與指令框
  float boxX = 120;
  float boxY = 585;
  float boxW = GAME_W - 240;
  float boxH = 435;

  fill(12, 14, 18);
  stroke(255);
  strokeWeight(5);
  rect(boxX, boxY, boxW, boxH, 8);

  if (battleState == BattleState.MENU) {
    fill(255);
    textAlign(LEFT, TOP);
    textSize(32);
    text(currentDialogue, boxX + 55, boxY + 45, boxW - 110, 200);

    float btnW = 440;
    float btnH = 88;
    float gap = 65;
    float startBtnX = GAME_W/2 - (btnW * 3 + gap * 2) / 2;
    float btnY = boxY + boxH - 125;

    drawUTButton("[ 技能戰鬥 ]", startBtnX, btnY, btnW, btnH, color(255, 160, 40));
    drawUTButton("[ 背包物品 (" + playerInventory.size() + ") ]", startBtnX + btnW + gap, btnY, btnW, btnH, color(80, 180, 255));
    drawUTButton("[ 觀察敵情 (+15 能量) ]", startBtnX + (btnW + gap) * 2, btnY, btnW, btnH, color(120, 220, 130));

  } else if (battleState == BattleState.SKILL_SELECT) {
    fill(255, 210, 90);
    textAlign(LEFT, TOP);
    textSize(26);
    text("* 請選擇要使用的清潔招式（目前能量：" + playerEnergy + " / " + maxEnergy + "）：", boxX + 55, boxY + 35);

    float btnW = 680;
    float btnH = 125;
    for (int i = 0; i < playerSkills.length; i++) {
      float bx = boxX + 60 + i * (btnW + 70);
      float by = boxY + 100;
      boolean canUse = (i == 0) || (playerEnergy >= VACUUM_ENERGY_COST);
      color btnAccent = canUse ? color(255, 160, 40) : color(110);
      String btnText = playerSkills[i] + "\n" + skillDescs[i];
      if (!canUse) {
        btnText += "【能量不足】";
      }
      drawUTButton(btnText, bx, by, btnW, btnH, btnAccent);
    }
    drawUTButton("← 返回", boxX + boxW - 260, boxY + boxH - 105, 210, 72, color(160));

  } else if (battleState == BattleState.ITEM_SELECT) {
    fill(120, 200, 255);
    textAlign(LEFT, TOP);
    textSize(26);
    text("* 請選擇要使用的背包物品（使用道具額外回復 15 能量）：", boxX + 55, boxY + 35);

    if (playerInventory.size() == 0) {
      fill(180);
      textSize(28);
      text("* 你的背包裡空無一物...", boxX + 60, boxY + 130);
    } else {
      int maxPage = max(0, (playerInventory.size() - 1) / ITEMS_PER_PAGE);
      itemPage = constrain(itemPage, 0, maxPage);
      int start = itemPage * ITEMS_PER_PAGE;
      int end = min(playerInventory.size(), start + ITEMS_PER_PAGE);

      float btnW = 460;
      float btnH = 98;
      for (int i = start; i < end; i++) {
        Item it = playerInventory.get(i);
        int slot = i - start;
        float bx = boxX + 60 + (slot % 3) * (btnW + 45);
        float by = boxY + 95 + (slot / 3) * (btnH + 22);
        color itemColor = it.type.equals("dev_sword") ? color(255, 215, 0) : color(80, 180, 255);
        drawUTButton(it.name + " x" + it.quantity + "\n" + it.description, bx, by, btnW, btnH, itemColor);
      }

      if (maxPage > 0) {
        float py = boxY + boxH - 105;
        if (itemPage > 0) drawUTButton("上一頁", boxX + 60, py, 210, 72, color(160));
        if (itemPage < maxPage) drawUTButton("下一頁", boxX + 390, py, 210, 72, color(160));
        fill(255);
        textAlign(CENTER, CENTER);
        textSize(24);
        text((itemPage + 1) + " / " + (maxPage + 1), boxX + 330, py + 36);
      }
    }
    drawUTButton("← 返回", boxX + boxW - 260, boxY + boxH - 105, 210, 72, color(160));

  } else if (battleState == BattleState.PLAYER_MSG || battleState == BattleState.ENEMY_MSG) {
    fill(255);
    textAlign(LEFT, TOP);
    textSize(34);
    text(currentDialogue, boxX + 60, boxY + 55, boxW - 120, 260);

    if ((frameCount / 20) % 2 == 0) {
      fill(255, 220, 100);
      textAlign(RIGHT, BOTTOM);
      textSize(24);
      text("▼ 點擊滑鼠左鍵繼續", boxX + boxW - 50, boxY + boxH - 38);
    }
  }
}

void drawPlayerSprite(float x, float y, float w, float h) {
  PImage playerImg = getPlayerAttackFrame();            // 攻擊中：播放攻擊動畫格
  if (playerImg == null) playerImg = getPlayerDefendFrame(); // 觀察敵情：播放防禦動畫格
  if (playerDefendTimer > 0) playerDefendTimer--;
  if (playerImg == null) playerImg = get("char_player"); // 其他時候：一般立繪
  if (playerImg != null) {
    drawSpriteOutlined(playerImg, x, y, w, h, OUTLINE_PLAYER, outlineCachePlayer);   // 主角：白色外框
  } else {
    drawPlaceholder("PLAYER", x, y, w, h);
  }
  // 受擊閃爍提示：只讓角色本身閃紅，透明背景不會跟著閃（沒有圖、用佔位符時才閃整個方框）
  if (playerShakeTimer > 0 && (playerShakeTimer / 2) % 2 == 0) {
    if (playerImg != null) {
      drawSpriteFlash(playerImg, x, y, w, h, color(255, 80, 80), 140, flashCachePlayer);
    } else {
      noStroke();
      fill(255, 80, 80, 95);
      rect(x, y, w, h, 8);
    }
  }
}

void drawEnemySprite(float x, float y, float w, float h) {
  PImage enemyImg = getEnemyImage(enemyName);
  if (enemyImg != null) {
    drawSpriteOutlined(enemyImg, x, y, w, h, OUTLINE_ENEMY, outlineCacheEnemy);      // 敵人：紅色外框
  } else {
    drawPlaceholder("ENEMY", x, y, w, h);
  }
  // 受擊閃爍提示：只讓敵人本身閃白，透明背景不會跟著閃（沒有圖、用佔位符時才閃整個方框）
  if (enemyShakeTimer > 0 && (enemyShakeTimer / 2) % 2 == 0) {
    if (enemyImg != null) {
      drawSpriteFlash(enemyImg, x, y, w, h, color(255, 255, 255), 150, flashCacheEnemy);
    } else {
      noStroke();
      fill(255, 255, 255, 110);
      rect(x, y, w, h, 8);
    }
  }
}

void drawUTButton(String label, float x, float y, float w, float h, color accentColor) {
  boolean hover = overBtn(x, y, w, h);
  fill(hover ? color(45, 50, 65) : color(20, 22, 28));
  stroke(hover ? accentColor : color(200));
  strokeWeight(hover ? 4 : 2.5);
  rect(x, y, w, h, 6);

  fill(hover ? accentColor : color(255));
  noStroke();
  textAlign(CENTER, CENTER);
  textSize(23);
  text(label, x + w/2, y + h/2);
}

void drawHPBar(float x, float y, float w, int val, int maxVal, color barColor, String label) {
  float ratio = constrain((float) val / maxVal, 0, 1);

  fill(255);
  noStroke();
  textAlign(CENTER, BOTTOM);
  textSize(21);
  text(label + "  " + val + " / " + maxVal, x + w/2, y - 6);

  fill(60);
  rect(x, y, w, 20, 4);

  fill(barColor);
  rect(x, y, w * ratio, 20, 4);

  stroke(255);
  strokeWeight(2);
  noFill();
  rect(x, y, w, 20, 4);
}

void handleBattleMousePressed() {
  float boxX = 120;
  float boxY = 585;
  float boxW = GAME_W - 240;
  float boxH = 435;

  if (battleState == BattleState.PLAYER_MSG) {
    if (battleWon) {
      handleBossDefeat();
    } else {
      executeEnemyTurn();
    }
    return;
  } else if (battleState == BattleState.ENEMY_MSG) {
    playSFX(SFX_CLICK);
    if (playerHP <= 0) {
      gameState = 4;
      currentEventTitle = "你被垃圾淹沒了...";
      currentEventDesc = "宿舍的生態系徹底吞噬了你的理智。";
      resetBattle();
    } else {
      currentDialogue = "* 輪到你的回合了！要做什麼？";
      battleState = BattleState.MENU;
    }
    return;
  }

  if (battleState == BattleState.MENU) {
    float btnW = 440;
    float btnH = 88;
    float gap = 65;
    float startBtnX = GAME_W/2 - (btnW * 3 + gap * 2) / 2;
    float btnY = boxY + boxH - 125;

    if (overBtn(startBtnX, btnY, btnW, btnH)) {
      playSFX(SFX_CLICK);
      battleState = BattleState.SKILL_SELECT;
    } else if (overBtn(startBtnX + btnW + gap, btnY, btnW, btnH)) {
      playSFX(SFX_CLICK);
      itemPage = 0;
      battleState = BattleState.ITEM_SELECT;
    } else if (overBtn(startBtnX + (btnW + gap) * 2, btnY, btnW, btnH)) {
      playSFX(SFX_CLICK);
      int recovered = min(maxEnergy - playerEnergy, 15);
      playerEnergy += recovered;
      playerDefendTimer = DEFEND_ANIM_DURATION;   // 播放主角防禦動畫
      currentDialogue = "* 你仔細觀察了「" + enemyName + "」（剩餘 HP " + enemyHP + "/" + enemyMaxHP + "）！\n* 趁機調整呼吸，回復了 " + recovered + " 點能量！";
      battleState = BattleState.PLAYER_MSG;   // ← 新增：消耗回合，點擊後換敵人行動
    }
    return;
  }

  if (battleState == BattleState.SKILL_SELECT) {
    if (overBtn(boxX + boxW - 260, boxY + boxH - 105, 210, 72)) {
      playSFX(SFX_CLICK);
      battleState = BattleState.MENU;
      return;
    }
    float btnW = 680;
    float btnH = 125;
    for (int i = 0; i < playerSkills.length; i++) {
      float bx = boxX + 60 + i * (btnW + 70);
      float by = boxY + 100;
      if (overBtn(bx, by, btnW, btnH)) {
        executePlayerSkill(i);
        return;
      }
    }
    return;
  }

  if (battleState == BattleState.ITEM_SELECT) {
    if (overBtn(boxX + boxW - 260, boxY + boxH - 105, 210, 72)) {
      playSFX(SFX_CLICK);
      battleState = BattleState.MENU;
      return;
    }
    int maxPage = max(0, (playerInventory.size() - 1) / ITEMS_PER_PAGE);
    itemPage = constrain(itemPage, 0, maxPage);

    float py = boxY + boxH - 105;
    if (itemPage > 0 && overBtn(boxX + 60, py, 210, 72)) { itemPage--; playSFX(SFX_CLICK); return; }
    if (itemPage < maxPage && overBtn(boxX + 390, py, 210, 72)) { itemPage++; playSFX(SFX_CLICK); return; }

    int start = itemPage * ITEMS_PER_PAGE;
    int end = min(playerInventory.size(), start + ITEMS_PER_PAGE);
    float btnW = 460;
    float btnH = 98;
    for (int i = start; i < end; i++) {
      int slot = i - start;
      float bx = boxX + 60 + (slot % 3) * (btnW + 45);
      float by = boxY + 95 + (slot / 3) * (btnH + 22);
      if (overBtn(bx, by, btnW, btnH)) {
        useItem(i);
        return;
      }
    }
  }
}

void executePlayerSkill(int skillIdx) {
  if (skillIdx == 1 && playerEnergy < VACUUM_ENERGY_COST) {
    playSFX(SFX_ERROR);
    currentDialogue = "* 能量不足（需要 " + VACUUM_ENERGY_COST + " 點能量），無法啟動狂暴吸塵器！\n* 請先使用普攻或道具回復能量。";
    battleState = BattleState.MENU;
    return;
  }

  float cardW = 280;
  float cardH = 310;
  float stageY = 120;
  float baseEnemyX = GAME_W - 260 - cardW;

  int dmg = 0;
  if (skillIdx == 0) {
    dmg = (int)random(11, 20) + playerAttackBuff;
    int recovered = min(maxEnergy - playerEnergy, 10);
    playerEnergy += recovered;
    enemyHP = max(0, enemyHP - dmg);
    currentDialogue = "* 你施展了「普攻：揮舞掃把」！\n* 對「" + enemyName + "」造成 " + dmg + " 點傷害，並回復了 " + recovered + " 點能量！";
    spawnDamagePopup(baseEnemyX + cardW / 2, stageY + 60, dmg, color(255, 225, 75));
  } else {
    playerEnergy = max(0, playerEnergy - VACUUM_ENERGY_COST);
    dmg = (int)random(18, 26) + playerAttackBuff;
    enemyHP = max(0, enemyHP - dmg);
    currentDialogue = "* 你消耗 " + VACUUM_ENERGY_COST + " 點能量啟動「技能：狂暴吸塵器」！\n* 對「" + enemyName + "」造成了 " + dmg + " 點強力傷害！";
    spawnDamagePopup(baseEnemyX + cardW / 2, stageY + 60, dmg, color(255, 110, 60));
  }

  playSFX(skillIdx == 0 ? SFX_ATTACK : SFX_SKILL);

  // 觸發玩家衝撞敵人 + 敵人受擊震動
  triggerAttackAnim(1);
  enemyShakeTimer = 18;
  // 命中特效：普攻是黃色斬擊，技能是更大的橘色交叉斬擊
  if (skillIdx == 0) spawnHitFX(baseEnemyX + cardW / 2, stageY + cardH / 2, color(255, 225, 75), 1, true, HIT_FX_DELAY);
  else spawnHitFX(baseEnemyX + cardW / 2, stageY + cardH / 2, color(255, 130, 50), 2, true, HIT_FX_DELAY);

  advanceAttackBuffTurn();

  if (enemyHP <= 0) {
    battleWon = true;
    currentDialogue += "\n* 「" + enemyName + "」被徹底清理乾淨了！";
  }
  battleState = BattleState.PLAYER_MSG;
}

void advanceAttackBuffTurn() {
  if (buffTurnsRemaining == 0) return;
  buffTurnsRemaining--;
  if (buffTurnsRemaining == 0) {
    playerAttackBuff = 0;
    currentDialogue += "\n* （能量飲料的攻擊加成效果結束了）";
  }
}

void useItem(int itemIdx) {
  if (itemIdx < 0 || itemIdx >= playerInventory.size()) return;
  Item it = playerInventory.get(itemIdx);
  int previousHP = playerHP;
  playSFX(SFX_ITEM);

  float cardW = 280;
  float cardH = 310;
  float stageY = 120;
  float basePlayerX = 260;
  float baseEnemyX = GAME_W - 260 - cardW;
  float playerCenterX = basePlayerX + cardW / 2;
  float playerCenterY = stageY + cardH / 2;

  if (it.type.equals("dev_sword")) {
    godMode = true;
    playerHP = maxHP;
    playHealSFX(previousHP);
    playerEnergy = maxEnergy;
    int overkill = enemyHP;
    enemyHP = 0;
    battleWon = true;
    triggerAttackAnim(1);
    enemyShakeTimer = 24;
    spawnHitFX(baseEnemyX + cardW / 2, stageY + cardH / 2, color(255, 215, 0), 2, true, HIT_FX_DELAY);
    spawnDamagePopup(baseEnemyX + cardW / 2, stageY + 60, max(999, overkill), color(255, 215, 0));
    spawnBuffArrowEffects(playerCenterX, playerCenterY, cardW, cardH);
    currentDialogue = "* 你拔出了「★開發者之劍」！\n* 【GOD MODE 已啟動】獲得永久無敵之身，並一擊秒殺了「" + enemyName + "」！";
    battleState = BattleState.PLAYER_MSG;
    return;
  }

  //playerEnergy = min(maxEnergy, playerEnergy + 15);

  if (it.type.equals("heal")) {
    playerHP = min(maxHP, playerHP + it.value);
    playHealSFX(previousHP);
    currentDialogue = "* 你使用了「" + it.name + "」！\n* 恢復了 " + it.value + " 點 HP（並回復 15 點能量）！";
    spawnHealPlusEffects(playerCenterX, playerCenterY, cardW, cardH, color(75, 235, 115));
  } else if (it.type.equals("energy")) {
    playerEnergy = min(maxEnergy, playerEnergy + it.value);
    currentDialogue = "* 你喝下了「" + it.name + "」！\n* 大幅恢復了 " + it.value + " 點能量！";
    spawnHealPlusEffects(playerCenterX, playerCenterY, cardW, cardH, color(80, 215, 255));
  } else if (it.type.equals("damage")) {
    int dmg = it.value + playerAttackBuff;
    enemyHP = max(0, enemyHP - dmg);
    triggerAttackAnim(1);
    enemyShakeTimer = 18;
    spawnHitFX(baseEnemyX + cardW / 2, stageY + cardH / 2, color(150, 255, 120), 1, false, HIT_FX_DELAY);   // 噴霧：綠色衝擊波
    spawnDamagePopup(baseEnemyX + cardW / 2, stageY + 60, dmg, color(255, 120, 70));
    currentDialogue = "* 你噴灑了「" + it.name + "」！\n* 對敵人造成 " + dmg + " 點傷害（並回復 15 點能量）！";
    if (enemyHP <= 0) {
      battleWon = true;
      currentDialogue += "\n* 「" + enemyName + "」被徹底消滅了！";
    }
  } else if (it.type.equals("buff_attack")) {
    playerAttackBuff += it.value;
    buffTurnsRemaining = 3;
    spawnBuffArrowEffects(playerCenterX, playerCenterY, cardW, cardH);
    currentDialogue = "* 你喝下了「" + it.name + "」，並回復 15 點能量！"
      + "\n* 本次攻擊力 +" + it.value + "，累計攻擊加成 +" + playerAttackBuff
      + "，剩餘 " + buffTurnsRemaining + " 回合。";
  }

  if (!it.type.equals("buff_attack")) advanceAttackBuffTurn();

  it.quantity--;
  if (it.quantity <= 0) {
    playerInventory.remove(itemIdx);
  }
  battleState = BattleState.PLAYER_MSG;
}

void executeEnemyTurn() {
  float cardW = 280;
  float stageY = 120;
  float basePlayerX = 260;

  // 觸發敵人衝撞玩家 + 玩家受擊震動
  triggerAttackAnim(2);
  playerShakeTimer = 18;

  if (godMode) {
    playerHP = maxHP;
    playerEnergy = maxEnergy;
    spawnDamagePopup(basePlayerX + cardW / 2, stageY + 60, 0, color(255, 215, 0));
    spawnHitFX(basePlayerX + cardW / 2, stageY + 155, color(255, 215, 0), 1, false, HIT_FX_DELAY);   // 護盾彈開：金色衝擊波
    currentDialogue = "* 「" + enemyName + "」發動攻擊，但被【開發者無敵護盾】完全彈開（0 傷害）！";
    battleState = BattleState.ENEMY_MSG;
    playSFX(SFX_CLICK);
    return;
  }

  int baseDmg = currentNode.type.equals("BOSS") ? (7 + currentFloor * 2)
              : currentNode.type.equals("ELITE") ? (7 + currentFloor)
              : (3 + currentFloor);
  int enemyDmg = max(2, (int)random(baseDmg * 0.8, baseDmg * 1.15));

  playerHP = max(0, playerHP - enemyDmg);
  playSFX(SFX_HIT);
  spawnDamagePopup(basePlayerX + cardW / 2, stageY + 60, enemyDmg, color(255, 75, 75));
  spawnPlayerHurtFX(basePlayerX + cardW / 2, stageY + 155, HIT_FX_DELAY);   // 受擊：紅色衝擊波 + 畫面閃紅光
  currentDialogue = "* 「" + enemyName + "」發動反擊！\n* 造成了 " + enemyDmg + " 點衛生精神傷害！";
  if (playerHP <= 0) {
    currentDialogue += "\n* 你的體力耗盡了...";
  }
  battleState = BattleState.ENEMY_MSG;
}

void handleBossDefeat() {
  int reward = currentNode.type.equals("BOSS") ? 60
             : currentNode.type.equals("ELITE") ? 38 : 18;
  money += reward;

  int healAfterWin = 15;
  int energyAfterWin = 20;
  int previousHP = playerHP;
  playerHP = min(maxHP, playerHP + healAfterWin);
  playSFX(playerHP > previousHP ? SFX_HEAL : SFX_CLICK);
  playerEnergy = min(maxEnergy, playerEnergy + energyAfterWin);

  statusLog = "清理了 " + enemyName + "！獲得 $" + reward + "，並回復 " + healAfterWin + " HP / " + energyAfterWin + " 能量";

if (currentNode.type.equals("BOSS")) {
    if (currentFloor < totalFloors) {
      currentFloor++;
      generateFloorMap(currentFloor);
      gameState = 0;
      statusLog = "擊敗了 " + enemyName + "！進入第 " + currentFloor + " 層（獲得 $" + reward + "）！";
    } else {
      // 打贏最終 BOSS：先播放最終劇情（播完後會自動切到 gameState = 4 結局畫面）
      startVisualNovel(getMainStory("story_ending"), false, true);
    }
  } else {
    gameState = 0;
  }
  resetBattle();
}