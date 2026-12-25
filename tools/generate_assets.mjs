// Generates the PNG assets used by RSZ Garage 528.
// Run with: node tools/generate_assets.mjs
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';

const OUT_DIR = path.resolve('assets/images');
const SCALE = 2; // supersampling for smooth edges

const hex = (value, alpha = 255) => {
  const clean = value.replace('#', '');
  return [
    parseInt(clean.slice(0, 2), 16),
    parseInt(clean.slice(2, 4), 16),
    parseInt(clean.slice(4, 6), 16),
    alpha,
  ];
};

const C = {
  brand: '#D32F2F',
  brandDark: '#9B1C1C',
  brandLight: '#FF6B6B',
  soft: '#FFEBEE',
  charcoal: '#16181D',
  charcoalMid: '#22262E',
  slate: '#2E3440',
  white: '#FFFFFF',
  offWhite: '#F7F7F8',
  muted: '#C9CDD6',
  gold: '#F6B93B',
  blue: '#3D7EA6',
};

class Canvas {
  constructor(width, height) {
    this.width = width * SCALE;
    this.height = height * SCALE;
    this.data = new Uint8ClampedArray(this.width * this.height * 4);
  }

  blend(x, y, color) {
    x = Math.round(x);
    y = Math.round(y);
    if (x < 0 || y < 0 || x >= this.width || y >= this.height) return;
    const a = (color[3] ?? 255) / 255;
    if (a <= 0) return;
    const i = (y * this.width + x) * 4;
    const inv = 1 - a;
    this.data[i] = color[0] * a + this.data[i] * inv;
    this.data[i + 1] = color[1] * a + this.data[i + 1] * inv;
    this.data[i + 2] = color[2] * a + this.data[i + 2] * inv;
    this.data[i + 3] = Math.min(255, this.data[i + 3] + color[3] * inv);
  }

  colorAt(x, y, color) {
    return typeof color === 'function' ? color(x / SCALE, y / SCALE) : color;
  }

  rect(x, y, w, h, color) {
    const x0 = Math.max(0, Math.floor(x * SCALE));
    const y0 = Math.max(0, Math.floor(y * SCALE));
    const x1 = Math.min(this.width, Math.ceil((x + w) * SCALE));
    const y1 = Math.min(this.height, Math.ceil((y + h) * SCALE));
    for (let py = y0; py < y1; py++) {
      for (let px = x0; px < x1; px++) this.blend(px, py, this.colorAt(px, py, color));
    }
  }

  roundRect(x, y, w, h, r, color) {
    const x0 = Math.max(0, Math.floor(x * SCALE));
    const y0 = Math.max(0, Math.floor(y * SCALE));
    const x1 = Math.min(this.width, Math.ceil((x + w) * SCALE));
    const y1 = Math.min(this.height, Math.ceil((y + h) * SCALE));
    for (let py = y0; py < y1; py++) {
      for (let px = x0; px < x1; px++) {
        const gx = px / SCALE;
        const gy = py / SCALE;
        const dx = Math.max(x + r - gx, 0, gx - (x + w - r));
        const dy = Math.max(y + r - gy, 0, gy - (y + h - r));
        if (dx * dx + dy * dy <= r * r) {
          this.blend(px, py, this.colorAt(px, py, color));
        }
      }
    }
  }

  circle(cx, cy, r, color, stroke = 0) {
    const x0 = Math.max(0, Math.floor((cx - r - stroke) * SCALE));
    const y0 = Math.max(0, Math.floor((cy - r - stroke) * SCALE));
    const x1 = Math.min(this.width, Math.ceil((cx + r + stroke) * SCALE));
    const y1 = Math.min(this.height, Math.ceil((cy + r + stroke) * SCALE));
    for (let py = y0; py < y1; py++) {
      for (let px = x0; px < x1; px++) {
        const gx = px / SCALE - cx;
        const gy = py / SCALE - cy;
        const d = Math.sqrt(gx * gx + gy * gy);
        const inside = stroke > 0
          ? d <= r && d >= r - stroke
          : d <= r;
        if (inside) this.blend(px, py, this.colorAt(px, py, color));
      }
    }
  }

