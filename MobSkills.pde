// ============================================
// MobSkills.pde - 一般小怪與精英怪獨立技能系統（簡潔版）
// 對應：油膩的衛生紙團 / 發臭的菸蒂怪 / 扁掉的寶特瓶 / 生鏽的鋁罐 / 【精英】隨手亂丟垃圾的人
// 美術組預留：目前使用內建粒子特效，後續可替換專屬貼圖
// 文本組預留：台詞集中於各怪物的 logMsg 字串，方便直接修改
// ============================================

boolean mobAtkDown = false;       // 衛生紙團：油漬黏附（下次攻擊 -15%）
boolean mobDefendActive = false;  // 寶特瓶：踩扁反彈（下次受傷 -25%）
int mobTurnCount = 0;

int mobBannerTimer = 0;
String mobBannerText = "";
color mobBannerColor = color(255, 220, 120);

void resetMobSkillState() {
  mobAtkDown = false;
  mobDefendActive = false;
  mobTurnCount = 0;
  mobBannerTimer = 0;
  mobBannerText = "";
}

boolean isNormalOrEliteMob() {
  if (isShopStealBattle || currentNode == null) return false;
  return currentNode.type.equals("BATTLE") || currentNode.type.equals("ELITE");
}

void triggerMobBanner(String text, color col) {
  mobBannerText = text;
  mobBannerColor = col;
  mobBannerTimer = 55;
}

// 玩家攻擊命中時套用（降攻 / 減傷）
int applyMobIncomingDmg(int rawDmg) {
  int dmg = rawDmg;
  if (mobAtkDown) {
    dmg = max(1, round(dmg * 0.85));
    mobAtkDown = false;
  }
  if (mobDefendActive) {
    dmg = max(1, round(dmg * 0.75));
    mobDefendActive = false;
  }
  return dmg;
}

// 每幀繪製小怪／精英怪狀態框與招式橫幅
void updateAndDrawMobSkillFX() {
  if (!isNormalOrEliteMob()) return;

  float cardW = 280;
  float cardH = 310;
  float stageY = 120;
  float pX = 260;
  float eX = GAME_W - 260 - cardW;

  pushStyle();
  if (mobDefendActive) {
    noFill();
    stroke(120, 210, 255, 165);
    strokeWeight(4);
    rect(eX - 10, stageY - 10, cardW + 20, cardH + 20, 12);
  }
  if (mobAtkDown) {
    noFill();
    stroke(220, 190, 90, 165);
    strokeWeight(4);
    rect(pX - 10, stageY - 10, cardW + 20, cardH + 20, 12);
  }

  if (mobBannerTimer > 0 && !mobBannerText.isEmpty()) {
    mobBannerTimer--;
    float a = constrain(map(mobBannerTimer, 0, 15, 0, 255), 0, 255);
    float bw = 420;
    float bh = 48;
    float bx = (GAME_W - bw) / 2.0;
    float by = 104;
    fill(14, 16, 24, a * 0.85);
    stroke(red(mobBannerColor), green(mobBannerColor), blue(mobBannerColor), a);
    strokeWeight(2.5);
    rect(bx, by, bw, bh, 10);
    fill(red(mobBannerColor), green(mobBannerColor), blue(mobBannerColor), a);
    noStroke();
    textAlign(CENTER, CENTER);
    textSize(24);
    text(mobBannerText, GAME_W / 2.0, by + bh / 2.0 - 2);
  }
  popStyle();
}

