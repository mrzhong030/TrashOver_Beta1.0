// ============================================
// InnerWorld.pde - 裡世界（類似樹洞）與飾品
// 全部樓層共用同一張裡世界地圖；每次進入可探索 5 個新格子，走過的格子不耗步數
// 飾品圖：data/images/relic_01.png ~ relic_30.png，美術直接用同檔名覆蓋即可
// ============================================
final int STATE_INNER = 11;
final int IW_COLS = 9, IW_ROWS = 6, IW_STEPS = 5;

// { 名稱, 效果代號, 數值, 稀有度 1~3, 效果說明, 短評 }
final String[][] RELICS = {
  {"缺角的泡麵蓋", "MAXHP", "15", "1", "最大 HP +15", "壓過無數碗宵夜。"},
  {"半瓶氣泡水", "MAXEN", "15", "1", "能量上限 +15", "氣還沒跑光。"},
  {"室友的藍白拖", "ATK", "8", "1", "傷害 +8%", "拍什麼都很順手。"},
  {"厚棉被一角", "DEF", "8", "1", "受傷 -8%", "躲進去就安全了。"},
  {"生鏽的門鎖", "ARMOR", "2", "1", "每次受傷再 -2", "至少鎖得住一點。"},
  {"沒寄出的包裹單", "GOLD", "8", "1", "戰鬥勝利多 $8", "收件人是自己。"},
  {"共用電鍋", "REGEN", "3", "1", "每回合回復 3 HP", "裡面永遠有東西。"},
  {"延長線", "FLOW", "4", "1", "每回合回復 4 能量", "插座永遠不夠。"},
  {"掉漆的撲滿", "MONEY", "60", "1", "立刻獲得 $60", "搖起來很扎實。"},
  {"曬衣夾", "THORNS", "3", "1", "受擊時反傷 3", "夾到手很痛。"},
  {"期末考古題", "CRIT", "12", "2", "12% 機率傷害 1.5 倍", "押中了！"},
  {"宿網路由器", "FLOW", "8", "2", "每回合回復 8 能量", "滿格的喜悅。"},
  {"舍監的哨子", "DEF", "14", "2", "受傷 -14%", "敵人會愣一下。"},
  {"鹽酥雞竹籤", "THORNS", "8", "2", "受擊時反傷 8", "丟掉前請小心。"},
  {"限定版馬桶刷", "ATK", "15", "2", "傷害 +15%", "握感一流。"},
  {"發霉的幸運草", "LUCK", "2", "2", "裡世界判定 +2", "黴菌也算四葉。"},
  {"舊校園地圖", "STEP", "1", "2", "裡世界每次多 1 步", "標著不存在的房間。"},
  {"吸血蚊香", "LIFE", "8", "2", "傷害的 8% 轉為 HP", "燒的不只是蚊子。"},
  {"熬夜黑咖啡", "DESPERATE", "30", "2", "HP≤30% 時傷害 +30%", "越晚越清醒。"},
  {"全新床墊", "MAXHP", "35", "2", "最大 HP +35", "睡一覺什麼都好了。"},
  {"漂白水結晶", "PARASITE", "8", "2", "敵人每回合損失 8 HP", "請保持通風。"},
  {"福利社集點卡", "GOLD", "20", "2", "戰鬥勝利多 $20", "再一點就能換。"},
  {"神人的舊眼鏡", "CRIT", "22", "3", "22% 機率傷害 1.5 倍", "看穿了灰塵的弱點。"},
  {"黃金垃圾袋", "ATK", "25", "3", "傷害 +25%", "裝得下一切。"},
  {"不倒的掃帚", "REVIVE", "40", "3", "每場一次，倒下時復活 40%", "怎麼推都站著。"},
  {"除濕機之心", "REGEN", "9", "3", "每回合回復 9 HP", "嗡嗡聲令人安心。"},
  {"阿姨的圍裙", "DEF", "22", "3", "受傷 -22%", "油污不侵。"},
  {"裡世界鑰匙", "STEP", "2", "3", "裡世界每次多 2 步", "打得開不該開的門。"},
  {"永動洗衣機", "LIFE", "15", "3", "傷害的 15% 轉為 HP", "轉啊轉啊。"},
  {"大掃除宣言", "LAW", "15", "3", "傷害 +15%，受傷 -15%", "今天一定掃完。"}
};

