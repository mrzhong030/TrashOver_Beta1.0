// ============================================
// BattleSystem.pde - Undertale 風格回合制戰鬥系統
// 含：待機律動、衝撞攻擊、粒子特效、數值平衡、CH0 嚴格逐步教學 + 能量獨立確認按鈕
// 含：戰前快照與死亡後「重新戰鬥」、DEV 測試指令 Zhong89、福利社阿姨獨立災厄 BOSS 串接
// 含：第 1~4 層關底 BOSS (FloorBosses.pde)、第 5 層最終 BOSS (DormGodBoss.pde) 與一般小怪/精英怪 (MobSkills.pde) 串接
// God Mode：完整播放所有攻擊動畫與特效，鎖滿血量/能量，不扣血且不直接秒殺敵人
// ============================================

enum BattleState { MENU, SKILL_SELECT, ITEM_SELECT, PLAYER_MSG, ENEMY_MSG }
BattleState battleState = BattleState.MENU;

ArrayList<Item> playerInventory = new ArrayList<Item>();
String currentDialogue = "";
boolean battleWon = false;

int playerAttackBuff = 0;
int buffTurnsRemaining = 0;

final int VACUUM_ENERGY_COST = 25;

// ============================================
// 戰前快照變數（供死亡後「重新戰鬥」還原進度）
// ============================================
boolean hasBattleSnapshot = false;
int snapPlayerHP = 70;
int snapPlayerEnergy = 100;
int snapMoney = 20;
String snapEnemyName = "";
int snapEnemyMaxHP = 50;
ArrayList<Item> snapInventory = new ArrayList<Item>();

void saveBattleSnapshot() {
  hasBattleSnapshot = true;
  snapPlayerHP = max(1, playerHP);
  snapPlayerEnergy = playerEnergy;
  snapMoney = money;
  snapEnemyName = enemyName;
  snapEnemyMaxHP = max(1, enemyMaxHP);
  snapInventory.clear();
  for (Item it : playerInventory) {
    snapInventory.add(new Item(it.id, it.name, it.description, it.type, it.value, it.quantity));
  }
}

void retryCurrentBattle() {
  resetBattle();

  if (hasBattleSnapshot) {
    playerHP = max(1, snapPlayerHP);
    playerEnergy = (currentFloor == 0) ? 0 : snapPlayerEnergy;
    money = snapMoney;
    enemyName = snapEnemyName;
    enemyMaxHP = snapEnemyMaxHP;
    enemyHP = snapEnemyMaxHP;

    playerInventory.clear();
    for (Item it : snapInventory) {
      playerInventory.add(new Item(it.id, it.name, it.description, it.type, it.value, it.quantity));
    }
  } else {
    playerHP = maxHP;
    playerEnergy = (currentFloor == 0) ? 0 : maxEnergy;
    enemyHP = max(1, enemyMaxHP);
  }

  saveBattleSnapshot();
  gameState = 1;
  statusLog = "重新挑戰「" + enemyName + "」！";
}

// DEV 測試指令：在戰鬥中輸入 "Zhong89" 使角色立即死亡
void triggerDevDeathCheat() {
  godMode = false;
  playerHP = 0;
  playerShakeTimer = 22;
  float cardW = 280;
  float stageY = 120;
  float basePlayerX = 260;
  spawnDamagePopup(basePlayerX + cardW / 2, stageY + 60, 9999, color(255, 60, 60));
  spawnPlayerHurtFX(basePlayerX + cardW / 2, stageY + 155, 0);
  playSFX(SFX_HIT);
  currentDialogue = "* 【DEV 測試指令 Zhong89】測試用致命傷害已觸發，你的 HP 歸零了！\n* 點擊滑鼠左鍵進入戰敗畫面測試「重新戰鬥」功能。";
  battleState = BattleState.ENEMY_MSG;
  statusLog = "【DEV】已觸發 Zhong89 角色死亡測試！";
}

// ============================================
// CH0 嚴格逐步教學狀態機 + 能量圈選獨立確認按鈕
// ============================================
int ch0TutStep = 0;

boolean ch0IntroModalShown = false;
boolean ch0DidBasicAttack = false;
boolean ch0EnergyConfirmActive = false;
boolean ch0EnergyConfirmDone = false;
boolean ch0DidObserve = false;
boolean ch0ObserveModalShown = false;
boolean ch0DidUseItem = false;
boolean ch0ItemModalShown = false;
boolean ch0DidSkillAttack = false;
boolean ch0SkillModalShown = false;

boolean ch0ModalOpen = false;
String ch0ModalTitle = "";
String ch0ModalDesc = "";
String ch0ModalDiagramKey = "tut_step_basic";
int ch0ModalStageIdx = 0;
boolean ch0HighlightEnergy = false;

String ch0LockMsg = "";
int ch0LockMsgTimer = 0;

float ch0ConfirmBtnX = 0;
float ch0ConfirmBtnY = 0;
float ch0ConfirmBtnW = 240;
float ch0ConfirmBtnH = 68;

float ch0EnergyBtnX = 0;
float ch0EnergyBtnY = 0;
float ch0EnergyBtnW = 220;
float ch0EnergyBtnH = 68;

String[] playerSkills = {
  "普攻：揮舞掃把（回復 12 能量）",
  "技能：狂暴吸塵器（消耗 25 能量）"
};

String[] skillDescs = {
  "造成 14~22 點穩定傷害，並順勢回復 12 點能量。",
  "消耗 25 點能量，造成 48~66 點強力爆發傷害。"
};

int itemPage = 0;
final int ITEMS_PER_PAGE = 6;

// ============================================
// 戰鬥動畫與視覺特效系統變數
// ============================================
int animActor = 0;
int animTimer = 0;
final int ANIM_DURATION = 26;
int playerShakeTimer = 0;
int enemyShakeTimer = 0;

int playerDefendTimer = 0;
final int DEFEND_ANIM_DURATION = 42;

class BattleVFX {
  float x, y;
  float vx, vy;
  String kind;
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
      vy *= 0.94;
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
      fill(0, alpha);
      text(text, x - 3, y);
      text(text, x + 3, y);
      text(text, x, y - 3);
      text(text, x, y + 3);
      fill(red(col), green(col), blue(col), alpha);
      text(text, x, y);
    } else if (kind.equals("HEAL_PLUS")) {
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
      pushMatrix();
      translate(x, y);
      stroke(60, 25, 0, alpha * 0.85);
      strokeWeight(3);
      fill(red(col), green(col), blue(col), alpha);
      beginShape();
      vertex(0, -size * 0.65);
      vertex(size * 0.55, 0);
      vertex(size * 0.22, 0);
      vertex(size * 0.22, size * 0.55);
      vertex(-size * 0.22, size * 0.55);
      vertex(-size * 0.22, 0);
      vertex(-size * 0.55, 0);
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
    95,
    46
  ));
}

