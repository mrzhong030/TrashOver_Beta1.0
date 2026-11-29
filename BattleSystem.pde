// ============================================
// BattleSystem.pde - Undertale 風格回合制戰鬥系統（簡單平衡版）
// ============================================

enum BattleState { MENU, SKILL_SELECT, ITEM_SELECT, PLAYER_MSG, ENEMY_MSG }
BattleState battleState = BattleState.MENU;

ArrayList<Item> playerInventory = new ArrayList<Item>();
String currentDialogue = "";
boolean battleWon = false;

int playerAttackBuff = 0;
int buffTurnsRemaining = 0;

final int VACUUM_ENERGY_COST = 25; // 狂暴吸塵器耗能從 35 降至 25

String[] playerSkills = {
  "普攻：揮舞掃把（回復 20 能量）",
  "技能：狂暴吸塵器（消耗 25 能量）"
};

String[] skillDescs = {
  "穩定造成 22~34 點清潔傷害，並調整呼吸回復 20 能量。",
  "消耗 25 點能量，造成 45~62 點強力清潔傷害。"
};

//物品頁面
int itemPage = 0;
final int ITEMS_PER_PAGE = 6;

void initPlayerInventory() {
  playerInventory.clear();
  int itemCount = 3; // 開局固定給滿 3 件實用道具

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
          2 // 初始道具數量給 2 個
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
}

