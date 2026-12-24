// ============================================
// ShopSystem.pde - 明日方舟肉鴿風格商店系統（1920x1080 適配版）
// 含：福利社阿姨「嘗試偷走商品」事件（點 5 次進入特殊戰鬥）
// 贏了之後本層全部 0 元、阿姨消失、後續樓層不再出現商店
// ============================================

// 福利社偷竊事件狀態（全域共用）
int shopStealCount = 0;            // 玩家點擊「嘗試偷走商品」次數（達 5 次觸發戰鬥）
boolean shopKeeperDefeated = false;// 是否已擊敗福利社阿姨（true = 本層全免費、阿姨消失、後續不出商店）
boolean isShopStealBattle = false; // 當前戰鬥是否為「福利社阿姨特殊戰鬥」
String shopStealWarning = "";      // 顯示在按鈕上方的斥責提示

// 文本組預留：5 次點擊的斥責對話（可隨時替換）
final String[] SHOP_STEAL_LINES = {
  "「喂！手不要亂摸！那邊有監視器喔！」",
  "「年輕人，想吃什麼自己拿錢出來，別動歪腦筋！」",
  "「我警告你第三次了，再偷我就拿掃把趕人了！」",
  "「你這傢伙是把福利社當自己家喔？最後一次機會！」",
  "「好啊，敬酒不吃吃罰酒！今天就讓你見識阿姨的厲害！」"
};

class ShopItem {
  String name;
  String desc;
  String category;
  String itemId;
  int value;
  int price;
  String imageKey = "";   // 商品圖檔名（不含 .png），例如 "item_coffee" → data/item_coffee.png
  boolean isSoldOut = false;

  ShopItem(String name, String desc, String category, String itemId, int value, int price) {
    this.name = name;
    this.desc = desc;
    this.category = category;
    this.itemId = itemId;
    this.value = value;
    this.price = price;
  }

  ShopItem(String name, String desc, String category, String itemId, int value, int price, String imageKey) {
    this(name, desc, category, itemId, value, price);
    this.imageKey = imageKey;
  }
}

ArrayList<ShopItem> shopItems = new ArrayList<ShopItem>();
int shopRefreshCount = 0;
String merchantDialogue = "「同學，宿管阿姨沒收的好東西都在這了，隨便挑！」";

void initShop() {
  shopRefreshCount = 0;
  shopStealWarning = "";
  if (shopKeeperDefeated) {
    merchantDialogue = "（空無一人的福利社，貨架上的東西現在都是 0 元免費拿…）";
  } else {
    merchantDialogue = "「同學，宿管阿姨沒收的好東西都在這了，隨便挑！」";
  }
  generateShopItems();
}

void generateShopItems() {
  shopItems.clear();

  ArrayList<ShopItem> pool = new ArrayList<ShopItem>();
  pool.add(new ShopItem("濃縮酒精噴霧", "立即恢復 50 HP", "HEAL", "", 50, 10, "item_alcohol_spray"));
  pool.add(new ShopItem("冰鎮手搖飲", "立即恢復 80 HP", "HEAL", "", 80, 16, "item_bubble_tea"));
  pool.add(new ShopItem("超商冰美式", "立即恢復 60 能量", "ENERGY", "", 60, 10, "item_iced_americano"));
  pool.add(new ShopItem("特濃提神機能飲", "立即回滿 120 能量", "ENERGY", "", 120, 15, "item_energy_tonic"));
  pool.add(new ShopItem("加厚橡膠手套", "最大 HP 永久 +25", "MAX_HP", "", 25, 20, "item_rubber_gloves"));
  pool.add(new ShopItem("大容量行動電源", "最大能量永久 +30", "MAX_ENERGY", "", 30, 18, "item_power_bank"));
  pool.add(new ShopItem("酒精濕紙巾", "戰鬥道具：恢復 40 HP", "ITEM", "酒精濕紙巾", 40, 10, "item_wet_wipe"));
  pool.add(new ShopItem("罐裝黑咖啡", "戰鬥道具：恢復 60 能量", "ITEM", "罐裝黑咖啡", 60, 10, "item_coffee"));
  pool.add(new ShopItem("強力殺蟲劑", "戰鬥道具：造成 50 傷害", "ITEM", "強力殺蟲劑", 50, 12, "item_insecticide"));
  pool.add(new ShopItem("超商能量飲料", "戰鬥道具：攻擊 +15", "ITEM", "能量飲料", 15, 14, "item_energy_drink"));

  int count = randInt(6, 8);
  for (int i = 0; i < count; i++) {
    ShopItem t = pool.get(int(random(pool.size())));
    shopItems.add(new ShopItem(t.name, t.desc, t.category, t.itemId, t.value, t.price, t.imageKey));
  }
}

