#!/bin/bash
# 카톡 등 링크 미리보기 이미지를 index.html 의 마지막 투표 현황으로 다시 만듭니다.
# 투표 현황(HISTORY, DONG_HIST)을 갱신한 뒤 Git Bash 에서: bash tools/make-og.sh
# 파일 이름에 기준 시각이 들어가고 index.html 의 og:image 주소도 함께 바뀝니다. (예전 이미지가 캐시에 남는 것을 막음)
set -e
cd "$(dirname "$0")/.."
DATA=$(perl -0777 -ne '
  my ($T,$R)=/TOTAL = (\d+), REGISTERED = (\d+)/ or die "total";
  my ($h)=/const HISTORY = \[(.*?)\];/s; my @h=$h=~/t: \x27([^\x27]+)\x27, voted: (\d+)/g;
  my ($n)=/const DONG_NAMES = \[(.*?)\];/s; my @n=$n=~/\[\x27([^\x27]+)\x27, (\d+)\]/g;
  my ($g)=/const DONG_HIST = \[(.*?)\n  \];/s; my @g=$g=~/t: \x27([^\x27]+)\x27, v: \[([^\]]+)\]/g;
  die "HISTORY 와 DONG_HIST 의 마지막 시각이 다릅니다\n" if $h[-2] ne $g[-2];
  my ($y,$o)=/const VOTES = \{ yes: (\d+), no: (\d+) \}/; my $r=defined $y ? ",yes:$y,no:$o" : "";
  my @v=split /, */,$g[-1]; my @d; while(my($a,$b)=splice(@n,0,2)){ push @d,"[\"$a\",$b,".shift(@v)."]" }
  print "{t:\"$h[-2]\",voted:$h[-1],total:$T,registered:$R$r,dong:[".join(",",@d)."]}";
' index.html)
STAMP=$(echo "$DATA" | sed -E 's/^\{t:"[0-9]{4}-([0-9]{2})-([0-9]{2})T([0-9]{2}):([0-9]{2}).*/\1\2-\3\4/')
KIND=status; case "$DATA" in *,yes:*) KIND=result;; esac
OUT="assets/og-$KIND-$STAMP.png"
TMPD=$(mktemp -d); trap 'rm -rf "$TMPD"' EXIT
DATA="$DATA" perl -pe 's{/\*DATA\*/null}{$ENV{DATA}}' tools/og.html > "$TMPD/og.html"
for B in "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" "/c/Program Files/Google/Chrome/Application/chrome.exe"; do [ -x "$B" ] && break; done
timeout 50 "$B" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 --window-size=1200,630 --virtual-time-budget=8000 \
  --user-data-dir="$(cygpath -w "$TMPD/p")" --screenshot="$(cygpath -w "$TMPD/og.png")" "file:///$(cygpath -m "$TMPD/og.html")" >/dev/null 2>&1 || true
[ -s "$TMPD/og.png" ] || { echo "이미지를 만들지 못했습니다"; exit 1; }
cp "$TMPD/og.png" "$OUT"
perl -pi -e "s{(property=\"og:image\" content=\"https://gdhoban.github.io/dolbom-vote/)[^\"]+}{\${1}$OUT}" index.html
echo "$OUT"