void spawnHealPlusEffects(float centerX, float centerY, float areaW, float areaH, color c) {
  for (int i = 0; i < 8; i++) {
    float px = centerX + random(-areaW * 0.42, areaW * 0.42);
    float py = centerY + random(-areaH * 0.25, areaH * 0.35);
    float vx = random(-0.4, 0.4);
    float vy = random(-1.8, -1.0);
    int life = int(random(95, 130));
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
    int life = int(random(95, 130));
    float sz = random(26, 38);
    battleVFXList.add(new BattleVFX(px, py, vx, vy, "BUFF_ARROW", "", color(255, 155, 30), life, sz));
  }
}

final boolean HIT_FX_ENABLED = true;
final int HIT_FX_DELAY = 10;

class HitFX {
  String kind;
  float x, y, vx, vy;
  float size, angle;
  color col;
  int delay;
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
    vx *= 0.88;
    vy *= 0.88;
    life--;
  }

  void display() {
    if (delay > 0 || life <= 0) return;
    float t = 1.0 - (float)life / maxLife;
    float alpha = 255 * (1.0 - t);
    pushStyle();
    if (kind.equals("SLASH")) {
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
      fill(255, alpha);
      beginShape();
      vertex(-len * 0.42, 0);
      quadraticVertex(0, -thick * 1.5, len * 0.42, 0);
      quadraticVertex(0, -thick * 0.9, -len * 0.42, 0);
      endShape(CLOSE);
      popMatrix();
    } else if (kind.equals("RING")) {
      noFill();
      stroke(col, alpha);
      strokeWeight(max(1.5, size * 0.09 * (1.0 - t)));
      float d = size * (0.25 + 0.95 * sqrt(t));
      ellipse(x, y, d, d);
    } else if (kind.equals("SPARK")) {
      stroke(col, alpha);
      strokeWeight(size);
      line(x, y, x - vx * 2.6, y - vy * 2.6);
    } else if (kind.equals("FLASH")) {
      noStroke();
      fill(col, 110 * (1.0 - t));
      rect(0, 80, GAME_W, GAME_H - 80);
    }
    popStyle();
  }
}

ArrayList<HitFX> hitFXList = new ArrayList<HitFX>();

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

  if (currentFloor == 0) {
    playerEnergy = 0;
    boolean hasHeal = false;
    for (Item it : playerInventory) {
      if ("heal".equals(it.type) && it.quantity > 0) {
        hasHeal = true;
        break;
      }
    }
    if (!hasHeal) {
      JSONObject healDef = getItemDef("item_wet_wipe");
      if (healDef != null) {
        playerInventory.add(0, new Item(
          healDef.getString("id"),
          healDef.getString("name"),
          healDef.getString("description"),
          healDef.getString("type"),
          healDef.getInt("value"),
          1
        ));
      } else {
        playerInventory.add(0, new Item("item_wet_wipe", "酒精濕紙巾", "恢復 40 HP", "heal", 40, 1));
      }
    }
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

  if (currentFloor == 0) {
    playerEnergy = 0;
  }

  ch0TutStep = 0;
  ch0IntroModalShown = false;
  ch0DidBasicAttack = false;
  ch0EnergyConfirmActive = false;
  ch0EnergyConfirmDone = false;
  ch0DidObserve = false;
  ch0ObserveModalShown = false;
  ch0DidUseItem = false;
  ch0ItemModalShown = false;
  ch0DidSkillAttack = false;
  ch0SkillModalShown = false;

  ch0ModalOpen = false;
  ch0ModalTitle = "";
  ch0ModalDesc = "";
  ch0ModalDiagramKey = "tut_step_basic";
  ch0ModalStageIdx = 0;
  ch0HighlightEnergy = false;

  ch0LockMsg = "";
  ch0LockMsgTimer = 0;

  animActor = 0;
  animTimer = 0;
  playerShakeTimer = 0;
  enemyShakeTimer = 0;
  playerDefendTimer = 0;
  battleVFXList.clear();
  hitFXList.clear();

  resetShopKeeperBossFX();
  resetFloorBossState();
  resetMobSkillState();
  resetDormGodState();
}

// ============================================
// CH0 嚴格逐步教學控制
// ============================================

boolean isCH0TutorialActive() {
  return currentFloor == 0;
}

boolean isHealItem(Item it) {
  return it != null && "heal".equals(it.type) && it.quantity > 0;
}

int getFirstCH0HealItemIndex() {
  for (int i = 0; i < playerInventory.size(); i++) {
    if (isHealItem(playerInventory.get(i))) {
      return i;
    }
  }
  return -1;
}

void openCH0TutorialModal(int stageIdx, String title, String desc, String diagramKey, boolean highlightEnergy) {
  ch0ModalOpen = true;
  ch0ModalStageIdx = stageIdx;
  ch0ModalTitle = title;
  ch0ModalDesc = desc;
  ch0ModalDiagramKey = diagramKey;
  ch0HighlightEnergy = highlightEnergy;
  playSFX(SFX_CLICK);
}

void confirmCH0TutorialModal() {
  if (!ch0ModalOpen) return;
  ch0ModalOpen = false;
  playSFX(SFX_CLICK);

  if (ch0ModalStageIdx == 0) {
    ch0TutStep = 0;
  } else if (ch0ModalStageIdx == 2) {
    ch0TutStep = 2;
  } else if (ch0ModalStageIdx == 3) {
    ch0TutStep = 3;
  } else if (ch0ModalStageIdx == 4) {
    ch0TutStep = 5;
  }
}

