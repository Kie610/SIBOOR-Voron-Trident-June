#!/bin/bash
# SIBOOR 起動ロゴを独立テーマとして導入する。
# armbian テーマ自体は触らないので、armbian-plymouth-theme の更新で消えない。
#   導入: sudo bash siboor-splash.sh
#   戻す: sudo bash siboor-splash.sh --revert
set -e
SRC=/usr/share/plymouth/themes/armbian
DST=/usr/share/plymouth/themes/siboor
CONF=/etc/plymouth/plymouthd.conf
WM="$(cd "$(dirname "$0")" && pwd)/siboor-watermark.png"

[ "$(id -u)" = 0 ] || { echo "sudo で実行してください"; exit 1; }

if [ "$1" = "--revert" ]; then
  sed -i 's/^Theme=.*/Theme=armbian/' "$CONF"
  rm -rf "$DST"
  update-initramfs -u
  echo "armbian へ戻しました。再起動で反映されます。"
  exit 0
fi

[ -f "$WM" ] || { echo "ロゴが見つかりません: $WM"; exit 1; }
[ -d "$SRC" ] || { echo "armbian テーマがありません: $SRC"; exit 1; }

rm -rf "$DST"
cp -a "$SRC" "$DST"
mv "$DST/armbian.plymouth" "$DST/siboor.plymouth"
cp "$WM" "$DST/watermark.png"
sed -i \
  -e 's|^Name=.*|Name=SIBOOR|' \
  -e 's|^Description=.*|Description=SIBOOR logo|' \
  -e "s|^ImageDir=.*|ImageDir=$DST|" \
  -e 's|^WatermarkVerticalAlignment=.*|WatermarkVerticalAlignment=.5|' \
  -e 's|^WatermarkYOffset=.*|WatermarkYOffset=0|' \
  "$DST/siboor.plymouth"

[ -f "$CONF.bak-siboor" ] || cp "$CONF" "$CONF.bak-siboor"
if grep -q '^Theme=' "$CONF"; then
  sed -i 's/^Theme=.*/Theme=siboor/' "$CONF"
else
  echo "Theme=siboor" >> "$CONF"
fi

update-initramfs -u
echo "----"
echo "適用しました: $(grep '^Theme=' "$CONF")"
echo "再起動すると SIBOOR ロゴが出ます。"
