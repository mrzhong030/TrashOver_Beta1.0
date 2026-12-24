import javax.sound.sampled.*;
import java.io.File;

final int BGM_FADE_MS = 670;
final int BGM_SKIP_SECONDS = 5;
final String[] bgmFiles = {
  "BGM_Map.wav", "Pixel_Combat_Loop.wav", "BGM_Story.wav", "BGM_Shop.wav",
  "BGM_Ending.wav", "BGM_ShopKeeper.wav", "BGM_DormGod_P1.wav", "BGM_DormGod_P2.wav"
};
final int SHOPKEEPER_BGM_INDEX = 5;
final int DORM_GOD_P1_BGM_INDEX = 6;
final int DORM_GOD_P2_BGM_INDEX = 7;

final String[] sfxFiles = {
  "SFX_Attack.wav", "SFX_Skill.wav", "SFX_Hit.wav", "SFX_Buy.wav",
  "SFX_Refresh.wav", "SFX_Click.wav", "SFX_Error.wav", "SFX_Heal.wav", "SFX_Item.wav"
};
final int SFX_ATTACK = 0, SFX_SKILL = 1, SFX_HIT = 2, SFX_BUY = 3,
  SFX_REFRESH = 4, SFX_CLICK = 5, SFX_ERROR = 6, SFX_HEAL = 7, SFX_ITEM = 8;

AudioTrack[] bgmTracks = new AudioTrack[bgmFiles.length];
AudioTrack[] sfxTracks = new AudioTrack[sfxFiles.length];
AudioTrack activeBGM;
boolean bgmPlaying = false;
float currentFade = 0;
int lastAudioUpdate;

// 劇本指令專用音軌快取與狀態
HashMap<String, AudioTrack> scriptAudioCache = new HashMap<String, AudioTrack>();
HashMap<String, Boolean> missingScriptAudioFiles = new HashMap<String, Boolean>();
AudioTrack scriptBGMTrack = null;
boolean scriptBGMLoop = true;
boolean scriptBGMPaused = false;
float scriptBGMVolumeScale = 1.0;

AudioTrack activeScriptSFX = null;
float scriptSFXVolumeScale = 1.0;

final int BGM_CHANNEL = 0, SFX_CHANNEL = 1;
final int NO_AUDIO_CHANNEL = -1;
float[] audioVolume = {0.25, 0.50};
float[] lastNonZeroVolume = {0.25, 0.50};
boolean audioSettingsOpen = false;
int draggingAudioChannel = NO_AUDIO_CHANNEL;
final float AUDIO_PANEL_W = 760, AUDIO_PANEL_H = 625;

class AudioTrack {
  final Clip clip;
  final String filename;
  final FloatControl gain;
  final FloatControl linearVolume;
  final AudioFormat format;
  final byte[] pcm;
  float volume;
  SourceDataLine softwareLine;
  int framePosition;

  AudioTrack(Clip clip, String filename, AudioFormat format, byte[] pcm, int startByte) {
    this.clip = clip;
    this.filename = filename;
    this.format = format;
    gain = findVolumeControl(clip, FloatControl.Type.MASTER_GAIN);
    linearVolume = gain == null ? findVolumeControl(clip, FloatControl.Type.VOLUME) : null;
    if (gain == null && linearVolume == null) {
      this.pcm = startByte == 0 ? pcm : java.util.Arrays.copyOfRange(pcm, startByte, pcm.length);
    } else {
      this.pcm = null;
    }
  }

  synchronized void setVolume(float volume) {
    this.volume = volume;
    if (gain != null) {
      float dB = volume == 0 ? gain.getMinimum() : (float)(20 * Math.log10(volume));
      gain.setValue(constrain(dB, gain.getMinimum(), gain.getMaximum()));
    } else if (linearVolume != null) {
      linearVolume.setValue(constrain(volume, linearVolume.getMinimum(), linearVolume.getMaximum()));
    }
  }

  synchronized void rewind() {
    framePosition = 0;
    clip.setFramePosition(0);
  }