void evaluateCH0TurnStartTutorial() {
  if (!isCH0TutorialActive() || battleWon || playerHP <= 0) return;

  if (!ch0IntroModalShown) {
    ch0IntroModalShown = true;
    ch0TutStep = 0;
    openCH0TutorialModal(
      0,
      "CH0 教學（1/5）：先用「普攻：揮舞掃把」試探攻擊",
      "初始能量為 10，普攻造成 14~22 傷害並回復 12 能量（還不足以開大招）。\n按「確定」後，依照箭頭點【技能戰鬥】→【普攻：揮舞掃把】！",
      "tut_step_basic",
      false
    );
    return;
  }

  if (ch0DidBasicAttack && !ch0EnergyConfirmDone) {
    ch0EnergyConfirmActive = true;
    ch0HighlightEnergy = true;
    ch0TutStep = -1;
    currentDialogue = "* 【教學 2/5：認識能量 EN】請看上方黃框圈出來的「能量 EN」！\n* 普攻回 12 能量，還差一點才到「狂暴吸塵器」所需的 25 能量。請按右側【確定】繼續下一步！";
    return;
  }

  if (ch0EnergyConfirmDone && !ch0DidObserve && !ch0ObserveModalShown) {
    ch0ObserveModalShown = true;
    openCH0TutorialModal(
      2,
      "CH0 教學（3/5）：用「觀察敵情」快速回滿大招能量",
      "觀察敵情雖不攻擊，但能一口氣回復 25 點能量並看清敵人狀態（比普攻回能更多）！\n按「確定」後，請依照箭頭點【觀察敵情 (+25 能量)】！",
      "tut_step_observe",
      true
    );
    return;
  }

  if (ch0DidObserve && !ch0DidUseItem && !ch0ItemModalShown) {
    ch0ItemModalShown = true;
    openCH0TutorialModal(
      3,
      "CH0 教學（4/5）：使用「回血物品」補血並回能",
      "戰鬥中受到傷害時，可使用背包的「回血物品」恢復 HP，並額外回復 10 點能量！\n按「確定」後，請依照箭頭點【背包物品】並使用回血道具！",
      "tut_step_item",
      true
    );
    return;
  }

  if (ch0DidUseItem && !ch0DidSkillAttack && !ch0SkillModalShown) {
    ch0SkillModalShown = true;
    openCH0TutorialModal(
      4,
      "CH0 教學（5/5）：施放「狂暴吸塵器」打出爆發傷害！",
      "「狂暴吸塵器」消耗 25 能量，造成 48~66 點強力爆發傷害！\n按「確定」後，請依照箭頭點【技能戰鬥】→【狂暴吸塵器】收尾！",
      "tut_step_skill",
      true
    );
    return;
  }

  if (!ch0DidBasicAttack) {
    ch0TutStep = 0;
  } else if (!ch0EnergyConfirmDone) {
    ch0TutStep = -1;
  } else if (!ch0DidObserve) {
    ch0TutStep = 2;
  } else if (!ch0DidUseItem) {
    ch0TutStep = 3;
  } else if (!ch0DidSkillAttack) {
    ch0TutStep = 5;
  } else {
    ch0TutStep = 7;
  }
}

void triggerCH0LockWarning(String msg) {
  ch0LockMsg = msg;
  ch0LockMsgTimer = 150;
  playSFX(SFX_ERROR);
}

boolean isCH0MenuActionAllowed(int actionIdx) {
  if (!isCH0TutorialActive()) return true;
  if (ch0EnergyConfirmActive || ch0TutStep == -1) return false;
  if (ch0TutStep == 0 || ch0TutStep == 5) return actionIdx == 0;
  if (ch0TutStep == 2) return actionIdx == 2;
  if (ch0TutStep == 3) return actionIdx == 1;
  if (ch0TutStep == 7) return true;
  return false;
}

boolean isCH0SkillAllowed(int skillIdx) {
  if (!isCH0TutorialActive()) return true;
  if (ch0EnergyConfirmActive || ch0TutStep == -1) return false;
  if (ch0TutStep == 1) return skillIdx == 0;
  if (ch0TutStep == 6) return skillIdx == 1;
  if (ch0TutStep == 7) return true;
  return false;
}

boolean isCH0ItemAllowed(Item it) {
  if (!isCH0TutorialActive()) return true;
  if (ch0EnergyConfirmActive || ch0TutStep == -1) return false;
  if (ch0TutStep == 4) return isHealItem(it);
  if (ch0TutStep == 7) return it != null && it.quantity > 0;
  return false;
}

void drawPointerArrow(float tipX, float tipY, String dir, color col) {
  float bob = sin(frameCount * 0.14) * 9;
  pushStyle();
  stroke(255);
  strokeWeight(2.5);
  fill(col);

  pushMatrix();
  if ("LEFT".equals(dir)) {
    translate(tipX - bob, tipY);
    beginShape();
    vertex(0, 0);
    vertex(-24, -15);
    vertex(-16, -6);
    vertex(-42, -6);
    vertex(-42, 6);
    vertex(-16, 6);
    vertex(-24, 15);
    endShape(CLOSE);
  } else if ("TOP".equals(dir)) {
    translate(tipX, tipY - bob);
    beginShape();
    vertex(0, 0);
    vertex(-15, -24);
    vertex(-6, -16);
    vertex(-6, -42);
    vertex(6, -42);
    vertex(6, -16);
    vertex(15, -24);
    endShape(CLOSE);
  }
  popMatrix();
  popStyle();
}

void drawCH0EnergyHighlightCircle() {
  if (!isCH0TutorialActive() || !ch0HighlightEnergy) return;

  float pulse = sin(frameCount * 0.14) * 5.0;
  pushStyle();
  noFill();
  stroke(255, 220, 55);
  strokeWeight(4.5);

  float cardW = 280;
  float stageY = 120;
  float cardH = 310;
  float basePlayerX = 260;
  float enBarX = basePlayerX;
  float enBarY = stageY + cardH + 92;
  rect(enBarX - 14 - pulse * 0.5, enBarY - 34 - pulse * 0.5, cardW + 28 + pulse, 64 + pulse, 14);
  drawPointerArrow(enBarX - 18, enBarY - 2, "LEFT", color(80, 215, 255));

  rect(196 - pulse * 0.4, 14, 240 + pulse * 0.8, 50, 10);

  fill(255, 225, 80);
  noStroke();
  textAlign(LEFT, CENTER);
  textSize(20);
  text("◀ 能量看這裡（狂暴吸塵器耗 25 能量）", enBarX + cardW + 22, enBarY + 10);
  popStyle();
}

void drawCH0CenterTutorialModal() {
  if (!ch0ModalOpen) return;

  pushStyle();
  noStroke();
  fill(0, 0, 0, 205);
  rect(0, 0, GAME_W, GAME_H);

  float modalW = 1160;
  float modalH = 740;
  float mx = (GAME_W - modalW) / 2.0;
  float my = (GAME_H - modalH) / 2.0 + 16;

  fill(18, 22, 32);
  stroke(255, 205, 65);
  strokeWeight(4);
  rect(mx, my, modalW, modalH, 14);

  fill(255, 215, 80);
  textAlign(LEFT, TOP);
  textSize(31);
  text(ch0ModalTitle, mx + 42, my + 26);

  fill(238, 244, 255);
  textSize(22);
  textLeading(32);
  text(ch0ModalDesc, mx + 42, my + 70, modalW - 84, 100);

  float imgX = mx + 42;
  float imgY = my + 178;
  float imgW = modalW - 84;
  float imgH = 435;

  PImage art = loadImageSafe(ch0ModalDiagramKey + ".png");
  if (art != null) {
    fill(10, 12, 18);
    stroke(110, 130, 165);
    strokeWeight(2.5);
    rect(imgX, imgY, imgW, imgH, 10);
    imageMode(CORNER);
    image(art, imgX + 8, imgY + 8, imgW - 16, imgH - 16);
  } else {
    drawLargeBuiltInDiagram(imgX, imgY, imgW, imgH, ch0ModalStageIdx);
  }

  ch0ConfirmBtnW = 240;
  ch0ConfirmBtnH = 68;
  ch0ConfirmBtnX = mx + modalW - ch0ConfirmBtnW - 42;
  ch0ConfirmBtnY = my + modalH - ch0ConfirmBtnH - 22;

  drawUTButton("[ 確定 ]", ch0ConfirmBtnX, ch0ConfirmBtnY, ch0ConfirmBtnW, ch0ConfirmBtnH, color(90, 235, 130));

  fill(185, 195, 215);
  textAlign(LEFT, CENTER);
  textSize(20);
  text("※ 閱讀示意圖後，請點擊右側「確定」繼續下一步教學", mx + 42, ch0ConfirmBtnY + ch0ConfirmBtnH / 2.0);

  popStyle();
}

