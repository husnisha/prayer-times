"""Runs the test build on an emulator: what the page can do there, the adhan with the app closed, the widgets, the Back button."""
import json, os, re, subprocess, sys, time, urllib.request
import websocket
API = int(sys.argv[1]); P = 'com.husnisha.awwab'; os.makedirs('look', exist_ok=True); log = open('look/report.txt', 'w', encoding='utf8')
def say(*a):
    t = ' '.join(str(x) for x in a); print(t, flush=True); log.write(t + '\n'); log.flush()
def sh(c, t=90):
    try: return subprocess.run(['adb', 'shell', c], capture_output=True, text=True, timeout=t).stdout.strip()
    except subprocess.TimeoutExpired: return '(timeout)'
def adb(*a, t=180): return subprocess.run(['adb', *a], capture_output=True, text=True, timeout=t).stdout.strip()
def shot(n):
    with open('look/%s.png' % n, 'wb') as f: f.write(subprocess.run(['adb', 'exec-out', 'screencap', '-p'], capture_output=True, timeout=90).stdout)
class Page:
    def __init__(s):
        s.ws = None
        for _ in range(40):
            pid = sh('pidof ' + P)
            if pid:
                adb('forward', 'tcp:9333', 'localabstract:webview_devtools_remote_' + pid.split()[0])
                try:
                    l = json.load(urllib.request.urlopen('http://127.0.0.1:9333/json', timeout=5)); l = [x for x in l if x.get('type') == 'page']
                    if l: s.ws = websocket.create_connection(l[0]['webSocketDebuggerUrl'], timeout=60, suppress_origin=True); break
                except Exception as e: err = e
            time.sleep(2)
        s.n = 0
    def ev(s, js):
        s.n += 1; s.ws.send(json.dumps({'id': s.n, 'method': 'Runtime.evaluate', 'params': {'expression': js, 'awaitPromise': True, 'returnByValue': True}}))
        while True:
            m = json.loads(s.ws.recv())
            if m.get('id') == s.n:
                r = m['result']; return r.get('exceptionDetails', {}).get('exception', {}).get('description') or r['result'].get('value')
def step(name, f):
    try: f()
    except Exception as e: say('!!', name, type(e).__name__, str(e)[:300])

adb('root'); time.sleep(3); adb('wait-for-device')
sh('settings put global auto_time 0; settings put system screen_off_timeout 600000')
sh('setprop persist.sys.timezone Asia/Amman; service call alarm 3 s16 Asia/Amman')
say('install', adb('install', '-r', '-g', 'out/Awwab-debug.apk', t=300))
if API >= 33: sh('cmd locale set-app-locales %s --locales ar' % P)
adb('logcat', '-c'); sh('am start -n %s/.MainActivity' % P); time.sleep(25); say('devices', adb('devices')); shot('01-first')
pg = None
def basics():
    global pg
    pg = Page(); time.sleep(6)
    say('webview', pg.ev('navigator.userAgent'))
    say('platform', pg.ev('JSON.stringify([Capacitor.getPlatform(),I18N.VERSION,I18N.lang,innerWidth,innerHeight,Tajweed.can,!!navigator.share,"mediaSession" in navigator,"wakeLock" in navigator,"ondeviceorientationabsolute" in window,__app.unlocked()])'))
    say('safe area', pg.ev('(function(){var d=document.createElement("div");d.style.paddingTop="env(safe-area-inset-top)";document.body.appendChild(d);var r=getComputedStyle(d).paddingTop;d.remove();return r})()'))
    say('channels', pg.ev('Capacitor.Plugins.LocalNotifications.listChannels().then(function(r){return JSON.stringify(r.channels.map(function(c){return [c.id,c.name,c.importance,String(c.sound)]}))})'))
    say('exact', pg.ev('Capacitor.Plugins.LocalNotifications.checkExactNotificationSetting().then(function(r){return JSON.stringify(r)})'))
    say('planned', pg.ev('Capacitor.Plugins.LocalNotifications.getPending().then(function(r){var n=r.notifications;return n.length+" "+JSON.stringify(n[0])})'))
    say('widget data', pg.ev('JSON.stringify(NativeWidgetInfo)'))
step('basics', basics)
say('alarms', sh("dumpsys alarm | grep -c -E 'TimedNotificationPublisher|%s'" % P))
def reader():
    pg.ev("Reader.open(AppContent.CARDS.filter(function(c){return c.id==='mushaf'})[0],{s:2,a:255},false)"); time.sleep(6); shot('02-reader'); say('colours', pg.ev('JSON.stringify(Tajweed.state().sizes)'))
    pg.ev('QuranPlus.verse(2,255,1)'); time.sleep(2); shot('03-word')
    sh('input keyevent 4'); time.sleep(1.5); say('back closes the sheet', pg.ev('document.getElementById("vSheet").className'), '| reader open', pg.ev('Reader.isOpen()'))
    sh('input keyevent 4'); time.sleep(1.5); say('back closes the reader', pg.ev('Reader.isOpen()'))
    pg.ev('document.getElementById("gear").click()'); time.sleep(1.5); shot('04-settings'); sh('input keyevent 4'); time.sleep(1); say('back closes settings', pg.ev('document.getElementById("settings").className'))
    pg.ev('Tools.openQibla()'); time.sleep(3); shot('05-qibla'); say('compass', pg.ev('document.getElementById("qibla").innerText.replace(/\\s+/g," ").slice(0,160)')); sh('input keyevent 4'); time.sleep(1)
