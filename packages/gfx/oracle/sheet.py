#!/usr/bin/env python3
"""Has Chromium draw the sheet of src/painter.test.kova: python3 oracle/sheet.py. Cells of 64 px, four in a row."""
import json, os, subprocess
HERE = os.path.dirname(os.path.abspath(__file__))
PACKAGE = os.path.dirname(HERE)
WORK = os.environ.setdefault('ORACLE_DIR', '/var/tmp/gfxwork')

STAR = "x.beginPath();x.moveTo(32,4);x.lineTo(50,58);x.lineTo(4,24);x.lineTo(60,24);x.lineTo(14,58);x.closePath();"
WAVE = "x.beginPath();x.moveTo(6,40);x.bezierCurveTo(20,-20,40,90,58,14);x.quadraticCurveTo(66,60,30,56.5);"
PICTURE = """const t=document.createElement('canvas');t.width=t.height=8;const y=t.getContext('2d');
for(let i=0;i<64;i++){y.fillStyle=`rgb(${i*4},${(i*53)%256},${255-i*3})`;y.fillRect(i%8,i>>3,1,1)}"""
CELLS = [
    STAR + "x.fillStyle='#205080';x.fill('evenodd');",
    WAVE + "x.fillStyle='rgba(200,40,90,.6)';x.fill();",
    WAVE + "x.lineWidth=7;x.lineJoin='round';x.lineCap='round';x.setLineDash([12,9]);x.lineDashOffset=5;x.strokeStyle='#107040';x.stroke();",
    STAR + "x.lineWidth=.6;x.strokeStyle='#000';x.stroke();x.lineWidth=3;x.strokeStyle='rgba(255,120,0,.5)';x.stroke();",
    "g=x.createLinearGradient(5,8,50,60);g.addColorStop(0,'#f00');g.addColorStop(.4,'rgba(0,255,40,.5)');g.addColorStop(1,'#00f');x.fillStyle=g;x.fillRect(0,0,64,64);",
    "g=x.createRadialGradient(24,24,4,32,36,30);g.addColorStop(0,'#fff');g.addColorStop(.5,'#fa0');g.addColorStop(1,'#204');x.fillStyle=g;x.fillRect(2,2,60,60);",
    "g=x.createConicGradient(.7,30,34);g.addColorStop(0,'#0ff');g.addColorStop(.5,'#606');g.addColorStop(1,'#0ff');x.fillStyle=g;x.beginPath();x.ellipse(32,32,28,20,0,0,7);x.fill();",
    "x.drawImage(t,3.5,2,57,60);",
    "x.imageSmoothingEnabled=false;x.drawImage(t,4,4,56,56);",
    "x.translate(32,32);x.rotate(.5);x.fillStyle=x.createPattern(t,'repeat');x.fillRect(-24,-20,48,40);",
    "x.shadowBlur=12;x.shadowOffsetX=4;x.shadowOffsetY=6;x.shadowColor='rgba(0,0,40,.7)';x.fillStyle='#fff';x.beginPath();x.roundRect(12,10,34,30,8);x.fill();",
    "x.fillStyle='#3a7bd5';x.fillRect(8,8,48,48);x.globalCompositeOperation='multiply';x.fillStyle='#f0c040';x.fillRect(0,20,40,12);x.globalCompositeOperation='screen';x.fillRect(20,34,40,10);x.globalCompositeOperation='hue';x.fillRect(12,46,30,8);x.globalCompositeOperation='difference';x.fillRect(44,0,10,60);",
    STAR + "x.clip();x.fillStyle='#a03';x.fillRect(0,0,64,64);x.fillStyle='rgba(255,255,0,.4)';x.beginPath();x.ellipse(32,32,16,16,0,0,7);x.fill();",
    "x.filter='blur(3px)';x.fillStyle='#085';x.fillRect(16,16,32,26);",
    "x.beginPath();x.roundRect(6.25,7.5,50,46,[4,12,20,0]);x.lineWidth=1;x.strokeStyle='#777';x.stroke();x.beginPath();x.roundRect(14,14,34,32,9);x.fillStyle='#e33';x.fill();",
    "x.transform(1.1,.3,-.4,.8,14,2);x.fillStyle='#46c';x.fillRect(6,6,40,46);x.lineWidth=4;x.strokeStyle='#222';x.strokeRect(14,14,22,28);",
]
js = PICTURE + ";let g;const o=document.createElement('canvas');o.width=o.height=256;const x=o.getContext('2d',{willReadFrequently:true});x.fillStyle='#fff';x.fillRect(0,0,256,256);"
for i, cell in enumerate(CELLS):
    js += f"x.save();x.beginPath();x.rect({i % 4 * 64},{i // 4 * 64},64,64);x.clip();x.translate({i % 4 * 64},{i // 4 * 64});{cell}x.restore();"
job = {'html': '', 'eval': '(()=>{' + js + "return o.toDataURL('image/png')})()"}
answer = json.loads(subprocess.run([PACKAGE + '/../../tools/oracle/oracle.sh'], input=json.dumps(job) + '\n', capture_output=True, text=True, check=True).stdout.splitlines()[-1])
import base64
os.makedirs(PACKAGE + '/src/testdata', exist_ok=True)
data = base64.b64decode(answer['eval'].split(',')[1])
open(PACKAGE + '/src/testdata/sheet.png', 'wb').write(data)
print(len(data), 'bytes')
