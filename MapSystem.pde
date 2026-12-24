// ============================================
// MapSystem.pde - 邊獄巴士鏡像迷宮風格：1080p 加長型橫向可滾動地圖
// 支援：第 0 層教學單路線（START -> BATTLE）、滑鼠左鍵拖曳、滾輪捲動、鏡頭跟隨、右鍵畫線標註（記憶體優化版）
// ============================================

float mapScrollX = 0;         // 目前地圖橫向捲動偏移量（負值代表地圖往左移）
float targetMapScrollX = 0;   // 鏡頭平滑跟隨的目標位置
float maxMapScrollX = 0;      // 地圖最右端可捲動上限

boolean isDraggingMap = false;
float dragStartMouseX = 0;
float dragStartScrollX = 0;
float dragTotalDist = 0;

// 地圖右鍵標註畫筆（優化版：FloatList + 視野裁切 + 數量與點數上限，隨地圖捲動並於換層時清除）
final int MAX_MAP_STROKES = 40;        // 最多保留 40 筆，超過自動刪除最舊的
final int MAX_POINTS_PER_STROKE = 250; // 單筆最多 250 個點
final float STROKE_MIN_DIST = 12.0;    // 採樣間距（原本 4 -> 12，大幅減少點數）

class MapStroke {
  FloatList xs = new FloatList();
  FloatList ys = new FloatList();
  float minX = Float.MAX_VALUE;
  float maxX = -Float.MAX_VALUE;

  void addPoint(float x, float y) {
    xs.append(x);
    ys.append(y);
    if (x < minX) minX = x;
    if (x > maxX) maxX = x;
  }

  int size() {
    return xs.size();
  }
}

ArrayList<MapStroke> mapAnnotations = new ArrayList<MapStroke>();
MapStroke currentAnnotation = null;
boolean isDrawingAnnotation = false;

void clearMapAnnotations() {
  mapAnnotations.clear();
  currentAnnotation = null;
  isDrawingAnnotation = false;
}

void generateFloorMap(int floor) {
  nodes.clear();
  clearMapAnnotations(); // 每到新的一層自動刷掉舊標註

  float startX = 220;
  float colSpacing = 245; // 1080p 欄間距
  float centerY = 550;    // 1080p 垂直置中（扣除頂部 80px 狀態列）

  // ============================================
  // 特例：第 0 層（教學層）只有「起點 ---> 普通戰鬥」
  // ============================================
  if (floor == 0) {
    Node startNode = new Node(0, 620, centerY, "START");
    Node battleNode = new Node(1, 1120, centerY, "BATTLE");
    startNode.next.add(battleNode);

    nodes.add(startNode);
    nodes.add(battleNode);

    maxMapScrollX = 0;
    currentNode = startNode;
    currentNode.visited = true;
    mapScrollX = 0;
    targetMapScrollX = 0;
    return;
  }

  // ============================================
  // 正式樓層（第 1 ~ 5 層）：拉長探索區 + STORY -> SHOP -> BOSS
  // ============================================
  int exploreCols = randInt(5, 6);
  int colIndex = 0;
  int nodeId = 0;

  // 1. 第 0 欄：START
  ArrayList<Node> prevCol = new ArrayList<Node>();
  Node startNode = new Node(nodeId++, startX + colIndex * colSpacing, centerY, "START");
  prevCol.add(startNode);
  nodes.add(startNode);
  colIndex++;

  // 2. 探索區：奇數欄 2~3 個節點（分岔）、偶數欄 1~2 個節點（匯聚或平行）
  ArrayList<Node> exploreNodes = new ArrayList<Node>();
  for (int e = 1; e <= exploreCols; e++) {
    ArrayList<Node> currCol = new ArrayList<Node>();
    int nodeCount = (e % 2 == 1) ? randInt(2, 3) : randInt(1, 2);
    float x = startX + colIndex * colSpacing;

    float[] ys;
    if (nodeCount == 1) {
      ys = new float[]{centerY};
    } else if (nodeCount == 2) {
      ys = new float[]{370, 730};
    } else {
      ys = new float[]{290, 550, 810};
    }

    for (int i = 0; i < nodeCount; i++) {
      String type = rollWeightedExploreType();
      Node n = new Node(nodeId++, x, ys[i], type);
      currCol.add(n);
      nodes.add(n);
      exploreNodes.add(n);
    }

    connectColumnsClean(prevCol, currCol);

    prevCol = currCol;
    colIndex++;
  }

  // 機會格至少 1 個、不設上限但不會全場都是 EVENT；菁英格至少 1 個
  balanceExploreNodes(exploreNodes, 1, 1);

  // 3. 最後 3 欄：STORY -> SHOP -> BOSS 嚴格等距排列
  Node storyNode = new Node(nodeId++, startX + colIndex * colSpacing, centerY, "STORY");
  nodes.add(storyNode);
  for (Node n : prevCol) {
    n.next.add(storyNode);
  }
  colIndex++;

  Node shopNode = new Node(nodeId++, startX + colIndex * colSpacing, centerY, "SHOP");
  nodes.add(shopNode);
  storyNode.next.add(shopNode);
  colIndex++;

  Node bossNode = new Node(nodeId++, startX + colIndex * colSpacing, centerY, "BOSS");
  nodes.add(bossNode);
  shopNode.next.add(bossNode);

  // 計算地圖總寬度與最大可捲動範圍
  float totalMapWidth = bossNode.x + 260;
  maxMapScrollX = max(100, totalMapWidth - GAME_W);

  currentNode = startNode;
  currentNode.visited = true;

  // 重置鏡頭到起點
  mapScrollX = 0;
  targetMapScrollX = 0;
}

