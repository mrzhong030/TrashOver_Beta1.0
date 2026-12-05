// ============================================
// EventSystem.pde - 外部劇本系統（雙 TXT 純文字讀取版）
// 1. 隨機事件讀取：data/random_events.txt
// 2. 主線劇情讀取：data/main_stories.txt
// 3. 道具定義保留讀取：data/story_data.json（供戰鬥與商店共用）
// 找不到檔案時自動建立預設佔位資料，保證不報錯
// ============================================

JSONObject storyData;
ArrayList<JSONObject> randomEvents;
ArrayList<JSONObject> mainStories;
ArrayList<JSONObject> itemDefinitions;

boolean storyDataLoaded = false;

void loadStoryData() {
  randomEvents = new ArrayList<JSONObject>();
  mainStories = new ArrayList<JSONObject>();
  itemDefinitions = new ArrayList<JSONObject>();

  // 1. 讀取道具定義（維持讀取 story_data.json 中的 items）
  JSONObject data = loadJSONObject("data/story_data.json");
  if (data != null) {
    storyData = data;
    JSONArray itemArray = data.getJSONArray("items");
    if (itemArray != null) {
      for (int i = 0; i < itemArray.size(); i++) {
        itemDefinitions.add(itemArray.getJSONObject(i));
      }
    }
  }
  if (itemDefinitions.size() == 0) {
    initDefaultItems();
  }

  // 2. 解析隨機事件 TXT (data/random_events.txt)
  randomEvents = parseTxtScriptFile("data/random_events.txt", false);
  if (randomEvents.size() == 0) {
    println("EventSystem: 找不到或無有效內容 data/random_events.txt，載入預設事件");
    initDefaultRandomEvent();
  }

  // 3. 解析主線劇情 TXT (data/main_stories.txt)
  mainStories = parseTxtScriptFile("data/main_stories.txt", true);
  if (mainStories.size() == 0) {
    println("EventSystem: 找不到或無有效內容 data/main_stories.txt，載入預設主線");
    initDefaultMainStory();
  }

  storyDataLoaded = true;
  println("EventSystem: 劇本載入完成 -> 隨機事件 " + randomEvents.size() + " 筆，主線劇情 " + mainStories.size() + " 筆");
}

// 解析文本組撰寫的 TXT 劇本檔
ArrayList<JSONObject> parseTxtScriptFile(String path, boolean isMainStory) {
  ArrayList<JSONObject> list = new ArrayList<JSONObject>();
  String[] lines = loadStrings(path);
  if (lines == null) return list;

  JSONObject currObj = null;
  JSONArray currChoices = null;
  int autoIndex = 1;

  for (String rawLine : lines) {
    String line = rawLine.trim();
    // 略過空行與註解行（// 或 # 開頭）
    if (line.isEmpty() || line.startsWith("//") || line.startsWith("#")) continue;

    // 遇到分隔線，結算上一筆事件
    if (line.equals("---")) {
      if (currObj != null) {
        if (currChoices.size() == 0) {
          currChoices.append(createFallbackChoice());
        }
        currObj.setJSONArray("choices", currChoices);
        list.add(currObj);
        currObj = null;
        currChoices = null;
      }
      continue;
    }

    // 初始化新事件物件
    if (currObj == null) {
      currObj = new JSONObject();
      currChoices = new JSONArray();
      String defaultId = isMainStory ? ("story_" + autoIndex) : ("evt_" + autoIndex);
      currObj.setString("id", defaultId);
      currObj.setString("title", "未命名事件");
      currObj.setString("description", "");
      autoIndex++;
    }

    // 支援全形冒號「：」或半形冒號「:」
    int colonIdx = line.indexOf(':');
    int fullColonIdx = line.indexOf('：');
    if (colonIdx == -1 || (fullColonIdx != -1 && fullColonIdx < colonIdx)) {
      colonIdx = fullColonIdx;
    }
    if (colonIdx == -1) continue;

    String key = line.substring(0, colonIdx).trim();
    String val = line.substring(colonIdx + 1).trim();

    if (key.equalsIgnoreCase("ID") || key.equals("編號") || key.equals("樓層")) {
      // 若主線純填數字（例如 1），自動補成 story_1 以對應 MapSystem
      if (isMainStory && val.matches("\\d+")) {
        currObj.setString("id", "story_" + val);
      } else {
        currObj.setString("id", val);
      }
    } else if (key.equals("標題") || key.equalsIgnoreCase("TITLE")) {
      currObj.setString("title", val);
    } else if (key.equals("內文") || key.equals("描述") || key.equalsIgnoreCase("DESC")) {
      // 支援 \n 換行符號，若有多行內文則自動換行串接
      val = val.replace("\\n", "\n");
      String prevDesc = currObj.getString("description");
      currObj.setString("description", prevDesc.isEmpty() ? val : (prevDesc + "\n" + val));
    } else if (key.equals("對話") || key.equalsIgnoreCase("DIALOGUE")) {
      // 格式：對話：說話者 | 台詞內容 | 背景檔名(選填) | 左立繪(選填) | 右立繪(選填)
      String[] parts = split(val, '|');
      JSONArray dArr = currObj.isNull("dialogues") ? new JSONArray() : currObj.getJSONArray("dialogues");
      JSONObject dObj = new JSONObject();
      dObj.setString("speaker", parts.length > 0 ? parts[0].trim() : "旁白");
      dObj.setString("text", parts.length > 1 ? parts[1].trim().replace("\\n", "\n") : "");
      dObj.setString("bg", parts.length > 2 ? parts[2].trim() : "bg_vn_dorm_hall.png");
      dObj.setString("left", parts.length > 3 ? parts[3].trim() : "");
      dObj.setString("right", parts.length > 4 ? parts[4].trim() : "");
      dObj.setString("focus", parts.length > 5 ? normalizeVNFocus(parts[5]) : "N");
      dArr.append(dObj);
      currObj.setJSONArray("dialogues", dArr);
    } else if (key.equals("選項") || key.equalsIgnoreCase("CHOICE")) {
      // 格式：選項文字 | 結果回饋 | HP變化 | 能量變化 | 回收金變化 | 獲得道具ID(可省略)
      String[] parts = split(val, '|');
      JSONObject ch = new JSONObject();
      ch.setString("text", parts.length > 0 ? parts[0].trim() : "繼續");
      ch.setString("result_text", parts.length > 1 ? parts[1].trim() : "你繼續前進。");
      ch.setInt("hp_change", parts.length > 2 ? parseSafeInt(parts[2]) : 0);
      ch.setInt("energy_change", parts.length > 3 ? parseSafeInt(parts[3]) : 0);
      ch.setInt("money_change", parts.length > 4 ? parseSafeInt(parts[4]) : 0);
      String itemId = (parts.length > 5 && !parts[5].trim().isEmpty()) ? parts[5].trim() : "null";
      ch.setString("give_random_item", itemId);
      currChoices.append(ch);
    }
  }

  // 檔案結尾若沒有寫 ---，一樣自動結算最後一筆
  if (currObj != null) {
    if (currChoices.size() == 0) {
      currChoices.append(createFallbackChoice());
    }
    currObj.setJSONArray("choices", currChoices);
    list.add(currObj);
  }

  return list;
}