  line(x1, y1, x2, y2, width, color) {
    const half = width / 2;
    const minX = Math.max(0, Math.floor((Math.min(x1, x2) - half) * SCALE));
    const maxX = Math.min(this.width, Math.ceil((Math.max(x1, x2) + half) * SCALE));
    const minY = Math.max(0, Math.floor((Math.min(y1, y2) - half) * SCALE));
    const maxY = Math.min(this.height, Math.ceil((Math.max(y1, y2) + half) * SCALE));
    const vx = x2 - x1;
    const vy = y2 - y1;
    const len2 = vx * vx + vy * vy || 1;
    for (let py = minY; py < maxY; py++) {
      for (let px = minX; px < maxX; px++) {
        const gx = px / SCALE;
        const gy = py / SCALE;
        const t = Math.max(0, Math.min(1, ((gx - x1) * vx + (gy - y1) * vy) / len2));
        const dx = gx - (x1 + t * vx);
        const dy = gy - (y1 + t * vy);
        if (dx * dx + dy * dy <= half * half) {
          this.blend(px, py, this.colorAt(px, py, color));
        }
      }
    }
  }

  polygon(points, color) {
    const ys = points.map((p) => p[1]);
    const xs = points.map((p) => p[0]);
    const minY = Math.max(0, Math.floor(Math.min(...ys) * SCALE));
    const maxY = Math.min(this.height, Math.ceil(Math.max(...ys) * SCALE));
    const minX = Math.max(0, Math.floor(Math.min(...xs) * SCALE));
    const maxX = Math.min(this.width, Math.ceil(Math.max(...xs) * SCALE));
    for (let py = minY; py < maxY; py++) {
      const gy = py / SCALE;
      const intersections = [];
      for (let i = 0; i < points.length; i++) {
        const [ax, ay] = points[i];
        const [bx, by] = points[(i + 1) % points.length];
        if ((ay <= gy && by > gy) || (by <= gy && ay > gy)) {
          intersections.push(ax + ((gy - ay) / (by - ay)) * (bx - ax));
        }
      }
      intersections.sort((a, b) => a - b);
      for (let k = 0; k < intersections.length - 1; k += 2) {
        const start = Math.max(minX, Math.floor(intersections[k] * SCALE));
        const end = Math.min(maxX, Math.ceil(intersections[k + 1] * SCALE));
        for (let px = start; px < end; px++) {
          this.blend(px, py, this.colorAt(px, py, color));
        }
      }
    }
  }

  glow(cx, cy, radius, color, alpha = 90) {
    const x0 = Math.max(0, Math.floor((cx - radius) * SCALE));
    const y0 = Math.max(0, Math.floor((cy - radius) * SCALE));
    const x1 = Math.min(this.width, Math.ceil((cx + radius) * SCALE));
    const y1 = Math.min(this.height, Math.ceil((cy + radius) * SCALE));
    for (let py = y0; py < y1; py++) {
      for (let px = x0; px < x1; px++) {
        const dx = px / SCALE - cx;
        const dy = py / SCALE - cy;
        const t = 1 - Math.sqrt(dx * dx + dy * dy) / radius;
        if (t > 0) this.blend(px, py, [color[0], color[1], color[2], alpha * t * t]);
      }
    }
  }

