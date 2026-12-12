#!/bin/sh
# Run with curl -fsSL https://replclient.github.io/uselinusware/start.sh | sh
set -eu
base='https://replclient.github.io/uselinusware'
if [ ! -t 1 ]; then echo 'Run this in an interactive terminal.' >&2; exit 1; fi
tmp=$(mktemp -d) || exit 1
cleanup() { printf '\033[0m\033[?25h\033[?1049l'; rm -rf "$tmp"; }
trap cleanup EXIT HUP INT TERM
if [ -n "${KITTY_WINDOW_ID:-}" ]; then
  curl -fsSL "$base/kitty.txt" -o "$tmp/frames"
  mode=kitty
else
  curl -fsSL "$base/frames.txt" -o "$tmp/frames"
  mode=ascii
fi
printf '\033[?1049h\033[?25l\033[2J'
awk -v mode="$mode" '
BEGIN { esc=sprintf("%c",27); n=1 }
mode=="kitty" { f[NR]=$0; n=NR; next }
$0=="@@FRAME@@" { n++; next }
{ f[n]=f[n] $0 "\n" }
END {
 while (1) for (i=1;i<=n;i++) {
  printf "%s[H",esc
  if(mode=="kitty") {
   printf "%s_Ga=d,d=A,q=2%s\\",esc,esc
   len=length(f[i]); pos=1; first=1
   while(pos<=len) { chunk=substr(f[i],pos,4096); pos+=4096; more=(pos<=len?1:0); if(first) {printf "%s_Ga=T,f=100,t=d,q=2,c=45,r=22,m=%d;%s%s\\",esc,more,chunk,esc;first=0} else printf "%s_Gm=%d;%s%s\\",esc,more,chunk,esc }
  } else printf "%s",f[i]
  fflush(); system("sleep 0.065")
 }
}' "$tmp/frames"
