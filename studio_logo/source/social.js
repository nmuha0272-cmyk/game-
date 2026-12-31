const {chromium}=require('playwright'),fs=require('fs');const B=process.argv[2];
const pulse="M-14 200 H84 l10 -20 14 40 14 -52 14 32 H154 L198 276 L230 118 L254 236 L268 200 H414";
const mark=(w,o={})=>{const c=o.ring||'#ece6d8',r=o.red||'#d8221c';return `<svg width="${w}" height="${w}" viewBox="-20 -20 440 440" style="overflow:visible;${o.st||''}">
<defs><mask id="m${w}"><rect x="-60" y="-60" width="520" height="520" fill="#fff"/><path d="${pulse}" fill="none" stroke="#000" stroke-width="42" stroke-linejoin="round"/></mask></defs>
<g mask="url(#m${w})" fill="none" stroke="${c}"><circle cx="200" cy="200" r="160" stroke-width="24"/>${o.plain?'':`<circle cx="200" cy="205" r="118" stroke-width="7" opacity=".38"/><circle cx="200" cy="209" r="84" stroke-width="5" opacity=".22"/><circle cx="200" cy="212" r="54" stroke-width="4" opacity=".13"/>`}</g>
<path d="${pulse}" fill="none" stroke="${r}" stroke-width="17" stroke-linejoin="miter" stroke-miterlimit="14" ${o.plain?'':'style="filter:drop-shadow(0 0 9px rgba(230,30,20,.75))"'}/></svg>`};
const css=`@font-face{font-family:O;src:url(oswald700.woff2);font-weight:700}@font-face{font-family:O;src:url(oswald400.woff2);font-weight:400}@font-face{font-family:M;src:url(IBMPlexMono-500.woff2)}
*{margin:0;box-sizing:border-box}body{overflow:hidden;font-family:O;color:#ece6d8}.n{font-weight:700;letter-spacing:.055em;margin-right:-.055em;line-height:1;white-space:nowrap}.g{font-weight:400;letter-spacing:.62em;margin-right:-.62em;line-height:1}.row{display:flex;align-items:center;justify-content:center;gap:.5em}.row i{height:.09em;width:2.6em;background:#d8221c}`;
const lock=(h,o={})=>`<div style="text-align:center;font-size:${h}px">${mark(Math.round(h*1.75),o)}<div class="n" style="margin-top:.22em">DEEP STATIC</div><div class="row" style="font-size:.33em;margin-top:.45em"><i></i><span class="g">GAMES</span><i></i></div>${o.tag?`<div style="font-family:M;font-size:${o.tag}px;letter-spacing:.04em;margin-top:1.1em;color:#c9c3b5">${o.words}</div>`:''}</div>`;
const page=(w,h,bg,inner)=>`<!doctype html><style>${css}body{width:${w}px;height:${h}px;background:${bg};position:relative}.c{position:absolute;inset:0;display:flex;align-items:center;justify-content:center}</style>${inner}`;
const dark='radial-gradient(circle at 50% 46%,#1b1a1b 0,#0b0a0b 62%,#060506 100%)';
// banner: k = pixels per 1280-wide unit of the picture, x/y = where its corner goes, cx/cy/s = middle and size of the name
const banner=(w,h,k,x,y,cx,cy,s,tag)=>page(w,h,'#05070a',`<img src="bg.jpg" style="position:absolute;width:${1280*k}px;left:${x}px;top:${y}px;filter:brightness(1.5) contrast(1.06)"><div style="position:absolute;inset:0;background:radial-gradient(ellipse ${s*5}px ${s*4.2}px at ${cx}px ${cy}px,rgba(4,6,9,.86) 0,rgba(4,6,9,.62) 45%,rgba(4,6,9,0) 100%),linear-gradient(rgba(4,6,9,.35),rgba(4,6,9,0) 25%,rgba(4,6,9,0) 75%,rgba(4,6,9,.45))"></div><div style="position:absolute;left:${cx}px;top:${cy}px;transform:translate(-50%,-50%)">${lock(s,{tag:Math.max(13,s*.2),words:tag||'CO-OP HORROR GAMES'})}</div>`);
const J=[
["Profile_Picture.png",1080,1080,page(1080,1080,dark,`<div class="c">${mark(770)}</div>`)],
["Logo_Dark.png",1920,1080,page(1920,1080,dark,`<div class="c">${lock(190)}</div>`)],
["Logo_See_Through.png",1920,1080,page(1920,1080,'transparent',`<div class="c">${lock(190,{plain:1})}</div>`),1],
["Banner_YouTube.png",2560,1440,banner(2560,1440,2.16,-100,-110,895,716,82)],
["Banner_X_Twitter.png",1500,500,banner(1500,500,1.172,0,-205,520,205,76)],
["Banner_Facebook.png",1640,624,banner(1640,624,1.285,0,-165,545,255,90)],
["Banner_Discord.png",960,540,banner(960,540,.95,-50,-60,335,190,58)],
["Banner_Twitch.png",1200,480,banner(1200,480,.94,0,-105,400,195,66)],
["Post_Square.png",1080,1080,banner(1080,1080,1.75,-850,-150,540,812,100,'DEEPWELL - DEMO COMING SOON')]];
(async()=>{const b=await chromium.launch();for(const [n,w,h,html,t] of J){const p=await b.newPage({viewport:{width:w,height:h}});fs.writeFileSync(B+'/_p.html',html);await p.goto('file://'+B+'/_p.html');await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(150);await p.screenshot({path:B+'/out/'+n,omitBackground:!!t});await p.close()}await b.close()})();
