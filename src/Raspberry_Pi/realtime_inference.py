# 25/8/12 リアルタイム推論ができる、
# 25/8/12 config.yamlの季語のキーワードとクラスを、検出したものだけ表示する。（季語のキーワードに入っていないものもクラスだけ表示する）
# 25/8/12 noise_gainでゲイン調整ができる。
# 25/8/12 mqttでotamaポートに推論結果をパブリッシュする。
# 25/8/14 イベントを検出した時だけ、音の周波数を圧縮して振動スピーカを振動させる。

import os
import sys
import time
import argparse
import threading
import numpy as np
import torch
import sounddevice as sd
from scipy.fft import rfft, irfft
from scipy.signal import resample
import yaml
from datetime import datetime
import paho.mqtt.client as mqtt  # ← MQTT追加

sys.path.insert(1, os.path.join(sys.path[0], '../utils'))
from utilities import get_filename
from models import *
from pytorch_utils import move_data_to_device
import config

# ======== 引数 ========
parser = argparse.ArgumentParser(description="Realtime audio tagging with MQTT publish + vibration playback")
parser.add_argument('--model_type', type=str, default='Cnn14')
parser.add_argument('--checkpoint_path', type=str, default='Cnn14_mAP=0.431.pth')
parser.add_argument('--interval', type=float, default=0.5)
parser.add_argument('--window', type=float, default=2.0)
parser.add_argument('--config_path', type=str, default='config.yaml')
parser.add_argument('--mqtt_broker', type=str, default='localhost', help='MQTT broker address')
parser.add_argument('--mqtt_port', type=int, default=1883, help='MQTT broker port')
parser.add_argument('--mqtt_topic', type=str, default='panns/detection', help='MQTT topic')
parser.add_argument('--cooldown', type=float, default=1.5, help='seconds to skip re-triggering playback')
args = parser.parse_args()

# ======== パラメータ ========
sample_rate = 32000
score_threshold = 0.3
device = torch.device('cuda') if torch.cuda.is_available() else torch.device('cpu')
window_samples = int(args.window * sample_rate)
audio_buffer = np.zeros(window_samples, dtype=np.float32)
labels = config.labels

# ======== ノイズ抑制用のゲイン設定 ========
noise_gain = 1.0

# ======== YAML読み込み ========
try:
    with open(args.config_path, "r") as f:
        config_yaml = yaml.safe_load(f)
    target_keywords_raw = config_yaml.get("target_keywords", {})
    if not target_keywords_raw:
        print("⚠️ No target_keywords specified in config.yaml")
        sys.exit(1)
except Exception as e:
    print(f"❌ Failed to load config.yaml: {e}")
    sys.exit(1)

target_keywords = []
all_keyword_classes = set()
for keyword, settings in target_keywords_raw.items():
    enabled = settings.get("enabled", False)
    classes = settings.get("classes", [])
    target_keywords.append({
        "keyword": keyword,
        "enabled": enabled,
        "classes": classes
    })
    all_keyword_classes.update(classes)

print("🎯 Loaded target keywords:")
for kw in target_keywords:
    print(f"  🔸 {kw['keyword']} ({'ON' if kw['enabled'] else 'OFF'}): {kw['classes']}")

# ======== モデルロード ========
Model = globals()[args.model_type]
model = Model(sample_rate=sample_rate, window_size=1024, hop_size=320,
              mel_bins=64, fmin=50, fmax=14000, classes_num=config.classes_num)

checkpoint = torch.load(args.checkpoint_path, map_location=device)
model.load_state_dict(checkpoint['model'])
model.to(device)
model.eval()
print(f"✅ Model loaded: {args.model_type} on {'GPU' if torch.cuda.is_available() else 'CPU'}")

# ======== MQTTクライアント設定 ========
mqtt_client = mqtt.Client()
try:
    mqtt_client.connect(args.mqtt_broker, args.mqtt_port, 60)
    mqtt_client.loop_start()
    print(f"📡 Connected to MQTT broker {args.mqtt_broker}:{args.mqtt_port}")
except Exception as e:
    print(f"❌ MQTT connection failed: {e}")
    sys.exit(1)

def mqtt_publish_event(event_name, scores_dict):
    """Publish detection result via MQTT"""
    import json
    payload = {
        "timestamp": datetime.now().strftime('%Y-%m-%d %H:%M:%S'),
        "event": event_name,
        "scores": scores_dict
    }
    mqtt_client.publish(args.mqtt_topic, json.dumps(payload))
    print(f"📤 MQTT published: {payload}")