int parseSafeInt(String s) {
  try {
    return Integer.parseInt(s.trim().replace("+", ""));
  } catch (Exception e) {
    return 0;
  }
}

String normalizeVNFocus(String raw) {
  if (raw == null) return "N";
  String f = raw.trim().toUpperCase();
  if (f.equals("LEFT")  || f.equals("L") || f.equals("左")) return "L";
  if (f.equals("RIGHT") || f.equals("R") || f.equals("右")) return "R";
  if (f.equals("BOTH")  || f.equals("B") || f.equals("雙") || f.equals("双")) return "B";
  return "N"; // NONE / N / 無 / 空白 / 其他
}

JSONObject createFallbackChoice() {
  JSONObject ch = new JSONObject();
  ch.setString("text", "繼續前進");
  ch.setString("result_text", "你繼續向前探索。");
  ch.setInt("hp_change", 0);
  ch.setInt("energy_change", 0);
  ch.setInt("money_change", 0);
  ch.setString("give_random_item", "null");
  return ch;
}

// 預設佔位資料（缺檔防呆）
void initDefaultRandomEvent() {
  JSONObject evt1 = new JSONObject();
  evt1.setString("id", "evt_default_01");
  evt1.setString("title", "[預設事件] 不明物體");
  evt1.setString("description", "你發現了一個不明物體...（請在 data/random_events.txt 新增事件）");
  JSONArray c1 = new JSONArray();
  c1.append(createFallbackChoice());
  evt1.setJSONArray("choices", c1);
  randomEvents.add(evt1);
}