// 權重抽樣：普通戰鬥 48%、機會事件 38%、菁英怪 14%（EVENT 略低於 BATTLE）
String rollWeightedExploreType() {
  float r = random(100);
  if (r < 48) return "BATTLE";
  if (r < 86) return "EVENT";
  return "ELITE";
}

// 控制每層探索區的機會格（EVENT）至少 minEvents 個、菁英格（ELITE）至少 minElites 個，且不全部都是 EVENT
void balanceExploreNodes(ArrayList<Node> candidates, int minEvents, int minElites) {
  if (candidates == null || candidates.isEmpty()) return;

  ArrayList<Node> eventList = new ArrayList<Node>();
  ArrayList<Node> eliteList = new ArrayList<Node>();
  ArrayList<Node> battleList = new ArrayList<Node>();

  for (Node n : candidates) {
    if ("EVENT".equals(n.type)) eventList.add(n);
    else if ("ELITE".equals(n.type)) eliteList.add(n);
    else battleList.add(n);
  }

  while (eventList.size() < minEvents && !battleList.isEmpty()) {
    Node picked = battleList.remove(int(random(battleList.size())));
    picked.type = "EVENT";
    eventList.add(picked);
  }
  while (eventList.size() < minEvents && !eliteList.isEmpty()) {
    Node picked = eliteList.remove(int(random(eliteList.size())));
    picked.type = "EVENT";
    eventList.add(picked);
  }

  while (eliteList.size() < minElites && !battleList.isEmpty()) {
    Node picked = battleList.remove(int(random(battleList.size())));
    picked.type = "ELITE";
    eliteList.add(picked);
  }
  while (eliteList.size() < minElites && eventList.size() > minEvents) {
    Node picked = eventList.remove(int(random(eventList.size())));
    picked.type = "ELITE";
    eliteList.add(picked);
  }

  int allowedEventToFlip = eventList.size() - minEvents;
  if (battleList.isEmpty() && eliteList.isEmpty() && allowedEventToFlip > 0 && !eventList.isEmpty()) {
    Node picked = eventList.remove(int(random(eventList.size())));
    picked.type = "BATTLE";
    battleList.add(picked);
  }
}

