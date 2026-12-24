// ============================================
// SkillShop.pde - 怪物技能商店（左下角常駐圖示）
// 擊敗怪物後解鎖它的技能，花「HP + 回收金」購買，主動技能在戰鬥中花能量施放
// 解鎖與購買紀錄只在本局有效（無限模式沿用），重新遊玩會清空
// ★ 想調數值只要改 initSkillList() 這張表
// ============================================

class MonsterSkill {
  int owner;          // 對應 SKILL_OWNER_NAMES
  String name, desc;
  boolean passive;
  int hpCost, price, energy, dmgMin, dmgMax;
  String fx;          // 附加效果代號
  int val, turns;
  boolean owned = false;
  boolean destroyed = false;   // 被鏡中斬永久摧毀

  MonsterSkill(int owner, boolean passive, String name, String desc, int hpCost, int price,
    int energy, int dmgMin, int dmgMax, String fx, int val, int turns) {
    this.owner = owner;
    this.passive = passive;
    this.name = name;
    this.desc = desc;
    this.hpCost = hpCost;
    this.price = price;
    this.energy = energy;
    this.dmgMin = dmgMin;
    this.dmgMax = dmgMax;
    this.fx = fx;
    this.val = val;
    this.turns = turns;
  }
}

// keyword 用來從 enemyName 判斷是哪一隻怪
final String[] SKILL_OWNER_KEYS = {
  "衛生紙", "菸蒂", "寶特瓶", "鋁罐", "精英", "回收箱", "排水孔", "濾網", "便當", "阿姨", "宿舍神人"
};
final String[] SKILL_OWNER_NAMES = {
  "油膩的衛生紙團", "發臭的菸蒂怪", "扁掉的寶特瓶", "生鏽的鋁罐", "【精英】亂丟垃圾的人",
  "【關底】回收箱", "【關底】浴室排水孔", "【關底】冷氣濾網", "【關底】便當盒書桌",
  "【隱藏】福利社阿姨", "【最終】宿舍神人"
};
final int SKILLS_PER_PAGE = 6;

ArrayList<MonsterSkill> monsterSkills = new ArrayList<MonsterSkill>();
boolean[] skillOwnerUnlocked = new boolean[SKILL_OWNER_KEYS.length];
boolean skillCheatUnlock = false;   // TTH 指令：本局全部解鎖
boolean skillShopOpen = false;
int skillShopTab = 0;
String skillShopMsg = "";
int skillPage = 0;   // 戰鬥技能選單頁碼

// 戰鬥中的暫時狀態
int skillGuardPct = 0, skillGuardTurns = 0;
int skillDotDmg = 0, skillDotTurns = 0;
int skillStunTurns = 0, skillStunCooldown = 0;
boolean skillStealUsed = false, skillReviveUsed = false, skillCheckoutUsed = false;
boolean skillWasHit = false;
int skillBlocked = 0;
int skillEndlessBonus = 0;

void addSkill(int owner, String name, String desc, int hp, int price, int energy, int lo, int hi, String fx, int val, int turns) {
  monsterSkills.add(new MonsterSkill(owner, false, name, desc, hp, price, energy, lo, hi, fx, val, turns));
}

void addPassive(int owner, String name, String desc, int hp, int price, String fx, int val) {
  monsterSkills.add(new MonsterSkill(owner, true, name, desc, hp, price, 0, 0, 0, fx, val, 0));
}

