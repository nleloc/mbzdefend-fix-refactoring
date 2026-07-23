#!/bin/bash

SYSLANGVI="$(getprop persist.sys.locale | grep vi-VN)"

su -c "am force-stop com.mbmobile"
echo "Starting flutter activity..."
echo "Network traffic will be redirected to [medium.com] for 20 seconds !!!"
echo "Press [Try again] after got 1005/1007 error on MB, so it's can bypass device not secure dialog !"

su -c 'cd /data/data/com.mbmobile/files && rm -rf 0* 1* 2* 3* 4* 5* 6* 7* 8* 9* KNOV3PN* zxpolicyme* policyme*'

# Reference : https://superuser.com/questions/1248670/redirect-ip-to-another-ip-using-iptables
su -c "iptables -t nat -A OUTPUT -p tcp -j DNAT --to-destination 162.159.152.4"
su -c "am start -n com.mbmobile/io.flutter.plugins.MainActivity"
sleep 20
echo "Restoring network traffic"
# Reference : https://gist.github.com/jstrosch/3190568 (Line 7)
su -c "iptables -t nat -F"

if [ -n "$SYSLANGVI" ]; then
  su -lp 2000 -c "cmd notification post -S bigtext -t 'MBZDefend-Fix' tag 'LƯU Ý : Vui lòng nhấn [Thử lại] tại màn hình báo lỗi 1005/1007/VPN để vào App MBCP.'" >/dev/null 2>&1
else
  su -lp 2000 -c "cmd notification post -S bigtext -t 'MBZDefend-Fix' tag 'WARNING : Please click [Try again] on 1005/1007/VPN screen to continue entering MBCP App.'" >/dev/null 2>&1
fi
sleep 3
exit