// 嚴格不交叉連線演算法（支援 1~3 節點分岔與匯聚）
void connectColumnsClean(ArrayList<Node> fromCol, ArrayList<Node> toCol) {
  int nFrom = fromCol.size();
  int nTo = toCol.size();

  if (nFrom == 1) {
    for (Node target : toCol) {
      fromCol.get(0).next.add(target);
    }
  } else if (nTo == 1) {
    for (Node src : fromCol) {
      src.next.add(toCol.get(0));
    }
  } else if (nFrom == 2 && nTo == 2) {
    fromCol.get(0).next.add(toCol.get(0));
    fromCol.get(1).next.add(toCol.get(1));
    if (random(1) < 0.35) {
      if (random(1) < 0.5) {
        fromCol.get(0).next.add(toCol.get(1));
      } else {
        fromCol.get(1).next.add(toCol.get(0));
      }
    }
  } else if (nFrom == 2 && nTo == 3) {
    fromCol.get(0).next.add(toCol.get(0));
    fromCol.get(0).next.add(toCol.get(1));
    fromCol.get(1).next.add(toCol.get(1));
    fromCol.get(1).next.add(toCol.get(2));
  } else if (nFrom == 3 && nTo == 2) {
    fromCol.get(0).next.add(toCol.get(0));
    fromCol.get(1).next.add(toCol.get(0));
    fromCol.get(1).next.add(toCol.get(1));
    fromCol.get(2).next.add(toCol.get(1));
  } else {
    for (int i = 0; i < min(nFrom, nTo); i++) {
      fromCol.get(i).next.add(toCol.get(i));
    }
  }
}

int randInt(int min, int max) {
  return (int) random(min, max + 1);
}

// 讓鏡頭平滑聚焦到指定節點（置於畫面左側約 420px 處，方便看前方路線）
void focusCameraOnNode(Node n) {
  if (n == null || maxMapScrollX <= 0) return;
  targetMapScrollX = -constrain(n.x - 420, 0, maxMapScrollX);
}

void drawMap() {
  if (!nodes.isEmpty() && currentFloor > 0) {
    Node lastNode = nodes.get(nodes.size() - 1);
    maxMapScrollX = max(100, lastNode.x + 260 - GAME_W);
  } else {
    maxMapScrollX = 0;
  }

  // 非拖曳狀態下，平滑追蹤目標鏡頭位置
  if (!isDraggingMap) {
    mapScrollX = lerp(mapScrollX, targetMapScrollX, 0.14);
  }

  // 地圖背景：固定在畫面上，不隨地圖左右捲動（缺圖時為原本的淺灰白底）
  drawSceneBackground(getMapBackground(), color(245, 245, 248), BG_DIM_MAP);   // 依樓層所在地區換圖（見 AssetManager 的 FLOOR_BG_FILES）

  pushMatrix();
  translate(mapScrollX, 0);

  // 0. 最底層：右鍵路線標註（柔和螢光綠，不刺眼）
  drawMapAnnotations();

  // 1. 畫連線
  for (Node n : nodes) {
    for (Node target : n.next) {
      if (!isMapSpanVisible(n.x, target.x)) continue; // 整條連線都在畫面外就不畫
      if (n == currentNode) {
        stroke(255, 140, 0);
        strokeWeight(5);
      } else {
        stroke(180);
        strokeWeight(3);
      }
      drawArrow(n.x, n.y, target.x, target.y, 48);
    }
  }

  // 2. 再畫節點與圖示
  for (Node n : nodes) {
    if (!isMapSpanVisible(n.x, n.x)) continue; // 畫面外的節點不畫
    boolean canMove = currentNode.next.contains(n);
    n.display(n == currentNode, canMove);
  }

  // 3. 繪製玩家位置標記
  if (currentNode != null) {
    drawPlayerMarker(currentNode.x, currentNode.y - 16);
  }

  popMatrix();

  // 4. 繪製底部進度捲軸條與操作提示（固定在螢幕下方，不隨地圖移動）
  drawMapScrollbar();
}