void drawShopUI() {
  // 1. 全畫面背景（保留頂部 80px 狀態列；缺圖時為原本的深色底）
  drawSceneBackground(imgBgShop, color(24, 26, 32), BG_DIM_SHOP);

  // 2. 左側：商人立繪 + 偷竊按鈕 + 台詞框 + 離開按鈕
  float leftX = 80;
  float leftW = 450;
  float portraitY = 125;
  float portraitH = 510;

  if (!shopKeeperDefeated) {
    PImage merchantImg = get("npc_merchant");
    if (merchantImg != null) {
      image(merchantImg, leftX, portraitY, leftW, portraitH);
    } else {
      drawPlaceholder("MERCHANT", leftX, portraitY, leftW, portraitH);
    }

    // 商人銘牌
    fill(255, 195, 60);
    noStroke();
    rect(leftX, portraitY + portraitH - 52, leftW, 52, 0, 0, 10, 10);
    fill(25);
    textAlign(CENTER, CENTER);
    textSize(24);
    text("福利社神秘阿姨", leftX + leftW / 2, portraitY + portraitH - 26);

    // 「嘗試偷走商品」按鈕（放在阿姨右側上方，不擋立繪臉部）
    float stealBtnW = 240;
    float stealBtnH = 58;
    float stealBtnX = leftX + leftW - stealBtnW - 14;
    float stealBtnY = portraitY + 14;
    String stealLabel = "嘗試偷走商品 (" + shopStealCount + "/5)";
    drawUTButton(stealLabel, stealBtnX, stealBtnY, stealBtnW, stealBtnH, color(255, 95, 95));
  } else {
    // 阿姨已被擊敗：顯示空攤位佔位框
    fill(20, 22, 28, 210);
    stroke(100, 110, 130);
    strokeWeight(3);
    rect(leftX, portraitY, leftW, portraitH, 12);

    fill(255, 220, 110);
    noStroke();
    textAlign(CENTER, CENTER);
    textSize(28);
    text("【空無一人的攤位】", leftX + leftW / 2, portraitY + portraitH / 2 - 20);
    fill(190, 200, 215);
    textSize(20);
    text("阿姨已經離開了\n本層商品全部 0 元免費拿！", leftX + leftW / 2, portraitY + portraitH / 2 + 34);
  }

  // 台詞框
  float talkY = portraitY + portraitH + 22;
  float talkH = 220;
  fill(35, 38, 46);
  stroke(shopStealCount > 0 && !shopKeeperDefeated ? color(255, 110, 90) : color(90));
  strokeWeight(3);
  rect(leftX, talkY, leftW, talkH, 12);

  fill(shopStealCount > 0 && !shopKeeperDefeated ? color(255, 210, 180) : color(240));
  noStroke();
  textAlign(LEFT, TOP);
  textSize(22);
  String displayTalk = (!shopKeeperDefeated && !shopStealWarning.isEmpty()) ? shopStealWarning : merchantDialogue;
  text(displayTalk, leftX + 24, talkY + 24, leftW - 48, talkH - 48);

  // 離開按鈕
  float leaveY = talkY + talkH + 25;
  drawButton("離開商店", leftX, leaveY, leftW, 76);

  // 3. 右側：標題 + 刷新按鈕 + 4x2 商品貨架
  float rightX = 600;
  float rightW = GAME_W - rightX - 80; // 寬 1240

  fill(255, 210, 70);
  textAlign(LEFT, CENTER);
  textSize(34);
  text(shopKeeperDefeated ? "福利社藏寶閣（全部 0 元！）" : "福利社藏寶閣", rightX, 155);

  if (!shopKeeperDefeated) {
    int refreshCost = 10 + shopRefreshCount * 5;
    float refreshW = 310;
    float refreshX = rightX + rightW - refreshW;
    drawButton("刷新貨架 ($" + refreshCost + ")", refreshX, 122, refreshW, 66);
  }

  // 商品網格：4 欄 x 2 列
  int cols = 4;
  float gapX = 28;
  float gapY = 32;
  float cardW = (rightW - gapX * (cols - 1)) / cols;
  float cardH = 385;
  float gridY = 220;

  for (int i = 0; i < 8; i++) {
    int col = i % cols;
    int row = i / cols;
    float cx = rightX + col * (cardW + gapX);
    float cy = gridY + row * (cardH + gapY);

    if (i < shopItems.size()) {
      ShopItem item = shopItems.get(i);
      int displayPrice = shopKeeperDefeated ? 0 : item.price;
      boolean hover = !item.isSoldOut && overBtn(cx, cy, cardW, cardH);

      fill(item.isSoldOut ? color(30, 32, 38) : (hover ? color(52, 58, 72) : color(38, 42, 52)));
      stroke(item.isSoldOut ? color(60) : (hover ? color(255, 200, 70) : color(100)));
      strokeWeight(hover ? 3.5 : 2);
      rect(cx, cy, cardW, cardH, 12);

      // 商品圖示
      float iconSize = 115;
      float iconX = cx + (cardW - iconSize) / 2;
      float iconY = cy + 26;
      PImage itemImg = getShopItemImage(item.imageKey);
      if (itemImg != null) {
        drawImageCachedCenter(itemImg, iconX + iconSize / 2, iconY + iconSize / 2, iconSize, iconSize);
        if (item.isSoldOut) {
          noStroke();
          fill(30, 32, 38, 170);
          rect(iconX, iconY, iconSize, iconSize);
        }
      } else {
        drawPlaceholder("ITEM", iconX, iconY, iconSize, iconSize);
      }

      // 商品名稱與效果
      fill(item.isSoldOut ? color(120) : color(255));
      noStroke();
      textAlign(CENTER, TOP);
      textSize(24);
      text(item.name, cx + 14, cy + 158, cardW - 28, 42);

      fill(item.isSoldOut ? color(100) : color(185, 195, 210));
      textSize(19);
      text(item.desc, cx + 14, cy + 206, cardW - 28, 85);

      // 價格條
      float tagH = 52;
      float tagY = cy + cardH - tagH - 16;
      if (item.isSoldOut) {
        fill(60);
        rect(cx + 18, tagY, cardW - 36, tagH, 8);
        fill(160);
        textAlign(CENTER, CENTER);
        textSize(22);
        text(shopKeeperDefeated ? "已拿走" : "已售罄", cx + cardW / 2, tagY + tagH / 2);
      } else {
        boolean canAfford = money >= displayPrice;
        fill(shopKeeperDefeated ? color(80, 210, 120) : (canAfford ? color(235, 175, 45) : color(110, 65, 65)));
        rect(cx + 18, tagY, cardW - 36, tagH, 8);
        fill(shopKeeperDefeated || canAfford ? color(25) : color(220, 180, 180));
        textAlign(CENTER, CENTER);
        textSize(24);
        text(shopKeeperDefeated ? "$0（免費）" : ("$" + displayPrice), cx + cardW / 2, tagY + tagH / 2);
      }
    } else {
      fill(30, 33, 40);
      stroke(55);
      strokeWeight(2);
      rect(cx, cy, cardW, cardH, 12);
      fill(90);
      noStroke();
      textAlign(CENTER, CENTER);
      textSize(22);
      text("空貨架", cx + cardW / 2, cy + cardH / 2);
    }
  }
}

