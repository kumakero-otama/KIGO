import numpy as np
import sounddevice as sd
from scipy.fft import rfft, irfft
from scipy.signal import resample

# === 設定 ===
sample_rate = 44100
block_size = 4096
channels = 1

# ✅ フィルタON/OFFを切り替える変数
filter_enabled = True  # ← FalseにするとフィルタOFF（生音出力）

# ✅ 無音検出しきい値（小さすぎる音＝ノイズとみなして止める）
silence_threshold = 0.02

# === コールバック関数 ===
def callback(indata, outdata, frames, time, status):
    if status:
        pass  # 軽量化のためprint省略

    # 🎧 入力（モノラル）
    audio = indata[:, 0]

    # ✅ 無音なら出力ゼロにしてHapStak振動停止
    if np.max(np.abs(audio)) < silence_threshold:
        outdata[:] = np.zeros((frames, 1), dtype=np.float32)
        return

    if filter_enabled:
        # ===== 20Hz〜20kHz → 0〜200Hz に圧縮 =====
        spectrum = rfft(audio)
        freqs = np.linspace(0, sample_rate / 2, len(spectrum))

        # 可聴域だけ抽出
        mask = (freqs >= 20) & (freqs <= 20000)
        human_part = spectrum[mask]

        # 圧縮：0〜200Hz相当のビン数を計算
        target_bins = int(len(spectrum) * 400 / (sample_rate / 2))
        compressed_spectrum = np.zeros_like(spectrum, dtype=np.complex64)
        compressed_part = resample(human_part, target_bins)
        compressed_spectrum[:target_bins] = compressed_part

        # IFFTで再構成
        low_freq_audio = irfft(compressed_spectrum)

        # 長さ調整
        if len(low_freq_audio) < len(audio):
            low_freq_audio = np.pad(low_freq_audio, (0, len(audio) - len(low_freq_audio)))
        else:
            low_freq_audio = low_freq_audio[:len(audio)]

        # 微小ノイズ除去（0.01未満の値を0に）
        # low_freq_audio[np.abs(low_freq_audio) < 0.01] = 0

        # 正規化（振幅調整）
        if np.max(np.abs(low_freq_audio)) > 0:
            low_freq_audio = low_freq_audio / np.max(np.abs(low_freq_audio))

        # 出力
        outdata[:] = low_freq_audio.reshape(-1, 1)
    else:
        # フィルタOFF：マイク音そのまま出力
        outdata[:] = audio.reshape(-1, 1)

# === ストリーム起動 ===
with sd.Stream(
    samplerate=sample_rate,
    blocksize=block_size,
    latency='high',
    channels=channels,
    dtype='float32',
    callback=callback
):
    print(f"🎤 USBマイク → HapStak （フィルタ {'ON' if filter_enabled else 'OFF'}）")
    print("Ctrl+Cで停止")
    while True:
        pass