void drawLargeBuiltInDiagram(float x, float y, float w, float h, int stageIdx) {
  fill(12, 16, 25);
  stroke(85, 110, 150);
  strokeWeight(2.5);
  rect(x, y, w, h, 10);

  float cardW = 192;
  float cardH = 185;
  float gap = 26;
  float totalW = cardW * 5 + gap * 4;
  float startX = x + (w - totalW) / 2.0;
  float cy = y + h / 2.0 + 18;

  String[] titles = {
    "1. 普攻掃把",
    "2. 能量圈選",
    "3. 觀察敵情",
    "4. 回血物品",
    "5. 狂暴吸塵器"
  };
  String[] subs = {
    "14~22 傷害\n回復 12 能量",
    "滿 25 能量可放\n注意能量條變化",
    "專心回 25 能量\n掌握敵人血量",
    "恢復 HP 並回能\n支援持久戰鬥",
    "消耗 25 能量\n48~66 爆發傷害"
  };

  for (int i = 0; i < 5; i++) {
    float cx = startX + i * (cardW + gap);
    float topY = cy - cardH / 2.0;
    boolean active = (i == stageIdx);
    boolean isEnergyCard = (i == 1);

    fill(active ? color(62, 46, 16) : (isEnergyCard ? color(18, 42, 62) : color(24, 30, 42)));
    stroke(active ? color(255, 210, 60) : (isEnergyCard ? color(80, 210, 255) : color(80, 95, 120)));
    strokeWeight(active ? 4 : (isEnergyCard ? 3 : 2));
    rect(cx, topY, cardW, cardH, 10);

    if (isEnergyCard) {
      noFill();
      stroke(80, 225, 255);
      strokeWeight(2.5);
      rect(cx - 5, topY - 5, cardW + 10, cardH + 10, 13);
    }

    fill(active ? color(255, 225, 110) : (isEnergyCard ? color(110, 225, 255) : color(210)));
    noStroke();
    textAlign(CENTER, TOP);
    textSize(20);
    text(titles[i], cx + cardW / 2.0, topY + 18);

    fill(active ? color(255, 245, 215) : color(165, 178, 198));
    textSize(17);
    textLeading(25);
    text(subs[i], cx + cardW / 2.0, topY + 62);

    if (active) {
      drawPointerArrow(cx + cardW / 2.0, topY - 8, "TOP", color(255, 215, 55));
    }

    if (i < 4) {
      float ax1 = cx + cardW + 5;
      float ax2 = cx + cardW + gap - 5;
      stroke(140, 175, 220);
      strokeWeight(3);
      line(ax1, cy, ax2, cy);
      line(ax2, cy, ax2 - 10, cy - 7);
      line(ax2, cy, ax2 - 10, cy + 7);
    }
  }
}