void drawMapAnnotations() {
  if (mapAnnotations.isEmpty()) return;
  pushStyle();
  noFill();
  stroke(75, 195, 115, 210); // 柔和螢光綠（不刺眼）
  strokeWeight(6);
  strokeCap(ROUND);
  strokeJoin(ROUND);

  for (MapStroke s : mapAnnotations) {
    int n = s.size();
    if (n == 0) continue;
    // 關鍵優化：整條筆劃都在畫面外就跳過不畫
    if (!isMapSpanVisible(s.minX, s.maxX)) continue;

    if (n == 1) {
      point(s.xs.get(0), s.ys.get(0));
    } else {
      beginShape();
      for (int i = 0; i < n; i++) {
        vertex(s.xs.get(i), s.ys.get(i));
      }
      endShape();
    }
  }
  popStyle();
}

void drawMapScrollbar() {
  if (maxMapScrollX <= 0) return;

  float barW = 540;
  float barH = 12;
  float barX = GAME_W / 2 - barW / 2;
  float barY = GAME_H - 32;

  // 捲軸底槽
  noStroke();
  fill(210, 214, 222);
  rect(barX, barY, barW, barH, 6);

  // 捲軸滑塊
  float progress = constrain(-mapScrollX / maxMapScrollX, 0, 1);
  float thumbW = max(70, barW * (GAME_W / (GAME_W + maxMapScrollX)));
  float thumbX = barX + progress * (barW - thumbW);

  fill(110, 120, 138);
  rect(thumbX, barY, thumbW, barH, 6);

  // 操作提示文字：淺色字加深色陰影，在亮或暗的背景上都看得清楚
  String mapHint = "← 左鍵拖曳或滾輪捲動地圖 ｜ 右鍵自由畫線標註 →";
  textAlign(CENTER, BOTTOM);
  textSize(18);
  fill(0, 170);
  text(mapHint, GAME_W / 2 + 2, barY - 6);
  fill(245);
  text(mapHint, GAME_W / 2, barY - 8);
}

// 地圖上 x1~x2 這段（地圖座標）在捲動後是否有任何部分出現在畫面上（左右各留 150px 緩衝）
boolean isMapSpanVisible(float x1, float x2) {
  float left = min(x1, x2) + mapScrollX;
  float right = max(x1, x2) + mapScrollX;
  return right > -150 && left < GAME_W + 150;
}

void drawArrow(float x1, float y1, float x2, float y2, float offset) {
  float angle = atan2(y2 - y1, x2 - x1);
  float startX = x1 + cos(angle) * offset;
  float startY = y1 + sin(angle) * offset;
  float endX = x2 - cos(angle) * offset;
  float endY = y2 - sin(angle) * offset;

  line(startX, startY, endX, endY);
  pushMatrix();
  translate(endX, endY);
  rotate(angle);
  line(0, 0, -14, -7);
  line(0, 0, -14, 7);
  popMatrix();
}