step('reader', reader)
def share():
    pg.ev('QuranMore.picture(94,5)'); time.sleep(5); pg.ev('document.getElementById("picSend").click()'); time.sleep(5); shot('06-share'); say('chooser', sh("dumpsys activity activities | grep -m3 -i -E 'chooser|resolver'")[:300]); sh('input keyevent 4'); time.sleep(2)
    pg.ev('QuranMore.close();QuranMore.backup()'); time.sleep(1); pg.ev('document.querySelector("[data-m=bkSave]").click()'); time.sleep(4); shot('07-backup'); sh('input keyevent 4'); time.sleep(2); pg.ev('QuranMore.close()')
step('share', share)
def sound():
    # A recitation: made here, since the test needs only something that plays for a while.
    pg.ev('''(function(){var r=8000,n=r*60,b=new ArrayBuffer(44+n*2),v=new DataView(b);function s(o,t){for(var i=0;i<t.length;i++)v.setUint8(o+i,t.charCodeAt(i))}s(0,"RIFF");v.setUint32(4,36+n*2,true);s(8,"WAVEfmt ");v.setUint32(16,16,true);v.setUint16(20,1,true);v.setUint16(22,1,true);v.setUint32(24,r,true);v.setUint32(28,r*2,true);v.setUint16(32,2,true);v.setUint16(34,16,true);s(36,"data");v.setUint32(40,n*2,true);for(var i=0;i<n;i++)v.setInt16(44+i*2,3000*Math.sin(i/6),true);window.__t=new Audio(URL.createObjectURL(new Blob([b],{type:"audio/wav"})));return __t.play().then(function(){return "ok"},String)})()''')
    time.sleep(5); say('service', sh("dumpsys activity services %s | grep -i -E 'PlaybackService|isForeground' | head -4" % P))
    a = pg.ev('__t.currentTime'); sh('input keyevent 26'); time.sleep(12); b = pg.ev('__t.currentTime'); say('sound with the screen off: from', a, 'to', b); sh('input keyevent 26; wm dismiss-keyguard'); time.sleep(2)
    sh('cmd statusbar expand-notifications'); time.sleep(3); shot('08-playing'); sh('cmd statusbar collapse'); pg.ev('NativePause()'); time.sleep(9); say('service after the pause', repr(sh("dumpsys activity services %s | grep -i 'ServiceRecord' | head -3" % P)))
step('sound', sound)
def adhan():
    n = json.loads(pg.ev('Capacitor.Plugins.LocalNotifications.getPending().then(function(r){return JSON.stringify(r.notifications.filter(function(x){return x.id<1000}).map(function(x){return [x.id,new Date(x.schedule.at).getTime(),x.title]}).sort(function(a,b){return a[1]-b[1]}))})'))
    fj = [x for x in n if x[0] % 10 == 0][0]; say('next adhans', n[:3], '| the fajr', fj)
    at = fj[1] // 1000 - 45; pg.ws.close(); sh('input keyevent 3'); time.sleep(3)
    say('closed', sh('am kill %s; pidof %s' % (P, P)) or 'yes'); sh('input keyevent 26'); time.sleep(1); sh('date @%d; am broadcast -a android.intent.action.TIME_SET' % at); say('clock', sh('date'))
    for i in range(20):
        time.sleep(6); t = sh("dumpsys notification --noredact | grep -A25 'pkg=%s' | grep -i -E 'channel=adhan|android.title|android.text' | head -4" % P)
        if 'channel=adhan' in t: break
    say('came at', sh('date'), '|', re.sub(r'\s+', ' ', t)[:420]); say('sound', sh("dumpsys audio | grep -i 'state:started' | head -3") or sh("dumpsys media.player | grep -i raw | head"))
    say('the app itself plays', sh("dumpsys audio | grep 'state:started' | grep -c 'USAGE_MEDIA'"), '| the adhan', sh("dumpsys audio | grep 'state:started' | grep -c 'USAGE_NOTIFICATION'"))
    sh('input keyevent 224'); time.sleep(2); shot('09-adhan-lock'); sh('wm dismiss-keyguard; cmd statusbar expand-notifications'); time.sleep(3); shot('10-adhan'); sh('cmd statusbar collapse')
step('adhan', adhan)
def widgets(): sh('am start -n %s/.WidgetLook' % P); time.sleep(5); shot('11-widgets')
step('widgets', widgets)
def shortcut():
    sh("am start -a android.intent.action.VIEW -n %s/.MainActivity --es awwab.action qibla" % P); time.sleep(14); shot('12-shortcut')
step('shortcut', shortcut)
def reboot():
    adb('reboot'); time.sleep(20); adb('wait-for-device', t=300)
    for _ in range(60):
        if sh('getprop sys.boot_completed') == '1': break
        time.sleep(3)
    time.sleep(25); say('alarms after a restart', sh("dumpsys alarm | grep -c -E 'TimedNotificationPublisher|%s'" % P))
if API >= 33: step('reboot', reboot)
say('crashes', sh("logcat -d -b crash | grep -A12 '%s' | head -40" % P) or 'none')
say('page errors', sh("logcat -d | grep -i -E 'Capacitor/Console.*error|Uncaught' | head -20") or 'none')
