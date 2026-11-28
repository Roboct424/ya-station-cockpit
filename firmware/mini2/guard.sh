#!/bin/sh
# Mini 2: закрепить сетевой ADB, не уводя станцию в оффлайн.
#
# В отличие от старого S99adbguard здесь НЕТ offline_mode/iptables:
# станция должна остаться на официальном аккаунте/в интернете.
#
# Маркеры ставятся в оба набора путей (factory/retail), защищаются
# chattr +i, затем activate_adb.sh check поднимает adbd.network.
set -u

Q=/system/vendor/quasar

say() { echo "[*] $*"; }

say "== маркеры ADB =="
mkdir -p /data/quasar
for f in \
    /data/quasar_activate_adb_quasmodrom \
    /data/quasar_activate_network_adb \
    /data/quasar/activate_adb_quasmodrom \
    /data/quasar/activate_network_adb
do
    [ -e "$f" ] || touch "$f" 2>/dev/null
    chattr +i "$f" 2>/dev/null
done
ls -l /data/quasar_activate_adb_quasmodrom /data/quasar_activate_network_adb \
      /data/quasar/activate_adb_quasmodrom /data/quasar/activate_network_adb 2>&1

say "== поднимаю ADB =="
if [ -x "$Q/activate_adb.sh" ]; then
    "$Q/activate_adb.sh" --quasmodrom --network activate 2>&1
    "$Q/activate_adb.sh" check 2>&1
elif command -v yandex-debugctl >/dev/null 2>&1; then
    yandex-debugctl adb-net 2>&1
else
    echo "нет activate_adb.sh/yandex-debugctl — только маркеры"
fi

say "== boot guard =="
if mount -o remount,rw / 2>/dev/null; then
    cat > /etc/init.d/S98cockpit-adb <<'EOF'
#!/bin/sh
# Cockpit: маркеры ADB + activate_adb.sh check, без offline iptables.
case "$1" in
  start)
    mkdir -p /data/quasar
    for f in \
        /data/quasar_activate_adb_quasmodrom \
        /data/quasar_activate_network_adb \
        /data/quasar/activate_adb_quasmodrom \
        /data/quasar/activate_network_adb
    do
        [ -e "$f" ] || touch "$f" 2>/dev/null
        chattr +i "$f" 2>/dev/null
    done
    [ -x /system/vendor/quasar/activate_adb.sh ] && \
        /system/vendor/quasar/activate_adb.sh check 2>/dev/null
    ;;
esac
exit 0
EOF
    chmod 755 /etc/init.d/S98cockpit-adb
    sync
    mount -o remount,ro / 2>/dev/null
    ls -l /etc/init.d/S98cockpit-adb 2>&1
    say "boot guard установлен"
else
    say "rootfs ro: остаются маркеры + onboot check"
fi

echo "готово"
