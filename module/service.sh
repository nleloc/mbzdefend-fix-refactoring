#!/system/bin/sh

while [ "$(getprop sys.boot_completed)" != "1" ]; do
  sleep 1
done

# Delete /data/magisk if it exists so MB doesnt failling when eKYC with error code EKYC3002-MS6998 for Magisk users
[[ -d /data/magisk ]] && rm -r /data/magisk

targetrm="/data/data/com.mbmobile/files/"
cd "$targetrm" && rm -rf 1* 2* 3* 4* 5* 6* 7* 8* 9* \
  KNOV3PN* zxpolicyme* policyme*
