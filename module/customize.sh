#!/system/bin/sh

SYSLANGVI="$(getprop persist.sys.locale | grep vi-VN)"
ANDROIDSDK="$(getprop ro.build.version.sdk)"

INSTALLVI="https://git.disroot.org/mbcp/info_vi/wiki/mbcpinstall"
INSTALLEN="https://git.disroot.org/mbcp/info_en/wiki/mbcpinstall"

SELINUXSTATUS="$(getenforce)"
echo "SELinux status : $SELINUXSTATUS"

if [ -f /data/local/tmp/lastappfail ]; then
  echo "Last app installation fail: YES"
else
  echo "Last app installation fail : NO"
fi

getapkpath() {
  dumpsys package com.mbmobile | grep path: >/data/local/tmp/path.txt
  sed -i 's|    path: ||g' /data/local/tmp/path.txt
  APKPATH="$(cat /data/local/tmp/path.txt)"
  echo "APK Path: $APKPATH"
}

# Clear old iptables
iptables -t nat -F

alreadybypassed() {
  echo "Current MBCP app comes with Zimperium bypass patches"
  echo "There is no need to install this module."
  echo "Continue anyway then."
}

# old HideMyAppList is triggering VTAP, that's why it's must be hidden
tsnghma() {
  echo "Dr-TSNG HideMyAppList detected!"
  echo "Hiding app..."
  pm hide com.tsng.hidemyapplist >/dev/null 2>&1
  # idk anyway to improve this
}

removeoldfw() {
  echo "Removing old VTAP (V-Key) firmware..."
  [ -f /data/data/com.mbmobile/files/firmware ] && rm -rf /data/data/com.mbmobile/files/firmware
  [ -f /data/data/com.mbmobile/files/profile ] && rm -rf /data/data/com.mbmobile/files/profile
  # bruh original dev litreally forgot this    ^^ in the original code
}

vtapfail() {
  echo "VTAP is not provisioned!"
  echo "App first normal launch required!"
  iptables -t nat -F
  am start -n com.mbmobile/io.flutter.plugins.MainActivity
  logcat -c
  sleep 20
  logcat -d | grep -q -e "VGFullScreenDialog" -e "com.vtap.MaintenanceActivity" && vtapstillfail || echo "No error seems to occur, continuing.."
  am force-stop com.mbmobile
  checkvtapagain
}

vtapstillfail() {
  iptables -t nat -F
  echo "VTAP provision failed or triggering! Cannot continue!"
  echo "Please follow [afterinstall] for fix steps."
  echo "In case if you already done :"
  echo "Try to reinstall module again 3 more times."
  sleep 3
  if [ -n "$SYSLANGVI" ]; then
    am start -a android.intent.action.VIEW -d https://git.disroot.org/mbcp/info_vi/wiki/afterinstall >/dev/null 2>&1
    am force-stop com.mbmobile
    exit 169
  else
    am start -a android.intent.action.VIEW -d https://git.disroot.org/mbcp/info_en/wiki/afterinstall >/dev/null 2>&1
    exit 169
  fi
}

checkvtapagain() {
  echo "Checking VTAP status again..."
  cat '/data/data/com.mbmobile/databases/vtap' | grep -q 'isProvisioningDone :true' && echo "VTAP is provisioned !" || vtapstillfail

}

selinuxhandle() {
  echo "SELinux is Permissive! Enforcing is required!"
  echo "Please set SELinux to Enforce yourself!"
  exit 1
  # forcing change SELinux status can cause some issue
  # if user don't want that, should let user do it themself
}

# 2-in-1 instead of 2 sepreate module
magiskhosts_disable() {
  # yapping
  echo "Magisk's systemless hosts detected!"
  echo "It should be disabled to work with this module"
  echo "Use bindhosts instead ;)"
  echo "Remember to reflash this module after you install bindhosts for the first time."

  touch /data/adb/modules/hosts/disable && echo "Disabled magisk's systemless hosts."
}

bindhostfound() {
  echo "bindhosts module found! Copying custom.txt"
  cat "$MODPATH/hosts" >>/data/adb/bindhosts/custom.txt
  # who would want their custom list been overwritten?
}

