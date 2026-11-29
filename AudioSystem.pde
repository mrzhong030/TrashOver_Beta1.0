// ============================================
// AudioSystem.pde - 戰鬥背景音樂與音量設定系統（支援漸進漸退）
// 進入戰鬥時平滑淡入（Fade In），離開戰鬥時平滑淡出後停止（Fade Out）
// 預設背景音量 0.25，支援背包格左側「設定」按鈕調整音量與靜音
// ============================================

import javax.sound.sampled.*;
import java.io.File;

Clip combatClip = null;
FloatControl gainControl = null;
boolean audioInitialized = false;
boolean audioPlayable = false;
boolean audioWarned = false;

// 使用者設定的目標背景音樂音量（0.0 ~ 1.0）：預設 0.25 為柔和背景音量
float bgmVolume = 0.25;
float lastNonZeroVolume = 0.25;

// 漸進漸退倍率（0.0 = 完全靜音 / 尚未淡入，1.0 = 達目標音量）
float currentFade = 0.0;
float fadeStep = 1; // 每幀變化量（60fps 下約 0.67 秒完成完整淡入或淡出）

boolean audioSettingsOpen = false;
boolean draggingVolumeSlider = false;

void initAudioSystem() {
  if (audioInitialized) return;
  audioInitialized = true;

  File wavFile = new File(sketchPath("data/Pixel_Combat_Loop.wav"));
  File mp3File = new File(sketchPath("data/Pixel_Combat_Loop.mp3"));
  File target = wavFile.exists() ? wavFile : (mp3File.exists() ? mp3File : null);

  if (target == null) {
    println("AudioSystem: 找不到 data/Pixel_Combat_Loop.wav 或 .mp3，目前以靜音模式運行");
    return;
  }

  try {
    AudioInputStream ais = javax.sound.sampled.AudioSystem.getAudioInputStream(target);
    AudioFormat baseFormat = ais.getFormat();

    if (baseFormat.getEncoding() != AudioFormat.Encoding.PCM_SIGNED) {
      AudioFormat decodedFormat = new AudioFormat(
        AudioFormat.Encoding.PCM_SIGNED,
        baseFormat.getSampleRate(),
        16,
        baseFormat.getChannels(),
        baseFormat.getChannels() * 2,
        baseFormat.getSampleRate(),
        false
      );
      ais = javax.sound.sampled.AudioSystem.getAudioInputStream(decodedFormat, ais);
    }

    combatClip = javax.sound.sampled.AudioSystem.getClip();
    combatClip.open(ais);

    if (combatClip.isControlSupported(FloatControl.Type.MASTER_GAIN)) {
      gainControl = (FloatControl) combatClip.getControl(FloatControl.Type.MASTER_GAIN);
    }

    audioPlayable = true;
    currentFade = 0.0;
    applyEffectiveVolume();
    println("AudioSystem: 載入音檔成功 -> " + target.getName() + "（已啟用漸進漸退）");
  } catch (Throwable t) {
    audioPlayable = false;
    combatClip = null;
    gainControl = null;
    println("AudioSystem: 音檔無法由 Java 原生解碼（建議轉 .wav），目前靜音退回: " + t.getMessage());
  }
}

// 計算目前實際生效音量（設定音量 * 漸進漸退倍率）
float getEffectiveVolume() {
  return constrain(bgmVolume * currentFade, 0.0, 1.0);
}

void applyEffectiveVolume() {
  if (!audioPlayable || combatClip == null || gainControl == null) return;
  try {
    float eff = getEffectiveVolume();
    float minG = gainControl.getMinimum();
    float maxG = gainControl.getMaximum();
    float dB;
    if (eff <= 0.0001) {
      dB = minG;
    } else {
      float mapped = (float)(20.0 * Math.log10(eff));
      dB = constrain(mapped, max(minG, -48.0), maxG);
    }
    gainControl.setValue(dB);
  } catch (Throwable t) {
    // 忽略部分裝置不支援即時調整增益的例外
  }
}

void syncCombatBGMState() {
  if (!audioInitialized) {
    initAudioSystem();
  }

  boolean inCombat = (gameState == 1);

  if (inCombat) {
    // 漸進（Fade In）
    currentFade = min(1.0, currentFade + fadeStep);
    applyEffectiveVolume();

    if (!audioPlayable || combatClip == null) return;
    try {
      if (!combatClip.isRunning()) {
        combatClip.setFramePosition(0);
        combatClip.loop(Clip.LOOP_CONTINUOUSLY);
      }
    } catch (Throwable t) {
      if (!audioWarned) {
        println("AudioSystem: 播放背景音樂失敗，已安全略過: " + t.getMessage());
        audioWarned = true;
      }
    }
  } else {
    // 漸退（Fade Out）：先平滑把 currentFade 降到 0，再停止播放
    if (currentFade > 0.0001) {
      currentFade = max(0.0, currentFade - fadeStep);
      applyEffectiveVolume();
    } else {
      currentFade = 0.0;
      stopCombatBGM();
    }
  }
}

void stopCombatBGM() {
  if (combatClip == null) return;
  try {
    if (combatClip.isRunning()) {
      combatClip.stop();
    }
  } catch (Throwable t) {
    // 忽略停止例外
  }
}

void setBGMVolume(float v) {
  bgmVolume = constrain(v, 0.0, 1.0);
  if (bgmVolume > 0.001) {
    lastNonZeroVolume = bgmVolume;
  }
  applyEffectiveVolume();
}

