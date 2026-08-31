# 起動ロゴが SIBOOR から Armbian に変わる

`apt full-upgrade` を実行すると、起動時のロゴが SIBOOR のものから
Armbian のものへ置き換わる。**2026-08-23 に 1 台目で実際に発生した。**

## 原因

`/usr/share/plymouth/themes/armbian/watermark.png` は
**`armbian-plymouth-theme` パッケージの所有物**で、更新のたびに上書きされる。
SIBOOR はこのファイルを自社ロゴへ差し替えた状態でイメージを配布しているため、
パッケージが更新されると差し替えぶんが失われる。

`/etc/os-release` の表示が変わるのは別件で、`base-files` の入れ替えによる。
詳しくは [`tr_armbian_console.md`](tr_armbian_console.md) を参照。

## 対処 — 独立したテーマを作る

**`armbian` テーマを直接書き換えても、次の更新でまた消える。**
`siboor` という別テーマを作り、`/etc/plymouth/plymouthd.conf` の `Theme=` を
そちらへ向ける。パッケージが触らない場所なので更新に耐える。

[`../assets/siboor-splash.sh`](../assets/siboor-splash.sh) がこれを行う。
[`../assets/siboor-watermark.png`](../assets/siboor-watermark.png) と
同じディレクトリへ置いて実行する。

```
scp Firmware_Setup/assets/siboor-watermark.png \
    Firmware_Setup/assets/siboor-splash.sh <PRINTER_IP>:~/
ssh <PRINTER_IP> -t 'sudo bash ~/siboor-splash.sh'
```

再起動で反映される。戻すときは `--revert` を付ける。
`Theme=armbian` へ戻し、`siboor` テーマを削除する。
`plymouthd.conf` の元ファイルは `.bak-siboor` として保存される。

## 罠 1 — ロゴの寸法と配置設定は対で決まっている

`.plymouth` の `WatermarkVerticalAlignment` / `WatermarkXOffset` / `WatermarkYOffset` は
**元のロゴの寸法に合わせて調整されている。画像だけ差し替えると位置が破綻する。**

`armbian-plymouth-theme 26.8.1` は横長ロゴ 333x50 向けに `WatermarkYOffset=-100` を持つ。
SIBOOR ロゴは **261x360 の縦長**なので、この設定のままだと
800x480 の画面（BTT HDMI5）で上端が 40px はみ出す。
スクリプトは `WatermarkVerticalAlignment=.5` / `WatermarkYOffset=0` の中央配置へ直している。

**plymouth の two-step モジュールは watermark を拡縮しない。** 原寸で描かれる。

## 罠 2 — `update-initramfs -u` を忘れると反映されない

テーマは initramfs へ埋め込まれる。ファイルを置いただけでは起動画面は変わらない。
スクリプトはこれを実行する。

## 罠 3 — 消えたあとでは元のロゴを取得できない

**SIBOOR ロゴは同社の派生イメージにしか入っていない。**
更新で上書きされると、どこからも入手できなくなる。

`Firmware_Setup/assets/siboor-watermark.png` は
`armbian-plymouth-theme 24.5.1` の段階で救出したコピー。
**イメージを更新する前に `/usr/share/plymouth/themes/` を丸ごと控えておくこと。**

## 適用状況

2026-08-23 に 1 台目・2 台目の両方へ適用し、表示を確認済み。
両機とも `Theme=siboor`、ロゴの md5 は `2596d801...` で一致。