# ======== フィルタ関数（20Hz〜20kHz → 0〜200Hz 圧縮） ========
def compress_to_200hz(audio, sample_rate=32000):
    spectrum = rfft(audio)
    freqs = np.linspace(0, sample_rate / 2, len(spectrum))
    mask = (freqs >= 20) & (freqs <= 20000)
    human_part = spectrum[mask]
    target_bins = int(len(spectrum) * 400 / (sample_rate / 2))  # 0〜200Hzに相当するビン数
    compressed_spectrum = np.zeros_like(spectrum, dtype=np.complex64)
    compressed_part = resample(human_part, target_bins)
    compressed_spectrum[:target_bins] = compressed_part
    low_freq_audio = irfft(compressed_spectrum)

    # 長さ合わせ
    if len(low_freq_audio) < len(audio):
        low_freq_audio = np.pad(low_freq_audio, (0, len(audio) - len(low_freq_audio)))
    else:
        low_freq_audio = low_freq_audio[:len(audio)]

    # 正規化（安全）
    peak = np.max(np.abs(low_freq_audio))
    if peak > 0:
        low_freq_audio = (low_freq_audio / peak).astype(np.float32)
    else:
        low_freq_audio = low_freq_audio.astype(np.float32)
    return low_freq_audio

# ======== “検出時だけ” 再生するための仕組み ========
_play_lock = threading.Lock()
_is_playing = False
_last_play_ts = 0.0

def _play_worker(waveform_1ch: np.ndarray):
    """別スレッドで短い波形を再生"""
    global _is_playing
    try:
        # 2秒程度なら sd.play で十分安定（8秒問題は超長尺時に出やすい）
        sd.play(waveform_1ch, sample_rate)
        sd.wait()
    finally:
        with _play_lock:
            _is_playing = False

def trigger_vibration_playback(raw_window: np.ndarray):
    """検出時にだけ、最新ウィンドウを低域圧縮して再生"""
    global _is_playing, _last_play_ts
    now = time.time()
    with _play_lock:
        # クールダウン中や再生中ならスキップ
        if _is_playing or (now - _last_play_ts) < args.cooldown:
            return
        _is_playing = True
        _last_play_ts = now

    # 入力正規化 → 圧縮 → クリップ
    if raw_window.size == 0:
        with _play_lock:
            _is_playing = False
        return
    w = raw_window.astype(np.float32, copy=True)
    max_val = np.max(np.abs(w))
    if max_val > 0:
        w = w / max_val
    w = np.clip(w * noise_gain, -1.0, 1.0)

    vib = compress_to_200hz(w, sample_rate=sample_rate)

    # 別スレッドで非同期再生（推論ループを止めない）
    t = threading.Thread(target=_play_worker, args=(vib,), daemon=True)
    t.start()

# ======== マイクコールバック ========
def audio_callback(indata, frames, time_info, status):
    global audio_buffer
    if status:
        print(f"⚠️ Audio input status: {status}")
    mono = indata[:, 0]
    # 最新データを右端に積むリングバッファ
    shift = len(mono)
    if shift >= len(audio_buffer):
        audio_buffer[:] = mono[-len(audio_buffer):]
    else:
        audio_buffer[:-shift] = audio_buffer[shift:]
        audio_buffer[-shift:] = mono

# ======== 推論ループ ========
try:
    with sd.InputStream(samplerate=sample_rate, channels=1, callback=audio_callback):
        print("🎤 Listening... Press Ctrl+C to stop.")
        while True:
            # 推論用にバッファをコピー
            waveform = np.copy(audio_buffer)

            # 前処理（正規化＋ゲイン）
            max_val = np.max(np.abs(waveform))
            if max_val > 0:
                waveform = waveform / max_val
            waveform = np.clip(waveform * noise_gain, -1.0, 1.0)

            # 推論
            x = waveform[None, :]
            x = move_data_to_device(x, device)
            with torch.no_grad():
                start = time.time()
                output_dict = model(x, None)
                elapsed = time.time() - start

            clipwise_output = output_dict['clipwise_output'].data.cpu().numpy()[0]
            print(f"\n🕒 Inference (last {args.window:.1f}s), took {elapsed:.3f}s")

            detected_any = False

            # 指定キーワード群の検出
            for kw in target_keywords:
                if not kw["enabled"]:
                    continue
                class_list = kw["classes"]
                scores = {}
                for label in class_list:
                    if label in labels:
                        idx = labels.index(label)
                        scores[label] = float(clipwise_output[idx])

                if scores and max(scores.values()) >= score_threshold:
                    print(f"🟢 Detected keyword: '{kw['keyword']}' {scores}")
                    mqtt_publish_event(kw['keyword'], scores)

                    # ★ 検出時のみ振動再生をトリガ
                    trigger_vibration_playback(np.copy(audio_buffer))
                    detected_any = True
                    break

            # その他クラス
            if not detected_any:
                other_scores = {}
                for idx, score in enumerate(clipwise_output):
                    label = labels[idx]
                    if label not in all_keyword_classes and score >= score_threshold:
                        other_scores[label] = float(score)

                if other_scores:
                    print(f"🔎 Detected other classes: {other_scores}")
                    mqtt_publish_event("other", other_scores)
                    # ★ 「other」でも振動したいならコメント解除
                    # trigger_vibration_playback(np.copy(audio_buffer))
                else:
                    print("🚫 検出なし")

            time.sleep(args.interval)

except KeyboardInterrupt:
    print("\n🛑 Stopped by user.")
finally:
    mqtt_client.loop_stop()
    mqtt_client.disconnect()