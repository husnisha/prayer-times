#!/bin/bash
# Opens the page in Safari on an iPhone simulator and keeps pictures of the reader, so that what WebKit draws can be seen.
set -u
mkdir -p look
python3 - <<'P'
s=open('www/index.html',encoding='utf8').read()
js='''<script>
(function(){
  function say(k,v){ fetch('/log?'+encodeURIComponent(k+' = '+v)); }
  window.onerror=function(m){ say('error',m); };
  var M=function(){return AppContent.CARDS.filter(function(c){return c.id==='mushaf'})[0]}, h=location.hash.slice(1);
  setTimeout(function(){
    try {
      say('agent',navigator.userAgent); say('can',JSON.stringify([I18N.VERSION,Tajweed.can,Tajweed.on(),innerWidth,innerHeight]));
      if(h==='options'){ Reader.open(M(),{s:2,a:255},false); Tajweed.options(); }
      else if(h==='word'){ Reader.open(M(),{s:2,a:5},false); QuranPlus.verse(2,5,2); document.querySelector('[data-wt=t]').click(); }
      else if(h==='night'){ Reader.open(M(),{s:36,a:0},false); document.getElementById('rTheme').click(); }
      else if(h==='flip'){ Reader.open(M(),{s:2,a:255},false); document.getElementById('rMode').click(); }
      else { Reader.open(M(),{s:2,a:h==='kursi'?255:0},false); }
      setTimeout(function(){ say(h,JSON.stringify(Tajweed.state().sizes)); },3500);
      if(h==='kursi'){ setTimeout(function(){ var n=0,t=performance.now(),el=document.getElementById('reader');(function f(){el.scrollTop+=60;if(++n<120)requestAnimationFrame(f);else{say('ms per frame',((performance.now()-t)/n).toFixed(1));el.scrollTop-=7200}})() },4000); }
    } catch(e){ say('failed',e&&e.stack); }
  },2500);
})();
</script>'''
i=s.rindex('</body>'); open('www/look.html','w',encoding='utf8').write(s[:i]+js+s[i:])
P
cat > /tmp/serve.py <<'P'
import http.server,urllib.parse,functools
class H(http.server.SimpleHTTPRequestHandler):
    def do_GET(s):
        if s.path.startswith('/log?'):
            open('look/report.txt','a').write(urllib.parse.unquote(s.path[5:])+'\n'); s.send_response(204); s.end_headers(); return
        super().do_GET()
    def log_message(s,*a): pass
http.server.ThreadingHTTPServer(('127.0.0.1',8123),functools.partial(H,directory='www')).serve_forever()
P
python3 /tmp/serve.py & SERVER=$!
xcrun simctl list runtimes | grep iOS | tee look/runtimes.txt
DEV=$(xcrun simctl list devices available | grep -E "iPhone (17|16)( Pro)? \(" | tail -1 | grep -oE "[0-9A-F-]{36}")
xcrun simctl boot "$DEV"; xcrun simctl bootstatus "$DEV" -b | tail -1
for h in top kursi night flip word options; do
  xcrun simctl openurl "$DEV" "http://127.0.0.1:8123/look.html#$h"
  sleep $([ "$h" = top ] && echo 45 || echo 16)
  xcrun simctl io "$DEV" screenshot "look/ios-$h.png"
  xcrun simctl terminate "$DEV" com.apple.mobilesafari
done
kill $SERVER; rm -f www/look.html; cat look/report.txt; ls -l look