  toPNG(width, height) {
    // Box-filter downsample from the supersampled buffer to the target size.
    const raw = Buffer.alloc((width * 4 + 1) * height);
    const stepX = this.width / width;
    const stepY = this.height / height;
    for (let y = 0; y < height; y++) {
      const rowStart = y * (width * 4 + 1);
      raw[rowStart] = 0; // filter type None
      for (let x = 0; x < width; x++) {
        let r = 0, g = 0, b = 0, a = 0, n = 0;
        const y0 = Math.floor(y * stepY);
        const y1 = Math.min(this.height, Math.ceil((y + 1) * stepY));
        const x0 = Math.floor(x * stepX);
        const x1 = Math.min(this.width, Math.ceil((x + 1) * stepX));
        for (let py = y0; py < y1; py++) {
          for (let px = x0; px < x1; px++) {
            const i = (py * this.width + px) * 4;
            r += this.data[i];
            g += this.data[i + 1];
            b += this.data[i + 2];
            a += this.data[i + 3];
            n++;
          }
        }
        const out = rowStart + 1 + x * 4;
        // Un-premultiply from source-over accumulation for correct downsampled alpha.
        const alpha = a / n / 255;
        raw[out] = alpha > 0 ? Math.min(255, r / n / alpha) : 0;
        raw[out + 1] = alpha > 0 ? Math.min(255, g / n / alpha) : 0;
        raw[out + 2] = alpha > 0 ? Math.min(255, b / n / alpha) : 0;
        raw[out + 3] = a / n;
      }
    }
    return makePNG(width, height, raw);
  }
}

const CRC_TABLE = (() => {
  const table = new Uint32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    table[n] = c >>> 0;
  }
  return table;
})();

function crc32(buf) {
  let c = 0xffffffff;
  for (const byte of buf) c = CRC_TABLE[(c ^ byte) & 0xff] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}

function chunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length, 0);
  const body = Buffer.concat([Buffer.from(type, 'ascii'), data]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(body), 0);
  return Buffer.concat([len, body, crc]);
}

function makePNG(width, height, raw) {
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8; // bit depth
  ihdr[9] = 6; // RGBA
  return Buffer.concat([
    Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
    chunk('IHDR', ihdr),
    chunk('IDAT', zlib.deflateSync(raw, { level: 9 })),
    chunk('IEND', Buffer.alloc(0)),
  ]);
}

const lerpColor = (a, b, t) => [
  a[0] + (b[0] - a[0]) * t,
  a[1] + (b[1] - a[1]) * t,
  a[2] + (b[2] - a[2]) * t,
  255,
];

const save = (name, canvas, w, h, outDir = OUT_DIR) => {
  fs.mkdirSync(outDir, { recursive: true });
  fs.writeFileSync(path.join(outDir, name), canvas.toPNG(w, h));
  console.log(`wrote ${path.relative(process.cwd(), path.join(outDir, name))}`);
};

