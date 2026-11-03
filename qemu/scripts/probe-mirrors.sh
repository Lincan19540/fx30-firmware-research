#!/bin/bash
# Compare download speed of Ubuntu mirrors for the noble release.
for host in archive.ubuntu.com mirrors.aliyun.com mirrors.tuna.tsinghua.edu.cn mirrors.ustc.edu.cn; do
  url="http://$host/ubuntu/dists/noble/Release"
  out=$(curl -s --max-time 15 -o /dev/null -w '%{size_download} %{speed_download}' "$url" 2>/dev/null) || out="0 0"
  bytes=${out% *}
  speed=${out#* }
  if [ "$bytes" = "0" ]; then
    echo "$host => FAIL"
  else
    kb=$(awk -v s="$speed" 'BEGIN{printf "%.0f", s/1024}')
    echo "$host => $bytes bytes, ${kb} KB/s"
  fi
done
