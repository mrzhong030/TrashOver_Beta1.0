// ============================================
// EventSystem.pde - 外部劇本系統（文本組專用）
// 讀取 data/story_data.json，所有事件與主線劇情文本皆來自外部 JSON
// 文本組只需編輯 story_data.json，無需修改程式碼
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
  
  JSONObject data = loadJSONObject("data/story_data.json");
  if (data == null) {
    println("EventSystem: 找不到 story_data.json，使用內建預設佔位資料");
    initDefaultData();
    storyDataLoaded = false;
    return;
  }
  
  storyData = data;
  
  // 解析 random_events
  JSONArray evtArray = data.getJSONArray("random_events");
  if (evtArray != null) {
    for (int i = 0; i < evtArray.size(); i++) {
      randomEvents.add(evtArray.getJSONObject(i));
    }
  }
  
  // 解析 main_stories
  JSONArray storyArray = data.getJSONArray("main_stories");
  if (storyArray != null) {
    for (int i = 0; i < storyArray.size(); i++) {
      mainStories.add(storyArray.getJSONObject(i));
    }
  }
  
  // 解析 items
  JSONArray itemArray = data.getJSONArray("items");
  if (itemArray != null) {
    for (int i = 0; i < itemArray.size(); i++) {
      itemDefinitions.add(itemArray.getJSONObject(i));
    }
  }
  
  storyDataLoaded = true;
  println("EventSystem: 劇本資料載入完成，隨機事件 " + randomEvents.size() + " 筆，主線劇情 " + mainStories.size() + " 筆");
}

// 若 JSON 缺失，使用內建預設資料確保遊戲可運行
void initDefaultData() {
  // 建立預設隨機事件
  JSONObject evt1 = new JSONObject();
  evt1.setString("id", "evt_default_01");
  evt1.setString("title", "[預設事件] 不明物體");
  evt1.setString("description", "你發現了一個不明物體...");
  JSONArray c1 = new JSONArray();
  JSONObject ch1 = new JSONObject();
  ch1.setString("text", "檢查");
  ch1.setString("result_text", "什麼也沒發生。");
  ch1.setInt("hp_change", 0);
  ch1.setInt("money_change", 0);
  ch1.setString("give_random_item", "null");
  c1.append(ch1);
  evt1.setJSONArray("choices", c1);
  randomEvents.add(evt1);
  
  // 建立預設主線
  JSONObject st1 = new JSONObject();
  st1.setString("id", "story_default_01");
  st1.setString("title", "[預設主線] 開始冒險");
  st1.setString("description", "你的旅程開始了。");
  JSONArray sc1 = new JSONArray();
  JSONObject sch1 = new JSONObject();
  sch1.setString("text", "繼續");
  sch1.setString("result_text", "繼續前進。");
  sch1.setInt("hp_change", 0);
  sch1.setInt("money_change", 0);
  sch1.setString("give_random_item", "null");
  sc1.append(sch1);
  st1.setJSONArray("choices", sc1);
  mainStories.add(st1);
  
  // 預設物品
  JSONObject it1 = new JSONObject();
  it1.setString("id", "item_default_01");
  it1.setString("name", "預設藥水");
  it1.setString("description", "恢復 20 HP");
  it1.setString("type", "heal");
  it1.setInt("value", 20);
  itemDefinitions.add(it1);
}

// 從隨機事件池中隨機抽取一筆
JSONObject getRandomEvent() {
  if (randomEvents.size() == 0) {
    return null;
  }
  int idx = int(random(randomEvents.size()));
  return randomEvents.get(idx);
}

// 根據 ID 取得主線劇情
JSONObject getMainStory(String id) {
  for (int i = 0; i < mainStories.size(); i++) {
    JSONObject st = mainStories.get(i);
    if (st.getString("id").equals(id)) {
      return st;
    }
  }
  return null;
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

// 套用選項效果：修改 HP、金錢、背包
void applyChoice(JSONObject choice) {
  if (choice == null) return;
  
int hpChange = choice.getInt("hp_change");
  int moneyChange = choice.getInt("money_change");
  int energyChange = choice.isNull("energy_change") ? 0 : choice.getInt("energy_change");

  playerHP = constrain(playerHP + hpChange, 0, maxHP);
  playerEnergy = constrain(playerEnergy + energyChange, 0, maxEnergy);
  money += moneyChange;
  // 處理隨機獲得的物品
  if (!choice.isNull("give_random_item")) {
    String itemId = choice.getString("give_random_item");
    if (itemId != null && !itemId.isEmpty() && !itemId.equals("null")) {
      addItemToInventory(itemId);
    }
  }
  
  println("EventSystem: 套用選項 - HP:" + hpChange + " 金錢:" + moneyChange + " 物品:" + 
          (choice.isNull("give_random_item") ? "無" : choice.getString("give_random_item")));
}

// 讓物品與效果函式可被其他分頁呼叫（全域變數在 TrashOver_Beta.pde 中宣告）
// 這裡假設 playerHP, maxHP, money 已在主程式宣告

// 取得隨機事件的標題
String getRandomEventTitle() {
  JSONObject evt = getRandomEvent();
  return evt != null ? evt.getString("title") : "未知事件";
}

// 取得隨機事件的描述
String getRandomEventDesc() {
  JSONObject evt = getRandomEvent();
  return evt != null ? evt.getString("description") : "沒有描述。";
}

// 取得隨機事件的選項陣列
JSONArray getRandomEventChoices() {
  JSONObject evt = getRandomEvent();
  if (evt != null && !evt.isNull("choices")) {
    return evt.getJSONArray("choices");
  }
  return null;
}

// 取得主線劇情的選項陣列
JSONArray getMainStoryChoices(JSONObject story) {
  if (story != null && !story.isNull("choices")) {
    return story.getJSONArray("choices");
  }
  return null;
}