void enterNode(Node n) {
  currentNode = n;
  n.visited = true;
  focusCameraOnNode(n);

  // 每前進一個新節點，自然回復 15 點能量
  int stepRecover = 0;
  playerEnergy = min(maxEnergy, playerEnergy + stepRecover);

  if (n.type.equals("BATTLE")) {
    gameState = 1;
    String[] mobs = {"油膩的衛生紙團", "發臭的菸蒂怪", "扁掉的寶特瓶", "生鏽的鋁罐"};
    enemyName = mobs[int(random(mobs.length))];
    enemyMaxHP = (currentFloor == 0) ? 76 : (36 + (currentFloor - 1) * 8);
    enemyHP = enemyMaxHP;
    currentEventTitle = (currentFloor == 0) ? "CH0 教學戰鬥：熱身清理！" : "遭遇普通小怪！";
    currentEventDesc = "角落竄出了一隻「" + enemyName + "」！";
  } else if (n.type.equals("ELITE")) {
    gameState = 1;
    enemyName = "【精英】隨手亂丟垃圾的人";
    enemyMaxHP = 78 + (currentFloor - 1) * 14;
    enemyHP = enemyMaxHP;
    currentEventTitle = "警告：精英敵人出現！";
    currentEventDesc = "「反正等一下阿姨會收啦」——他邊說邊把飲料杯丟在地上。";
  } else if (n.type.equals("BOSS")) {
    gameState = 1;
    enemyName = getBossNameForFloor(currentFloor);
    enemyMaxHP = getBossHP(currentFloor);
    enemyHP = enemyMaxHP;
    currentEventTitle = "樓層守關 Boss 出現！";
    currentEventDesc = "第 " + currentFloor + " 層守關者：「" + enemyName + "」擋住了去路！";
  } else if (n.type.equals("EVENT")) {
    gameState = 2;
    eventResultShown = false;
    currentEventResultText = "";
    JSONObject evt = getRandomEvent();
    if (evt != null) {
      currentEventTitle = evt.getString("title");
      currentEventDesc = evt.getString("description");
      currentEventChoices = evt.getJSONArray("choices");
    } else {
      currentEventTitle = "普通房：意外發現";
      currentEventDesc = "文本組尚未填寫此事件內容。";
      currentEventChoices = null;
    }
  } else if (n.type.equals("STORY")) {
    JSONObject story = getMainStory("story_" + currentFloor);
    startVisualNovel(story, false);
    // 劇情節點作為關前大補給：永久提升最大 HP +25，並回滿 HP 與能量
    int previousHP = playerHP;
    maxHP += 25;
    playerHP = maxHP;
    playHealSFX(previousHP);
    playerEnergy = maxEnergy;
  } else if (n.type.equals("SHOP")) {
    gameState = 3;
    currentEventTitle = "福利社阿姨的秘密攤位";
    currentEventDesc = "「同學，要不要買點清潔用品再進去？」";
    initShop();
  }
}

String getBossNameForFloor(int floor) {
  String[] names = {
    "堆積如山的回收箱",
    "發霉的浴室排水孔",
    "遺忘的冷氣濾網",
    "堆滿便當盒的書桌",
    "【最終 BOSS】傳說中的宿舍神人"
  };
  return names[floor - 1];
}

int getBossHP(int floor) {
  return 95 + floor * 28;
}

int getBossATK(int floor) {
  return 12 + floor * 4;
}

// 地圖滑鼠按下：左鍵拖曳地圖、右鍵開始標註畫線
void handleMapMousePressed() {
  if (mouseButton == RIGHT) {
    if (vMouseY < 80) return; // 避開頂部狀態列
    isDrawingAnnotation = true;
    currentAnnotation = new MapStroke();
    currentAnnotation.addPoint(vMouseX - mapScrollX, vMouseY);
    mapAnnotations.add(currentAnnotation);

    // 超過上限時移除最舊的一筆，防止記憶體無限成長
    if (mapAnnotations.size() > MAX_MAP_STROKES) {
      mapAnnotations.remove(0);
    }
    return;
  }

  if (mouseButton == LEFT) {
    isDraggingMap = true;
    dragStartMouseX = vMouseX;
    dragStartScrollX = mapScrollX;
    dragTotalDist = 0;
  }
}

// 地圖滑鼠拖曳：左鍵捲動鏡頭、右鍵延伸畫線
void handleMapMouseDragged() {
  if (isDrawingAnnotation && mouseButton == RIGHT && currentAnnotation != null) {
    if (currentAnnotation.size() >= MAX_POINTS_PER_STROKE) return;
    float wx = vMouseX - mapScrollX;
    float wy = constrain(vMouseY, 85, GAME_H - 10);
    int lastIdx = currentAnnotation.size() - 1;
    float lx = currentAnnotation.xs.get(lastIdx);
    float ly = currentAnnotation.ys.get(lastIdx);
    if (dist(wx, wy, lx, ly) >= STROKE_MIN_DIST) {
      currentAnnotation.addPoint(wx, wy);
    }
    return;
  }

  if (!isDraggingMap) return;
  float dx = vMouseX - dragStartMouseX;
  dragTotalDist = abs(dx);
  mapScrollX = constrain(dragStartScrollX + dx, -maxMapScrollX, 0);
  targetMapScrollX = mapScrollX;
}