void initSkillList() {
  monsterSkills.clear();
  //        怪  名稱              說明                          HP  $   EN  傷害      效果      值 回合
  addSkill(0, "油漬黏附",       "傷害22~28，下次受傷-15%",      6, 15, 20, 22, 28,   "GUARD", 15, 1);
  addSkill(0, "飛散紙屑",       "傷害30~36",                    5, 12, 15, 30, 36,   "", 0, 0);

  addSkill(1, "嗆鼻菸煙",       "傷害18~24，下次受傷-30%",      8, 20, 25, 18, 24,   "GUARD", 30, 1);
  addSkill(1, "餘燼燙傷",       "傷害25~30，燃燒8×3回合",      10, 22, 30, 25, 30,   "DOT", 8, 3);

  addSkill(2, "瓶蓋彈射",       "傷害38~44",                    6, 15, 18, 38, 44,   "", 0, 0);
  addSkill(2, "踩扁反彈",       "下次受傷-50%",                 8, 18, 20, 0, 0,     "GUARD", 50, 1);
  addPassive(2, "彈性瓶身",     "每次受到攻擊傷害-2",          10, 25, "ARMOR", 2);

  addSkill(3, "鐵皮劃傷",       "傷害55~65",                    8, 20, 28, 55, 65,   "", 0, 0);
  addPassive(3, "生鏽鐵皮",     "被攻擊時反彈4點傷害",         10, 28, "THORNS", 4);

  addSkill(4, "隨手一丟",       "傷害75~88",                   12, 35, 35, 75, 88,   "", 0, 0);
  addSkill(4, "阿姨會收啦",     "恢復30 HP",                   10, 35, 35, 0, 0,     "HEAL", 30, 0);
  addPassive(4, "反正有人收",   "每回合恢復4 HP",              15, 45, "REGEN", 4);

  addSkill(5, "廢紙堆疊",       "受傷-50%，持續2回合",         12, 35, 30, 0, 0,     "GUARD", 50, 2);
  addSkill(5, "碎玻璃飛濺",     "傷害100~120",                 18, 50, 45, 100, 120, "", 0, 0);

  addSkill(6, "孢子擴散",       "傷害30~38，發霉15×3回合",     14, 45, 35, 30, 38,   "DOT", 15, 3);
  addSkill(6, "積水回湧",       "傷害45~55，恢復25 HP",        16, 50, 40, 45, 55,   "HEAL", 25, 0);
  addPassive(6, "黴菌寄生",     "敵人每回合損失6 HP",          18, 55, "PARASITE", 6);

  addSkill(7, "過載冷氣",       "傷害40~50，凍住敵人1回合",    18, 60, 50, 40, 50,   "STUN", 1, 0);
  addSkill(7, "陳年積垢爆發",   "傷害135~155",                 20, 65, 55, 135, 155, "", 0, 0);
  addPassive(7, "濾網換氣",     "每回合恢復6能量",             16, 55, "FLOW", 6);

  addSkill(8, "油膩湯汁潑灑",   "傷害60~70，下次受傷-25%",     14, 50, 30, 60, 70,   "GUARD", 25, 1);
  addSkill(8, "便當盒爆發",     "傷害165~190",                 25, 80, 65, 165, 190, "", 0, 0);
  addPassive(8, "便當囤積",     "HP≤30%時，傷害+25%",          18, 60, "DESPERATE", 25);

  addSkill(9, "條碼雷射",       "傷害125~140",                 22, 70, 45, 125, 140, "", 0, 0);
  addSkill(9, "零錢風暴",       "傷害70~85，每場一次+$12",     18, 60, 35, 70, 85,   "STEAL", 12, 0);
  addSkill(9, "終末清倉",       "傷害230~260",                 35, 120, 80, 230, 260, "", 0, 0);
  addPassive(9, "通膨護盾",     "每$10減傷3%（最多25%）",      25, 90, "INFLATION", 25);
  addPassive(9, "結帳回血",     "每場一次，HP≤50%回復25%",     25, 85, "CHECKOUT", 25);

  // 鏡中的自己（不在商店販售，打贏直接習得）
  addSkill(-1, "鏡中斬",        "斬碎自身一招，永久增傷",        0, 0, 30, 0, 0,     "SACRIFICE", 0, 0);

  addSkill(10, "聖刷洗禮",      "傷害115~130，清除負面狀態",   25, 85, 40, 115, 130, "CLEANSE", 0, 0);
  addSkill(10, "聖潔庇護",      "受傷-60%2回合，清除負面",     20, 70, 30, 0, 0,     "BLESS", 60, 2);
  addSkill(10, "宇宙大掃除",    "傷害300~340",                 40, 150, 95, 300, 340, "", 0, 0);
  addPassive(10, "神律威壓",    "傷害+15%，受傷-15%",          30, 120, "LAW", 15);
  addPassive(10, "神格復活",    "每場一次，死亡時復活50%",     35, 140, "REVIVE", 50);
}

// ---------- 解鎖與重置（只記在本局，不寫入檔案） ----------
void ensureSkillData() {
  if (monsterSkills.isEmpty()) initSkillList();
}

// 在 handleBossDefeat() 開頭呼叫
void unlockMonsterSkills(String name) {
  ensureSkillData();
  for (int i = 0; i < SKILL_OWNER_KEYS.length; i++) {
    if (name.contains(SKILL_OWNER_KEYS[i])) skillOwnerUnlocked[i] = true;
  }
}

// 重新開始整局時呼叫
void resetOwnedSkills() {
  initSkillList();
  skillOwnerUnlocked = new boolean[SKILL_OWNER_KEYS.length];
  skillCheatUnlock = false;
  skillShopOpen = false;
  resetInnerWorld();
  skillShopMsg = "";
}

boolean isSkillOwnerUnlocked(int i) {
  return skillCheatUnlock || skillOwnerUnlocked[i];
}

// DEV 指令 TTH：解鎖全部技能並給予金錢
void activateSkillCheat() {
  ensureSkillData();
  skillCheatUnlock = true;
  money += 9999;
  statusLog = "【DEV】技能商店已全部解鎖，回收金 +9999！";
  playSFX(SFX_BUY);
}

// resetBattle() 時呼叫
void resetSkillBattleState() {
  skillGuardPct = skillGuardTurns = 0;
  skillDotDmg = skillDotTurns = 0;
  skillStunTurns = skillStunCooldown = 0;
  skillStealUsed = skillReviveUsed = skillCheckoutUsed = false;
  skillWasHit = false;
  skillBlocked = 0;
  skillPage = 0;
  clearSkillFX();
  resetMirrorBattle();
}

// 已買的被動技能 + 持有的飾品
int passiveValue(String fx) {
  int total = 0;
  for (MonsterSkill s : monsterSkills) {
    if (s.owned && s.passive && s.fx.equals(fx)) total += s.val;
  }
  // 復活取較高者，其餘相加
  return fx.equals("REVIVE") ? max(total, relicSum(fx)) : total + relicSum(fx);
}

// ---------- 傷害計算 ----------
// 玩家對敵人的傷害：技能被動加成 + 原本各 Boss／小怪的減傷機制
int modifyOutgoingDmg(int raw) {
  float mult = 1.0 + (passiveValue("LAW") + passiveValue("ATK") + mirrorDmgBonus) / 100.0;
  if (playerHP <= maxHP * 0.3) mult += passiveValue("DESPERATE") / 100.0;
  int dmg = round(raw * mult);
  if (random(100) < passiveValue("CRIT")) dmg = round(dmg * 1.5);
  dmg = applyAuntieInflationShield(dmg);
  if (isFloor1To3Boss()) dmg = applyFloorBossIncomingDmg(dmg);
  if (isNormalOrEliteMob()) dmg = applyMobIncomingDmg(dmg);
  if (isDormGodBoss()) dmg = applyDormGodIncomingDmg(dmg);
  playerHP = min(maxHP, playerHP + dmg * passiveValue("LIFE") / 100);
  return dmg;
}