void drawBattleUI() {
  fill(22, 24, 30);
  noStroke();
  rect(0, 80, GAME_W, GAME_H - 80);

  if (currentDialogue.equals("")) {
    currentDialogue = "* 「" + enemyName + "」擋住了你的去路！\n* 準備開始清理作業。";
  }

  float stageY = 120;
  float cardW = 280;
  float cardH = 310;
  float playerX = 260;
  float enemyX = GAME_W - 260 - cardW;

  PImage playerImg = get("char_player");
  if (playerImg != null) {
    image(playerImg, playerX, stageY, cardW, cardH);
  } else {
    drawPlaceholder("PLAYER", playerX, stageY, cardW, cardH);
  }
  drawHPBar(playerX, stageY + cardH + 34, cardW, playerHP, maxHP, color(80, 210, 110), "玩家 HP");
  drawHPBar(playerX, stageY + cardH + 92, cardW, playerEnergy, maxEnergy, color(70, 195, 255), "能量 EN");

  PImage enemyImg = getEnemyImage(enemyName);
  if (enemyImg != null) {
    image(enemyImg, enemyX, stageY, cardW, cardH);
  } else {
    drawPlaceholder("ENEMY", enemyX, stageY, cardW, cardH);
  }
  drawHPBar(enemyX, stageY + cardH + 34, cardW, enemyHP, enemyMaxHP, color(230, 80, 80), enemyName);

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
      itemPage = constrain(itemPage, 0, maxPage);   // 道具用完導致頁數減少時自動修正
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

      // 分頁按鈕（只有超過一頁才顯示）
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
    /*
    } else {
      float btnW = 460;
      float btnH = 98;
      for (int i = 0; i < min(playerInventory.size(), 6); i++) {
        Item it = playerInventory.get(i);
        float bx = boxX + 60 + (i % 3) * (btnW + 45);
        float by = boxY + 95 + (i / 3) * (btnH + 22);
         color itemColor = it.type.equals("dev_sword") ? color(255, 215, 0) : color(80, 180, 255);
        drawUTButton(it.name + " x" + it.quantity + "\n" + it.description, bx, by, btnW, btnH, itemColor);
      }
    }
    drawUTButton("← 返回", boxX + boxW - 260, boxY + boxH - 105, 210, 72, color(160));
    */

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
      battleState = BattleState.SKILL_SELECT;
    } else if (overBtn(startBtnX + btnW + gap, btnY, btnW, btnH)) {
      itemPage = 0;
      battleState = BattleState.ITEM_SELECT;
    } else if (overBtn(startBtnX + (btnW + gap) * 2, btnY, btnW, btnH)) {
      int recovered = min(maxEnergy - playerEnergy, 15);
      playerEnergy += recovered;
      currentDialogue = "* 你仔細觀察了「" + enemyName + "」（剩餘 HP " + enemyHP + "/" + enemyMaxHP + "）！\n* 趁機調整呼吸，回復了 " + recovered + " 點能量！";
    }
    return;
  }

  if (battleState == BattleState.SKILL_SELECT) {
    if (overBtn(boxX + boxW - 260, boxY + boxH - 105, 210, 72)) {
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
  /*
  if (battleState == BattleState.ITEM_SELECT) {
    if (overBtn(boxX + boxW - 260, boxY + boxH - 105, 210, 72)) {
      battleState = BattleState.MENU;
      return;
    }
    float btnW = 460;
    float btnH = 98;
    for (int i = 0; i < min(playerInventory.size(), 6); i++) {
      float bx = boxX + 60 + (i % 3) * (btnW + 45);
      float by = boxY + 95 + (i / 3) * (btnH + 22);
      if (overBtn(bx, by, btnW, btnH)) {
        useItem(i);
        return;
      }
    }
  }
  */
    if (battleState == BattleState.ITEM_SELECT) {
      if (overBtn(boxX + boxW - 260, boxY + boxH - 105, 210, 72)) {
        battleState = BattleState.MENU;
        return;
      }
      int maxPage = max(0, (playerInventory.size() - 1) / ITEMS_PER_PAGE);
      itemPage = constrain(itemPage, 0, maxPage);

      float py = boxY + boxH - 105;
      if (itemPage > 0 && overBtn(boxX + 60, py, 210, 72)) { itemPage--; return; }
      if (itemPage < maxPage && overBtn(boxX + 390, py, 210, 72)) { itemPage++; return; }

      int start = itemPage * ITEMS_PER_PAGE;
      int end = min(playerInventory.size(), start + ITEMS_PER_PAGE);
      float btnW = 460;
      float btnH = 98;
      for (int i = start; i < end; i++) {
        int slot = i - start;
        float bx = boxX + 60 + (slot % 3) * (btnW + 45);
        float by = boxY + 95 + (slot / 3) * (btnH + 22);
        if (overBtn(bx, by, btnW, btnH)) {
          useItem(i);   // i 是背包中的實際索引，不用再換算
          return;
        }
      }
  }
}

void executePlayerSkill(int skillIdx) {
  if (skillIdx == 1 && playerEnergy < VACUUM_ENERGY_COST) {
    currentDialogue = "* 能量不足（需要 " + VACUUM_ENERGY_COST + " 點能量），無法啟動狂暴吸塵器！\n* 請先使用普攻或道具回復能量。";
    battleState = BattleState.MENU;
    return;
  }

  int dmg = 0;
  if (skillIdx == 0) {
    dmg = (int)random(22, 35) + playerAttackBuff;
    int recovered = min(maxEnergy - playerEnergy, 20);
    playerEnergy += recovered;
    enemyHP = max(0, enemyHP - dmg);
    currentDialogue = "* 你施展了「普攻：揮舞掃把」！\n* 對「" + enemyName + "」造成 " + dmg + " 點傷害，並回復了 " + recovered + " 點能量！";
  } else {
    playerEnergy = max(0, playerEnergy - VACUUM_ENERGY_COST);
    dmg = (int)random(45, 63) + playerAttackBuff;
    enemyHP = max(0, enemyHP - dmg);
    currentDialogue = "* 你消耗 " + VACUUM_ENERGY_COST + " 點能量啟動「狂暴吸塵器」！\n* 對「" + enemyName + "」造成了 " + dmg + " 點強力傷害！";
  }

  if (playerAttackBuff > 0) {
    buffTurnsRemaining--;
    if (buffTurnsRemaining <= 0) {
      playerAttackBuff = 0;
      currentDialogue += "\n* （能量飲料的攻擊加成效果結束了）";
    }
  }

  if (enemyHP <= 0) {
    battleWon = true;
    currentDialogue += "\n* 「" + enemyName + "」被徹底清理乾淨了！";
  }
  battleState = BattleState.PLAYER_MSG;
}

void useItem(int itemIdx) {
  if (itemIdx < 0 || itemIdx >= playerInventory.size()) return;
  Item it = playerInventory.get(itemIdx);
  if (it.type.equals("dev_sword")) {
    godMode = true;
    playerHP = maxHP;
    playerEnergy = maxEnergy;
    enemyHP = 0;
    battleWon = true;
    currentDialogue = "* 你拔出了「★開發者之劍」！\n* 【GOD MODE 已啟動】獲得永久無敵之身，並一擊秒殺了「" + enemyName + "」！";
    battleState = BattleState.PLAYER_MSG;
    return;
  }

  playerEnergy = min(maxEnergy, playerEnergy + 15);

  if (it.type.equals("heal")) {
    playerHP = min(maxHP, playerHP + it.value);
    currentDialogue = "* 你使用了「" + it.name + "」！\n* 恢復了 " + it.value + " 點 HP（並回復 15 點能量）！";
  } else if (it.type.equals("energy")) {
    playerEnergy = min(maxEnergy, playerEnergy + it.value);
    currentDialogue = "* 你喝下了「" + it.name + "」！\n* 大幅恢復了 " + it.value + " 點能量！";
  } else if (it.type.equals("damage")) {
    int dmg = it.value + playerAttackBuff;
    enemyHP = max(0, enemyHP - dmg);
    currentDialogue = "* 你噴灑了「" + it.name + "」！\n* 對敵人造成 " + dmg + " 點傷害（並回復 15 點能量）！";
    if (enemyHP <= 0) {
      battleWon = true;
      currentDialogue += "\n* 「" + enemyName + "」被徹底消滅了！";
    }
  } else if (it.type.equals("buff_attack")) {
    playerAttackBuff = it.value;
    buffTurnsRemaining = 3; // 增傷持續延長為 3 回合
    currentDialogue = "* 你喝下了「" + it.name + "」！\n* 接下來 3 回合攻擊力提升 " + it.value + " 點（並回復 15 點能量）！";
  }

  it.quantity--;
  if (it.quantity <= 0) {
    playerInventory.remove(itemIdx);
  }
  battleState = BattleState.PLAYER_MSG;
}

void executeEnemyTurn() {
  if (godMode) {
    playerHP = maxHP;
    playerEnergy = maxEnergy;
    currentDialogue = "* 「" + enemyName + "」發動攻擊，但被【開發者無敵護盾】完全彈開（0 傷害）！";
    battleState = BattleState.ENEMY_MSG;
    return;
  }
  // 調降敵人傷害，讓玩家不會被兩下帶走
  int baseDmg = currentNode.type.equals("BOSS") ? (7 + currentFloor * 2)
              : currentNode.type.equals("ELITE") ? (7 + currentFloor)
              : (3 + currentFloor);
  int enemyDmg = max(2, (int)random(baseDmg * 0.8, baseDmg * 1.15));

  playerHP = max(0, playerHP - enemyDmg);
  currentDialogue = "* 「" + enemyName + "」發動反擊！\n* 造成了 " + enemyDmg + " 點衛生精神傷害！";
  if (playerHP <= 0) {
    currentDialogue += "\n* 你的體力耗盡了...";
  }
  battleState = BattleState.ENEMY_MSG;
}

void handleBossDefeat() {
  // 依敵人階級給予合理回收金，且每次戰勝自動喘息回復 HP 與能量
  int reward = currentNode.type.equals("BOSS") ? 60
             : currentNode.type.equals("ELITE") ? 38 : 18;
  money += reward;

  int healAfterWin = 15;
  int energyAfterWin = 20;
  playerHP = min(maxHP, playerHP + healAfterWin);
  playerEnergy = min(maxEnergy, playerEnergy + energyAfterWin);

  statusLog = "清理了 " + enemyName + "！獲得 $" + reward + "，並回復 " + healAfterWin + " HP / " + energyAfterWin + " 能量";

  if (currentNode.type.equals("BOSS")) {
    if (currentFloor < totalFloors) {
      currentFloor++;
      generateFloorMap(currentFloor);
      gameState = 0;
      statusLog = "擊敗了 " + enemyName + "！進入第 " + currentFloor + " 層（獲得 $" + reward + "）！";
    } else {
      gameState = 4;
      currentEventTitle = "宿舍淨化成功！";
      currentEventDesc = "你擊敗了所有樓層的污染源，宿舍終於重見天日。";
    }
  } else {
    gameState = 0;
  }
  resetBattle();
}