void toggleMuteBGM() {
  if (bgmVolume > 0.001) {
    setBGMVolume(0.0);
  } else {
    setBGMVolume(lastNonZeroVolume > 0.001 ? lastNonZeroVolume : 0.25);
  }
}

float[] audioSettingsIconRect() {
  return new float[]{GAME_W - 154, GAME_H - 78, 64, 64};
}

void toggleAudioSettings() {
  audioSettingsOpen = !audioSettingsOpen;
  if (!audioSettingsOpen) {
    draggingVolumeSlider = false;
  }
}

float[] volumeSliderRect(float px, float py, float pw) {
  float sx = px + 60;
  float sy = py + 150;
  float sw = pw - 120;
  float sh = 24;
  return new float[]{sx, sy, sw, sh};
}

void drawAudioSettingsOverlay() {
  if (!canOpenBackpack()) {
    audioSettingsOpen = false;
    draggingVolumeSlider = false;
    return;
  }

  drawAudioSettingsIcon();
  if (audioSettingsOpen) {
    drawAudioSettingsPanel();
  }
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

  float pw = 760, ph = 420;
  float px = (GAME_W - pw) / 2.0;
  float py = (GAME_H - ph) / 2.0;

  fill(12, 14, 18);
  stroke(255);
  strokeWeight(5);
  rect(px, py, pw, ph, 8);

  fill(120, 200, 255);
  noStroke();
  textAlign(LEFT, TOP);
  textSize(32);
  text("音訊設定（戰鬥背景音樂）", px + 50, py + 32);

  fill(220);
  textSize(24);
  String statusHint = audioPlayable
    ? ("戰鬥 BGM 音量：" + int(bgmVolume * 100) + "%（戰鬥漸進漸退中）")
    : ("戰鬥 BGM 音量：" + int(bgmVolume * 100) + "%（目前靜音退回；建議放入 .wav）");
  text(statusHint, px + 50, py + 95, pw - 100, 45);

  float[] sr = volumeSliderRect(px, py, pw);
  float sx = sr[0], sy = sr[1], sw = sr[2], sh = sr[3];

  fill(50, 56, 70);
  stroke(180);
  strokeWeight(2);
  rect(sx, sy, sw, sh, 12);

  float fillW = sw * bgmVolume;
  noStroke();
  fill(90, 205, 130);
  rect(sx, sy, fillW, sh, 12);

  float knobX = sx + fillW;
  float knobY = sy + sh / 2.0;
  fill(255);
  stroke(30);
  strokeWeight(3);
  ellipse(knobX, knobY, 34, 34);

  float btnY = py + 245;
  float btnH = 72;
  String muteLabel = (bgmVolume <= 0.001) ? "取消靜音" : "靜音";
  drawUTButton(muteLabel, px + 50, btnY, 175, btnH, color(255, 190, 60));
  drawUTButton("音量 -10%", px + 245, btnY, 165, btnH, color(120, 200, 255));
  drawUTButton("音量 +10%", px + 425, btnY, 165, btnH, color(120, 200, 255));
  drawUTButton("關閉", px + pw - 225, py + ph - 95, 175, 68, color(160));

  popStyle();
}

void updateAudioVolumeFromMouseX(float mx, float px, float pw) {
  float[] sr = volumeSliderRect(px, 0, pw);
  float ratio = (mx - sr[0]) / sr[2];
  setBGMVolume(ratio);
}

boolean handleAudioSettingsMousePressed() {
  if (mouseButton != LEFT) return false;
  if (!canOpenBackpack()) return false;

  if (!audioSettingsOpen) {
    float[] r = audioSettingsIconRect();
    if (overBtn(r[0], r[1], r[2], r[3])) {
      toggleAudioSettings();
      return true;
    }
    return false;
  }

  float pw = 760, ph = 420;
  float px = (GAME_W - pw) / 2.0;
  float py = (GAME_H - ph) / 2.0;

  float[] r = audioSettingsIconRect();
  if (overBtn(px + pw - 225, py + ph - 95, 175, 68) || overBtn(r[0], r[1], r[2], r[3])) {
    toggleAudioSettings();
    return true;
  }

  float[] sr = volumeSliderRect(px, py, pw);
  if (overBtn(sr[0] - 18, sr[1] - 18, sr[2] + 36, sr[3] + 36)) {
    draggingVolumeSlider = true;
    updateAudioVolumeFromMouseX(vMouseX, px, pw);
    return true;
  }

  float btnY = py + 245;
  float btnH = 72;
  if (overBtn(px + 50, btnY, 175, btnH)) {
    toggleMuteBGM();
    return true;
  }
  if (overBtn(px + 245, btnY, 165, btnH)) {
    setBGMVolume(bgmVolume - 0.1);
    return true;
  }
  if (overBtn(px + 425, btnY, 165, btnH)) {
    setBGMVolume(bgmVolume + 0.1);
    return true;
  }

  return true;
}

boolean handleAudioSettingsMouseDragged() {
  if (!audioSettingsOpen || !draggingVolumeSlider) return false;
  float pw = 760;
  float px = (GAME_W - pw) / 2.0;
  updateAudioVolumeFromMouseX(vMouseX, px, pw);
  return true;
}

boolean handleAudioSettingsMouseReleased() {
  if (!draggingVolumeSlider) return false;
  draggingVolumeSlider = false;
  return true;
}