apply_via_mounting() {
  mkdir -p "$MODPATH/system/etc"
  cp "$MODPATH/hosts" "$MODPATH/system/etc/hosts"
  # use this as a fallback if there's no bindhosts instead as a main way
}

if [ -d /data/adb/modules/bindhosts ]; then
  # case 1: have bindhost
  bindhostfound
elif [ -d /data/adb/modules/hosts ]; then
  # case 2: have magisk systemless hosts
  magiskhosts_disable
  apply_via_mounting
else
  # case 3: neither of them, so don't yapping
  apply_via_mounting
fi
# ?? it's weird that some part doesn't avaiable in source code, it doesn't even contain 'bindhostfound' function

if [ -d /data/data/com.tsng.hidemyapplist ]; then
  tsnghma
fi

# Check if MB is installed or not
# Remove this one can cause the module does not work properly!
if [ -d /data/data/com.mbmobile ]; then
  echo "MB/MBCP app found on device!"
else
  echo "MB/MBCP not found! Please install it!"
  if [ -n "$SYSLANGVI" ]; then
    am start -a android.intent.action.VIEW -d "$INSTALLVI" >/dev/null 2>&1
  else
    am start -a android.intent.action.VIEW -d "$INSTALLEN" >/dev/null 2>&1
  fi
  exit 1
fi

# ~~Check for original MB Bank app~~
# ~~The module does NOT work with original unpatched app. It's pointless to remove the check. You think it works with original app? Nah.~~
# let it be
# find /data/app -name libtoolChecker.so | grep -q com.mbmobile && notmbcp

# get apk path first
# only get apkpath if selinux is enforcing
# if the selinux state is permissive, handle app installation first, then getapkpath after it
if [ "$SELINUXSTATUS" = "Enforcing" ]; then
  getapkpath
else
  selinuxhandle
fi
# NOTE: v6.4.80+ requires enforcing SELinux in order to prevent 40202 VTAP fail (Runtime Tampering) error

# Check if Termux and it's bootstrap is initialized or not
# Remove this code broke Termux support
if [ -d /data/data/com.termux ]; then
  if [ -d /data/data/com.termux/files/home ]; then
    echo "Termux bootstrap found!"
    appops set com.termux SYSTEM_ALERT_WINDOW allow
    # MODPATH alr available, use it instead of unzip again
    cp "$MODPATH/script/MB_Bank.sh" "/data/user/0/com.termux/files/home/.shortcuts/"
  else
    echo "Termux bootstrap not found! Launching Termux..."
    am start -n com.termux/com.termux.app.TermuxActivity
    sleep 20
    am force-stop com.termux
    appops set com.termux SYSTEM_ALERT_WINDOW allow
  fi
else
  echo "Termux not installed! skipping"
fi

# Remove vtap (v-key) firmware from data folder (in case if fix vtap cert patch is applied)
# Helpful for older app version (v6.4.92+) or restore to older detection behavior in newer app
unzip -l "$APKPATH" | grep -q "fix_vtap_cert" && removeoldfw

# Check for bypassed app
unzip -l "$APKPATH" | grep -q "remove_new_zimperium_check" && alreadybypassed

# Grant permission for MB/MBCP app

if [ "$ANDROIDSDK" -gt 32 ]; then
  echo "Granting MB/MBCP app permission..."
  pm grant com.mbmobile android.permission.CAMERA
  pm grant com.mbmobile android.permission.RECORD_AUDIO
  pm grant com.mbmobile android.permission.POST_NOTIFICATIONS
  pm grant com.mbmobile android.permission.ACCESS_FINE_LOCATION
  pm grant com.mbmobile android.permission.READ_CONTACTS
  pm grant com.mbmobile android.permission.READ_PHONE_STATE
  pm grant com.mbmobile android.permission.BLUETOOTH_CONNECT
else
  echo "Android version is lower than 13! Granting basic MB/MBCP app permission..."
  pm grant com.mbmobile android.permission.CAMERA
  pm grant com.mbmobile android.permission.RECORD_AUDIO
  pm grant com.mbmobile android.permission.READ_CONTACTS
  pm grant com.mbmobile android.permission.READ_PHONE_STATE
fi