final String[] ROOM_NAMES = {"空房", "賭局", "酒攤", "打架", "判定", "寶箱", "祭壇", "黑市", "謎題", "泉水", "陷阱", "指南針", "鏡子"};
final String[] ROOM_MARKS = {"·", "賭", "酒", "戰", "骰", "寶", "祭", "商", "謎", "泉", "危", "羅", "鏡"};
final int R_EMPTY = 0, R_GAMBLE = 1, R_DRINK = 2, R_FIGHT = 3, R_CHECK = 4, R_CHEST = 5,
  R_ALTAR = 6, R_MARKET = 7, R_RIDDLE = 8, R_SPRING = 9, R_TRAP = 10, R_COMPASS = 11, R_MIRROR = 12;
boolean iwRevealAll = false;   // QQmouse 點亮

// {題目, 選項A, 選項B, 選項C, 正解索引}
final String[][] RIDDLES = {
  {"寶特瓶回收前應該？", "裝滿水", "沖洗後壓扁", "剪成碎片", "1"},
  {"漂白水不可以和什麼混用？", "清水", "酸性清潔劑", "冷水", "1"},
  {"冷氣濾網多久清一次比較好？", "兩到四週", "五年", "壞了再說", "0"},
  {"油鍋起火時應該？", "潑水", "用鍋蓋蓋住", "搧風", "1"},
  {"廚餘放著不倒最先引來的是？", "果蠅", "企鵝", "螢火蟲", "0"},
  {"衛生紙團屬於哪一類？", "紙類回收", "一般垃圾", "廚餘", "1"}
};

int[] iwType = new int[IW_COLS * IW_ROWS];
boolean[] iwVisited = new boolean[IW_COLS * IW_ROWS];
boolean[] iwDone = new boolean[IW_COLS * IW_ROWS];
boolean iwReady = false;
int iwSteps = 0;
int iwCell = -1;          // 目前開啟中的房間，-1 = 在地圖上
int iwStage = 0;          // 0 = 選擇中, 1 = 顯示結果
int iwCups = 0;
int iwLast = 0;           // 玩家標記位置
int iwRiddle = 0;
String iwResult = "";
int iwNewRelic = -1;
boolean[] relicOwned = new boolean[RELICS.length];
boolean relicBagOpen = false;
boolean innerFightActive = false;
Node innerReturnNode = null;
PImage[] relicImages = new PImage[RELICS.length];
boolean[] relicImageTried = new boolean[RELICS.length];

int iwMirrorCell() {
  return IW_COLS * (IW_ROWS / 2) + IW_COLS - 1;
}

void resetInnerWorld() {
  iwReady = false;
  iwRevealAll = false;
  mirrorFight = false;
  mirrorDmgBonus = 0;
  vacuumDestroyed = false;
  relicOwned = new boolean[RELICS.length];
  relicBagOpen = false;
  innerFightActive = false;
  iwCell = -1;
}

void generateInnerWorld() {
  // 依比例放入袋子再洗牌，保證每種房間都會出現
  int[] counts = {0, 6, 5, 8, 7, 3, 4, 4, 5, 4, 4, 3};
  IntList bag = new IntList();
  for (int t = 1; t < counts.length; t++) {
    for (int k = 0; k < counts[t]; k++) bag.append(t);
  }
  while (bag.size() < iwType.length) bag.append(R_EMPTY);
  bag.shuffle(this);
  for (int i = 0; i < iwType.length; i++) {
    iwType[i] = bag.get(i);
    iwVisited[i] = false;
    iwDone[i] = false;
  }
  int start = IW_COLS * (IW_ROWS / 2);
  iwType[start] = R_EMPTY;
  iwVisited[start] = true;
  iwDone[start] = true;
  iwType[iwMirrorCell()] = R_MIRROR;   // 最深處固定是鏡子
  iwRevealAll = false;
  iwLast = start;
  iwReady = true;
}

// enterNode() 的裡世界節點呼叫
void enterInnerWorld() {
  if (!iwReady || iwAllVisited()) generateInnerWorld();
  iwSteps = IW_STEPS + passiveValue("STEP");
  iwCell = -1;
  relicBagOpen = false;
  gameState = STATE_INNER;
  statusLog = "你掉進了裡世界……";
}

boolean iwAllVisited() {
  for (boolean v : iwVisited) if (!v) return false;
  return true;
}

boolean iwNextToVisited(int i) {
  int c = i % IW_COLS, r = i / IW_COLS;
  return (c > 0 && iwVisited[i - 1]) || (c < IW_COLS - 1 && iwVisited[i + 1])
    || (r > 0 && iwVisited[i - IW_COLS]) || (r < IW_ROWS - 1 && iwVisited[i + IW_COLS]);
}