// 敵人打玩家前套用（God Mode 不會走到這裡以外的扣血）
int applySkillDefense(int raw) {
  if (godMode || raw <= 0) return raw;
  float cut = skillGuardTurns > 0 ? skillGuardPct / 100.0 : 0;
  float law = passiveValue("LAW") / 100.0;
  float inflation = min(money * 0.003, passiveValue("INFLATION") / 100.0);
  // 各種減傷相乘，不會疊到 100% 免傷
  float grow = endlessMode ? 1 + ENDLESS_DMG_GROWTH * (endlessWave - 1) : 1;
  float result = raw * grow * (1 - cut) * (1 - law) * (1 - inflation) * (1 - min(50, passiveValue("DEF")) / 100.0);
  int dmg = max(1, round(result) - passiveValue("ARMOR"));
  skillBlocked = round(raw * grow) - dmg;
  skillEndlessBonus = round(raw * grow) - raw;
  skillWasHit = true;
  return dmg;
}

// ---------- 施放主動技能 ----------
ArrayList<MonsterSkill> ownedActiveSkills() {
  ArrayList<MonsterSkill> list = new ArrayList<MonsterSkill>();
  for (MonsterSkill s : monsterSkills) {
    if (s.owned && !s.passive) list.add(s);
  }
  return list;
}

void cleansePlayerDebuffs() {
  floorBossMoldTurns = 0;
  floorBossAtkDown = false;
  floorBossFrostActive = false;
  mobAtkDown = false;
  playerWeakTurns = 0;
  auntieDebtTurns = 0;
  auntieItemLockTurns = 0;
  auntieChillActive = false;
}

// 想讓某招改成衝撞，把招式名稱加進來即可
boolean isMeleeSkill(MonsterSkill s) {
  return s.name.equals("鐵皮劃傷") || s.name.equals("餘燼燙傷") || s.name.equals("聖刷洗禮");
}

void executeMonsterSkill(MonsterSkill s) {
  if (s.fx.equals("SACRIFICE") && playerEnergy >= s.energy && !sacrificeList().isEmpty()) {
    sacrificeMode = true;   // 進入選擇要摧毀哪一招
    skillPage = 0;
    playSFX(SFX_CLICK);
    return;
  }
  if (s.fx.equals("SACRIFICE") && sacrificeList().isEmpty()) {
    currentDialogue = "* 沒有可以斬碎的技能了！";
    battleState = BattleState.MENU;
    return;
  }
  if (playerEnergy < s.energy) {
    playSFX(SFX_ERROR);
    currentDialogue = "* 能量不足（需要 " + s.energy + " 點能量），無法施放「" + s.name + "」！";
    battleState = BattleState.MENU;
    return;
  }
  playerEnergy -= s.energy;

  float cardW = 280, cardH = 310, stageY = 120;
  float pCX = 260 + cardW / 2;
  float eCX = GAME_W - 260 - cardW / 2;
  String log = "* 你消耗 " + s.energy + " 點能量施放「" + s.name + "」！";

  // 先清負面狀態，這次攻擊才不會被降攻影響
  if (s.fx.equals("CLEANSE") || s.fx.equals("BLESS")) {
    cleansePlayerDebuffs();
    log += "\n* 身上的負面狀態被清除了！";
  }
  if (s.dmgMax > 0) {
    int dmg = modifyOutgoingDmg((int)random(s.dmgMin, s.dmgMax + 1) + playerAttackBuff);
    enemyHP = max(0, enemyHP - dmg);
    log += "\n* 對「" + enemyName + "」造成了 " + dmg + " 點傷害！";
    spawnDamagePopup(eCX, stageY + 60, dmg, color(255, 110, 200));
    if (isMeleeSkill(s)) triggerAttackAnim(1);
    enemyShakeTimer = 18;
  }

  if (s.fx.equals("GUARD") || s.fx.equals("BLESS")) {
    // 取較強的減傷與較長的回合
    skillGuardPct = max(skillGuardTurns > 0 ? skillGuardPct : 0, s.val);
    skillGuardTurns = max(skillGuardTurns, s.turns);
    log += "\n* 受到的傷害 -" + skillGuardPct + "%（" + skillGuardTurns + " 回合）。";
  } else if (s.fx.equals("DOT")) {
    skillDotDmg = max(skillDotTurns > 0 ? skillDotDmg : 0, s.val);
    skillDotTurns = s.turns;
    log += "\n* 敵人之後每回合持續受傷 " + skillDotDmg + " 點。";
  } else if (s.fx.equals("HEAL")) {
    int before = playerHP;
    playerHP = min(maxHP, playerHP + s.val);
    log += "\n* 恢復了 " + (playerHP - before) + " 點 HP！";
    spawnHealPlusEffects(pCX, stageY + cardH / 2, cardW, cardH, color(75, 235, 115));
  } else if (s.fx.equals("STUN")) {
    if (skillStunCooldown == 0) {
      skillStunTurns = 1;
      skillStunCooldown = 3;
      log += "\n* 敵人被凍住，下回合無法行動！";
    } else {
      log += "\n* 敵人已適應寒氣，這次沒有凍住。";
    }
  } else if (s.fx.equals("STEAL") && !skillStealUsed) {
    skillStealUsed = true;
    money += s.val;
    log += "\n* 撿到了 $" + s.val + " 回收金！";
  }

  playSkillAnim(s);
  currentDialogue = log + checkDormGodPassiveViolation(2);
  playSFX(SFX_SKILL);
  advanceAttackBuffTurn();

  if (enemyHP <= 0) {
    if (tryTriggerDormGodPhase2()) return;
    if (tryTriggerDormGodDeathCutscene()) return;
    battleWon = true;
    currentDialogue += "\n* 「" + enemyName + "」被徹底清理乾淨了！";
  }
  battleState = BattleState.PLAYER_MSG;
}