// 地圖滑鼠放開：結束畫線或判定左鍵點擊節點
void handleMapMouseReleased() {
  if (isDrawingAnnotation && mouseButton == RIGHT) {
    isDrawingAnnotation = false;
    currentAnnotation = null;
    return;
  }

  if (!isDraggingMap) return;
  isDraggingMap = false;

  if (dragTotalDist < 10) {
    float worldMouseX = vMouseX - mapScrollX;
    for (Node target : currentNode.next) {
      if (dist(worldMouseX, vMouseY, target.x, target.y) < 48) {
        playSFX(SFX_CLICK);
        enterNode(target);
        break;
      }
    }
  }
}

// 滑鼠滾輪橫向捲動地圖
void handleMapMouseWheel(float count) {
  if (backpackOpen || maxMapScrollX <= 0) return;
  targetMapScrollX = constrain(targetMapScrollX - count * 90, -maxMapScrollX, 0);
}

// 節點類別
// 地圖圖示的白色外框：每張圖示只在第一次用到時做一次「加好外框的圖」並存起來
// （外框的做法和戰鬥立繪相同，見 AssetManager 的 makeOutlinedImage；粗細是 OUTLINE_PX）
final boolean MAP_ICON_OUTLINE = true;        // false = 圖示不加外框
final color MAP_ICON_OUTLINE_COLOR = #FFFFFF;
HashMap<PImage, PImage> mapIconOutlineCache = new HashMap<PImage, PImage>();

// 以目前座標原點為中心畫一個 size×size 的圖示（外框畫在外圍，圖示本身大小不變）
void drawMapIconOutlined(PImage icon, float size) {
  if (!MAP_ICON_OUTLINE) { drawImageCachedCenter(icon, 0, 0, size, size); return; }
  PImage outlined = mapIconOutlineCache.get(icon);
  if (outlined == null) {
    outlined = makeOutlinedImage(icon, MAP_ICON_OUTLINE_COLOR);
    mapIconOutlineCache.put(icon, outlined);
  }
  float w = size * outlined.width / icon.width;
  float h = size * outlined.height / icon.height;
  drawImageCachedCenter(outlined, 0, 0, w, h);
}

// 地圖節點的圓形底色（下一步可以走的節點和目前所在的節點不套用，維持原本的橘色、綠色）
final int MAP_NODE_BACK_GRAY = 0;              // 0 = 黑色，255 = 白色；圖示本身偏暗時可以改成 255 變成淡白色底
final int MAP_NODE_BACK_ALPHA = 135;           // 還沒走過的節點：底色濃度，0 = 透明，255 = 不透明
final int MAP_NODE_BACK_ALPHA_VISITED = 175;   // 已經走過的節點

class Node {
  int id;
  float x, y;
  String type;
  boolean visited = false;
  ArrayList<Node> next = new ArrayList<Node>();

  Node(int id, float x, float y, String type) {
    this.id = id;
    this.x = x;
    this.y = y;
    this.type = type;
  }

