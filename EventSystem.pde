// ============================================
// EventSystem.pde - 外部劇本系統（雙 TXT 純文字讀取版）
// 1. 隨機事件讀取：data/random_events.txt
// 2. 主線劇情讀取：data/main_stories.txt
// 3. 道具定義保留讀取：data/story_data.json（供戰鬥與商店共用）
// 支援：文本控制劇情畫面亮度（第 7 欄亮度 0.0~2.0、第 8 欄進入時間秒；美術組圖檔與文本組欄位皆已預留）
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

  randomEvents = parseTxtScriptFile("data/random_events.txt", false);
  if (randomEvents.size() == 0) {
    println("EventSystem: 找不到或無有效內容 data/random_events.txt，載入預設事件");
    initDefaultRandomEvent();
  }

  mainStories = parseTxtScriptFile("data/main_stories.txt", true);
  if (mainStories.size() == 0) {
    println("EventSystem: 找不到或無有效內容 data/main_stories.txt，載入預設主線");
    initDefaultMainStory();
  }

  storyDataLoaded = true;
  println("EventSystem: 劇本載入完成 -> 隨機事件 " + randomEvents.size() + " 筆，主線劇情 " + mainStories.size() + " 筆");
}

ArrayList<JSONObject> parseTxtScriptFile(String path, boolean isMainStory) {
  ArrayList<JSONObject> list = new ArrayList<JSONObject>();
  String[] lines = loadStrings(path);
  if (lines == null) return list;

  JSONObject currObj = null;
  JSONArray currChoices = null;
  int autoIndex = 1;

  for (String rawLine : lines) {
    String line = rawLine.trim();
    if (line.isEmpty() || line.startsWith("//") || line.startsWith("#")) continue;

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

    if (currObj == null) {
      currObj = new JSONObject();
      currChoices = new JSONArray();
      String defaultId = isMainStory ? ("story_" + autoIndex) : ("evt_" + autoIndex);
      currObj.setString("id", defaultId);
      currObj.setString("title", "未命名事件");
      currObj.setString("description", "");
      autoIndex++;
    }

    if (line.startsWith("|")) {
      JSONObject audioCmd = parsePipeAudioCommand(line);
      if (audioCmd != null) {
        JSONArray dArr = currObj.isNull("dialogues") ? new JSONArray() : currObj.getJSONArray("dialogues");
        dArr.append(audioCmd);
        currObj.setJSONArray("dialogues", dArr);
      }
      continue;
    }

    int colonIdx = line.indexOf(':');
    int fullColonIdx = line.indexOf('：');
    if (colonIdx == -1 || (fullColonIdx != -1 && fullColonIdx < colonIdx)) {
      colonIdx = fullColonIdx;
    }
    if (colonIdx == -1) continue;

    String key = line.substring(0, colonIdx).trim();
    String val = line.substring(colonIdx + 1).trim();

    if (key.equalsIgnoreCase("ID") || key.equals("編號") || key.equals("樓層")) {
      if (isMainStory && val.matches("\\d+")) {
        currObj.setString("id", "story_" + val);
      } else {
        currObj.setString("id", val);
      }
    } else if (key.equals("標題") || key.equalsIgnoreCase("TITLE")) {
      currObj.setString("title", val);
    } else if (key.equals("內文") || key.equals("描述") || key.equalsIgnoreCase("DESC")) {
      val = val.replace("\\n", "\n");
      String prevDesc = currObj.getString("description");
      currObj.setString("description", prevDesc.isEmpty() ? val : (prevDesc + "\n" + val));
    } else if (key.equals("對話") || key.equalsIgnoreCase("DIALOGUE")) {
      // 格式：對話: 說話者 | 台詞 | 背景 | 左立繪 | 右立繪 | 高亮 | 亮度(0.0~2.0) | 進入時間(秒)
      // 美術組預留：第 3~5 欄填入背景與左右立繪檔名（缺圖會自動退回佔位符）
      // 文本組預留：第 7 欄亮度（留空沿用前一句，0.0 黑屏 ~ 1.0 正常 ~ 2.0 白光過曝）；第 8 欄進入時間（0 或留空＝馬上）
      String[] parts = split(val, '|');
      JSONArray dArr = currObj.isNull("dialogues") ? new JSONArray() : currObj.getJSONArray("dialogues");
      JSONObject dObj = new JSONObject();
      dObj.setString("cmdType", "DIALOGUE");
      dObj.setString("speaker", parts.length > 0 ? parts[0].trim() : "旁白");
      dObj.setString("text", parts.length > 1 ? parts[1].trim().replace("\\n", "\n") : "");
      dObj.setString("bg", parts.length > 2 ? parts[2].trim() : "bg_vn_dorm_hall.png");
      dObj.setString("left", parts.length > 3 ? parts[3].trim() : "");
      dObj.setString("right", parts.length > 4 ? parts[4].trim() : "");
      dObj.setString("focus", parts.length > 5 ? normalizeVNFocus(parts[5]) : "N");

      float bgBright = -1.0; // -1 表示未指定，沿用上一句亮度
      float bgFade = 0.0;    // 0 表示馬上切換
      if (parts.length > 6 && !parts[6].trim().isEmpty()) {
        bgBright = parseSafeFloat(parts[6], -1.0);
      }
      if (parts.length > 7 && !parts[7].trim().isEmpty()) {
        bgFade = max(0.0, parseSafeFloat(parts[7], 0.0));
      }
      dObj.setFloat("bgBrightness", bgBright);
      dObj.setFloat("bgFadeTime", bgFade);

      dArr.append(dObj);
      currObj.setJSONArray("dialogues", dArr);
    } else if (key.equals("選項") || key.equalsIgnoreCase("CHOICE")) {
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

  if (currObj != null) {
    if (currChoices.size() == 0) {
      currChoices.append(createFallbackChoice());
    }
    currObj.setJSONArray("choices", currChoices);
    list.add(currObj);
  }

  return list;
}

JSONObject parsePipeAudioCommand(String line) {
  String trimmed = line;
  if (trimmed.startsWith("|")) trimmed = trimmed.substring(1);
  if (trimmed.endsWith("|")) trimmed = trimmed.substring(0, trimmed.length() - 1);

  String[] cols = split(trimmed, '|');
  if (cols.length < 2) return null;

  String kindRaw = cols[0].trim();
  String audioKind;
  if (kindRaw.equals("音樂") || kindRaw.equalsIgnoreCase("BGM") || kindRaw.equalsIgnoreCase("MUSIC")) {
    audioKind = "BGM";
  } else if (kindRaw.equals("音效") || kindRaw.equalsIgnoreCase("SFX") || kindRaw.equalsIgnoreCase("SOUND")) {
    audioKind = "SFX";
  } else {
    return null;
  }

  String col1 = cols[1].trim();
  String fileCol = "";
  String actionCol = "";
  String volCol = "";
  String loopCol = "";

  if (isAudioActionToken(col1)) {
    actionCol = col1;
    volCol = cols.length > 2 ? cols[2].trim() : "";
    loopCol = cols.length > 3 ? cols[3].trim() : "";
  } else {
    fileCol = col1;
    actionCol = cols.length > 2 ? cols[2].trim() : "開始";
    volCol = cols.length > 3 ? cols[3].trim() : "";
    loopCol = cols.length > 4 ? cols[4].trim() : "";
  }

  String action = normalizeAudioAction(actionCol);
  float volume = parseAudioVolumeParam(volCol);
  boolean loop = parseAudioLoopParam(loopCol, audioKind.equals("BGM"));

  JSONObject cmd = new JSONObject();
  cmd.setString("cmdType", "AUDIO");
  cmd.setString("audioKind", audioKind);
  cmd.setString("audioFile", fileCol);
  cmd.setString("audioAction", action);
  cmd.setFloat("audioVolume", volume);
  cmd.setBoolean("audioLoop", loop);
  return cmd;
}

boolean isAudioActionToken(String s) {
  if (s == null || s.isEmpty()) return false;
  String t = s.trim().toUpperCase();
  return t.equals("開始") || t.equals("播放") || t.equals("PLAY") || t.equals("START") ||
         t.equals("停止") || t.equals("暫停") || t.equals("STOP") || t.equals("PAUSE");
}

String normalizeAudioAction(String s) {
  if (s == null || s.trim().isEmpty()) return "START";
  String t = s.trim().toUpperCase();
  if (t.equals("停止") || t.equals("暫停") || t.equals("STOP") || t.equals("PAUSE")) {
    return "STOP";
  }
  return "START";
}

float parseAudioVolumeParam(String s) {
  if (s == null) return -1;
  String t = s.trim().replace("%", "");
  if (t.isEmpty()) return -1;
  try {
    float v = Float.parseFloat(t);
    if (v > 1.0) v = v / 100.0;
    return constrain(v, 0.0, 1.0);
  } catch (Exception e) {
    return -1;
  }
}

boolean parseAudioLoopParam(String s, boolean defaultLoop) {
  if (s == null || s.trim().isEmpty()) return defaultLoop;
  String t = s.trim().toUpperCase();
  if (t.equals("是") || t.equals("循環") || t.equals("TRUE") || t.equals("YES") || t.equals("LOOP") || t.equals("1")) {
    return true;
  }
  if (t.equals("否") || t.equals("單次") || t.equals("FALSE") || t.equals("NO") || t.equals("ONCE") || t.equals("0")) {
    return false;
  }
  return defaultLoop;
}

int parseSafeInt(String s) {
  try {
    return Integer.parseInt(s.trim().replace("+", ""));
  } catch (Exception e) {
    return 0;
  }
}

float parseSafeFloat(String s, float fallback) {
  try {
    return Float.parseFloat(s.trim());
  } catch (Exception e) {
    return fallback;
  }
}

String normalizeVNFocus(String raw) {
  if (raw == null) return "N";
  String f = raw.trim().toUpperCase();
  if (f.equals("LEFT")  || f.equals("L") || f.equals("左")) return "L";
  if (f.equals("RIGHT") || f.equals("R") || f.equals("右")) return "R";
  if (f.equals("BOTH")  || f.equals("B") || f.equals("雙") || f.equals("双")) return "B";
  return "N";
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
  JSONObject prologue = new JSONObject();
  prologue.setString("id", "story_0");
  prologue.setString("title", "[預設序章] 宿舍淨化作戰開端");
  prologue.setString("description", "宿舍的垃圾危機一觸即發，先從走廊門口的小垃圾熱身吧！");
  JSONArray pArr = new JSONArray();

  JSONObject p1 = new JSONObject();
  p1.setString("speaker", "旁白");
  p1.setString("text", "深夜的宿舍走廊瀰漫著神秘氣息，垃圾堆正蠢蠢欲動……");
  p1.setString("bg", "bg_vn_dorm_hall.png");
  p1.setString("left", "");
  p1.setString("right", "");
  p1.setFloat("bgBrightness", 1.0);
  p1.setFloat("bgFadeTime", 0.0);
  pArr.append(p1);

  JSONObject p2 = new JSONObject();
  p2.setString("speaker", "主角（你）");
  p2.setString("text", "先解決眼前這隻小垃圾練練手，再去攻略整棟宿舍吧！");
  p2.setString("bg", "bg_vn_dorm_hall.png");
  p2.setString("left", "vn_player_normal.png");
  p2.setString("right", "");
  p2.setFloat("bgBrightness", -1.0);
  p2.setFloat("bgFadeTime", 0.0);
  pArr.append(p2);

  prologue.setJSONArray("dialogues", pArr);
  JSONArray pc = new JSONArray();
  pc.append(createFallbackChoice());
  prologue.setJSONArray("choices", pc);
  mainStories.add(prologue);

  for (int f = 1; f <= 5; f++) {
    JSONObject startSt = new JSONObject();
    startSt.setString("id", "story_" + f + "_start");
    startSt.setString("title", "[預設進場] 第 " + f + " 層入口");
    startSt.setString("description", "你踏入了第 " + f + " 層，新的挑戰正等著你。（請在 data/main_stories.txt 撰寫 story_" + f + "_start）");
    JSONArray scStart = new JSONArray();
    scStart.append(createFallbackChoice());
    startSt.setJSONArray("choices", scStart);
    mainStories.add(startSt);

    JSONObject st = new JSONObject();
    st.setString("id", "story_" + f);
    st.setString("title", "[預設關前] 第 " + f + " 層守關者前夕");
    st.setString("description", "第 " + f + " 層深處傳來強烈的垃圾氣息……（請在 data/main_stories.txt 撰寫 story_" + f + "）");
    JSONArray sc = new JSONArray();
    sc.append(createFallbackChoice());
    st.setJSONArray("choices", sc);
    mainStories.add(st);
  }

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
  ed1.setFloat("bgBrightness", 1.0);
  ed1.setFloat("bgFadeTime", 0.0);
  endDialogues.append(ed1);

  JSONObject ed2 = new JSONObject();
  ed2.setString("speaker", "主角（你）");
  ed2.setString("text", "呼……總算把整棟宿舍打掃乾淨了，現在可以好好休息一下了！");
  ed2.setString("bg", "bg_vn_dorm_hall.png");
  ed2.setString("left", "vn_player_normal.png");
  ed2.setString("right", "");
  ed2.setFloat("bgBrightness", -1.0);
  ed2.setFloat("bgFadeTime", 0.0);
  endDialogues.append(ed2);

  endingStory.setJSONArray("dialogues", endDialogues);

  JSONArray endChoices = new JSONArray();
  endChoices.append(createFallbackChoice());
  endingStory.setJSONArray("choices", endChoices);

  mainStories.add(endingStory);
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

JSONObject getRandomEvent() {
  if (randomEvents.size() == 0) return null;
  int idx = int(random(randomEvents.size()));
  return randomEvents.get(idx);
}

JSONObject getMainStory(String id) {
  for (int i = 0; i < mainStories.size(); i++) {
    JSONObject st = mainStories.get(i);
    if (st.getString("id").equals(id)) {
      return st;
    }
  }
  return mainStories.size() > 0 ? mainStories.get(0) : null;
}

JSONObject getItemDef(String id) {
  for (int i = 0; i < itemDefinitions.size(); i++) {
    JSONObject it = itemDefinitions.get(i);
    if (it.getString("id").equals(id)) {
      return it;
    }
  }
  return null;
}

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