  synchronized void start(boolean loop) throws LineUnavailableException {
    if (pcm == null) {
      if (loop) clip.loop(Clip.LOOP_CONTINUOUSLY);
      else clip.start();
      return;
    }

    SourceDataLine line = javax.sound.sampled.AudioSystem.getSourceDataLine(format);
    try {
      line.open(format, format.getFrameSize() * round(format.getSampleRate() * 0.04));
      line.start();
    } catch (LineUnavailableException | RuntimeException e) {
      line.close();
      throw e;
    }
    softwareLine = line;
    int startFrame = framePosition;
    Thread output = new Thread(() -> streamPCM(line, startFrame, loop), "TrashOver audio " + filename);
    output.setDaemon(true);
    output.start();
  }

  void streamPCM(SourceDataLine line, int startFrame, boolean loop) {
    int frameSize = format.getFrameSize();
    int offset = startFrame * frameSize;
    byte[] buffer = new byte[frameSize * 256];
    try {
      while (true) {
        synchronized (this) {
          if (softwareLine != line) return;
          if (offset == pcm.length && loop) offset = 0;
          if (offset == pcm.length && line.getLongFramePosition() >= pcm.length / frameSize - startFrame) {
            stop();
            return;
          }

          int count = min(buffer.length, min(line.available(), pcm.length - offset));
          count -= count % frameSize;
          if (count > 0) {
            scalePCM(pcm, offset, buffer, count, volume);
            offset += line.write(buffer, 0, count);
            continue;
          }
        }
        Thread.sleep(3);
      }
    } catch (RuntimeException e) {
      println("AudioSystem: " + filename + " 播放中斷（" + e + "）");
    } catch (InterruptedException e) {
      Thread.currentThread().interrupt();
    } finally {
      synchronized (this) {
        if (softwareLine == line) stop();
      }
    }
  }

  synchronized void stop() {
    if (pcm == null) {
      clip.stop();
      clip.flush();
    } else if (softwareLine != null) {
      SourceDataLine line = softwareLine;
      softwareLine = null;
      framePosition = (int)((framePosition + line.getLongFramePosition()) % (pcm.length / format.getFrameSize()));
      line.stop();
      line.flush();
      line.close();
    }
  }

  synchronized void close() {
    try {
      stop();
    } finally {
      clip.close();
    }
  }
}

FloatControl findVolumeControl(Clip clip, FloatControl.Type type) {
  if (!clip.isControlSupported(type)) return null;
  return (FloatControl) clip.getControl(type);
}

void scalePCM(byte[] source, int offset, byte[] output, int length, float volume) {
  for (int i = 0; i < length; i += 2) {
    int sample = (source[offset + i] & 0xff) | (source[offset + i + 1] << 8);
    int scaled = round(sample * volume);
    output[i] = (byte) scaled;
    output[i + 1] = (byte)(scaled >> 8);
  }
}

void initAudioSystem() {
  for (int i = 0; i < bgmFiles.length; i++) {
    // 福利社阿姨與宿舍神人一、二階段皆不跳過前 5 秒
    int skip = (i == SHOPKEEPER_BGM_INDEX || i == DORM_GOD_P1_BGM_INDEX || i == DORM_GOD_P2_BGM_INDEX) ? 0 : BGM_SKIP_SECONDS;
    bgmTracks[i] = loadAudioTrack(bgmFiles[i], skip);
  }
  for (int i = 0; i < sfxFiles.length; i++) sfxTracks[i] = loadAudioTrack(sfxFiles[i], 0);
  registerMethod("dispose", new AudioCleanup());
  lastAudioUpdate = millis();
}

