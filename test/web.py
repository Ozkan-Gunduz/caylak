# Yayınlanacak web çıktısını Chrome'da telefon boyutunda açar, dokunarak bir şut atar.
import asyncio, functools, http.server, os, threading
from playwright.async_api import async_playwright
h = functools.partial(http.server.SimpleHTTPRequestHandler, directory='build/web')
h.log_message = lambda *a: None
s = http.server.ThreadingHTTPServer(('127.0.0.1', 8123), h)
threading.Thread(target=s.serve_forever, daemon=True).start()
os.makedirs('build/kareler', exist_ok=True)

async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(channel='chrome', args=['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'])
        c = await b.new_context(viewport={'width': 390, 'height': 760}, has_touch=True, is_mobile=True, device_scale_factor=1)
        g = await c.new_page()
        g.on('console', lambda m: print('KONSOL', m.type, m.text[:400]))
        g.on('pageerror', lambda e: print('HATA', str(e)[:400]))
        await g.goto('http://127.0.0.1:8123/index.html')
        await g.wait_for_function("()=>{const s=document.getElementById('status');return !s||getComputedStyle(s).visibility==='hidden'||getComputedStyle(s).display==='none'}", timeout=120000)
        await g.wait_for_timeout(6000)
        await g.screenshot(path='build/kareler/w_1.png')
        d = await c.new_cdp_session(g)
        async def dok(t, x=0, y=0):
            await d.send('Input.dispatchTouchEvent', {'type': t, 'touchPoints': [] if t == 'touchEnd' else [{'x': x, 'y': y}]})
        await dok('touchStart', 200, 600); await g.wait_for_timeout(700)
        await g.screenshot(path='build/kareler/w_2.png'); await dok('touchEnd')
        await g.wait_for_timeout(300)
        await dok('touchStart', 250, 380); await dok('touchMove', 300, 350); await g.wait_for_timeout(400)
        await g.screenshot(path='build/kareler/w_3.png'); await dok('touchEnd')
        await g.wait_for_timeout(5000)
        await g.screenshot(path='build/kareler/w_4.png')
        print('WEB TAMAM'); await b.close()
asyncio.run(main())