// ---------- 敵方回合前後（包住原本的 resolveEnemyAction） ----------
// 敵人因持續傷害／反彈而倒下
void finishEnemyBySkill(String note) {
  currentDialogue = note;
  if (tryTriggerDormGodPhase2()) return;
  if (tryTriggerDormGodDeathCutscene()) return;
  battleWon = true;
  currentDialogue += "\n* 「" + enemyName + "」被徹底清理乾淨了！";
  battleState = BattleState.PLAYER_MSG;
}

void executeEnemyTurn() {
  // 1. 敵人身上的持續傷害
  int dot = passiveValue("PARASITE");
  if (skillDotTurns > 0) {
    dot += skillDotDmg;
    skillDotTurns--;
  }
  String note = "";
  if (dot > 0) {
    enemyHP = max(0, enemyHP - dot);
    spawnDamagePopup(GAME_W - 400, 145, dot, color(170, 230, 90));
    note = "* 持續傷害讓「" + enemyName + "」損失了 " + dot + " HP。";
    if (enemyHP <= 0) {
      finishEnemyBySkill(note);
      return;
    }
  }

  // 2. 敵人行動（被凍住就跳過）
  skillWasHit = false;
  skillBlocked = 0;
  skillEndlessBonus = 0;
  if (skillStunTurns > 0) {
    skillStunTurns--;
    currentDialogue = "* 「" + enemyName + "」被凍住了，動彈不得！";
    battleState = BattleState.ENEMY_MSG;
    playSFX(SFX_CLICK);
  } else {
    resolveEnemyAction();
    if (skillGuardTurns > 0) skillGuardTurns--;
  }
  if (skillStunCooldown > 0) skillStunCooldown--;
  if (note.length() > 0) currentDialogue = note + "\n" + currentDialogue;
  if (skillEndlessBonus > 0) currentDialogue += "\n* 無限模式強化：傷害 +" + skillEndlessBonus + "。";
  if (skillBlocked > 0) currentDialogue += "\n* 技能防禦抵消了 " + skillBlocked + " 點傷害。";

  // 3. 復活與回復類被動
  if (playerHP <= 0) {
    if (passiveValue("REVIVE") > 0 && !skillReviveUsed) {
      skillReviveUsed = true;
      playerHP = max(1, maxHP * passiveValue("REVIVE") / 100);
      spawnSkillRing(400, 275, color(255, 225, 110));
      currentDialogue += "\n* 【復活】你重新站了起來！（HP " + playerHP + "）";
    } else {
      return;
    }
  }
  if (passiveValue("CHECKOUT") > 0 && !skillCheckoutUsed && playerHP <= maxHP / 2) {
    skillCheckoutUsed = true;
    playerHP = min(maxHP, playerHP + maxHP * passiveValue("CHECKOUT") / 100);
    spawnHealPlusEffects(400, 275, 280, 310, color(255, 215, 70));
    currentDialogue += "\n* 【結帳回血】HP 回復到 " + playerHP + "。";
  }
  playerHP = min(maxHP, playerHP + passiveValue("REGEN"));
  playerEnergy = min(maxEnergy, playerEnergy + passiveValue("FLOW"));

  // 4. 反彈
  int thorns = passiveValue("THORNS");
  if (skillWasHit && thorns > 0) {
    enemyHP = max(0, enemyHP - thorns);
    spawnHitFX(GAME_W - 400, 275, color(210, 150, 110), 1, true, HIT_FX_DELAY);
    currentDialogue += "\n* 【反傷】反彈了 " + thorns + " 點傷害。";
    if (enemyHP <= 0) finishEnemyBySkill(currentDialogue);
  }
}

// ---------- 戰鬥技能選單 ----------
float[] battleSkillRect(int slot) {
  // boxX = 120, boxY = 585
  return new float[]{180 + (slot % 3) * 530, 673 + (slot / 3) * 112, 500, 98};
}

void drawBattleSkillButtons() {
  if (sacrificeMode) {
    drawSacrificeButtons();
    return;
  }
  ArrayList<MonsterSkill> extra = ownedActiveSkills();
  int total = 2 + extra.size();
  int maxPage = (total - 1) / SKILLS_PER_PAGE;
  skillPage = constrain(skillPage, 0, maxPage);

  for (int i = skillPage * SKILLS_PER_PAGE; i < min(total, (skillPage + 1) * SKILLS_PER_PAGE); i++) {
    float[] r = battleSkillRect(i % SKILLS_PER_PAGE);
    int cost = (i == 0) ? 0 : (i == 1) ? VACUUM_ENERGY_COST : extra.get(i - 2).energy;
    String label = (i < 2) ? playerSkills[i] + "\n" + skillDescs[i]
      : extra.get(i - 2).name + "（EN " + cost + "）\n" + extra.get(i - 2).desc;
    if (playerEnergy < cost) label += "【能量不足】";
    if (i == 1 && vacuumDestroyed) label = "狂暴吸塵器\n（已摧毀）";
    boolean canUse = playerEnergy >= cost && isCH0SkillAllowed(i) && !(i == 1 && vacuumDestroyed);
    color accent = !canUse ? color(95) : (i < 2 ? color(255, 160, 40) : color(210, 130, 255));
    drawUTButton(label, r[0], r[1], r[2], r[3], accent);

    if (isCH0TutorialActive() && !ch0ModalOpen && isCH0SkillAllowed(i) && i < 2) {
      drawPointerArrow(r[0] - 8, r[1] + r[3] / 2.0, "LEFT", color(255, 210, 50));
    }
  }

  if (maxPage > 0) {
    if (skillPage > 0) drawUTButton("上一頁", 180, 915, 210, 72, color(160));
    if (skillPage < maxPage) drawUTButton("下一頁", 510, 915, 210, 72, color(160));
    fill(255);
    textAlign(CENTER, CENTER);
    textSize(24);
    text((skillPage + 1) + " / " + (maxPage + 1), 450, 951);
  }
}