AudioTrack loadAudioTrack(String filename, int skipSeconds) {
  File file = new File(dataPath(filename));
  if (!file.isFile()) {
    println("AudioSystem: 載入失敗 " + filename + "（找不到檔案）");
    return null;
  }

  Clip clip = null;
  try (AudioInputStream source = javax.sound.sampled.AudioSystem.getAudioInputStream(file)) {
    AudioFormat original = source.getFormat();
    AudioFormat format = new AudioFormat(original.getSampleRate(), 16, original.getChannels(), true, false);
    byte[] pcm;
    if (format.matches(original)) {
      pcm = source.readAllBytes();
    } else {
      try (AudioInputStream decoded = javax.sound.sampled.AudioSystem.getAudioInputStream(format, source)) {
        pcm = decoded.readAllBytes();
      }
    }
    if (pcm.length == 0 || pcm.length % format.getFrameSize() != 0) {
      throw new IllegalArgumentException("PCM 資料為空或未對齊影格");
    }
    int skipFrames = round(format.getSampleRate() * skipSeconds);
    int totalFrames = pcm.length / format.getFrameSize();
    int startByte = skipFrames < totalFrames ? skipFrames * format.getFrameSize() : 0;
    clip = (Clip) javax.sound.sampled.AudioSystem.getLine(new DataLine.Info(Clip.class, format));
    clip.open(format, pcm, startByte, pcm.length - startByte);
    return new AudioTrack(clip, filename, format, pcm, startByte);
  } catch (Exception e) {
    if (clip != null) clip.close();
    println("AudioSystem: 載入失敗 " + filename + "（" + e + "）");
    return null;
  }
}

public class AudioCleanup {
  public void dispose() {
    for (AudioTrack track : bgmTracks) if (track != null) track.close();
    for (AudioTrack track : sfxTracks) if (track != null) track.close();
    for (AudioTrack track : scriptAudioCache.values()) if (track != null) track.close();
  }
}

AudioTrack getOrLoadScriptTrack(String rawFilename) {
  if (rawFilename == null || rawFilename.trim().isEmpty()) return null;
  String filename = rawFilename.trim();
  if (!filename.contains(".")) filename += ".wav";

  if (scriptAudioCache.containsKey(filename)) {
    return scriptAudioCache.get(filename);
  }
  if (missingScriptAudioFiles.containsKey(filename)) {
    return null;
  }

  AudioTrack track = loadAudioTrack(filename, 0);
  if (track != null) {
    scriptAudioCache.put(filename, track);
  } else {
    missingScriptAudioFiles.put(filename, true);
    println("AudioSystem: 劇本音檔缺失，已靜音防呆略過 -> " + filename);
  }
  return track;
}

void executeScriptAudioCommand(String kind, String filename, String action, float volumeParam, boolean loop) {
  boolean isStop = "STOP".equals(action);

  if ("SFX".equals(kind)) {
    if (isStop) {
      if (activeScriptSFX != null) {
        activeScriptSFX.stop();
        activeScriptSFX = null;
      }
      return;
    }

    if (volumeParam >= 0) scriptSFXVolumeScale = volumeParam;
    AudioTrack target = filename.isEmpty() ? activeScriptSFX : getOrLoadScriptTrack(filename);
    if (target == null) return;

    float finalVol = audioVolume[SFX_CHANNEL] * scriptSFXVolumeScale;
    if (finalVol <= 0) return;

    try {
      if (activeScriptSFX != null && activeScriptSFX != target) {
        activeScriptSFX.stop();
      }
      activeScriptSFX = target;
      target.stop();
      target.rewind();
      target.setVolume(finalVol);
      target.start(loop);
    } catch (LineUnavailableException | RuntimeException e) {
      println("AudioSystem: 劇本音效播放失敗 " + target.filename + "（" + e + "）");
    }
    return;
  }

  if (volumeParam >= 0) {
    scriptBGMVolumeScale = volumeParam;
  }

  if (isStop) {
    scriptBGMPaused = true;
    stopBGM();
    return;
  }

  scriptBGMPaused = false;
  scriptBGMLoop = loop;

  if (!filename.isEmpty()) {
    AudioTrack newTrack = getOrLoadScriptTrack(filename);
    if (newTrack != null) {
      if (activeBGM != null && activeBGM != newTrack) {
        stopBGM();
      }
      scriptBGMTrack = newTrack;
      activeBGM = newTrack;
      activeBGM.rewind();
      currentFade = 1.0;
    }
  }
  applyBGMVolume();
}