void drawBattleUI() {
  drawSceneBackground(getBattleBackground(), color(22, 24, 30), BG_DIM_BATTLE);

  if (currentDialogue.equals("") && playerHP > 0 && !battleWon) {
    saveBattleSnapshot();
    if (isCH0TutorialActive()) {
      currentDialogue = "* 【CH0 教學戰鬥】「" + enemyName + "」擋住了去路！\n* 請依照教學步驟與指示箭頭進行操作。";
    } else {
      currentDialogue = "* 「" + enemyName + "」擋住了你的去路！\n* 合理搭配普攻回能、技能爆發與道具才能撐過去。";
    }
  }

  float stageY = 120;
  float cardW = 280;
  float cardH = 310;
  float basePlayerX = 260;
  float baseEnemyX = GAME_W - 260 - cardW;

  float playerIdleY = sin(frameCount * 0.055) * 9.0;
  float enemyIdleY  = sin(frameCount * 0.055 + PI * 0.8) * 9.0;

  float pOffsetX = 0, pOffsetY = playerIdleY;
  float eOffsetX = 0, eOffsetY = enemyIdleY;
  float lungeDist = (baseEnemyX - basePlayerX) - cardW * 0.55;

  if (animTimer > 0) {
    float progress = 1.0 - (float)animTimer / ANIM_DURATION;
    float lungeCurve;
    if (progress < 0.42) {
      float t = progress / 0.42;
      lungeCurve = t * t;
    } else {
      float t = 1.0 - (progress - 0.42) / 0.58;
      lungeCurve = t * t;
    }

    if (animActor == 1) {
      pOffsetX = lungeCurve * lungeDist;
      pOffsetY = -sin(progress * PI) * 18;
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

  drawHPBar(basePlayerX, stageY + cardH + 34, cardW, playerHP, maxHP, color(80, 210, 110), "玩家 HP");
  drawHPBar(basePlayerX, stageY + cardH + 92, cardW, playerEnergy, maxEnergy, color(70, 195, 255), "能量 EN");
  drawHPBar(baseEnemyX, stageY + cardH + 34, cardW, enemyHP, enemyMaxHP, color(230, 80, 80), enemyName);

  drawCH0EnergyHighlightCircle();
  updateAndDrawShopKeeperBossFX();
  updateAndDrawFloorBossFX();
  updateAndDrawMobSkillFX();
  updateAndDrawDormGodFX();

  if (animActor == 2) {
    drawPlayerSprite(basePlayerX + pOffsetX, stageY + pOffsetY, cardW, cardH);
    drawEnemySprite(baseEnemyX + eOffsetX, stageY + eOffsetY, cardW, cardH);
  } else {
    drawEnemySprite(baseEnemyX + eOffsetX, stageY + eOffsetY, cardW, cardH);
    drawPlayerSprite(basePlayerX + pOffsetX, stageY + pOffsetY, cardW, cardH);
  }

  for (int i = hitFXList.size() - 1; i >= 0; i--) {
    HitFX fx = hitFXList.get(i);
    fx.update();
    fx.display();
    if (fx.isDead()) {
      hitFXList.remove(i);
    }
  }

  for (int i = battleVFXList.size() - 1; i >= 0; i--) {
    BattleVFX vfx = battleVFXList.get(i);
    vfx.update();
    vfx.display();
    if (vfx.life <= 0) {
      battleVFXList.remove(i);
    }
  }

  float boxX = 120;
  float boxY = 585;
  float boxW = GAME_W - 240;
  float boxH = 435;

  fill(12, 14, 18);
  stroke(255);
  strokeWeight(5);
  rect(boxX, boxY, boxW, boxH, 8);

  if (battleState == BattleState.MENU) {
    if (isCH0TutorialActive()) {
      evaluateCH0TurnStartTutorial();
    }

    float textMaxW = (isCH0TutorialActive() && ch0EnergyConfirmActive) ? (boxW - 390) : (boxW - 110);
    fill(255);
    textAlign(LEFT, TOP);
    textSize(30);
    textLeading(40);
    text(currentDialogue, boxX + 55, boxY + 38, textMaxW, 175);

    if (isCH0TutorialActive() && ch0LockMsgTimer > 0 && !ch0LockMsg.isEmpty()) {
      ch0LockMsgTimer--;
      fill(255, 85, 85);
      textAlign(LEFT, TOP);
      textSize(23);
      text("※ " + ch0LockMsg, boxX + 55, boxY + 220);
    }

    if (isCH0TutorialActive() && ch0EnergyConfirmActive && !ch0ModalOpen) {
      ch0EnergyBtnW = 220;
      ch0EnergyBtnH = 68;
      ch0EnergyBtnX = boxX + boxW - ch0EnergyBtnW - 60;
      ch0EnergyBtnY = boxY + 62;
      drawUTButton("[ 確定 ]", ch0EnergyBtnX, ch0EnergyBtnY, ch0EnergyBtnW, ch0EnergyBtnH, color(90, 235, 130));
      drawPointerArrow(ch0EnergyBtnX - 10, ch0EnergyBtnY + ch0EnergyBtnH / 2.0, "LEFT", color(90, 235, 130));
    }

    float btnW = 440;
    float btnH = 88;
    float gap = 65;
    float startBtnX = GAME_W/2 - (btnW * 3 + gap * 2) / 2;
    float btnY = boxY + boxH - 125;

    boolean allow0 = isCH0MenuActionAllowed(0);
    boolean allow1 = isCH0MenuActionAllowed(1) && !(isShopStealBattle && auntieItemLockTurns > 0);
    boolean allow2 = isCH0MenuActionAllowed(2);

    String itemBtnLabel = (isShopStealBattle && auntieItemLockTurns > 0)
      ? ("[ 背包已鎖 (" + auntieItemLockTurns + ") ]")
      : ("[ 背包物品 (" + playerInventory.size() + ") ]");

    drawUTButton("[ 技能戰鬥 ]", startBtnX, btnY, btnW, btnH, allow0 ? color(255, 160, 40) : color(75));
    drawUTButton(itemBtnLabel, startBtnX + btnW + gap, btnY, btnW, btnH, allow1 ? color(80, 180, 255) : color(180, 70, 70));
    drawUTButton("[ 觀察敵情 (+25 能量) ]", startBtnX + (btnW + gap) * 2, btnY, btnW, btnH, allow2 ? color(120, 220, 130) : color(75));

    if (isCH0TutorialActive() && !ch0ModalOpen && !ch0EnergyConfirmActive) {
      if (ch0TutStep == 0 || ch0TutStep == 5) {
        drawPointerArrow(startBtnX - 8, btnY + btnH / 2.0, "LEFT", color(255, 210, 50));
      } else if (ch0TutStep == 2) {
        drawPointerArrow(startBtnX + (btnW + gap) * 2 - 8, btnY + btnH / 2.0, "LEFT", color(120, 235, 140));
      } else if (ch0TutStep == 3) {
        drawPointerArrow(startBtnX + btnW + gap - 8, btnY + btnH / 2.0, "LEFT", color(90, 210, 255));
      }
    }

  } else if (battleState == BattleState.SKILL_SELECT) {
    fill(255, 210, 90);
    textAlign(LEFT, TOP);
    textSize(26);
    String header = "* 請選擇要使用的清潔招式（目前能量：" + playerEnergy + " / " + maxEnergy + "）：";
    if (isCH0TutorialActive() && ch0LockMsgTimer > 0 && !ch0LockMsg.isEmpty()) {
      ch0LockMsgTimer--;
      header = "※ " + ch0LockMsg;
    }
    text(header, boxX + 55, boxY + 35);

    float btnW = 680;
    float btnH = 125;
    for (int i = 0; i < playerSkills.length; i++) {
      float bx = boxX + 60 + i * (btnW + 70);
      float by = boxY + 100;
      boolean canUse = ((i == 0) || (playerEnergy >= VACUUM_ENERGY_COST)) && isCH0SkillAllowed(i);
      color btnAccent = canUse ? color(255, 160, 40) : color(95);
      String btnText = playerSkills[i] + "\n" + skillDescs[i];
      if (i == 1 && playerEnergy < VACUUM_ENERGY_COST) {
        btnText += "【能量不足】";
      } else if (isCH0TutorialActive() && !isCH0SkillAllowed(i)) {
        btnText += "【教學步驟未到】";
      }
      drawUTButton(btnText, bx, by, btnW, btnH, btnAccent);

      if (isCH0TutorialActive() && !ch0ModalOpen && isCH0SkillAllowed(i)) {
        drawPointerArrow(bx - 8, by + btnH / 2.0, "LEFT", color(255, 210, 50));
      }
    }
    drawUTButton("← 返回", boxX + boxW - 260, boxY + boxH - 105, 210, 72, color(160));

  } else if (battleState == BattleState.ITEM_SELECT) {
    fill(120, 200, 255);
    textAlign(LEFT, TOP);
    textSize(26);
    String itemHeader = (isCH0TutorialActive() && ch0TutStep == 4)
      ? "* 【CH0 教學】請點選箭頭指向的「回血物品」恢復 HP 並回能："
      : "* 請選擇要使用的背包物品（使用道具額外回復 10 能量）：";
    if (isCH0TutorialActive() && ch0LockMsgTimer > 0 && !ch0LockMsg.isEmpty()) {
      ch0LockMsgTimer--;
      itemHeader = "※ " + ch0LockMsg;
    }
    text(itemHeader, boxX + 55, boxY + 35);

    if (playerInventory.size() == 0) {
      fill(180);
      textSize(28);
      text("* 你的背包裡空無一物...", boxX + 60, boxY + 130);
    } else {
      int maxPage = max(0, (playerInventory.size() - 1) / ITEMS_PER_PAGE);
      itemPage = constrain(itemPage, 0, maxPage);
      int start = itemPage * ITEMS_PER_PAGE;
      int end = min(playerInventory.size(), start + ITEMS_PER_PAGE);
      int firstHealIdx = getFirstCH0HealItemIndex();

      float btnW = 460;
      float btnH = 98;
      for (int i = start; i < end; i++) {
        Item it = playerInventory.get(i);
        int slot = i - start;
        float bx = boxX + 60 + (slot % 3) * (btnW + 45);
        float by = boxY + 95 + (slot / 3) * (btnH + 22);
        boolean allowed = isCH0ItemAllowed(it);
        color itemColor = !allowed ? color(80) : (it.type.equals("dev_sword") ? color(255, 215, 0) : color(80, 180, 255));
        String label = it.name + " x" + it.quantity + "\n" + it.description;
        if (isCH0TutorialActive() && ch0TutStep == 4 && !allowed) {
          label += "【非回血物品】";
        }
        drawUTButton(label, bx, by, btnW, btnH, itemColor);

        if (isCH0TutorialActive() && !ch0ModalOpen && ch0TutStep == 4 && i == firstHealIdx) {
          drawPointerArrow(bx - 8, by + btnH / 2.0, "LEFT", color(90, 235, 130));
        }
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
    textSize(32);
    textLeading(44);
    text(currentDialogue, boxX + 60, boxY + 50, boxW - 120, 270);

    if ((frameCount / 20) % 2 == 0) {
      fill(255, 220, 100);
      textAlign(RIGHT, BOTTOM);
      textSize(24);
      text("▼ 點擊滑鼠左鍵繼續", boxX + boxW - 50, boxY + boxH - 38);
    }
  }

  if (isCH0TutorialActive() && ch0ModalOpen) {
    drawCH0CenterTutorialModal();
  }

  if (updateAndDrawDormGodCutscene()) {
    return;
  }

  if (updateAndDrawDormGodDeathCutscene()) {
    return;
  }
}

void drawPlayerSprite(float x, float y, float w, float h) {
  PImage playerImg = getPlayerAttackFrame();
  if (playerImg == null) playerImg = getPlayerDefendFrame();
  if (playerDefendTimer > 0) playerDefendTimer--;
  if (playerImg == null) playerImg = get("char_player");
  if (playerImg != null) {
    drawSpriteOutlined(playerImg, x, y, w, h, OUTLINE_PLAYER, outlineCachePlayer);
  } else {
    drawPlaceholder("PLAYER", x, y, w, h);
  }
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
    drawSpriteOutlined(enemyImg, x, y, w, h, OUTLINE_ENEMY, outlineCacheEnemy);
  } else {
    drawPlaceholder("ENEMY", x, y, w, h);
  }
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
  if (dormGodCutsceneActive || dormGodDeathCutsceneActive) return;

  if (isCH0TutorialActive() && ch0ModalOpen) {
    if (overBtn(ch0ConfirmBtnX, ch0ConfirmBtnY, ch0ConfirmBtnW, ch0ConfirmBtnH)) {
      confirmCH0TutorialModal();
    } else {
      playSFX(SFX_ERROR);
    }
    return;
  }

  if (isCH0TutorialActive() && ch0EnergyConfirmActive) {
    if (overBtn(ch0EnergyBtnX, ch0EnergyBtnY, ch0EnergyBtnW, ch0EnergyBtnH)) {
      playSFX(SFX_CLICK);
      ch0EnergyConfirmActive = false;
      ch0EnergyConfirmDone = true;
      evaluateCH0TurnStartTutorial();
    } else {
      triggerCH0LockWarning("請先確認上方圈出的「能量 EN」，再點擊【確定】按鈕！");
    }
    return;
  }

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
      currentEventTitle = "你已經死了...";
      currentEventDesc = "你被「" + enemyName + "」擊敗了。\n你可以選擇直接「重新戰鬥」再次挑戰「" + enemyName + "」，或重新開始整局。";
      resetBattle();
    } else {
      if (isCH0TutorialActive()) {
        evaluateCH0TurnStartTutorial();
      }
      if (!ch0EnergyConfirmActive) {
        currentDialogue = "* 輪到你的回合了！";
      }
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
      if (!isCH0MenuActionAllowed(0)) {
        triggerCH0LockWarning(ch0TutStep == 2 ? "請先依照箭頭點【觀察敵情 (+25 能量)】！" : "請先依照箭頭點【背包物品】使用回血道具！");
        return;
      }
      playSFX(SFX_CLICK);
      if (isCH0TutorialActive()) {
        ch0TutStep = !ch0DidBasicAttack ? 1 : 6;
      }
      battleState = BattleState.SKILL_SELECT;
    } else if (overBtn(startBtnX + btnW + gap, btnY, btnW, btnH)) {
      if (isShopStealBattle && auntieItemLockTurns > 0) {
        playSFX(SFX_ERROR);
        currentDialogue = "* 【監視器鎖定】福利社阿姨盯著你，禁止使用背包物品（剩餘 " + auntieItemLockTurns + " 回合）！";
        return;
      }
      if (!isCH0MenuActionAllowed(1)) {
        triggerCH0LockWarning("教學步驟：請先依照箭頭指示操作！");
        return;
      }
      playSFX(SFX_CLICK);
      if (isCH0TutorialActive() && ch0TutStep == 3) {
        ch0TutStep = 4;
      }
      itemPage = 0;
      battleState = BattleState.ITEM_SELECT;
    } else if (overBtn(startBtnX + (btnW + gap) * 2, btnY, btnW, btnH)) {
      if (!isCH0MenuActionAllowed(2)) {
        triggerCH0LockWarning("教學步驟：請先依照箭頭指示操作！");
        return;
      }
      playSFX(SFX_CLICK);
      int gain = 25;
      if (isShopStealBattle && auntieChillActive) {
        gain = gain / 2;
        auntieChillActive = false;
      }
      if (isFloor1To3Boss()) gain = applyFloorBossEnergyGain(gain);
      int recovered = min(maxEnergy - playerEnergy, gain);
      playerEnergy += recovered;
      playerDefendTimer = DEFEND_ANIM_DURATION;
      if (isCH0TutorialActive()) {
        ch0DidObserve = true;
      }
      currentDialogue = "* 你仔細觀察了「" + enemyName + "」（剩餘 HP " + enemyHP + "/" + enemyMaxHP + "）！\n* 專心調整呼吸，回復了 " + recovered + " 點能量！";
      currentDialogue += checkDormGodPassiveViolation(4);
      battleState = BattleState.PLAYER_MSG;
    }
    return;
  }

  if (battleState == BattleState.SKILL_SELECT) {
    if (overBtn(boxX + boxW - 260, boxY + boxH - 105, 210, 72)) {
      playSFX(SFX_CLICK);
      if (isCH0TutorialActive()) evaluateCH0TurnStartTutorial();
      battleState = BattleState.MENU;
      return;
    }
    float btnW = 680;
    float btnH = 125;
    for (int i = 0; i < playerSkills.length; i++) {
      float bx = boxX + 60 + i * (btnW + 70);
      float by = boxY + 100;
      if (overBtn(bx, by, btnW, btnH)) {
        if (!isCH0SkillAllowed(i)) {
          triggerCH0LockWarning(i == 0 ? "請點右側【狂暴吸塵器】！" : "第一步請先點左側【普攻：揮舞掃把】！");
          return;
        }
        executePlayerSkill(i);
        return;
      }
    }
    return;
  }

  if (battleState == BattleState.ITEM_SELECT) {
    if (overBtn(boxX + boxW - 260, boxY + boxH - 105, 210, 72)) {
      playSFX(SFX_CLICK);
      if (isCH0TutorialActive()) evaluateCH0TurnStartTutorial();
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
        Item targetItem = playerInventory.get(i);
        if (!isCH0ItemAllowed(targetItem)) {
          triggerCH0LockWarning("CH0 教學請先使用「回血物品」恢復生命並回能！");
          return;
        }
        useItem(i);
        return;
      }
    }
  }
}