void handleShopMousePressed() {
  float leftX = 80;
  float leftW = 450;
  float portraitY = 125;
  float leaveY = portraitY + 510 + 22 + 220 + 25;

  // 0. 福利社阿姨「嘗試偷走商品」按鈕（點 5 次進入特殊戰鬥）
  if (!shopKeeperDefeated) {
    float stealBtnW = 240;
    float stealBtnH = 58;
    float stealBtnX = leftX + leftW - stealBtnW - 14;
    float stealBtnY = portraitY + 14;

    if (overBtn(stealBtnX, stealBtnY, stealBtnW, stealBtnH)) {
      shopStealCount++;
      int lineIdx = constrain(shopStealCount - 1, 0, SHOP_STEAL_LINES.length - 1);
      shopStealWarning = SHOP_STEAL_LINES[lineIdx];
      merchantDialogue = shopStealWarning;
      playSFX(SFX_ERROR);

      if (shopStealCount >= 5) {
        startShopKeeperBattle();
      } else {
        statusLog = "福利社阿姨正在瞪著你…（已嘗試偷竊 " + shopStealCount + "/5 次）";
      }
      return;
    }
  }

  // 1. 離開商店
  if (overBtn(leftX, leaveY, leftW, 76)) {
    playSFX(SFX_CLICK);
    statusLog = shopKeeperDefeated ? "你離開了空無一人的福利社。" : "離開了福利社阿姨的秘密攤位。";
    gameState = 0;
    return;
  }

  // 2. 刷新貨架（阿姨在時才能刷新）
  float rightX = 600;
  float rightW = GAME_W - rightX - 80;
  float refreshW = 310;
  float refreshX = rightX + rightW - refreshW;
  int refreshCost = 10 + shopRefreshCount * 5;

  if (!shopKeeperDefeated && overBtn(refreshX, 122, refreshW, 66)) {
    if (money >= refreshCost) {
      money -= refreshCost;
      shopRefreshCount++;
      generateShopItems();
      playSFX(SFX_REFRESH);
      shopStealWarning = "";
      merchantDialogue = "「剛從倉庫翻出來的新貨，看看有沒有合適的！」";
      statusLog = "花費 $" + refreshCost + " 刷新了商店貨架！";
    } else {
      merchantDialogue = "「同學，你的回收金不夠刷新貨架喔！」";
      playSFX(SFX_ERROR);
      statusLog = "回收金不足，無法刷新！";
    }
    return;
  }

  // 3. 購買／拿取商品
  int cols = 4;
  float gapX = 28;
  float gapY = 32;
  float cardW = (rightW - gapX * (cols - 1)) / cols;
  float cardH = 385;
  float gridY = 220;

  for (int i = 0; i < shopItems.size(); i++) {
    ShopItem item = shopItems.get(i);
    if (item.isSoldOut) continue;

    int col = i % cols;
    int row = i / cols;
    float cx = rightX + col * (cardW + gapX);
    float cy = gridY + row * (cardH + gapY);

    if (overBtn(cx, cy, cardW, cardH)) {
      int actualPrice = shopKeeperDefeated ? 0 : item.price;
      if (money >= actualPrice) {
        money -= actualPrice;
        item.isSoldOut = true;
        playSFX(SFX_BUY);
        if (item.category.equals("HEAL")) {
          int previousHP = playerHP;
          playerHP = min(maxHP, playerHP + item.value);
          playHealSFX(previousHP);
          merchantDialogue = shopKeeperDefeated ? "（你免費拿走了「" + item.name + "」，恢復了 " + item.value + " 點 HP）" : "「謝啦！這罐拿去用，精神好多了吧？」";
          statusLog = (shopKeeperDefeated ? "免費拿走" : "購買") + "「" + item.name + "」，恢復了 " + item.value + " 點 HP！";
        } else if (item.category.equals("ENERGY")) {
          playerEnergy = min(maxEnergy, playerEnergy + item.value);
          merchantDialogue = shopKeeperDefeated ? "（你免費拿走了「" + item.name + "」，恢復了 " + item.value + " 點能量）" : "「喝下去立刻充電，吸塵器儘管開下去！」";
          statusLog = (shopKeeperDefeated ? "免費拿走" : "購買") + "「" + item.name + "」，恢復了 " + item.value + " 點能量！";
        } else if (item.category.equals("MAX_HP")) {
          maxHP += item.value;
          playerHP += item.value;
          merchantDialogue = shopKeeperDefeated ? "（你免費拿走了「" + item.name + "」，最大 HP 永久 +" + item.value + "）" : "「裝備穿好，以後遇到再髒的寢室也不怕了！」";
          statusLog = (shopKeeperDefeated ? "免費拿走" : "購買") + "「" + item.name + "」，最大 HP 永久提升 " + item.value + "！";
        } else if (item.category.equals("MAX_ENERGY")) {
          maxEnergy += item.value;
          playerEnergy += item.value;
          merchantDialogue = shopKeeperDefeated ? "（你免費拿走了「" + item.name + "」，最大能量永久 +" + item.value + "）" : "「這顆電量超足，整層樓隨便你吸！」";
          statusLog = (shopKeeperDefeated ? "免費拿走" : "購買") + "「" + item.name + "」，最大能量永久提升 " + item.value + "！";
        } else if (item.category.equals("ITEM")) {
          addItemToInventory(item.itemId);
          merchantDialogue = shopKeeperDefeated ? "（你免費拿走了「" + item.name + "」，已放入背包）" : "「好眼光！這東西在戰鬥裡派得上用場。」";
          statusLog = (shopKeeperDefeated ? "免費拿走" : "購買") + "「" + item.name + "」，已放入戰鬥背包！";
        }
      } else {
        merchantDialogue = "「錢不夠還想拿？先去多清理幾間寢室吧！」";
        playSFX(SFX_ERROR);
        statusLog = "回收金不足！需要 $" + actualPrice;
      }
      return;
    }
  }
}