void clearScriptCustomAudio() {
  if (scriptBGMTrack != null && activeBGM == scriptBGMTrack) {
    stopBGM();
    activeBGM = null;
  }
  scriptBGMTrack = null;
  scriptBGMPaused = false;
  scriptBGMVolumeScale = 1.0;

  if (activeScriptSFX != null) {
    activeScriptSFX.stop();
    activeScriptSFX = null;
  }
  scriptSFXVolumeScale = 1.0;
}

AudioTrack getSceneBGM() {
  if (gameState == STATE_INNER) {
    return bgmTracks[0];
  }
  if (auntieDeathActive || bossDeathActive) {
    return null; // Boss 擊殺動畫期間停歌
  }
  if (gameState == 5 && scriptBGMTrack != null) {
    return scriptBGMTrack;
  }
  if (gameState == STATE_THE_END || gameState == STATE_CLEAR) {
    return bgmTracks[4]; // 播放 BGM_Ending.wav
  }
  // 戰鬥中遇到福利社神秘阿姨時，切換為專屬 Boss 音樂
  if (gameState == 1 && (enemyName.contains("福利社") || enemyName.contains("神秘阿姨"))) {
    return bgmTracks[SHOPKEEPER_BGM_INDEX];
  }
  // 戰鬥中遇到第 5 層最終 BOSS「傳說中的宿舍神人」
  if (gameState == 1 && isDormGodBoss()) {
    if (dormGodDeathCutsceneActive) {
      return null; // 擊殺動畫期間停歌
    }
    if (dormGodPhase == 2 || dormGodCutsceneActive) {
      return bgmTracks[DORM_GOD_P2_BGM_INDEX]; // 一進二階過場動畫就切換 P2 BGM
    }
    return bgmTracks[DORM_GOD_P1_BGM_INDEX]; // 一階段 P1 BGM
  }
  int index = gameState == 5 ? 2 : ((gameState == STATE_MAIN_MENU || gameState == STATE_NAME_INPUT) ? MENU_BGM_INDEX : gameState);
  return index >= 0 && index < bgmTracks.length ? bgmTracks[index] : null;
}

// 強制立即切換至指定 BGM 索引（給轉場動畫對拍用）
void switchBGMInstant(int bgmIndex) {
  if (bgmIndex < 0 || bgmIndex >= bgmTracks.length) return;
  AudioTrack target = bgmTracks[bgmIndex];
  if (target == null) return;
  if (activeBGM != target) {
    stopBGM();
    activeBGM = target;
    activeBGM.rewind();
    currentFade = 1.0;
    applyBGMVolume();
  }
}

void syncBGMState() {
  int now = millis();
  float fadeChange = max(0, now - lastAudioUpdate) / (float)BGM_FADE_MS;
  lastAudioUpdate = now;

  if (scriptBGMPaused) {
    stopBGM();
    return;
  }

  AudioTrack desiredBGM = getSceneBGM();

  if (activeBGM != null && activeBGM != desiredBGM) {
    currentFade = bgmPlaying ? max(0, currentFade - fadeChange) : 0;
    if (currentFade > 0) {
      applyBGMVolume();
      return;
    }
    stopBGM();
    activeBGM = null;
  }

  if (activeBGM == null) {
    activeBGM = desiredBGM;
    currentFade = 0;
    if (activeBGM != null) activeBGM.rewind();
  } else {
    currentFade = min(1, currentFade + fadeChange);
  }
  applyBGMVolume();
}

void stopBGM() {
  if (!bgmPlaying || activeBGM == null) {
    bgmPlaying = false;
    return;
  }
  activeBGM.stop();
  bgmPlaying = false;
}

void applyBGMVolume() {
  if (activeBGM == null || scriptBGMPaused) return;
  float effectiveVol = audioVolume[BGM_CHANNEL] * scriptBGMVolumeScale;
  if (effectiveVol <= 0) {
    stopBGM();
    return;
  }
  try {
    activeBGM.setVolume(effectiveVol * currentFade);
    if (!bgmPlaying) {
      boolean shouldLoop = (activeBGM == scriptBGMTrack) ? scriptBGMLoop : true;
      activeBGM.start(shouldLoop);
      bgmPlaying = true;
    }
  } catch (LineUnavailableException | RuntimeException e) {
    println("AudioSystem: 無法播放 " + activeBGM.filename + "，已略過（" + e + "）");
    activeBGM.close();
    for (int i = 0; i < bgmTracks.length; i++) {
      if (bgmTracks[i] == activeBGM) bgmTracks[i] = null;
    }
    if (scriptBGMTrack == activeBGM) scriptBGMTrack = null;
    activeBGM = null;
    bgmPlaying = false;
    currentFade = 0;
  }
}