void handleBattleSkillClick() {
  if (sacrificeMode) {
    handleSacrificeClick();
    return;
  }
  ArrayList<MonsterSkill> extra = ownedActiveSkills();
  int total = 2 + extra.size();
  int maxPage = (total - 1) / SKILLS_PER_PAGE;
  if (skillPage > 0 && overBtn(180, 915, 210, 72)) { skillPage--; playSFX(SFX_CLICK); return; }
  if (skillPage < maxPage && overBtn(510, 915, 210, 72)) { skillPage++; playSFX(SFX_CLICK); return; }

  for (int i = skillPage * SKILLS_PER_PAGE; i < min(total, (skillPage + 1) * SKILLS_PER_PAGE); i++) {
    float[] r = battleSkillRect(i % SKILLS_PER_PAGE);
    if (!overBtn(r[0], r[1], r[2], r[3])) continue;
    if (!isCH0SkillAllowed(i)) {
      triggerCH0LockWarning(i == 0 ? "請點右側【狂暴吸塵器】！" : "請依照箭頭指示選擇招式！");
    } else if (i == 1 && vacuumDestroyed) {
      playSFX(SFX_ERROR);
    } else if (i < 2) {
      executePlayerSkill(i);
    } else {
      executeMonsterSkill(extra.get(i - 2));
    }
    return;
  }
}

// ---------- 技能商店介面 ----------
float[] skillShopIconRect() {
  return new float[]{14, GAME_H - 78, 64, 64};
}

void drawSkillShopIcon() {
  if (!canOpenBackpack()) return;
  float[] r = skillShopIconRect();
  boolean hover = overBtn(r[0], r[1], r[2], r[3]) || skillShopOpen;
  pushStyle();
  fill(hover ? color(60, 66, 84) : color(30, 33, 42));
  stroke(hover ? color(210, 130, 255) : color(200));
  strokeWeight(hover ? 3.5 : 2.5);
  rect(r[0], r[1], r[2], r[3], 12);
  fill(hover ? color(225, 170, 255) : color(255));
  textAlign(CENTER, CENTER);
  textSize(20);
  text("技能\n商店", r[0] + r[2] / 2, r[1] + r[3] / 2 - 2);
  popStyle();
}

boolean canBuySkill(MonsterSkill s) {
  // 買完至少要剩 1 HP；無敵模式不扣 HP
  return !s.owned && !s.destroyed && money >= s.price && (godMode || playerHP > s.hpCost);
}

void drawSkillShopPanel() {
  if (!canOpenBackpack()) skillShopOpen = false;
  if (!skillShopOpen) return;
  ensureSkillData();

  pushStyle();
  noStroke();
  fill(0, 185);
  rect(0, 0, GAME_W, GAME_H);
  fill(12, 14, 18);
  stroke(255);
  strokeWeight(5);
  rect(120, 110, 1680, 900, 8);

  fill(225, 170, 255);
  textAlign(LEFT, CENTER);
  textSize(32);
  text("怪物技能商店", 160, 155);
  fill(255);
  textSize(24);
  text("HP " + playerHP + "/" + maxHP + "　回收金 $" + money, 440, 155);
  drawUTButton("關閉 (ESC)", 1560, 128, 210, 56, color(160));

  for (int i = 0; i < SKILL_OWNER_NAMES.length; i++) {
    String label = isSkillOwnerUnlocked(i) ? SKILL_OWNER_NAMES[i] : "？？？（未擊敗）";
    color c = (i == skillShopTab) ? color(210, 130, 255) : color(160);
    drawUTButton(label, 150, 200 + i * 70, 360, 62, c);
    if (i == skillShopTab) {
      noFill();
      stroke(210, 130, 255);
      strokeWeight(4);
      rect(150, 200 + i * 70, 360, 62, 6);
    }
  }

  if (!isSkillOwnerUnlocked(skillShopTab)) {
    fill(170);
    textAlign(CENTER, CENTER);
    textSize(30);
    text("擊敗這個敵人之後，才能購買它的技能", 1155, 540);
  } else {
    int row = 0;
    for (MonsterSkill s : monsterSkills) {
      if (s.owner != skillShopTab) continue;
      float y = 200 + row * 150;
      fill(30, 34, 44);
      stroke(s.owned ? color(90, 210, 130) : color(90));
      strokeWeight(2);
      rect(540, y, 1230, 138, 10);

      textAlign(LEFT, TOP);
      noStroke();
      fill(s.passive ? color(120, 220, 255) : color(255, 190, 90));
      textSize(27);
      text((s.passive ? "【被動】" : "【主動】") + s.name, 562, y + 14);
      fill(235);
      textSize(21);
      text(s.desc, 570, y + 57);
      fill(180);
      text(s.passive ? "購買後永久生效" : "施放消耗 " + s.energy + " 能量", 570, y + 95);
      fill(255, 220, 110);
      textAlign(RIGHT, CENTER);
      textSize(24);
      text("HP " + s.hpCost + "  ＋  $" + s.price, 1490, y + 69);

      String btn = s.destroyed ? "已摧毀" : s.owned ? "已習得" : canBuySkill(s) ? "購買" : (money < s.price ? "金錢不足" : "HP 不足");
      drawUTButton(btn, 1520, y + 34, 220, 70, canBuySkill(s) ? color(90, 235, 130) : color(110));
      row++;
    }
  }

  fill(255, 220, 100);
  textAlign(RIGHT, CENTER);
  textSize(22);
  text(skillShopMsg, 1760, 980);
  popStyle();
}