# Delete /data/magisk if it exists so MB doesnt failling when eKYC with error code EKYC3002-MS6998 for Magisk users
[ -d /data/magisk ] && echo "Magisk folder found! deleting..." && rm -r /data/magisk
find /data -name 'magisk_backup*' -delete
echo ---------------------------

if [ -d /data/adb/magisk ]; then
  echo "Enabling Denylist for [com.mbmobile]..."
  magisk --denylist enable
  magisk --denylist add com.mbmobile
  cat /data/adb/magisk.db | grep "mbmobile" >/dev/null 2>&1 && echo "[com.mbmobile] is in Denylist now, nice!" || echo "Failed to put [com.mbmobile] to Denylist! Please do it manually or follow afterinstall steps !!!"
else
  echo "Magisk not detected! Skipping Denylist"
fi

# Check VTAP status to ensure that it must be provisioned
echo "------VTAP (V-Key) phase------"
echo "Checking VTAP (V-Key) status..."
cat '/data/data/com.mbmobile/databases/vtap' | grep -q 'isProvisioningDone :true' && echo "VTAP is provisioned !" || vtapfail || exit 169
echo Force closing MBCP app...
am force-stop com.mbmobile
echo "------------------------------"

# Clear device logcat to ensure that no previous VTAP activity exists
logcat -c

# Support for Biz MB Bank v2.0 (Flutter version)
for library in $(find /data/app -name libholdingshadow.so | grep com.mbbank.biz.prod); do rm "$library"; done
sleep 2

# Reduce overhead, yeah, i fucking hate calling 'rm' continously instead of optimizing code
targetrm="/data/data/com.mbmobile/files/"
if [ -n "$targetrm" ] && [ -d "$targetrm" ]; then # make sure it exits
  (cd "$targetrm" && rm -rf 1* 2* 3* 4* 5* 6* 7* 8* 9* \
    KNOV3PN* zxpolicyme* policyme*)
else
  echo "$targetrm not found, abort"
fi

oldzimperium() {
  echo "------Start app phase------"
  echo Starting Flutter activity...
  echo "ATTENTION : Network traffic will be redirected to [medium.com] for 20 seconds !!!"
  echo "Press [Try again] after got 1005/1007/VPN error on MB, so it's can bypass device not secure dialog !"
  # Reference : https://superuser.com/questions/1248670/redirect-ip-to-another-ip-using-iptables
  iptables -t nat -A OUTPUT -p tcp -j DNAT --to-destination 162.159.152.4
  am start -n com.mbmobile/io.flutter.plugins.MainActivity >/dev/null 2>&1
  sleep 20
  echo "---------------------------"

  # Look for VTAP activity from logcat
  logcat -d | grep -qE "VGFullScreenDialog|com.vtap.MaintenanceActivity" && vtapstillfail

  echo "Restoring network traffic"
  # Reference : https://gist.github.com/jstrosch/3190568 (Line 7)
  iptables -t nat -F

  if [ -n "$SYSLANGVI" ]; then
    su -lp 2000 -c "cmd notification post -S bigtext -t 'MBZDefend-Fix' tag 'LƯU Ý : Vui lòng nhấn [Thử lại] tại màn hình báo lỗi 1005/1007/VPN để vào App MBCP. Sau khi thao tác xong, nên khởi động lại thiết bị ngay.'" >/dev/null 2>&1
  else
    su -lp 2000 -c "cmd notification post -S bigtext -t 'MBZDefend-Fix' tag 'WARNING : Please click [Try again] on 1005/1007/VPN screen to continue entering MBCP App, then reboot your device ASAP.'" >/dev/null 2>&1
  fi
  sleep 3
}

strongerzimperium() {
  echo "You are using v6.5.7+, old method no longer work."
  echo "Using new method instead."
  echo "Disabling [com.mbmobile] app (to prevent open before fix)"
  pm disable com.mbmobile | grep -q "disabled" && echo "Reboot your device, and run [Action] for this module from root manager to continue!" || echo "Do not open app, reboot your device, run [Action] from root manager for this module to continue!"

}

# check for v6.5.7+ and notify to use new method
unzip -l "$APKPATH" | grep -q libcode.so && strongerzimperium || oldzimperium

# cleanup
rm -rf /data/local/tmp/path.txt /data/local/tmp/lastappfail