void playSFX(int sound) {
  AudioTrack track = sfxTracks[sound];
  float volume = audioVolume[SFX_CHANNEL];
  if (track == null || volume == 0) return;
  try {
    track.stop();
    track.rewind();
    track.setVolume(volume);
    track.start(false);
  } catch (LineUnavailableException | RuntimeException e) {
    println("AudioSystem: 無法播放 " + track.filename + "（" + e + "）");
  }
}

void playHealSFX(int previousHP) {
  if (playerHP > previousHP) playSFX(SFX_HEAL);
}

void setAudioVolume(int channel, float volume) {
  audioVolume[channel] = constrain(volume, 0, 1);
  if (audioVolume[channel] > 0) lastNonZeroVolume[channel] = audioVolume[channel];

  if (channel == BGM_CHANNEL) {
    applyBGMVolume();
  } else {
    for (AudioTrack track : sfxTracks) {
      if (track == null) continue;
      if (audioVolume[channel] == 0) track.stop();
      else track.setVolume(audioVolume[channel]);
    }
    if (activeScriptSFX != null) {
      if (audioVolume[channel] == 0) activeScriptSFX.stop();
      else activeScriptSFX.setVolume(audioVolume[channel] * scriptSFXVolumeScale);
    }
  }
}

float[] audioSettingsIconRect() {
  return new float[]{GAME_W - 154, GAME_H - 78, 64, 64};
}

void toggleAudioSettings() {
  audioSettingsOpen = !audioSettingsOpen;
  draggingAudioChannel = NO_AUDIO_CHANNEL;
  playSFX(SFX_CLICK);
}

void drawAudioSettingsOverlay() {
  if (!canOpenBackpack()) {
    audioSettingsOpen = false;
    draggingAudioChannel = NO_AUDIO_CHANNEL;
    return;
  }

  drawAudioSettingsIcon();
  if (audioSettingsOpen) drawAudioSettingsPanel();
}

void drawAudioSettingsIcon() {
  float[] r = audioSettingsIconRect();
  float x = r[0], y = r[1], s = r[2];
  boolean hover = overBtn(x, y, s, s) || audioSettingsOpen;

  pushStyle();
  fill(hover ? color(60, 66, 84) : color(30, 33, 42));
  stroke(hover ? color(120, 210, 255) : color(200));
  strokeWeight(hover ? 3.5 : 2.5);
  rect(x, y, s, s, 12);

  float cx = x + s / 2.0;
  float cy = y + s / 2.0;
  noStroke();
  fill(hover ? color(120, 210, 255) : color(230));
  for (int i = 0; i < 8; i++) {
    float ang = i * TWO_PI / 8.0;
    pushMatrix();
    translate(cx + cos(ang) * 14, cy + sin(ang) * 14);
    rotate(ang);
    rectMode(CENTER);
    rect(0, 0, 8, 6, 2);
    popMatrix();
  }
  ellipse(cx, cy, 20, 20);
  fill(hover ? color(60, 66, 84) : color(30, 33, 42));
  ellipse(cx, cy, 8, 8);
  popStyle();
}

void drawAudioSettingsPanel() {
  pushStyle();
  noStroke();
  fill(0, 175);
  rect(0, 0, GAME_W, GAME_H);

  float px = (GAME_W - AUDIO_PANEL_W) / 2;
  float py = (GAME_H - AUDIO_PANEL_H) / 2;
  fill(12, 14, 18);
  stroke(255);
  strokeWeight(5);
  rect(px, py, AUDIO_PANEL_W, AUDIO_PANEL_H, 8);

  fill(120, 200, 255);
  noStroke();
  textAlign(LEFT, TOP);
  textSize(32);
  text("音訊與遊戲設定", px + 50, py + 28);

  drawAudioVolumeRow(BGM_CHANNEL, "背景音樂 BGM", px, py + 90);
  drawAudioVolumeRow(SFX_CHANNEL, "操作音效 SFX", px, py + 280);

  float actionY = py + 535;
  drawUTButton("重新開始", px + 50, actionY, 210, 56, color(255, 140, 60));
  drawUTButton("關閉", px + AUDIO_PANEL_W - 225, actionY, 175, 56, color(160));
  popStyle();
}