void toggleSkillShop() {
  if (!skillShopOpen && !canOpenBackpack()) return;
  ensureSkillData();
  skillShopOpen = !skillShopOpen;
  skillShopMsg = "";
  if (skillShopOpen) {
    backpackOpen = false;
    audioSettingsOpen = false;
    worldMapOpen = false;
  }
  playSFX(SFX_CLICK);
}

// 回傳 true 代表點擊被商店吃掉
boolean handleSkillShopMousePressed() {
  if (mouseButton != LEFT || !canOpenBackpack()) return false;
  float[] r = skillShopIconRect();
  boolean onIcon = overBtn(r[0], r[1], r[2], r[3]);
  if (!skillShopOpen) {
    if (!onIcon || backpackOpen || audioSettingsOpen || worldMapOpen) return false;
    toggleSkillShop();
    return true;
  }
  if (onIcon || overBtn(1560, 128, 210, 56)) {
    toggleSkillShop();
    return true;
  }
  for (int i = 0; i < SKILL_OWNER_NAMES.length; i++) {
    if (overBtn(150, 200 + i * 70, 360, 62)) {
      skillShopTab = i;
      skillShopMsg = "";
      playSFX(SFX_CLICK);
      return true;
    }
  }
  if (!isSkillOwnerUnlocked(skillShopTab)) return true;

  int row = 0;
  for (MonsterSkill s : monsterSkills) {
    if (s.owner != skillShopTab) continue;
    if (overBtn(1520, 200 + row * 150 + 34, 220, 70) && !s.owned && !s.destroyed) {
      if (canBuySkill(s)) {
        money -= s.price;
        if (!godMode) playerHP -= s.hpCost;
        s.owned = true;
        skillShopMsg = "習得「" + s.name + "」！";
        statusLog = skillShopMsg;
        playSFX(SFX_BUY);
      } else {
        skillShopMsg = money < s.price ? "回收金不足！" : "HP 不足，買完至少要剩 1 點 HP！";
        playSFX(SFX_ERROR);
      }
      return true;
    }
    row++;
  }
  return true;
}

// ============================================
// 我方施放怪物技能的動畫：沿用敵方的特效類別，方向改成 玩家 -> 敵人
// 用自己的清單存放，避免和 Boss 戰本身的特效互相干擾
// ============================================
ArrayList<FloorBossFXParticle> skillParticles = new ArrayList<FloorBossFXParticle>();
ArrayList<DormGodFX> skillGodFX = new ArrayList<DormGodFX>();
ArrayList<AuntieProjectile> skillProjectiles = new ArrayList<AuntieProjectile>();
ArrayList<AuntieLaser> skillLasers = new ArrayList<AuntieLaser>();
ArrayList<AuntieRift> skillRifts = new ArrayList<AuntieRift>();
ArrayList<AuntieLightning> skillBolts = new ArrayList<AuntieLightning>();
ArrayList<AuntieVortex> skillVortexes = new ArrayList<AuntieVortex>();
ArrayList<AuntieShockwave> skillWaves = new ArrayList<AuntieShockwave>();
ArrayList<AuntieReceipt> skillReceipts = new ArrayList<AuntieReceipt>();
int skillBannerTimer = 0;
String skillBannerText = "";
color skillBannerColor = color(255);
float skillShake = 0, skillFlash = 0;
color skillFlashColor = color(255);

void clearSkillFX() {
  skillParticles.clear();
  skillGodFX.clear();
  skillProjectiles.clear();
  skillLasers.clear();
  skillRifts.clear();
  skillBolts.clear();
  skillVortexes.clear();
  skillWaves.clear();
  skillReceipts.clear();
  skillBannerTimer = 0;
  skillShake = skillFlash = 0;
}

void skillImpact(float shake, float flash, color c) {
  skillShake = shake;
  skillFlash = flash;
  skillFlashColor = c;
}

void spawnSkillRing(float x, float y, color c) {
  skillWaves.add(new AuntieShockwave(x, y, 380, c, 30));
}

// 把剛用 spawnFloorBossFX_xxx / spawnDormGodxxx 產生的特效搬到自己的清單
void takeParticles(int from, boolean mirror) {
  while (floorBossFX.size() > from) {
    FloorBossFXParticle p = floorBossFX.remove(from);
    if (mirror) p.vx = -p.vx;
    skillParticles.add(p);
  }
}

void takeGodFX(int from) {
  while (dormGodFXList.size() > from) skillGodFX.add(dormGodFXList.remove(from));
}