void initDefaultMainStory() {
  for (int f = 0; f <= 5; f++) {
    JSONObject st = new JSONObject();
    st.setString("id", "story_" + f);

    if (f == 0) {
      st.setString("title", "[預設序章] 宿舍淨化作戰開端");
      st.setString("description", "宿舍的垃圾危機一觸即發，你抄起掃把準備迎戰。");
      JSONArray dArr = new JSONArray();

      JSONObject d1 = new JSONObject();
      d1.setString("speaker", "旁白");
      d1.setString("text", "深夜的宿舍走廊瀰漫著神秘氣息，垃圾堆正蠢蠢欲動……");
      d1.setString("bg", "bg_vn_dorm_hall.png");
      d1.setString("left", "");
      d1.setString("right", "");
      dArr.append(d1);

      JSONObject d2 = new JSONObject();
      d2.setString("speaker", "主角（你）");
      d2.setString("text", "看來不把這幾層樓打掃乾淨，今天是沒辦法安穩睡覺了。");
      d2.setString("bg", "bg_vn_dorm_hall.png");
      d2.setString("left", "vn_player_normal.png");
      d2.setString("right", "");
      dArr.append(d2);

      st.setJSONArray("dialogues", dArr);
    } else {
      st.setString("title", "[預設主線] 第 " + f + " 層走廊深處");
      st.setString("description", "第 " + f + " 層的空氣瀰漫著陳年灰塵味...（請在 data/main_stories.txt 撰寫劇情）");
    }

    JSONArray sc = new JSONArray();
    sc.append(createFallbackChoice());
    st.setJSONArray("choices", sc);
    mainStories.add(st);
    // 補充預設最終劇情（避免缺檔或尚未撰寫 story_ending 時誤抓成 story_0）
  JSONObject endingStory = new JSONObject();
  endingStory.setString("id", "story_ending");
  endingStory.setString("title", "[預設最終章] 宿舍和平降臨");
  endingStory.setString("description", "你擊敗了最終 Boss，整棟宿舍終於恢復了潔淨與安靜。");

  JSONArray endDialogues = new JSONArray();
  JSONObject ed1 = new JSONObject();
  ed1.setString("speaker", "旁白");
  ed1.setString("text", "隨著最後一團混亂垃圾被徹底清理，走廊終於恢復了久違的安靜。");
  ed1.setString("bg", "bg_vn_dorm_hall.png");
  ed1.setString("left", "");
  ed1.setString("right", "");
  endDialogues.append(ed1);

  JSONObject ed2 = new JSONObject();
  ed2.setString("speaker", "主角（你）");
  ed2.setString("text", "呼……總算把整棟宿舍打掃乾淨了，現在可以好好休息一下了！");
  ed2.setString("bg", "bg_vn_dorm_hall.png");
  ed2.setString("left", "vn_player_normal.png");
  ed2.setString("right", "");
  endDialogues.append(ed2);

  endingStory.setJSONArray("dialogues", endDialogues);

  JSONArray endChoices = new JSONArray();
  endChoices.append(createFallbackChoice());
  endingStory.setJSONArray("choices", endChoices);

  mainStories.add(endingStory);
  }
}

void initDefaultItems() {
  JSONObject it1 = new JSONObject();
  it1.setString("id", "item_wet_wipe");
  it1.setString("name", "酒精濕紙巾");
  it1.setString("description", "恢復 40 HP");
  it1.setString("type", "heal");
  it1.setInt("value", 40);
  itemDefinitions.add(it1);
}

// 從隨機事件池中隨機抽取一筆
JSONObject getRandomEvent() {
  if (randomEvents.size() == 0) return null;
  int idx = int(random(randomEvents.size()));
  return randomEvents.get(idx);
}

// 根據 ID 取得主線劇情（找不到對應樓層時自動退回第一筆）
JSONObject getMainStory(String id) {
  for (int i = 0; i < mainStories.size(); i++) {
    JSONObject st = mainStories.get(i);
    if (st.getString("id").equals(id)) {
      return st;
    }
  }
  return mainStories.size() > 0 ? mainStories.get(0) : null;
}

// 根據 ID 取得物品定義
JSONObject getItemDef(String id) {
  for (int i = 0; i < itemDefinitions.size(); i++) {
    JSONObject it = itemDefinitions.get(i);
    if (it.getString("id").equals(id)) {
      return it;
    }
  }
  return null;
}

// 套用選項效果：修改 HP、能量、金錢、背包
void applyChoice(JSONObject choice) {
  if (choice == null) return;

  int hpChange = choice.getInt("hp_change");
  int moneyChange = choice.getInt("money_change");
  int energyChange = choice.isNull("energy_change") ? 0 : choice.getInt("energy_change");

  int previousHP = playerHP;
  playerHP = constrain(playerHP + hpChange, 0, maxHP);
  playHealSFX(previousHP);
  playerEnergy = constrain(playerEnergy + energyChange, 0, maxEnergy);
  money += moneyChange;

  if (!choice.isNull("give_random_item")) {
    String itemId = choice.getString("give_random_item");
    if (itemId != null && !itemId.isEmpty() && !itemId.equals("null")) {
      addItemToInventory(itemId);
    }
  }

  println("EventSystem: 套用選項 - HP:" + hpChange + " 能量:" + energyChange + " 金錢:" + moneyChange + " 物品:" +
          (choice.isNull("give_random_item") ? "無" : choice.getString("give_random_item")));
}