void drawAudioVolumeRow(int channel, String label, float x, float y) {
  float volume = audioVolume[channel];
  float sliderW = AUDIO_PANEL_W - 120;
  fill(220);
  noStroke();
  textAlign(LEFT, TOP);
  textSize(24);
  text(label + "  " + round(volume * 100) + "%", x + 50, y);

  fill(50, 56, 70);
  stroke(180);
  strokeWeight(2);
  rect(x + 60, y + 50, sliderW, 24, 12);
  noStroke();
  fill(90, 205, 130);
  rect(x + 60, y + 50, sliderW * volume, 24, 12);
  fill(255);
  stroke(30);
  ellipse(x + 60 + sliderW * volume, y + 62, 34, 34);

  drawUTButton(volume == 0 ? "取消靜音" : "靜音", x + 50, y + 95, 175, 60, color(255, 190, 60));
  drawUTButton("音量 -10%", x + 245, y + 95, 165, 60, color(120, 200, 255));
  drawUTButton("音量 +10%", x + 425, y + 95, 165, 60, color(120, 200, 255));
}

boolean handleAudioSettingsMousePressed() {
  if (mouseButton != LEFT || !canOpenBackpack()) return false;

  float[] r = audioSettingsIconRect();
  if (overBtn(r[0], r[1], r[2], r[3])) {
    toggleAudioSettings();
    return true;
  }
  if (!audioSettingsOpen) return false;

  float px = (GAME_W - AUDIO_PANEL_W) / 2;
  float py = (GAME_H - AUDIO_PANEL_H) / 2;
  float actionY = py + 535;

  if (overBtn(px + 50, actionY, 210, 56)) {
    playSFX(SFX_CLICK);
    audioSettingsOpen = false;
    draggingAudioChannel = NO_AUDIO_CHANNEL;
    restartNewRun();
    return true;
  }

  if (overBtn(px + AUDIO_PANEL_W - 225, actionY, 175, 56)) {
    toggleAudioSettings();
    return true;
  }

  for (int channel = BGM_CHANNEL; channel <= SFX_CHANNEL; channel++) {
    float y = py + 90 + 190 * channel;
    if (overBtn(px + 42, y + 32, AUDIO_PANEL_W - 84, 56)) {
      draggingAudioChannel = channel;
      handleAudioSettingsMouseDragged();
      playSFX(SFX_CLICK);
      break;
    }

    float volume = audioVolume[channel];
    if (overBtn(px + 50, y + 95, 175, 60)) {
      setAudioVolume(channel, volume > 0 ? 0 : lastNonZeroVolume[channel]);
    } else if (overBtn(px + 245, y + 95, 165, 60)) {
      setAudioVolume(channel, (round(volume * 100) - 10) / 100.0);
    } else if (overBtn(px + 425, y + 95, 165, 60)) {
      setAudioVolume(channel, (round(volume * 100) + 10) / 100.0);
    } else {
      continue;
    }
    playSFX(SFX_CLICK);
    break;
  }
  return true;
}

boolean handleAudioSettingsMouseDragged() {
  if (!audioSettingsOpen || draggingAudioChannel == NO_AUDIO_CHANNEL) return false;
  float sliderX = (GAME_W - AUDIO_PANEL_W) / 2 + 60;
  setAudioVolume(draggingAudioChannel, (vMouseX - sliderX) / (AUDIO_PANEL_W - 120));
  return true;
}

boolean handleAudioSettingsMouseReleased() {
  if (draggingAudioChannel == NO_AUDIO_CHANNEL) return false;
  draggingAudioChannel = NO_AUDIO_CHANNEL;
  return true;
}
