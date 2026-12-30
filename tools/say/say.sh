#!/bin/bash
# Compares the page as published before ($1, a commit) with the page here: one word of 18:109 is said after a real touch.
set -u
mkdir -p look/www; export SHOTS="$PWD/look"
git show "$1:www/index.html" > look/www/old0.html
python3 - <<'P'
js='''<script>
(function(){
  var P=HTMLMediaElement.prototype,o=P.play,log=[],t0=0,el=null,tag=document.createElement('p');
  function add(k){ log.push((performance.now()-t0|0)+' '+k+'@'+(el?el.currentTime.toFixed(2):'')+(el&&el.muted?' muted':'')+(el&&el.paused?' paused':'')); show(); }
  function show(){ tag.textContent='SAYLOG '+I18N.VERSION+' '+log.join(' | '); }
  P.play=function(){ if(!this.__h&&/everyayah/.test(this.src)){ this.__h=1; el=this; 'play playing waiting pause seeking seeked loadedmetadata canplay volumechange stalled error'.split(' ').forEach(function(k){el.addEventListener(k,function(){add(k)})}); }
    var r=o.apply(this,arguments); if(this===el){ add('call'); r&&r.then(function(){add('kept')},function(e){add('refused '+e.name)}); } return r; };
  document.addEventListener('touchstart',function(e){ if(e.target.closest&&e.target.closest('[data-wt=say]')){ log=[]; t0=performance.now(); add('touch'); [300,600,900,1200,1600,2000,2600,3300,4200].forEach(function(x){setTimeout(function(){add('at')},x)}); } },true);
  setTimeout(function(){ try{
    tag.style.cssText='position:fixed;left:0;right:0;bottom:0;z-index:99;font:9px monospace;background:#fff;color:#000;margin:0;direction:ltr;pointer-events:none'; document.body.appendChild(tag);
    Reader.open(AppContent.CARDS.filter(function(c){return c.id==='mushaf'})[0],{s:18,a:109},false); QuranPlus.verse(18,109,7); show();
  }catch(e){ tag.textContent='SAYLOG failed '+e; } },6000);
})();
</script>'''
for a,b in (('look/www/old0.html','look/www/old.html'),('www/index.html','look/www/new.html')):
    s=open(a,encoding='utf8').read(); i=s.rindex('</body>'); open(b,'w',encoding='utf8').write(s[:i]+js+s[i:])
P
(cd look/www && python3 -m http.server 8124 --bind 127.0.0.1 >/dev/null 2>&1) & SERVER=$!
curl -sI https://everyayah.com/data/Husary_Muallim_128kbps/018109.mp3 | tee look/server.txt
curl -s -o /dev/null -D - -r 1000-2000 https://everyayah.com/data/Husary_Muallim_128kbps/018109.mp3 | tee -a look/server.txt
DEV=$(xcrun simctl list devices available | grep -E "iPhone (17|16)( Pro)? \(" | tail -1 | grep -oE "[0-9A-F-]{36}")
xcrun simctl boot "$DEV"; xcrun simctl bootstatus "$DEV" -b | tail -1
export HOMEBREW_NO_AUTO_UPDATE=1; brew install xcodegen >/dev/null 2>&1
npm ci --no-audit --no-fund >/dev/null 2>&1; npx cap sync ios >/dev/null 2>&1; (cd ios/App && xcodegen generate >/dev/null)
xcodebuild build -project ios/App/App.xcodeproj -scheme App -configuration Release -sdk iphonesimulator -destination "id=$DEV" -derivedDataPath simbuild CODE_SIGNING_ALLOWED=NO > look/simbuild.log 2>&1; tail -3 look/simbuild.log
APP=$(find simbuild/Build/Products -maxdepth 2 -name App.app | head -1)
if [ -n "$APP" ]; then
  rm -rf "$APP/PlugIns"
  cp -R "$APP" old.app; cp look/www/new.html "$APP/public/index.html"; cp look/www/old.html old.app/public/index.html
  plutil -replace CFBundleIdentifier -string com.husnisha.awwab.old old.app/Info.plist
  codesign --force --deep --sign - "$APP"; codesign --force --deep --sign - old.app
  xcrun simctl install "$DEV" "$APP"; xcrun simctl install "$DEV" old.app
fi
(cd tools/say && xcodegen generate >/dev/null)
TEST_RUNNER_SHOTS="$SHOTS" xcodebuild test -project tools/say/Say.xcodeproj -scheme Say -destination "id=$DEV" -derivedDataPath uibuild > look/uitest.log 2>&1
grep -E "^SAY |error:|Test Case.*(passed|failed)|TEST " look/uitest.log | tee look/say.txt
kill $SERVER; rm -rf look/www simbuild uibuild old.app; ls -l look