// 結算小怪與精英怪回合
void executeMobSkillTurn() {
  mobTurnCount++;
  float cardW = 280;
  float stageY = 120;
  float basePlayerX = 260;
  float baseEnemyX = GAME_W - 260 - cardW;
  float pCX = basePlayerX + cardW / 2;
  float pCY = stageY + 155;
  float eCX = baseEnemyX + cardW / 2;
  float eCY = stageY + 155;

  int baseDmg = (currentFloor == 0) ? 8
              : currentNode.type.equals("ELITE") ? (10 + currentFloor * 2)
              : (6 + currentFloor * 2);
  int dmg = max(4, (int)random(baseDmg * 0.85, baseDmg * 1.15));
  boolean useAlt = (mobTurnCount % 2 == 0);
  boolean triggerLunge = true;
  String logMsg = "";

  // 1. 油膩的衛生紙團
  if (enemyName.contains("衛生紙")) {
    if (!useAlt) {
      mobAtkDown = true;
      triggerMobBanner("【油漬黏附】", color(230, 195, 95));
      spawnHitFX(pCX, pCY, color(230, 195, 95), 1, false, HIT_FX_DELAY);
      logMsg = "* 【油漬黏附】「" + enemyName + "」甩出油膩的紙團黏住你的掃把！\n* 造成 " + (godMode ? 0 : dmg) + " 點傷害，下次攻擊力下降 15%！";
    } else {
      triggerMobBanner("【飛散紙屑】", color(235, 230, 210));
      logMsg = "* 【飛散紙屑】「" + enemyName + "」撒出滿天碎紙屑！\n* 造成了 " + (godMode ? 0 : dmg) + " 點傷害！";
    }
  }
  // 2. 發臭的菸蒂怪
  else if (enemyName.contains("菸蒂")) {
    if (!useAlt) {
      int enLoss = 8;
      if (!godMode) playerEnergy = max(0, playerEnergy - enLoss);
      triggerMobBanner("【嗆鼻菸煙】", color(185, 185, 185));
      spawnHitFX(pCX, pCY, color(180, 180, 180), 1, false, HIT_FX_DELAY);
      logMsg = "* 【嗆鼻菸煙】「" + enemyName + "」吐出一口刺鼻濃煙！\n* 造成 " + (godMode ? 0 : dmg) + " 點傷害，並消耗了 " + (godMode ? 0 : enLoss) + " 點能量！";
    } else {
      dmg += 2;
      triggerMobBanner("【餘燼燙傷】", color(255, 130, 60));
      spawnHitFX(pCX, pCY, color(255, 120, 50), 1, true, HIT_FX_DELAY);
      logMsg = "* 【餘燼燙傷】「" + enemyName + "」用發紅的菸頭燙了你一下！\n* 造成了 " + (godMode ? 0 : dmg) + " 點傷害！";
    }
  }
  // 3. 扁掉的寶特瓶
  else if (enemyName.contains("寶特瓶")) {
    if (!useAlt) {
      triggerMobBanner("【瓶蓋彈射】", color(110, 210, 255));
      spawnHitFX(pCX, pCY, color(110, 210, 255), 1, false, HIT_FX_DELAY);
      logMsg = "* 【瓶蓋彈射】「" + enemyName + "」把瓶蓋射了過來！\n* 造成了 " + (godMode ? 0 : dmg) + " 點傷害！";
    } else {
      triggerLunge = false;
      mobDefendActive = true;
      triggerMobBanner("【踩扁反彈】減傷 25%", color(110, 225, 255));
      spawnBuffArrowEffects(eCX, eCY, cardW, 310);
      logMsg = "* 【踩扁反彈】「" + enemyName + "」縮成一團，準備彈開你的攻擊！\n* 下一次受到的傷害減少 25%。";
    }
  }
  // 4. 生鏽的鋁罐
  else if (enemyName.contains("鋁罐")) {
    if (!useAlt) {
      dmg += 2;
      triggerMobBanner("【鐵皮劃傷】", color(210, 150, 110));
      spawnHitFX(pCX, pCY, color(210, 150, 110), 1, true, HIT_FX_DELAY);
      logMsg = "* 【鐵皮劃傷】「" + enemyName + "」用生鏽的邊緣劃向你！\n* 造成了 " + (godMode ? 0 : dmg) + " 點傷害！";
    } else {
      triggerMobBanner("【噹啷滾動】", color(195, 195, 205));
      logMsg = "* 【噹啷滾動】「" + enemyName + "」發出刺耳的金屬聲撞過來！\n* 造成了 " + (godMode ? 0 : dmg) + " 點傷害！";
    }
  }
  // 5. 【精英】隨手亂丟垃圾的人
  else if (enemyName.contains("精英") || currentNode.type.equals("ELITE")) {
    if (!useAlt) {
      dmg += 3;
      int enLoss = 12;
      if (!godMode) playerEnergy = max(0, playerEnergy - enLoss);
      triggerMobBanner("【隨手一丟】", color(255, 110, 75));
      spawnHitFX(pCX, pCY, color(255, 110, 75), 2, false, HIT_FX_DELAY);
      logMsg = "* 【隨手一丟】「" + enemyName + "」邊滑手機邊把飲料杯砸向你！\n* 造成 " + (godMode ? 0 : dmg) + " 點傷害，並消耗 " + (godMode ? 0 : enLoss) + " 點能量！";
    } else {
      int heal = min(15, enemyMaxHP - enemyHP);
      enemyHP += heal;
      triggerMobBanner("【等一下阿姨會收啦】", color(255, 185, 85));
      spawnHealPlusEffects(eCX, eCY, cardW, 310, color(100, 225, 140));
      logMsg = "* 「反正等一下阿姨會收啦！」\n* 「" + enemyName + "」理直氣壯地回嘴，造成 " + (godMode ? 0 : dmg) + " 點傷害並回復 " + heal + " HP！";
    }
  } else {
    logMsg = "* 「" + enemyName + "」發動反擊！\n* 造成了 " + (godMode ? 0 : dmg) + " 點衛生精神傷害！";
  }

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

  currentDialogue = logMsg;
  if (playerHP <= 0) {
    currentDialogue += "\n* 你的體力耗盡了...";
  }
  battleState = BattleState.ENEMY_MSG;
}
