# 不具合 #1: 起動すると 5" 画面に Armbian の画面が出る

## 症状

電源投入後、KlipperScreen ではなく

- Armbian のログインプロンプト（`bigtreetech-cb2 login:`）
- または Armbian の初期セットアップ画面（root パスワード設定 / 一般ユーザ作成を促される）
- または黒画面にカーネルログが流れて止まる

が 5" タッチスクリーンに表示される。

## 結論を先に

**ほぼ確実に「意図した OS が起動していない」か「KlipperScreen が起動できていない」の
どちらかです。** 前者が圧倒的に多く、その原因の大半は
**microSD と eMMC の二重ブート問題**です。

---

## 原因 A: eMMC 側の古い OS が起動している（最頻出）

CB2 は **32GB eMMC を内蔵**しています。
microSD に `CB2-1017.img` を焼いても、**eMMC に別の OS が残っていると
そちらが優先的に起動する**ことがあります。

BTT 公式の注意書き:

> - eMMC から起動するときは microSD を挿さないこと
> - microSD から起動するときは eMMC のデータを消すこと

### 切り分け

SSH または画面上のコンソールで:

```bash
uname -a
cat /etc/armbian-release 2>/dev/null
lsblk
df -h /
```

- `df -h /` のルートが **`/dev/mmcblk1p1`** 系 → **eMMC から起動している**
- `df -h /` のルートが **`/dev/mmcblk0p1`** 系 → microSD から起動している

（デバイス番号は世代で入れ替わることがあるため、`lsblk` でサイズも併せて確認する。
CB2 の eMMC は約 32GB、SD は挿したカードの容量）

### 対処

**パターン1: microSD 運用にしたい場合 → eMMC を消す**

SD 起動できているなら:

```bash
sudo mkfs /dev/mmcblk1
# y で確定
```

SD 起動すらできない（eMMC が勝つ）なら:

- **CB2 基板上の SW1 を押しながら電源投入**
  → eMMC の信号線が GND に落ち、SoC が eMMC を認識しなくなるので SD から起動する
  → 起動したら上記 `mkfs` で消す
- または Windows で **RKDevTool → `Advanced Function` → `EraseAll`**

**パターン2: eMMC 運用にしたい場合 → microSD を抜く**

書き込み後に SD を挿しっぱなしにしていないか確認。**抜いて再起動。**

---

## 原因 B: `minimal` イメージを焼いてしまっている

BTT 公式リリースには 2 種類あります。

| イメージ | 中身 |
| --- | --- |
| `CB2_Debian*_Klipper_*.img.xz` | Klipper / Mainsail / KlipperScreen 一式入り。ユーザ `biqu` あり |
| `CB2_Debian*_minimal_*.img.xz` | **素の Armbian**。root のみ。初回起動時にユーザ作成を促される |

**`minimal` は「起動後にコンソールでユーザを作らせる」= まさに Armbian の画面が出ます。**

### 切り分け

- `biqu` / `biqu` でログインできない → minimal の可能性が高い
- `ls ~/klipper` が存在しない → Klipper 未導入 = minimal

### 対処

SIBOOR の `CB2-1017.img.xz`、または BTT の `..._Klipper_...img.xz` を焼き直す。

---

## 原因 C: KlipperScreen が起動していない（OS は正しい）

OS は正しく `CB2-1017` だが、KlipperScreen のサービスが落ちて
下地の TTY コンソールが見えている状態。

### 切り分け

```bash
systemctl status KlipperScreen
journalctl -u KlipperScreen -n 100 --no-pager
```

よくある原因:

| ログの傾向 | 原因 | 対処 |
| --- | --- | --- |
| `Cannot open display` / X が起動しない | 画面 overlay の不一致 | `/boot/armbianEnv.txt` の `overlays=hdmi` を確認 |
| Moonraker への接続待ちでループ | Klipper が `printer.cfg` エラーで起動していない | 先に `printer.cfg` を通す（04 章） |
| そもそもサービスが無い | KlipperScreen 未導入（minimal イメージ） | 原因 B へ |

### 画面設定の再確認

`/boot/armbianEnv.txt`:

```ini
overlays=hdmi
```

- 本キットの画面は **BTT HDMI5 Touch Screen（HDMI 接続 + USB タッチ）**
- `dsi` や `tft_35` になっていたら `hdmi` に直す
- **overlays 行は 1 行しか効かない。** 複数書いてあると最後の行だけが効く

`/boot/system.cfg`:

```ini
ks_src="HDMI-1"
ks_angle="normal"
```

コネクタ名は実機で確認:

```bash
ls /sys/class/drm/
# card0-HDMI-A-1 などが表示される
```

変更後は `sudo reboot`。

---

## 原因 D: HDMI 出力自体が出ていない

Dr. Klipper Wiki には **「MANTA M8P V2 上で HDMI を正しく設定してもどの出力にも
映像が出ない」** という報告があります（BTT 純正 CB2 イメージ v1.0.5.1 / 2024-06-19 世代）。

### 切り分けと対処

- **CB2 モジュール上の micro-HDMI に直接挿しているか確認**
  （M8P ベースボード側の HDMI0/HDMI1 ではなく、CB2 本体の micro-HDMI を使う配線が
  SIBOOR の配線図の構成）
- HDMI ケーブル / 変換アダプタを交換して切り分け
- 解像度が合わないだけの可能性もあるので `/boot/armbianEnv.txt` に追記して試す:

```ini
extraargs=video=HDMI-A-1:800x480-24@60
```

（HDMI5 の解像度は 800x480）

- **SIBOOR の `CB2-1017.img` は HDMI5 前提で調整済み**なので、
  純正イメージで映らなくても SIBOOR イメージなら映る、というケースがある

---

## 再発防止のためのチェックリスト

書き込み直後、電源を入れる前に必ず確認:

- [ ] **焼き先はどっちか意識している**（SD か eMMC か）
- [ ] SD 運用なら **eMMC を消した**
- [ ] eMMC 運用なら **SD を抜いた**
- [ ] 焼いたのは `minimal` ではなく **Klipper 入りイメージ**
- [ ] `armbianEnv.txt` の `overlays=hdmi`
- [ ] Raspberry Pi Imager の**カスタマイズ設定を使っていない**
- [ ] 電源投入 10 秒後に **青 LED 点灯 + 緑 LED 点滅**を確認

---

## 参考

- [BTT CB2 Wiki — Flashing the System / Precautions](https://bttwiki.com/CB2.html)
- [Dr. Klipper Wiki — BTT Pi2 CB2 Image Probleme](https://drklipper.de/doku.php?id=klipper_faq:sbcs:btt_pi2_cb2_image_probleme)