  void display(boolean isCurrent, boolean canMove) {
    pushMatrix();
    translate(x, y);

    if (isCurrent) {
      stroke(50, 180, 100);
      strokeWeight(5);
      fill(230, 255, 240);
      ellipse(0, 0, 92, 92);
    } else if (canMove) {
      stroke(255, 140, 0);
      strokeWeight(4);
      fill(255, 250, 230);
      ellipse(0, 0, 88 + sin(frameCount * 0.1) * 5, 88 + sin(frameCount * 0.1) * 5);
    } else {
      // 其他節點（還不能走到的、已經走過的）：淡黑色圓形打底，讓圖示在風景背景上看得清楚
      // 走過的節點更暗一點並加灰白色外圈，方便分辨
      stroke(255, visited ? 200 : 90);
      strokeWeight(visited ? 3 : 2);
      fill(MAP_NODE_BACK_GRAY, visited ? MAP_NODE_BACK_ALPHA_VISITED : MAP_NODE_BACK_ALPHA);
      ellipse(0, 0, 86, 86);
    }

    PImage iconImg = getIconByType(type);
    if (iconImg != null) {
      drawMapIconOutlined(iconImg, 72);   // 圖示加白色外框，深色的圖示在黑底上也看得清楚
    } else {
      textAlign(CENTER, CENTER);
      if (type.equals("START")) {
        fill(80);
        textSize(20);
        text("起點", 0, 0);
      } else if (type.equals("EVENT")) {
        fill(30);
        textSize(44);
        text("?", 0, -2);
      } else if (type.equals("BATTLE")) {
        drawDevilIcon(color(40), false);
      } else if (type.equals("ELITE")) {
        drawDevilIcon(color(220, 60, 40), false);
      } else if (type.equals("BOSS")) {
        drawDevilIcon(color(220, 40, 30), true);
      } else if (type.equals("STORY")) {
        drawOpenBookIcon();
      } else if (type.equals("SHOP")) {
        drawShoppingCartIcon();
      }
    }
    popMatrix();
  }

  void drawDevilIcon(color c, boolean hasCrown) {
    pushMatrix();
    scale(1.35);
    fill(c);
    noStroke();
    ellipse(0, 4, 36, 28);
    triangle(-16, -2, -14, -18, -4, -8);
    triangle(16, -2, 14, -18, 4, -8);
    fill(255);
    triangle(-10, 2, -3, 5, -8, 8);
    triangle(10, 2, 3, 5, 8, 8);
    if (hasCrown) {
      stroke(c);
      strokeWeight(2);
      noFill();
      beginShape();
      vertex(-7, -12); vertex(-7, -22); vertex(0, -16); vertex(7, -22); vertex(7, -12);
      endShape();
    }
    popMatrix();
  }
}

// 美術佔位符：張開來的書（主線劇情 STORY）
void drawOpenBookIcon() {
  pushMatrix();
  scale(1.15);

  fill(65, 115, 200);
  stroke(35);
  strokeWeight(2.4);
  rect(-25, -15, 50, 32, 4);

  fill(255, 253, 245);
  stroke(40);
  strokeWeight(2);
  beginShape();
  vertex(0, -12);
  bezierVertex(-8, -16, -16, -15, -22, -12);
  vertex(-22, 13);
  bezierVertex(-16, 10, -8, 10, 0, 14);
  endShape(CLOSE);

  beginShape();
  vertex(0, -12);
  bezierVertex(8, -16, 16, -15, 22, -12);
  vertex(22, 13);
  bezierVertex(16, 10, 8, 10, 0, 14);
  endShape(CLOSE);

  stroke(150);
  strokeWeight(1.6);
  line(-17, -6, -5, -5);
  line(-17, 0, -5, 1);
  line(-17, 6, -5, 7);

  line(5, -5, 17, -6);
  line(5, 1, 17, 0);
  line(5, 7, 17, 6);

  popMatrix();
}

// 美術佔位符：購物車（商店 SHOP）
void drawShoppingCartIcon() {
  pushMatrix();
  scale(1.15);

  noFill();
  stroke(40);
  strokeWeight(3);
  strokeJoin(ROUND);
  strokeCap(ROUND);
  line(-24, -14, -17, -14);
  line(-17, -14, -12, 8);
  line(-12, 8, 16, 8);

  fill(255, 200, 50);
  stroke(40);
  strokeWeight(2.4);
  quad(-15, -9, 21, -9, 16, 4, -12, 4);

  stroke(180, 125, 20);
  strokeWeight(1.6);
  line(-4, -9, -3, 4);
  line(8, -9, 7, 4);
  line(-14, -2.5, 19, -2.5);

  fill(40);
  noStroke();
  ellipse(-9, 14, 7.5, 7.5);
  ellipse(12, 14, 7.5, 7.5);

  popMatrix();
}