// 1. Garage hero banner (1600 x 900): dark left area for text, stylized bike on the right.
{
  const W = 1600, H = 900;
  const c = new Canvas(W, H);
  c.rect(0, 0, W, H, (x, y) => {
    const t = Math.min(1, x / W * 0.85 + y / H * 0.15);
    return lerpColor(hex(C.charcoal), hex('#3A1618'), t);
  });
  c.glow(1280, 410, 560, hex(C.brand), 110);
  c.glow(980, 760, 420, hex('#FF5252'), 45);
  // diagonal speed stripes
  for (let i = -6; i < 16; i++) {
    const x = i * 130;
    c.polygon([[x, H], [x + 55, H], [x + 455, 0], [x + 400, 0]],
      hex(C.white, i % 3 === 0 ? 12 : 6));
  }
  // ground line + platform
  c.rect(0, 715, W, 3, hex(C.brandLight, 120));
  c.rect(0, 718, W, H - 718, (x, y) => [14, 15, 19, Math.min(160, (y - 718) * 2)]);
  // stylized motorcycle silhouette on the right
  const rear = [1085, 610], front = [1435, 610];
  c.circle(rear[0], rear[1], 112, hex('#0B0C10'), 26);
  c.circle(rear[0], rear[1], 86, hex(C.slate, 140), 4);
  c.circle(rear[0], rear[1], 28, hex(C.muted, 170));
  c.circle(front[0], front[1], 112, hex('#0B0C10'), 26);
  c.circle(front[0], front[1], 86, hex(C.slate, 140), 4);
  c.circle(front[0], front[1], 28, hex(C.muted, 170));
  for (let i = 0; i < 10; i++) {
    const a = (i / 10) * Math.PI * 2;
    c.line(rear[0] + Math.cos(a) * 30, rear[1] + Math.sin(a) * 30,
      rear[0] + Math.cos(a) * 84, rear[1] + Math.sin(a) * 84, 5, hex(C.muted, 80));
    c.line(front[0] + Math.cos(a) * 30, front[1] + Math.sin(a) * 30,
      front[0] + Math.cos(a) * 84, front[1] + Math.sin(a) * 84, 5, hex(C.muted, 80));
  }
  // body / tank / seat
  c.polygon([[1030, 570], [1110, 475], [1220, 455], [1320, 490], [1400, 420], [1460, 440],
    [1415, 570], [1330, 585], [1200, 580], [1140, 610]], hex(C.brand, 235));
  c.polygon([[1110, 475], [1220, 455], [1310, 485], [1215, 515], [1125, 510]], hex(C.brandLight, 180));
  c.polygon([[1000, 505], [1120, 490], [1150, 520], [1030, 535]], hex(C.charcoalMid));
  c.line(1380, 440, 1470, 335, 18, hex(C.muted, 220)); // fork
  c.line(1460, 340, 1520, 340, 10, hex(C.muted, 220)); // handlebar
  c.line(1330, 500, 1100, 610, 16, hex(C.charcoalMid));
  c.circle(1290, 540, 36, hex(C.charcoal), 10);
  c.circle(1290, 540, 16, hex(C.brandLight, 200));
  c.roundRect(1440, 385, 55, 24, 10, hex(C.gold)); // headlight
  c.glow(1468, 397, 110, hex(C.gold), 90);
  // framing accents
  c.roundRect(44, 44, 1512, 812, 28, hex(C.white, 0), 0);
  c.rect(44, 44, 6, 190, hex(C.brand));
  save('garage_banner.png', c, W, H);
}

// 2. App logo (512 x 512): red shield + wrench/gear emblem on dark square.
function drawLogo(fullBleed = false) {
  const W = 512, H = 512;
  const c = new Canvas(W, H);
  c.roundRect(0, 0, W, H, fullBleed ? 0 : 96, (x, y) => lerpColor(hex('#242830'), hex(C.charcoal), y / H));
  c.glow(256, 250, 240, hex(C.brand), 70);
  // outer badge
  c.polygon([[256, 54], [424, 118], [404, 322], [256, 456], [108, 322], [88, 118]], hex(C.brand));
  c.polygon([[256, 78], [400, 136], [382, 310], [256, 430], [130, 310], [112, 136]], hex(C.brandDark));
  // gear ring
  c.circle(256, 252, 112, hex(C.white));
  for (let i = 0; i < 12; i++) {
    const a = (i / 12) * Math.PI * 2;
    const cx = 256 + Math.cos(a) * 116;
    const cy = 252 + Math.sin(a) * 116;
    c.circle(cx, cy, 20, hex(C.white));
  }
  c.circle(256, 252, 82, hex(C.brandDark));
  // crossed wrench strokes
  c.line(192, 312, 320, 184, 28, hex(C.white));
  c.circle(186, 318, 24, hex(C.white));
  c.circle(186, 318, 10, hex(C.brandDark));
  c.line(192, 184, 320, 312, 28, hex(C.white));
  c.circle(326, 318, 24, hex(C.white));
  c.circle(326, 318, 10, hex(C.brandDark));
  c.circle(256, 248, 22, hex(C.brand));
  // speed bars under badge
  c.roundRect(172, 462, 168, 12, 6, hex(C.brandLight));
  return c;
}

save('garage_logo.png', drawLogo(), 512, 512);