// ---------- 飾品 ----------
int relicSum(String fx) {
  int sum = 0;
  for (int i = 0; i < RELICS.length; i++) {
    if (relicOwned[i] && RELICS[i][1].equals(fx)) sum += int(RELICS[i][2]);
  }
  return sum;
}

// 抽一個尚未持有的飾品；稀有度越高權重越低。全部拿完則改給錢
String giveRelic() {
  IntList pool = new IntList();
  for (int i = 0; i < RELICS.length; i++) {
    if (relicOwned[i]) continue;
    for (int k = 0; k < 4 - int(RELICS[i][3]); k++) pool.append(i);
  }
  if (pool.size() == 0) {
    money += 50;
    return "飾品已經收齊了，改拿到 $50。";
  }
  int id = pool.get((int)random(pool.size()));
  relicOwned[id] = true;
  iwNewRelic = id;
  int v = int(RELICS[id][2]);
  if (RELICS[id][1].equals("MAXHP")) { maxHP += v; playerHP += v; }
  if (RELICS[id][1].equals("MAXEN")) { maxEnergy += v; playerEnergy += v; }
  if (RELICS[id][1].equals("MONEY")) money += v;
  playSFX(SFX_BUY);
  return "獲得飾品「" + RELICS[id][0] + "」：" + RELICS[id][4];
}

color relicColor(int id) {
  int r = int(RELICS[id][3]);
  return r == 3 ? color(255, 200, 60) : r == 2 ? color(110, 180, 255) : color(200);
}

void drawRelicIcon(int id, float x, float y, float s) {
  if (!relicImageTried[id]) {
    relicImageTried[id] = true;
    relicImages[id] = loadImageSafe("images/relic_" + nf(id + 1, 2) + ".png");
  }
  pushStyle();
  if (relicImages[id] != null) {
    imageMode(CORNER);
    image(relicImages[id], x, y, s, s);
  } else {
    noStroke();
    fill(relicColor(id));
    ellipse(x + s / 2, y + s / 2, s * 0.8, s * 0.8);
    fill(20);
    textAlign(CENTER, CENTER);
    textSize(s * 0.3);
    text(id + 1, x + s / 2, y + s / 2);
  }
  noFill();
  stroke(relicColor(id));
  strokeWeight(3);
  rect(x, y, s, s, 8);
  popStyle();
}

// ---------- 房間 ----------
String[] iwOptions() {
  if (iwStage == 1) return new String[]{"繼續"};
  switch (iwType[iwCell]) {
  case R_GAMBLE: return new String[]{"押大 ($30)", "押小 ($30)", "不玩"};
  case R_DRINK: return new String[]{"喝一杯 (HP -8)", "收手"};
  case R_FIGHT: return new String[]{"開打", "繞開"};
  case R_CHECK: return new String[]{"直接擲骰", "付 $20 再擲 (+3)", "離開"};
  case R_CHEST: return new String[]{"打開"};
  case R_ALTAR: return new String[]{"獻出 30% 目前 HP", "離開"};
  case R_MARKET: return new String[]{"花 $70 買飾品", "離開"};
  case R_RIDDLE: return new String[]{RIDDLES[iwRiddle][1], RIDDLES[iwRiddle][2], RIDDLES[iwRiddle][3]};
  case R_SPRING: return new String[]{"休息一下"};
  case R_MIRROR: return new String[]{"挑戰自己", "離開"};
  default: return new String[]{"看看"};
  }
}

String iwDescription() {
  if (iwStage == 1) return iwResult;
  switch (iwType[iwCell]) {
  case R_GAMBLE: return "三顆骰子，11 以上為大。猜中拿走桌上的飾品。";
  case R_DRINK: return "撐過三杯就送你飾品；中途收手每杯換 $15。\n越喝越容易醉倒。已喝 " + iwCups + " 杯。";
  case R_FIGHT: return "裡世界的髒東西抱著一件飾品不放。";
  case R_CHECK: return "一扇卡死的門。2 顆骰子 + " + passiveValue("LUCK") + " 要達到 8。\n失敗會損失 12 HP。";
  case R_CHEST: return "一個沒上鎖的置物櫃。";
  case R_ALTAR: return "祭壇低語：用體力交換寶物。";
  case R_MARKET: return "蒙面同學攤開了一塊布。";
  case R_RIDDLE: return RIDDLES[iwRiddle][0];
  case R_SPRING: return "一台飲水機，水居然是乾淨的。";
  case R_MIRROR: return "鏡子裡的你沒有跟著你動。\n（強敵。打贏可獲得它的技能）";
  case R_TRAP: return "腳下黏黏的……";
  case R_COMPASS: return "地上有個指針亂轉的羅盤。";
  default: return "空蕩蕩的房間，角落好像有零錢。";
  }
}

