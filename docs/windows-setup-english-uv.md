# Windows環境構築(英語のみ/uv)

このドキュメントは、実際に実行した Windows 上の英語専用環境構築手順をまとめたものです。
中国語推論は行わない前提です。

## 前提
- Windows
- `uv` が利用可能
- Python 3.10 (uv が管理する 3.10 を利用)

## 重要な制約
- `WeTextProcessing` と `pynini` は Windows でのビルドが難しく、`uv add` だけでは導入できません。
- そのため、この構成では **英語のみ** で推論します。
- 中国語を入力すると `tts/infer_cli.py` が例外を出します。

## 実際に行った手順
1) uv のプロジェクト初期化
```
uv init --bare --name megatts3 --python 3.10
```

2) Windows 用の依存リストを用意
- `requirements.windows.txt` を作成し、英語専用で動くように調整しました。
- `WeTextProcessing` と `pynini` は除外しています。

3) 依存のインストール
```
uv add -r requirements.windows.txt -p 3.10
```

この実行で以下が作成/更新されます。
- `.venv`
- `pyproject.toml`
- `uv.lock`

## 推論実行例(英語のみ)
```
uv run python tts/infer_cli.py --input_wav "assets/English_prompt.wav" --input_text "Your English text here." --output_dir ./gen
```

Gradio UI:
```
uv run python tts/gradio_api.py
```

## 補足
- 参照音声と同名の `.npy` が必須です(例: `A.wav` と `A.npy`)。
- `.wav` 以外の入力を扱う場合は `ffmpeg` が必要になることがあります。
- 中国語対応を有効にしたい場合は、WSL2+uv か conda 併用を推奨します。