void executePlayerSkill(int skillIdx) {
  if (skillIdx == 1 && playerEnergy < VACUUM_ENERGY_COST) {
    playSFX(SFX_ERROR);
    currentDialogue = "* 能量不足（需要 " + VACUUM_ENERGY_COST + " 點能量），無法啟動狂暴吸塵器！\n* 請先使用「普攻：揮舞掃把」或道具回復能量。";
    battleState = BattleState.MENU;
    return;
  }

  float cardW = 280;
  float cardH = 310;
  float stageY = 120;
  float baseEnemyX = GAME_W - 260 - cardW;

  int dmg = 0;
  if (skillIdx == 0) {
    dmg = (int)random(14, 23) + playerAttackBuff;
    dmg = applyAuntieInflationShield(dmg);
    if (isFloor1To3Boss()) dmg = applyFloorBossIncomingDmg(dmg);
    if (isNormalOrEliteMob()) dmg = applyMobIncomingDmg(dmg);
    if (isDormGodBoss()) dmg = applyDormGodIncomingDmg(dmg);
    int gain = 12;
    if (isShopStealBattle && auntieChillActive) {
      gain = gain / 2;
      auntieChillActive = false;
    }
    if (isFloor1To3Boss()) gain = applyFloorBossEnergyGain(gain);
    int recovered = min(maxEnergy - playerEnergy, gain);
    playerEnergy += recovered;
    enemyHP = max(0, enemyHP - dmg);
    if (isCH0TutorialActive()) {
      ch0DidBasicAttack = true;
    }
    currentDialogue = "* 你施展了「普攻：揮舞掃把」！\n* 對「" + enemyName + "」造成 " + dmg + " 點傷害，並回復了 " + recovered + " 點能量！";
    spawnDamagePopup(baseEnemyX + cardW / 2, stageY + 60, dmg, color(255, 225, 75));
  } else {
    playerEnergy = max(0, playerEnergy - VACUUM_ENERGY_COST);
    dmg = (int)random(48, 67) + playerAttackBuff;
    dmg = applyAuntieInflationShield(dmg);
    if (isFloor1To3Boss()) dmg = applyFloorBossIncomingDmg(dmg);
    if (isNormalOrEliteMob()) dmg = applyMobIncomingDmg(dmg);
    if (isDormGodBoss()) dmg = applyDormGodIncomingDmg(dmg);
    enemyHP = max(0, enemyHP - dmg);
    if (isCH0TutorialActive()) {
      ch0DidSkillAttack = true;
    }
    currentDialogue = "* 你消耗 " + VACUUM_ENERGY_COST + " 點能量啟動「狂暴吸塵器」！\n* 對「" + enemyName + "」造成了 " + dmg + " 點強力爆發傷害！";
    spawnDamagePopup(baseEnemyX + cardW / 2, stageY + 60, dmg, color(255, 110, 60));
  }

  currentDialogue += checkDormGodPassiveViolation(skillIdx == 0 ? 1 : 2);

  playSFX(skillIdx == 0 ? SFX_ATTACK : SFX_SKILL);

  triggerAttackAnim(1);
  enemyShakeTimer = 18;
  if (skillIdx == 0) spawnHitFX(baseEnemyX + cardW / 2, stageY + cardH / 2, color(255, 225, 75), 1, true, HIT_FX_DELAY);
  else spawnHitFX(baseEnemyX + cardW / 2, stageY + cardH / 2, color(255, 130, 50), 2, true, HIT_FX_DELAY);

  advanceAttackBuffTurn();

  if (enemyHP <= 0) {
    if (tryTriggerDormGodPhase2()) {
      return;
    }
    if (tryTriggerDormGodDeathCutscene()) {
      return;
    }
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

  // 開發者之劍：當下啟用 God Mode 並鎖滿 HP/EN，但不會直接秒殺敵人，方便完整觀看 Boss 技能動畫
  if (it.type.equals("dev_sword")) {
    godMode = true;
    playerHP = maxHP;
    playHealSFX(previousHP);
    playerEnergy = maxEnergy;
    int overkill = enemyHP;
    enemyHP = 0;
    triggerAttackAnim(1);
    enemyShakeTimer = 24;
    spawnHitFX(baseEnemyX + cardW / 2, stageY + cardH / 2, color(255, 215, 0), 2, true, HIT_FX_DELAY);
    spawnDamagePopup(baseEnemyX + cardW / 2, stageY + 60, max(999, overkill), color(255, 215, 0));
    spawnBuffArrowEffects(playerCenterX, playerCenterY, cardW, cardH);
    if (tryTriggerDormGodPhase2()) {
      return;
    }
    if (tryTriggerDormGodDeathCutscene()) {
      return;
    }
    battleWon = true;
    currentDialogue = "* 你拔出了「★開發者之劍」！\n* 一擊秒殺了「" + enemyName + "」！";
    battleState = BattleState.PLAYER_MSG;
    return;
  }

  int itemGain = 10;
  if (isFloor1To3Boss()) itemGain = applyFloorBossEnergyGain(itemGain);
  playerEnergy = min(maxEnergy, playerEnergy + itemGain);

  if (it.type.equals("heal")) {
    playerHP = min(maxHP, playerHP + it.value);
    playHealSFX(previousHP);
    currentDialogue = "* 你使用了「" + it.name + "」！\n* 恢復了 " + it.value + " 點 HP（並回復 " + itemGain + " 點能量）！";
    spawnHealPlusEffects(playerCenterX, playerCenterY, cardW, cardH, color(75, 235, 115));
  } else if (it.type.equals("energy")) {
    playerEnergy = min(maxEnergy, playerEnergy + it.value);
    currentDialogue = "* 你喝下了「" + it.name + "」！\n* 大幅恢復了 " + it.value + " 點能量！";
    spawnHealPlusEffects(playerCenterX, playerCenterY, cardW, cardH, color(80, 215, 255));
  } else if (it.type.equals("damage")) {
    int dmg = applyAuntieInflationShield(it.value + playerAttackBuff);
    if (isFloor1To3Boss()) dmg = applyFloorBossIncomingDmg(dmg);
    if (isNormalOrEliteMob()) dmg = applyMobIncomingDmg(dmg);
    if (isDormGodBoss()) dmg = applyDormGodIncomingDmg(dmg);
    enemyHP = max(0, enemyHP - dmg);
    triggerAttackAnim(1);
    enemyShakeTimer = 18;
    spawnHitFX(baseEnemyX + cardW / 2, stageY + cardH / 2, color(150, 255, 120), 1, false, HIT_FX_DELAY);
    spawnDamagePopup(baseEnemyX + cardW / 2, stageY + 60, dmg, color(255, 120, 70));
    currentDialogue = "* 你噴灑了「" + it.name + "」！\n* 對敵人造成 " + dmg + " 點傷害（並回復 " + itemGain + " 點能量）！";
    if (enemyHP <= 0) {
      if (tryTriggerDormGodPhase2()) {
        it.quantity--;
        if (it.quantity <= 0) playerInventory.remove(itemIdx);
        return;
      }
      if (tryTriggerDormGodDeathCutscene()) {
        it.quantity--;
        if (it.quantity <= 0) playerInventory.remove(itemIdx);
        return;
      }
      battleWon = true;
      currentDialogue += "\n* 「" + enemyName + "」被徹底消滅了！";
    }
  } else if (it.type.equals("buff_attack")) {
    playerAttackBuff += it.value;
    buffTurnsRemaining = 3;
    spawnBuffArrowEffects(playerCenterX, playerCenterY, cardW, cardH);
    currentDialogue = "* 你喝下了「" + it.name + "」，並回復 " + itemGain + " 點能量！"
      + "\n* 本次攻擊力 +" + it.value + "，累計攻擊加成 +" + playerAttackBuff
      + "，剩餘 " + buffTurnsRemaining + " 回合。";
  }

  currentDialogue += checkDormGodPassiveViolation(3);

  if (!it.type.equals("buff_attack")) advanceAttackBuffTurn();

  if (isCH0TutorialActive()) {
    ch0DidUseItem = true;
  }

  it.quantity--;
  if (it.quantity <= 0) {
    playerInventory.remove(itemIdx);
  }
  battleState = BattleState.PLAYER_MSG;
}

void executeEnemyTurn() {
  if (isShopStealBattle) {
    executeShopKeeperBossTurn();
    return;
  }

  if (isDormGodBoss()) {
    executeDormGodTurn();
    return;
  }

  if (isFloor1To3Boss()) {
    executeFloorBossTurn();
    return;
  }

  if (isNormalOrEliteMob()) {
    executeMobSkillTurn();
    return;
  }

  float cardW = 280;
  float stageY = 120;
  float basePlayerX = 260;

  triggerAttackAnim(2);
  playerShakeTimer = 18;

  int baseDmg = (currentFloor == 0) ? 8
              : currentNode.type.equals("BOSS") ? (11 + currentFloor * 3)
              : currentNode.type.equals("ELITE") ? (10 + currentFloor * 2)
              : (6 + currentFloor * 2);
  int enemyDmg = max(4, (int)random(baseDmg * 0.85, baseDmg * 1.2));

  if (godMode) {
    playerHP = maxHP;
    playerEnergy = maxEnergy;
    playSFX(SFX_HIT);
    spawnDamagePopup(basePlayerX + cardW / 2, stageY + 60, 0, color(255, 215, 0));
    spawnPlayerHurtFX(basePlayerX + cardW / 2, stageY + 155, HIT_FX_DELAY);
    currentDialogue = "* 「" + enemyName + "」發動反擊！\n* 造成了 0 點傷害（God Mode 已完整承受攻擊特效）。";
    battleState = BattleState.ENEMY_MSG;
    return;
  }

  playerHP = max(0, playerHP - enemyDmg);
  playSFX(SFX_HIT);
  spawnDamagePopup(basePlayerX + cardW / 2, stageY + 60, enemyDmg, color(255, 75, 75));
  spawnPlayerHurtFX(basePlayerX + cardW / 2, stageY + 155, HIT_FX_DELAY);
  currentDialogue = "* 「" + enemyName + "」發動反擊！\n* 造成了 " + enemyDmg + " 點衛生精神傷害！";
  if (playerHP <= 0) {
    currentDialogue += "\n* 你的體力耗盡了...";
  }
  battleState = BattleState.ENEMY_MSG;
}

void handleBossDefeat() {
  hasBattleSnapshot = false;

  // --- 特殊戰鬥：擊敗福利社阿姨 ---
  if (isShopStealBattle) {
    isShopStealBattle = false;
    shopKeeperDefeated = true;
    shopStealCount = 0;
    shopStealWarning = "";

    int healAfterWin = 15;
    int energyAfterWin = 20;
    int previousHP = playerHP;
    playerHP = min(maxHP, playerHP + healAfterWin);
    playSFX(playerHP > previousHP ? SFX_HEAL : SFX_CLICK);
    playerEnergy = min(maxEnergy, playerEnergy + energyAfterWin);

    merchantDialogue = "（福利社阿姨丟下掃把跑掉了…此層所有商品全部 0 元免費拿！）";
    statusLog = "擊敗了福利社阿姨！本層商品已全部變為 0 元，後續樓層將不再出現商店。";
    gameState = 3; // 直接回到商店讓玩家 0 元掃貨
    resetBattle();
    return;
  }

  int reward = currentNode.type.equals("BOSS") ? 60
             : currentNode.type.equals("ELITE") ? 38 : 18;
  money += reward;

  int healAfterWin = 15;
  int energyAfterWin = 20;
  int previousHP = playerHP;
  playerHP = min(maxHP, playerHP + healAfterWin);
  playSFX(playerHP > previousHP ? SFX_HEAL : SFX_CLICK);
  playerEnergy = min(maxEnergy, playerEnergy + energyAfterWin);

  if (currentFloor == 0) {
    currentFloor = 1;
    playerHP = maxHP;
    playerEnergy = maxEnergy;
    initPlayerInventory();
    generateFloorMap(currentFloor);
    resetBattle();
    startVisualNovel(getMainStory("story_1_start"), false);
    statusLog = "完成教學熱身！進入第 1 層（獲得 $" + reward + "）！";
    return;
  }

  if (currentNode.type.equals("BOSS")) {
    if (currentFloor < totalFloors) {
      currentFloor++;
      generateFloorMap(currentFloor);
      resetBattle();
      startVisualNovel(getMainStory("story_" + currentFloor + "_start"), false);
      statusLog = "擊敗了 " + enemyName + "！進入第 " + currentFloor + " 層（獲得 $" + reward + "）！";
    } else {
      resetBattle();
      startVisualNovel(getMainStory("story_ending"), false, true);
    }
  } else {
    statusLog = "清理了 " + enemyName + "！獲得 $" + reward + "，並回復 " + healAfterWin + " HP / " + energyAfterWin + " 能量";
    gameState = 0;
    resetBattle();
  }
}