// Launcher icons derived from the same emblem.
{
  const androidIcons = {
    'mipmap-mdpi': 48,
    'mipmap-hdpi': 72,
    'mipmap-xhdpi': 96,
    'mipmap-xxhdpi': 144,
    'mipmap-xxxhdpi': 192,
  };
  const iosIcons = [
    ['Icon-App-20x20@1x.png', 20],
    ['Icon-App-20x20@2x.png', 40],
    ['Icon-App-20x20@3x.png', 60],
    ['Icon-App-29x29@1x.png', 29],
    ['Icon-App-29x29@2x.png', 58],
    ['Icon-App-29x29@3x.png', 87],
    ['Icon-App-40x40@1x.png', 40],
    ['Icon-App-40x40@2x.png', 80],
    ['Icon-App-40x40@3x.png', 120],
    ['Icon-App-60x60@2x.png', 120],
    ['Icon-App-60x60@3x.png', 180],
    ['Icon-App-76x76@1x.png', 76],
    ['Icon-App-76x76@2x.png', 152],
    ['Icon-App-83.5x83.5@2x.png', 167],
    ['Icon-App-1024x1024@1x.png', 1024],
  ];
  const iconCanvas = drawLogo(true);
  for (const [folder, size] of Object.entries(androidIcons)) {
    save('ic_launcher.png', iconCanvas, size, size,
      path.resolve('android/app/src/main/res', folder));
  }
  const iosDir = path.resolve('ios/Runner/Assets.xcassets/AppIcon.appiconset');
  for (const [name, size] of iosIcons) {
    save(name, iconCanvas, size, size, iosDir);
  }
}

// 3. Photo upload placeholder (800 x 600).
{
  const W = 800, H = 600;
  const c = new Canvas(W, H);
  c.rect(0, 0, W, H, (x, y) => lerpColor(hex('#FFF5F5'), hex('#F5F6F8'), y / H));
  c.glow(400, 285, 300, hex(C.brand), 18);
  for (let x = 0; x < W; x += 40) c.line(x, 0, x, H, 1, hex(C.brand, 10));
  for (let y = 0; y < H; y += 40) c.line(0, y, W, y, 1, hex(C.brand, 10));
  // dashed frame
  const left = 245, top = 165, right = 555, bottom = 435;
  for (let x = left; x < right; x += 28) {
    c.rect(x, top, Math.min(16, right - x), 4, hex(C.brand, 120));
    c.rect(x, bottom - 4, Math.min(16, right - x), 4, hex(C.brand, 120));
  }
  for (let y = top; y < bottom; y += 28) {
    c.rect(left, y, 4, Math.min(16, bottom - y), hex(C.brand, 120));
    c.rect(right - 4, y, 4, Math.min(16, bottom - y), hex(C.brand, 120));
  }
  // camera icon
  c.roundRect(320, 240, 160, 118, 18, hex(C.brand, 210));
  c.polygon([[360, 240], [376, 216], [424, 216], [440, 240]], hex(C.brand, 210));
  c.circle(400, 298, 38, hex(C.white));
  c.circle(400, 298, 24, hex(C.brand, 210));
  c.circle(454, 262, 8, hex(C.white));
  c.line(400, 380, 400, 410, 6, hex(C.brand, 120));
  c.circle(400, 414, 8, hex(C.brand, 120));
  save('photo_placeholder.png', c, W, H);
}

// Shared service card illustration helper (800 x 600).
function serviceCard(filename, baseA, baseB, accent, drawMotif) {
  const W = 800, H = 600;
  const c = new Canvas(W, H);
  c.rect(0, 0, W, H, (x, y) => lerpColor(hex(baseA), hex(baseB), (x + y) / (W + H)));
  c.glow(620, 160, 320, hex(accent), 55);
  c.glow(180, 520, 260, hex(C.white), 45);
  // subtle diagonal stripes
  for (let i = -3; i < 10; i++) {
    const x = i * 120;
    c.polygon([[x, H], [x + 36, H], [x + 300, 0], [x + 264, 0]], hex(C.white, 14));
  }
  c.roundRect(36, 36, W - 72, H - 72, 28, hex(C.white, 0), 0);
  c.roundRect(56, 56, 96, 10, 5, hex(accent));
  drawMotif(c);
  save(filename, c, W, H);
}