void playSkillAnim(MonsterSkill s) {
  float pX = 400, eX = GAME_W - 400, y = 275;
  int fp = floorBossFX.size();
  int gf = dormGodFXList.size();
  String n = s.name;
  color c = color(220, 130, 255);
  boolean mirror = false;

  if (n.equals("油漬黏附")) {
    c = color(230, 195, 95);
    spawnHitFX(eX, y, c, 1, false, HIT_FX_DELAY);
    spawnFloorBossFX_Water(eX, y);
  } else if (n.equals("飛散紙屑")) {
    c = color(235, 230, 210);
    spawnFloorBossFX_Paper(eX, y);
  } else if (n.equals("嗆鼻菸煙")) {
    c = color(185, 185, 185);
    spawnFloorBossFX_DustStorm(pX, eX, y);
    mirror = true;
    spawnHitFX(eX, y, c, 1, false, HIT_FX_DELAY);
  } else if (n.equals("餘燼燙傷")) {
    c = color(255, 130, 60);
    spawnHitFX(eX, y, c, 2, true, HIT_FX_DELAY);
  } else if (n.equals("瓶蓋彈射")) {
    c = color(110, 210, 255);
    spawnFloorBossFX_Glass(pX, y, eX, y);
    spawnHitFX(eX, y, c, 1, false, HIT_FX_DELAY);
  } else if (n.equals("踩扁反彈")) {
    c = color(110, 225, 255);
    spawnBuffArrowEffects(pX, y, 280, 310);
    spawnSkillRing(pX, y, c);
  } else if (n.equals("鐵皮劃傷")) {
    c = color(210, 150, 110);
    spawnHitFX(eX, y, c, 2, true, HIT_FX_DELAY);
  } else if (n.equals("隨手一丟")) {
    c = color(255, 110, 75);
    skillProjectiles.add(new AuntieProjectile(pX, y, eX, y, 160, 0.06, "CAN", getShopItemImage("item_coffee")));
    spawnHitFX(eX, y, c, 2, false, 16);
  } else if (n.equals("阿姨會收啦")) {
    c = color(255, 185, 85);
    spawnSkillRing(pX, y, c);
  } else if (n.equals("廢紙堆疊")) {
    c = color(240, 215, 145);
    spawnFloorBossFX_Paper(pX, y);
    spawnBuffArrowEffects(pX, y, 280, 310);
  } else if (n.equals("碎玻璃飛濺")) {
    c = color(180, 235, 255);
    spawnFloorBossFX_Glass(pX, y, eX, y);
    spawnHitFX(eX, y, c, 2, true, HIT_FX_DELAY);
  } else if (n.equals("孢子擴散")) {
    c = color(145, 225, 85);
    spawnFloorBossFX_Spores(eX, y);
    spawnHitFX(eX, y, c, 1, false, HIT_FX_DELAY);
  } else if (n.equals("積水回湧")) {
    c = color(90, 205, 235);
    spawnFloorBossFX_Water(eX, y);
    spawnFloorBossFX_Water(pX, y);
  } else if (n.equals("過載冷氣")) {
    c = color(110, 225, 255);
    spawnFloorBossFX_Ice(eX, y);
    spawnHitFX(eX, y, c, 1, false, HIT_FX_DELAY);
  } else if (n.equals("陳年積垢爆發")) {
    c = color(255, 160, 80);
    spawnFloorBossFX_DustStorm(pX, eX, y);
    mirror = true;
    spawnHitFX(eX, y, color(160, 200, 255), 2, true, HIT_FX_DELAY);
    skillImpact(14, 80, c);
  } else if (n.equals("油膩湯汁潑灑")) {
    c = color(220, 175, 75);
    spawnFloorBossFX_Water(eX, y);
  } else if (n.equals("便當盒爆發")) {
    c = color(195, 225, 85);
    spawnFloorBossFX_Slime(eX, y);
    spawnFloorBossFX_Spores(eX, y);
    spawnHitFX(eX, y, c, 2, true, HIT_FX_DELAY);
    skillImpact(16, 90, c);
  } else if (n.equals("條碼雷射")) {
    c = color(255, 65, 85);
    skillLasers.add(new AuntieLaser(pX + 30, y - 25, eX, y, 10, 24, c, 60));
    spawnSkillRing(eX, y, c);
  } else if (n.equals("零錢風暴")) {
    c = color(255, 215, 65);
    for (int i = 0; i < 16; i++) {
      skillProjectiles.add(new AuntieProjectile(pX, y + random(-50, 50), eX + random(-45, 45), y + random(-45, 45),
        45 + (i % 5) * 38, 0.036 + i * 0.003, "COIN", null));
    }
    spawnSkillRing(pX, y, c);
  } else if (n.equals("終末清倉")) {
    c = color(255, 45, 75);
    skillLasers.add(new AuntieLaser(pX, y - 90, eX, y, 20, 26, c, 66));
    skillLasers.add(new AuntieLaser(pX, y + 90, eX, y, 24, 24, color(255, 195, 55), 52));
    String[] kinds = {"BOTTLE", "NOODLE", "CAN"};
    String[] imgs = {"item_insecticide", "item_wet_wipe", "item_coffee"};
    for (int i = 0; i < 9; i++) {
      skillProjectiles.add(new AuntieProjectile(pX, y + random(-85, 85), eX + random(-50, 50), y + random(-50, 50),
        100 + i * 32, 0.029 + i * 0.005, kinds[i % 3], getShopItemImage(imgs[i % 3])));
    }
    for (int i = 0; i < 5; i++) {
      spawnHitFX(eX + random(-65, 65), y + random(-65, 65), color(255, 80, 100), 2, true, 10 + i * 5);
    }
    skillImpact(28, 200, c);
  } else if (n.equals("聖刷洗禮")) {
    c = color(255, 225, 120);
    spawnDormGodStars(eX, y, 22, c);
    spawnHitFX(eX, y, c, 2, true, HIT_FX_DELAY);
    skillImpact(8, 70, c);
  } else if (n.equals("聖潔庇護")) {
    c = color(255, 235, 150);
    spawnDormGodRing(pX, y, 380, c);
    spawnDormGodStars(pX, y, 18, c);
  } else if (n.equals("宇宙大掃除")) {
    c = color(90, 245, 255);
    spawnDormGodBeam(0, y - 50, GAME_W, y + 50, 62, color(190, 85, 255));
    spawnDormGodBeam(GAME_W, y - 130, 0, y + 130, 38, color(80, 245, 255));
    spawnDormGodRing(eX, y, 560, c);
    spawnDormGodStars(eX, y, 48, color(140, 245, 255));
    skillImpact(26, 200, color(120, 240, 255));
  }

  takeParticles(fp, mirror);
  takeGodFX(gf);
  skillBannerText = "【" + n + "】";
  skillBannerColor = c;
  skillBannerTimer = 70;
  // 輔助招沒有衝撞，改播防禦姿勢
  if (s.dmgMax == 0) playerDefendTimer = DEFEND_ANIM_DURATION;
}