void iwFinish(String result) {
  iwResult = result;
  iwStage = 1;
  iwDone[iwCell] = true;
}

void iwHurt(int amount) {
  if (!godMode) playerHP = max(1, playerHP - amount);   // 事件傷害不會致死
}

void iwChoose(int k) {
  if (iwStage == 1) {
    iwCell = -1;
    playSFX(SFX_CLICK);
    return;
  }
  playSFX(SFX_CLICK);
  switch (iwType[iwCell]) {
  case R_GAMBLE:
    if (k == 2) { iwCell = -1; return; }
    if (money < 30) { playSFX(SFX_ERROR); statusLog = "回收金不足！"; return; }
    money -= 30;
    int a = (int)random(1, 7), b = (int)random(1, 7), c = (int)random(1, 7);
    boolean win = (a + b + c >= 11) == (k == 0);
    iwFinish("擲出 " + a + "、" + b + "、" + c + "。\n" + (win ? giveRelic() : "猜錯了，$30 沒了。"));
    break;
  case R_DRINK:
    if (k == 1 && iwCups == 0) { iwCell = -1; return; }   // 還沒喝就離開，房間保留
    if (k == 1) {
      money += iwCups * 15;
      iwFinish("你放下杯子，換到 $" + (iwCups * 15) + "。");
      return;
    }
    if (!godMode && playerHP <= 8) { playSFX(SFX_ERROR); statusLog = "再喝就倒了！"; return; }
    iwHurt(8);
    iwCups++;
    if (random(100) < new int[]{10, 25, 40}[iwCups - 1]) {
      int lost = min(money, 30);
      money -= lost;
      iwFinish("你醉倒了……醒來時少了 $" + lost + "。");
    } else if (iwCups >= 3) {
      iwFinish("三杯下肚面不改色！\n" + giveRelic());
    }
    break;
  case R_FIGHT:
    if (k == 1) { iwCell = -1; return; }
    startInnerFight();
    break;
  case R_CHECK:
    if (k == 2) { iwCell = -1; return; }
    int bonus = passiveValue("LUCK");
    if (k == 1) {
      if (money < 20) { playSFX(SFX_ERROR); statusLog = "回收金不足！"; return; }
      money -= 20;
      bonus += 3;
    }
    int d1 = (int)random(1, 7), d2 = (int)random(1, 7);
    String roll = d1 + " + " + d2 + " + " + bonus + " = " + (d1 + d2 + bonus) + "\n";
    if (d1 + d2 + bonus >= 8) iwFinish(roll + "判定成功！" + giveRelic());
    else { iwHurt(12); iwFinish(roll + "判定失敗，撞得很痛。HP -12"); }
    break;
  case R_CHEST:
    iwFinish(giveRelic());
    break;
  case R_ALTAR:
    if (k == 1) { iwCell = -1; return; }
    iwHurt(playerHP * 3 / 10);
    iwFinish(giveRelic());
    break;
  case R_MARKET:
    if (k == 1) { iwCell = -1; return; }
    if (money < 70) { playSFX(SFX_ERROR); statusLog = "回收金不足！"; return; }
    money -= 70;
    iwFinish(giveRelic());
    break;
  case R_RIDDLE:
    if (k == int(RIDDLES[iwRiddle][4])) iwFinish("答對了！\n" + giveRelic());
    else iwFinish("答錯了，房間把你趕了出來。");
    break;
  case R_MIRROR:
    if (k == 1) { iwCell = -1; return; }
    startMirrorFight();
    break;
  case R_SPRING:
    playerHP = min(maxHP, playerHP + maxHP * 4 / 10);
    playSFX(SFX_HEAL);
    iwFinish("HP 回復了。");
    break;
  case R_TRAP:
    iwHurt(14);
    iwFinish("踩到黏鼠板！HP -14");
    break;
  case R_COMPASS:
    iwSteps += 2;
    iwFinish("指針指向深處。本次步數 +2。");
    break;
  default:
    int coin = (int)random(10, 26);
    money += coin;
    iwFinish("撿到 $" + coin + "。");
  }
}