// 4. Ganti Oli — oil drop + bottle.
serviceCard('service_oli.png', '#2A1A1C', C.brandDark, C.brandLight, (c) => {
  c.circle(540, 310, 205, hex('#FFFFFF', 24));
  c.circle(540, 310, 160, hex('#FFFFFF', 24));
  // oil bottle
  c.roundRect(395, 220, 150, 240, 26, hex(C.white));
  c.roundRect(440, 178, 60, 52, 10, hex(C.charcoalMid));
  c.roundRect(428, 164, 84, 22, 8, hex(C.gold));
  c.roundRect(415, 300, 110, 110, 14, hex(C.brand));
  // drop
  c.circle(610, 380, 40, hex(C.gold));
  c.polygon([[580, 370], [640, 370], [610, 460]], hex(C.gold));
  c.circle(596, 366, 12, hex('#FFE29A'));
  // shine
  c.roundRect(412, 240, 16, 175, 8, hex(C.brandLight, 90));
  c.line(260, 480, 720, 480, 6, hex(C.white, 50));
});

// 5. Servis Berkala — wrench + check calendar/gauge.
serviceCard('service_berkala.png', '#182733', '#263A4B', C.blue, (c) => {
  c.circle(400, 300, 200, hex('#FFFFFF', 20));
  c.circle(400, 300, 150, hex('#FFFFFF', 18));
  // gauge arc via dots
  for (let i = 0; i <= 40; i++) {
    const a = Math.PI * 0.75 + (i / 40) * Math.PI * 1.5;
    c.circle(400 + Math.cos(a) * 140, 300 + Math.sin(a) * 140, i % 5 === 0 ? 7 : 4,
      hex(i > 28 ? C.brandLight : C.white, 190));
  }
  c.circle(400, 300, 112, hex(C.charcoalMid));
  c.circle(400, 300, 92, hex('#FFFFFF', 235));
  // checkmark
  c.line(355, 302, 388, 335, 20, hex(C.brand));
  c.line(388, 335, 452, 265, 20, hex(C.brand));
  // wrench diagonal
  c.line(505, 470, 620, 355, 26, hex(C.muted));
  c.circle(632, 343, 30, hex(C.muted));
  c.circle(632, 343, 14, hex(C.charcoalMid));
  c.line(240, 470, 700, 470, 6, hex(C.white, 50));
});

// 6. Tune Up — engine/gear + spark.
serviceCard('service_tuneup.png', '#1C1C22', '#3A2020', C.gold, (c) => {
  c.circle(400, 300, 205, hex('#FFFFFF', 20));
  c.circle(400, 300, 155, hex('#FFFFFF', 18));
  // big gear
  c.circle(400, 300, 118, hex(C.white));
  for (let i = 0; i < 10; i++) {
    const a = (i / 10) * Math.PI * 2;
    c.circle(400 + Math.cos(a) * 122, 300 + Math.sin(a) * 122, 24, hex(C.white));
  }
  c.circle(400, 300, 74, hex(C.charcoalMid));
  c.circle(400, 300, 36, hex(C.gold));
  // small gear
  c.circle(550, 210, 56, hex(C.brandLight));
  for (let i = 0; i < 8; i++) {
    const a = (i / 8) * Math.PI * 2;
    c.circle(550 + Math.cos(a) * 58, 210 + Math.sin(a) * 58, 13, hex(C.brandLight));
  }
  c.circle(550, 210, 24, hex(C.charcoalMid));
  // spark bolts
  c.polygon([[250, 225], [280, 225], [262, 260], [290, 260], [235, 315], [250, 275], [228, 275]], hex(C.gold));
  c.polygon([[560, 390], [585, 390], [570, 420], [595, 420], [545, 468], [558, 432], [540, 432]], hex(C.gold));
  c.line(240, 480, 700, 480, 6, hex(C.white, 50));
});