// 在 drawBattleUI() 畫完角色後呼叫
void updateAndDrawSkillFX() {
  float cardW = 280, cardH = 310, stageY = 120;
  float pX = 260, eX = GAME_W - 260 - cardW;

  pushStyle();
  pushMatrix();
  if (skillShake > 0.2) {
    translate(random(-skillShake, skillShake), random(-skillShake, skillShake));
    skillShake *= 0.86;
  }

  // 持續狀態的光圈
  noFill();
  strokeWeight(4);
  if (skillGuardTurns > 0) {
    stroke(120, 210, 255, 170);
    rect(pX - 16, stageY - 16, cardW + 32, cardH + 32, 16);
  }
  if (skillDotTurns > 0) {
    stroke(145, 225, 85, 170);
    rect(eX - 10, stageY - 10, cardW + 20, cardH + 20, 14);
    if (frameCount % 8 == 0) {
      skillParticles.add(new FloorBossFXParticle("SPORE", eX + random(20, cardW - 20), stageY + random(20, cardH - 20),
        random(-0.8, 0.8), random(-1.6, -0.5), random(6, 11), color(145, 225, 85), 45));
    }
  }
  if (skillStunTurns > 0) {
    stroke(110, 220, 255, 200);
    rect(eX - 18, stageY - 18, cardW + 36, cardH + 36, 16);
  }

  for (int i = skillVortexes.size() - 1; i >= 0; i--) {
    AuntieVortex v = skillVortexes.get(i);
    v.update(); v.display();
    if (v.isDead()) skillVortexes.remove(i);
  }
  for (int i = skillWaves.size() - 1; i >= 0; i--) {
    AuntieShockwave w = skillWaves.get(i);
    w.update(); w.display();
    if (w.isDead()) skillWaves.remove(i);
  }
  for (int i = skillBolts.size() - 1; i >= 0; i--) {
    AuntieLightning l = skillBolts.get(i);
    l.update(); l.display();
    if (l.isDead()) skillBolts.remove(i);
  }
  for (int i = skillLasers.size() - 1; i >= 0; i--) {
    AuntieLaser l = skillLasers.get(i);
    l.update(); l.display();
    if (l.isDead()) skillLasers.remove(i);
  }
  for (int i = skillRifts.size() - 1; i >= 0; i--) {
    AuntieRift r = skillRifts.get(i);
    r.update(); r.display();
    if (r.isDead()) skillRifts.remove(i);
  }
  for (int i = skillProjectiles.size() - 1; i >= 0; i--) {
    AuntieProjectile p = skillProjectiles.get(i);
    p.update(); p.display();
    if (p.impacted) skillProjectiles.remove(i);
  }
  for (int i = skillReceipts.size() - 1; i >= 0; i--) {
    AuntieReceipt r = skillReceipts.get(i);
    r.update(); r.display();
    if (r.isDead()) skillReceipts.remove(i);
  }
  for (int i = skillParticles.size() - 1; i >= 0; i--) {
    FloorBossFXParticle p = skillParticles.get(i);
    p.update(); p.display();
    if (p.life <= 0) skillParticles.remove(i);
  }
  for (int i = skillGodFX.size() - 1; i >= 0; i--) {
    DormGodFX g = skillGodFX.get(i);
    g.update(); g.display();
    if (g.life <= 0) skillGodFX.remove(i);
  }
  popMatrix();

  if (skillFlash > 2) {
    noStroke();
    fill(red(skillFlashColor), green(skillFlashColor), blue(skillFlashColor), skillFlash);
    rect(0, 80, GAME_W, GAME_H - 80);
    skillFlash *= 0.84;
  }

  if (skillBannerTimer > 0) {
    skillBannerTimer--;
    float a = constrain(map(skillBannerTimer, 0, 20, 0, 255), 0, 255);
    fill(14, 16, 24, a * 0.88);
    stroke(red(skillBannerColor), green(skillBannerColor), blue(skillBannerColor), a);
    strokeWeight(3);
    rect((GAME_W - 460) / 2.0, 210, 460, 56, 12);
    fill(red(skillBannerColor), green(skillBannerColor), blue(skillBannerColor), a);
    noStroke();
    textAlign(CENTER, CENTER);
    textSize(28);
    text(skillBannerText, GAME_W / 2.0, 236);
  }
  popStyle();
}