// ---------- 打架 ----------
void startInnerFight() {
  String[] mobs = {"油膩的衛生紙團", "發臭的菸蒂怪", "扁掉的寶特瓶", "生鏽的鋁罐"};
  innerReturnNode = currentNode;
  resetBattle();
  currentNode = new Node(0, 0, 0, "ELITE");   // 沿用小怪的招式與機制
  enemyName = "裡世界・" + mobs[(int)random(mobs.length)];
  enemyMaxHP = endlessHP(70 + currentFloor * 18);
  enemyHP = enemyMaxHP;
  innerFightActive = true;
  gameState = 1;
}

// handleBossDefeat() 呼叫
void finishInnerFight() {
  innerFightActive = false;
  currentNode = innerReturnNode;
  money += 15;
  resetBattle();
  gameState = STATE_INNER;
  iwFinish("打贏了！獲得 $15。\n" + giveRelic());
}

// ---------- 畫面 ----------
PImage iwBackdrop, iwCloud;

float[] iwCellRect(int i) {
  return new float[]{86 + (i % IW_COLS) * 152, 196 + (i / IW_COLS) * 130, 136, 114};
}

color iwRoomColor(int t) {
  int[] c = {#8D93B8, #FF6B8B, #FFB347, #FF5A4E, #B48CFF, #FFD94A, #E0507A, #5AD1C0, #6FB6FF, #6EE08A, #C8E04A, #F0F0FF, #D78CFF};
  return c[t];
}

// 背景與霧只產生一次
void buildInnerArt() {
  iwBackdrop = createImage(480, 270, RGB);
  iwBackdrop.loadPixels();
  for (int y = 0; y < 270; y++) {
    for (int x = 0; x < 480; x++) {
      float n = noise(x * 0.012, y * 0.018);
      float v = max(0, 1 - dist(x, y, 200, 150) / 330.0);
      iwBackdrop.pixels[y * 480 + x] = color(8 + n * 34 * v, 7 + v * 14, 20 + n * 70 * v + v * 14);
    }
  }
  iwBackdrop.updatePixels();
  iwCloud = createImage(128, 128, ARGB);
  iwCloud.loadPixels();
  for (int y = 0; y < 128; y++) {
    for (int x = 0; x < 128; x++) {
      float edge = max(0, 1 - dist(x, y, 64, 64) / 64.0);
      float n = noise(x * 0.05 + 40, y * 0.05 + 40);
      iwCloud.pixels[y * 128 + x] = color(120 + n * 60, 105 + n * 55, 170 + n * 70, constrain(edge * n * 330, 0, 210));
    }
  }
  iwCloud.updatePixels();
}

// 向量房間圖示，中心 (x, y)，s 為大小倍率
void drawRoomIcon(int t, float x, float y, float s, color c) {
  pushMatrix();
  pushStyle();
  translate(x, y);
  scale(s);
  rectMode(CENTER);
  strokeWeight(4);
  stroke(c);
  noFill();
  switch (t) {
  case R_GAMBLE:   // 骰子
    rotate(-0.2);
    rect(0, 0, 40, 40, 9);
    fill(c);
    noStroke();
    for (int i = -1; i <= 1; i++) ellipse(i * 10, i * 10, 7, 7);
    break;
  case R_DRINK:    // 杯子
    quad(-17, -16, 13, -16, 9, 20, -13, 20);
    arc(14, -1, 18, 20, -HALF_PI, HALF_PI);
    line(-15, -6, 11, -6);
    break;
  case R_FIGHT:    // 交叉的劍
    line(-19, -19, 17, 17);
    line(19, -19, -17, 17);
    line(5, 19, 19, 5);
    line(-5, 19, -19, 5);
    break;
  case R_CHECK:    // 門
    rect(0, 0, 30, 44, 4);
    ellipse(7, 2, 5, 5);
    break;
  case R_CHEST:    // 寶箱
    rect(0, 7, 46, 26, 4);
    arc(0, -6, 46, 30, PI, TWO_PI);
    rect(0, 3, 10, 12);
    break;
  case R_ALTAR:    // 火焰
    bezier(0, -24, 24, -2, 22, 22, 0, 22);
    bezier(0, -24, -24, -2, -22, 22, 0, 22);
    ellipse(0, 11, 10, 16);
    break;
  case R_MARKET:   // 錢袋
    ellipse(0, 7, 38, 32);
    line(-9, -18, -5, -9);
    line(9, -18, 5, -9);
    line(-9, -18, 9, -18);
    ellipse(0, 7, 9, 9);
    break;
  case R_RIDDLE:   // 眼睛
    bezier(-25, 0, -10, -22, 10, -22, 25, 0);
    bezier(-25, 0, -10, 22, 10, 22, 25, 0);
    ellipse(0, 0, 13, 13);
    break;
  case R_SPRING:   // 水滴
    bezier(0, -24, 8, -8, 18, 0, 17, 9);
    bezier(0, -24, -8, -8, -18, 0, -17, 9);
    arc(0, 9, 34, 28, 0, PI);
    break;
  case R_TRAP:     // 警告
    triangle(0, -22, 24, 19, -24, 19);
    line(0, -7, 0, 5);
    point(0, 12);
    break;
  case R_COMPASS:  // 羅盤
    ellipse(0, 0, 46, 46);
    fill(c);
    noStroke();
    quad(0, -18, 6, 0, 0, 18, -6, 0);
    break;
  case R_MIRROR:   // 裂開的鏡子
    ellipse(0, 0, 34, 48);
    line(-6, -22, 4, -5);
    line(4, -5, -7, 6);
    line(-7, 6, 2, 22);
    break;
  default:         // 空房
    fill(c);
    noStroke();
    quad(0, -12, 4, 0, 0, 12, -4, 0);
    quad(-12, 0, 0, -4, 12, 0, 0, 4);
  }
  popStyle();
  popMatrix();
}

void drawInnerWorld() {
  if (iwBackdrop == null) buildInnerArt();
  pushStyle();
  imageMode(CORNER);
  image(iwBackdrop, 0, 80, GAME_W, GAME_H - 80);

  noStroke();
  for (int i = 0; i < 70; i++) {   // 星塵
    float x = (i * 577) % 1470;
    float y = 90 + ((i * 331) % 970 - frameCount * (0.1 + i % 4 * 0.06) % 970 + 970) % 970;
    fill(210, 190, 255, 70 + sin(frameCount * 0.05 + i) * 60);
    ellipse(x, y, 2 + i % 3, 2 + i % 3);
  }

  // 已走過格子之間的光路
  for (int i = 0; i < iwType.length; i++) {
    if (!iwVisited[i]) continue;
    float[] r = iwCellRect(i);
    float cx = r[0] + r[2] / 2, cy = r[1] + r[3] / 2;
    stroke(185, 140, 255, 130);
    strokeWeight(10);
    if (i % IW_COLS < IW_COLS - 1 && iwVisited[i + 1]) line(cx, cy, cx + 152, cy);
    if (i / IW_COLS < IW_ROWS - 1 && iwVisited[i + IW_COLS]) line(cx, cy, cx, cy + 130);
  }

  for (int i = 0; i < iwType.length; i++) {
    float[] r = iwCellRect(i);
    float cx = r[0] + r[2] / 2, cy = r[1] + r[3] / 2;
    if (!iwRevealAll && !iwVisited[i] && !iwNextToVisited(i)) continue;   // 霧另外畫
    boolean canGo = (!iwVisited[i] && iwSteps > 0 && iwNextToVisited(i)) || (iwRevealAll && i == iwMirrorCell() && !iwDone[i]);
    boolean open = canGo || (iwVisited[i] && !iwDone[i]);
    boolean hover = open && iwCell < 0 && !relicBagOpen && overBtn(r[0], r[1], r[2], r[3]);
    color c = iwRoomColor(iwType[i]);
    float lift = hover ? 8 : 0;

    noStroke();
    fill(0, 110);
    rect(r[0] + 4, r[1] + 10, r[2], r[3], 22);
    if (open) {
      float pulse = hover ? 90 : 35 + sin(frameCount * 0.07 + i) * 25;
      fill(red(c), green(c), blue(c), pulse);
      rect(r[0] - 6, r[1] - 6 - lift, r[2] + 12, r[3] + 12, 28);
    }
    fill(iwVisited[i] ? color(52, 40, 86) : color(24, 18, 44));
    stroke(red(c), green(c), blue(c), iwDone[i] ? 60 : open ? 255 : 110);
    strokeWeight(hover ? 4 : 2.5);
    rect(r[0], r[1] - lift, r[2], r[3], 22);
    color tint = iwDone[i] ? color(120, 112, 150) : c;
    drawRoomIcon(iwType[i], cx, cy - 14 - lift, 1.05, tint);
    fill(iwDone[i] ? color(140, 132, 170) : color(240, 236, 255));
    textAlign(CENTER, CENTER);
    textSize(19);
    text(ROOM_NAMES[iwType[i]], cx, cy + 34 - lift);
  }

  // 迷霧：柔邊雲團互相重疊、緩慢飄動
  imageMode(CENTER);
  for (int i = 0; i < iwType.length; i++) {
    if (iwRevealAll || iwVisited[i] || iwNextToVisited(i)) continue;
    float[] r = iwCellRect(i);
    float dx = sin(frameCount * 0.012 + i * 1.7) * 14, dy = cos(frameCount * 0.009 + i * 2.3) * 9;
    pushMatrix();
    translate(r[0] + 68 + dx, r[1] + 57 + dy);
    rotate(i * 2.39996);   // 每格轉不同角度、大小，避免排成整齊花紋
    image(iwCloud, 0, 0, 225 + (i * 37) % 70, 180 + (i * 53) % 60);
    image(iwCloud, 35, 25, 175, 150);
    popMatrix();
  }

  // （已移除霧中兩點紅眼）

  // 玩家所在位置：最近一次開啟的格子
  float[] pr = iwCellRect(iwLast);
  float bob = sin(frameCount * 0.08) * 5;
  noStroke();
  fill(255, 225, 130);
  triangle(pr[0] + pr[2] / 2 - 13, pr[1] - 14 + bob, pr[0] + pr[2] / 2 + 13, pr[1] - 14 + bob, pr[0] + pr[2] / 2, pr[1] + 8 + bob);

  drawInnerSidebar();
  if (iwCell >= 0) drawRoomCard();
  popStyle();
}

void drawInnerSidebar() {
  fill(16, 12, 32, 225);
  stroke(140, 100, 210);
  strokeWeight(2);
  rect(1490, 110, 390, 860, 24);
  textAlign(CENTER, CENTER);
  fill(215, 180, 255);
  textSize(58);
  text("裡 世 界", 1685, 175);
  stroke(140, 100, 210, 120);
  line(1530, 225, 1840, 225);

  fill(230, 222, 255);
  textSize(24);
  text("剩餘步數 " + iwSteps, 1685, 262);
  int total = max(iwSteps, IW_STEPS + passiveValue("STEP"));
  for (int k = 0; k < total; k++) {
    float x = 1685 + (k - (total - 1) / 2.0) * min(44, 330.0 / total);
    pushMatrix();
    translate(x, 310);
    rotate(QUARTER_PI);
    rectMode(CENTER);
    stroke(255, 215, 110);
    strokeWeight(2.5);
    fill(k < iwSteps ? color(255, 215, 110) : color(40, 32, 60));
    rect(0, 0, 21, 21, 3);
    popMatrix();
  }

  rectMode(CORNER);
  fill(230, 222, 255);
  textSize(22);
  text("飾品 " + relicCount() + " / " + RELICS.length, 1685, 375);
  int shown = 0;
  for (int i = RELICS.length - 1; i >= 0 && shown < 12; i--) {
    if (relicOwned[i]) {
      drawRelicIcon(i, 1525 + (shown % 4) * 82, 405 + (shown / 4) * 82, 70);
      shown++;
    }
  }
  if (shown == 0) {
    fill(130, 120, 165);
    textSize(20);
    text("還什麼都沒撿到", 1685, 470);
  }
  drawUTButton("飾品背包", 1540, 680, 290, 66, color(255, 200, 90));
  drawUTButton("返回表世界", 1540, 770, 290, 66, color(170, 150, 220));
  fill(160, 150, 195);
  textSize(19);
  text(iwSteps > 0 ? "點發光的格子前進\n走過的格子不耗步數" : "步數用完了\n下一層再來", 1685, 905);
}

void drawRoomCard() {
  int t = iwType[iwCell];
  color c = iwRoomColor(t);
  noStroke();
  fill(5, 3, 14, 200);
  rect(0, 80, GAME_W, GAME_H - 80);
  fill(22, 16, 42);
  stroke(c);
  strokeWeight(3);
  rect(460, 260, 1000, 560, 30);
  fill(red(c), green(c), blue(c), 40);
  ellipse(960, 260, 170, 170);
  fill(22, 16, 42);
  ellipse(960, 260, 138, 138);
  drawRoomIcon(t, 960, 260, 1.8, c);
  textAlign(CENTER, CENTER);
  fill(c);
  textSize(42);
  text(ROOM_NAMES[t], 960, 385);
  fill(240, 236, 255);
  textSize(27);
  text(iwDescription(), 520, 430, 880, 150);
  if (iwStage == 1 && iwNewRelic >= 0) drawRelicIcon(iwNewRelic, 905, 582, 110);
  String[] opts = iwOptions();
  for (int k = 0; k < opts.length; k++) {
    float[] r = iwOptionRect(k, opts.length);
    drawUTButton(opts[k], r[0], r[1], r[2], r[3], c);
  }
}

float[] iwOptionRect(int k, int n) {
  return new float[]{960 - (n * 300 - 20) / 2.0 + k * 300, 710, 280, 72};
}

int relicCount() {
  int n = 0;
  for (boolean o : relicOwned) if (o) n++;
  return n;
}

void drawRelicBag() {
  if (!relicBagOpen) return;
  pushStyle();
  noStroke();
  fill(0, 200);
  rect(0, 80, GAME_W, GAME_H - 80);
  fill(14, 12, 20);
  stroke(255, 200, 90);
  strokeWeight(4);
  rect(360, 140, 1200, 840, 12);
  fill(255, 220, 130);
  textAlign(LEFT, CENTER);
  textSize(32);
  text("飾品背包 " + relicCount() + " / " + RELICS.length, 410, 190);
  drawUTButton("關閉", 1350, 165, 170, 56, color(160));
  int hover = -1;
  for (int i = 0; i < RELICS.length; i++) {
    float x = 420 + (i % 6) * 185, y = 250 + (i / 6) * 115;
    if (relicOwned[i]) {
      drawRelicIcon(i, x, y, 100);
      if (overBtn(x, y, 100, 100)) hover = i;
    } else {
      noFill();
      stroke(80);
      rect(x, y, 100, 100, 8);
      fill(90);
      textAlign(CENTER, CENTER);
      textSize(36);
      text("?", x + 50, y + 48);
    }
  }
  fill(240);
  textAlign(CENTER, CENTER);
  textSize(26);
  text(hover < 0 ? "滑鼠移到飾品上查看效果"
    : RELICS[hover][0] + "｜" + RELICS[hover][4] + "\n「" + RELICS[hover][5] + "」", 960, 900);
  popStyle();
}

void handleInnerWorldMousePressed() {
  if (mouseButton != LEFT) return;
  if (iwCell >= 0) {
    String[] opts = iwOptions();
    for (int k = 0; k < opts.length; k++) {
      float[] r = iwOptionRect(k, opts.length);
      if (overBtn(r[0], r[1], r[2], r[3])) { iwChoose(k); return; }
    }
    return;
  }
  if (overBtn(1540, 680, 290, 66)) { relicBagOpen = true; playSFX(SFX_CLICK); return; }
  if (overBtn(1540, 770, 290, 66)) { gameState = 0; playSFX(SFX_CLICK); return; }
  for (int i = 0; i < iwType.length; i++) {
    float[] r = iwCellRect(i);
    if (!overBtn(r[0], r[1], r[2], r[3])) continue;
    boolean fresh = !iwVisited[i] && iwSteps > 0 && iwNextToVisited(i);
    if (fresh) { iwSteps--; iwVisited[i] = true; }
    if (iwRevealAll && i == iwMirrorCell()) iwVisited[i] = true;   // QQmouse 直接挑戰
    if (fresh || (iwVisited[i] && !iwDone[i])) {
      iwCell = i;
      iwLast = i;
      iwStage = 0;
      iwCups = 0;
      iwNewRelic = -1;
      iwRiddle = (int)random(RIDDLES.length);
      playSFX(SFX_CLICK);
    }
    return;
  }
}

// ---------- 左下角飾品按鈕（技能商店旁邊） ----------
void drawRelicButton() {
  if (!canOpenBackpack()) return;
  pushStyle();
  fill(overBtn(90, GAME_H - 78, 64, 64) ? color(70, 58, 40) : color(30, 33, 42));
  stroke(255, 200, 90);
  strokeWeight(2.5);
  rect(90, GAME_H - 78, 64, 64, 12);
  fill(255);
  textAlign(CENTER, CENTER);
  textSize(22);
  text("飾品", 122, GAME_H - 48);
  popStyle();
}

boolean handleRelicMousePressed() {
  if (!canOpenBackpack()) relicBagOpen = false;
  if (relicBagOpen) {
    if (overBtn(1350, 165, 170, 56) || overBtn(90, GAME_H - 78, 64, 64)) {
      relicBagOpen = false;
      playSFX(SFX_CLICK);
    }
    return true;
  }
  if (mouseButton == LEFT && canOpenBackpack() && !skillShopOpen && !backpackOpen && !worldMapOpen
    && !audioSettingsOpen && overBtn(90, GAME_H - 78, 64, 64)) {
    relicBagOpen = true;
    playSFX(SFX_CLICK);
    return true;
  }
  return false;
}
