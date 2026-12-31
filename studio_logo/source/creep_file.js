const {chromium}=require('playwright'),fs=require('fs');const B=process.argv[2];const src=fs.readFileSync(B+'/make.js','utf8');
const [H,seal]=new Function(src.slice(src.indexOf("const G="),src.indexOf('const lock='))+';return [mark,seal]')();
const x=(n)=>`<b class="x" style="width:${n}px"></b>`;const p=t=>`<p>${t}</p>`;
const html=`<!doctype html><style>@font-face{font-family:T;src:url(f/special-elite.woff2)}@font-face{font-family:R;src:url(f/reenie-beanie.woff2)}@font-face{font-family:O;src:url(oswald700.woff2);font-weight:700}@font-face{font-family:O;src:url(oswald400.woff2);font-weight:400}
*{margin:0;box-sizing:border-box}body{width:1200px;height:1800px;background:#d9d0ba;position:relative;overflow:hidden;font-family:T;color:#1b1916;font-size:25.5px;line-height:1.42}
.a{position:absolute}.x{display:inline-block;height:.95em;background:#0b0a09;vertical-align:-.12em;transform:rotate(-.4deg)}p{margin-bottom:22px;white-space:nowrap}h2{font-size:31px;font-weight:400;letter-spacing:.03em;margin-bottom:20px;text-decoration:underline;text-underline-offset:6px;text-decoration-thickness:2px}.r{color:#a01d15}.h{font-family:R;color:#8e1410;line-height:.9}
.ln{position:absolute;background:#2a2722}</style>
<div class="a" style="left:330px;top:640px;opacity:.10;filter:grayscale(1) contrast(3)">${seal(640,'#111','#111')}</div>
<div class="ln" style="left:64px;right:64px;top:96px;height:3px"></div><div class="ln" style="left:64px;right:64px;bottom:64px;height:3px"></div><div class="ln" style="left:64px;top:96px;bottom:64px;width:3px"></div><div class="ln" style="right:64px;top:96px;bottom:64px;width:3px"></div><div class="ln" style="left:64px;right:64px;top:502px;height:3px"></div><div class="ln" style="left:520px;right:64px;top:300px;height:3px"></div><div class="ln" style="left:64px;right:64px;bottom:132px;height:3px"></div><div class="ln" style="left:440px;bottom:64px;width:3px;height:70px"></div><div class="ln" style="left:760px;bottom:64px;width:3px;height:70px"></div>
<div class="a r" style="right:84px;top:48px;font-size:29px;letter-spacing:.06em">EYES ONLY // LEVEL B</div>
<div class="a" style="left:556px;top:128px;display:flex;gap:24px;align-items:center;font-family:O;color:#16352f">${H(142,'#16352f','#9d1f17')}<div><div style="font-weight:700;font-size:60px;letter-spacing:.06em;line-height:1">HOLLOWMERE</div><div style="font-weight:400;font-size:24px;letter-spacing:.6em;margin-top:14px">LABORATORIES</div></div></div>
<div class="a" style="left:556px;top:330px;line-height:1.62;display:grid;grid-template-columns:138px auto"><span>Subject:</span><span>7 ("THE CREEP")</span><span>Serum:</span><span>H-7 (GROWTH)</span><span>Danger:</span><span class="r">EXTREME. NEVER GO ALONE.</span></div>
<div class="a" style="left:100px;top:540px;right:100px"><h2>RULES FOR STAFF:</h2>
${p(`1. Subject 7 is kept on Level B, behind the blast door in Tunnel ${x(74)}.<br>The door stays shut <u>even if somebody is still inside.</u>`)}
${p(`2. <span class="r">KEEP YOUR EYES ON IT.</span> It does not move while it is being watched.<br>Two people on every visit. One works. One watches. Never both.`)}
${p(`3. No open wounds, no perfume, no food. It finds people by smell.<br>It found Dr. ${x(150)} through ${x(56)} feet of concrete.`)}
${p(`4. Do not answer it, even if it uses the voice of ${x(210)}.`)}
<h2 style="margin-top:34px">DESCRIPTION:</h2>
${p(`Subject 7 came to us as a healthy man, 6 ft 0 in. He asked about his mother.<br>Week 14: 7 ft 11 in. Week 23: 9 ft 2 in. He has not stopped growing.`)}
${p(`He no longer stands up straight. He goes on his hands and feet, and he is<br>faster that way. The eyes shine red. Light hurts him. He does not sleep.`)}
${p(`He was last fed on ${x(130)}. We did not give him the ${x(170)}.<br>Four beds in Ward Zero were empty in the morning.`)}
${p(`Subject 7 no longer answers to his name. His name was ${x(250)}.`)}</div>
<div class="a h" style="left:640px;top:1532px;font-size:66px;transform:rotate(-5deg);width:480px">we BLINKED.<br><span style="font-size:52px">that's all it took.</span></div>
<svg class="a" style="left:84px;top:676px" width="60" height="50" viewBox="0 0 60 50"><path d="M4 30C10 4 50 0 54 22 58 46 12 50 5 28" fill="none" stroke="#8e1410" stroke-width="3.5"/></svg>
<div class="a" style="left:84px;bottom:80px;font-size:24px">FILE: H7-S7-0317</div><div class="a" style="left:468px;bottom:80px;font-size:24px">PAGE 1 OF 3</div><div class="a" style="left:784px;bottom:80px;font-size:24px">OCT 22, 1999  3:17 AM</div>
<div class="a" style="left:22px;top:18px;width:470px;height:500px;background:#ebe6d8;transform:rotate(-4.2deg);box-shadow:5px 9px 22px rgba(0,0,0,.6);padding:20px"><img src="bw.png" style="width:430px;height:408px;object-fit:cover;filter:contrast(1.15) sepia(.12) brightness(1.3)"><div class="h" style="font-size:44px;color:#222;margin-top:12px;text-align:center">it was looking at me</div></div>
<svg class="a" style="left:66px;top:-14px;transform:rotate(-14deg);filter:drop-shadow(3px 4px 2px rgba(0,0,0,.5))" width="70" height="170" viewBox="0 0 70 170"><path d="M18 40v92a17 17 0 0 0 34 0V28a12 12 0 0 0-24 0v96a6 6 0 0 0 12 0V44" fill="none" stroke="#a7a9a8" stroke-width="5"/></svg>
<div class="a" style="right:96px;bottom:262px;border:6px solid #9d1f17;color:#9d1f17;font-family:O;font-weight:700;font-size:50px;letter-spacing:.09em;padding:4px 20px;transform:rotate(9deg);opacity:.68">ESCAPED</div>
<div class="a" style="inset:0;background:url(plaster_albedo.jpg) center/1000px;mix-blend-mode:multiply;opacity:.45"></div><div class="a" style="inset:0;background:url(grime_noise.png) center/1500px;mix-blend-mode:multiply;opacity:.16;filter:grayscale(1) contrast(1.4)"></div>
<div class="a" style="left:0;right:0;top:896px;height:9px;background:linear-gradient(rgba(60,45,25,.0),rgba(60,45,25,.32),rgba(255,250,235,.35),rgba(60,45,25,0))"></div>
<div class="a" style="left:-60px;bottom:-90px;width:330px;height:330px;border-radius:50%;border:15px solid rgba(94,56,20,.20);filter:blur(2px)"></div>
<div class="a" style="inset:0;background:radial-gradient(ellipse at 50% 50%,transparent 62%,rgba(66,44,18,.45) 100%)"></div>`;
(async()=>{fs.writeFileSync(B+'/_f.html',html);const b=await chromium.launch(),p=await b.newPage({viewport:{width:1200,height:1800}});await p.goto('file://'+B+'/_f.html');await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(250);await p.screenshot({path:B+'/Creep_File.png'});await b.close()})();
