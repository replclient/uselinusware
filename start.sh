#!/bin/sh
set -eu
base='https://replclient.github.io/uselinusware'
if [ ! -t 1 ]; then echo 'Run this in an interactive terminal.' >&2; exit 1; fi
tmp=$(mktemp -d) || exit 1
cleanup() { [ -z "${input_pid:-}" ] || kill "$input_pid" 2>/dev/null || :; [ -z "${tty_settings:-}" ] || stty "$tty_settings" < /dev/tty 2>/dev/null || :; printf '\033_Ga=d,d=a,q=2\033\\\033[0m\033[?7h\033[?25h\033[?1049l'; rm -rf "$tmp"; }
trap cleanup EXIT
trap '[ -z "${animation_pid:-}" ] || kill "$animation_pid" 2>/dev/null; exit 130' INT
trap '[ -z "${animation_pid:-}" ] || kill "$animation_pid" 2>/dev/null; exit 143' TERM HUP
if [ -n "${KITTY_WINDOW_ID:-}" ]; then
  curl -fsSL "$base/kitty.txt" -o "$tmp/frames"
  mode=kitty
else
  curl -fsSL "$base/frames.txt" -o "$tmp/frames"
  mode=ascii
fi
tty_settings=$(stty -g < /dev/tty)
stty -echo -icanon min 1 time 0 < /dev/tty
cat < /dev/tty > /dev/null &
input_pid=$!
printf '\033[?1049h\033[?25l\033[?7l\033[2J'
awk -v mode="$mode" -v baseid="$$" -v bare="${USELINUSWARE_BARE:-0}" '
BEGIN { esc=sprintf("%c",27); n=1 }
mode=="kitty" { f[NR]=$0; n=NR; next }
$0=="@@FRAME@@" { n++; next }
{ f[n]=f[n] $0 "\n" }
function size(   cmd,dim,a) {
 cmd="stty size < /dev/tty 2>/dev/null"; if ((cmd | getline dim)>0) {split(dim,a," "); rows=a[1]; cols=a[2]} close(cmd)
 if(rows<1)rows=24; if(cols<1)cols=80
 changed=(rows!=lastrows || cols!=lastcols)
 if(changed) {printf "%s[2J",esc;lastrows=rows;lastcols=cols}
}
function transmit(data,id,  len,pos,first,chunk,more) {
 len=length(data); pos=1; first=1
 while(pos<=len) {chunk=substr(data,pos,4096); pos+=4096; more=(pos<=len?1:0)
  if(first) {printf "%s_Ga=t,f=100,t=d,q=2,i=%d,m=%d;%s%s\\",esc,id,more,chunk,esc;first=0}
  else printf "%s_Gm=%d;%s%s\\",esc,more,chunk,esc
 }
}
# Scale a 70-column colored frame while preserving its ANSI color codes.
function scale(line,width,  j,k,ch,seq,col,out,copies) {
 col=0;out=""
 for(j=1;j<=length(line);j++) {ch=substr(line,j,1)
  if(ch==esc) {seq=ch;j++;while(j<=length(line)){ch=substr(line,j,1);seq=seq ch;if(ch=="m")break;j++} out=out seq;continue}
  col++;copies=int(col*width/70)-int((col-1)*width/70)
  for(k=0;k<copies;k++)out=out ch
 }
 return out esc "[0m"
}
function link(row,url,  text,x) {
 text=substr(url,1,cols); x=int((cols-length(text))/2)+1
 printf "%s[%d;%dH%s]8;;%s%s\\%s%s]8;;%s\\",esc,row,x,esc,url,esc,text,esc,esc
}
END {
 while(1) for(i=1;i<=n;i++) {
  size()
  if(mode=="kitty" && changed) {for(k=1;k<=n;k++)transmit(f[k],baseid*100+k); prev=0}
  links=(bare=="1"?0:((rows<2)?rows:2)); available=rows-links
  if(mode=="kitty") {
   h=available; w=cols
   if(bare!="1" && h>28)h=28
   if(bare!="1" && w>70)w=70
   x=int((cols-w)/2)+1;y=int((rows-h-links)/2)+1
   if(h>0 && w>0) {
    # Kitty fits the image within the available rectangle without distortion.
    printf "%s[%d;%dH%s_Ga=p,i=%d,p=1,c=%d,r=%d,C=1,q=2%s\\",esc,y,x,esc,baseid*100+i,w,h,esc
    if(prev)printf "%s_Ga=d,d=i,i=%d,p=1,q=2%s\\",esc,prev,esc
    prev=baseid*100+i
   } else if(prev) {printf "%s_Ga=d,d=i,i=%d,p=1,q=2%s\\",esc,prev,esc;prev=0}
   linkrow=y+h
  } else {
   count=split(f[i],line,"\n")
   shownh=available; if(bare!="1" && shownh>28)shownh=28
   shownw=int(shownh*2.5); if(shownw>cols)shownw=cols
   if(bare!="1" && shownw>70)shownw=70
   shownh=int(shownw/2.5); if(shownh>available)shownh=available
   y=int((rows-shownh-links)/2)+1;x=int((cols-shownw)/2)+1
   for(j=1;j<=shownh;j++) {source=int((j-0.5)*34/shownh)+1;printf "%s[%d;%dH%s",esc,y+j-1,x,scale(line[source],shownw)}
   linkrow=y+shownh
  }
  if(links>0 && linkrow<=rows)link(linkrow,"https://linusware.org")
  if(links>1 && linkrow+1<=rows)link(linkrow+1,"https://discord.gg/qAtPj2my3e")
  fflush(); system("sleep 0.065")
 }
}' "$tmp/frames" &
animation_pid=$!
wait "$animation_pid"
