import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";
import { fileURLToPath } from "node:url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const root = path.resolve(__dirname, "..", "..");

const frameCount = 8;
const refinedSheetDir = "Assets/Characters/P0/SpritesheetsRefined";
const refinedFrameDir = "Assets/Characters/P0/GeneratedFramesRefined";
const actionSheetDir = "Assets/Characters/P0/ActionSheets";
const actionFrameDir = "Assets/Characters/P0/GeneratedActionFrames";
const actionDefs = {
  idle: { frameCount: 8, fps: 7, loop: true },
  move: { frameCount: 8, fps: 10, loop: true },
  attack: { frameCount: 6, fps: 12, loop: false },
  hurt: { frameCount: 4, fps: 10, loop: false },
  death: { frameCount: 6, fps: 8, loop: false },
};
const actors = [
  {
    id: "CHR_PLR_001",
    source: "prd/character_handdrawn_crops/model_only/001_CHR_PLR_001_model.png",
    out: `${refinedSheetDir}/CHR_PLR_001_idle_refined_8f.png`,
    actionPrefix: `${actionSheetDir}/CHR_PLR_001`,
    frame: [192, 288],
    fitHeight: 248,
    motion: "cloak",
  },
  {
    id: "ENM_NML_001",
    source: "prd/character_handdrawn_crops/model_only/002_ENM_NML_001_model.png",
    out: `${refinedSheetDir}/ENM_NML_001_ash_crawler_idle_refined_8f.png`,
    actionPrefix: `${actionSheetDir}/ENM_NML_001_ash_crawler`,
    frame: [160, 128],
    fitHeight: 82,
    motion: "crawler",
  },
  {
    id: "ENM_NML_002",
    source: "prd/character_handdrawn_crops/model_only/003_ENM_NML_002_model.png",
    out: `${refinedSheetDir}/ENM_NML_002_ash_moth_idle_refined_8f.png`,
    actionPrefix: `${actionSheetDir}/ENM_NML_002_ash_moth`,
    frame: [160, 128],
    fitHeight: 88,
    motion: "hover",
  },
  {
    id: "ENM_NML_003",
    source: "prd/character_handdrawn_crops/model_only/004_ENM_NML_003_model.png",
    out: `${refinedSheetDir}/ENM_NML_003_cave_bat_idle_refined_8f.png`,
    actionPrefix: `${actionSheetDir}/ENM_NML_003_cave_bat`,
    frame: [160, 160],
    fitHeight: 118,
    motion: "hover",
  },
  {
    id: "ENM_NML_004",
    source: "prd/character_handdrawn_crops/model_only/005_ENM_NML_004_model.png",
    out: `${refinedSheetDir}/ENM_NML_004_crystal_spider_idle_refined_8f.png`,
    actionPrefix: `${actionSheetDir}/ENM_NML_004_crystal_spider`,
    frame: [160, 160],
    fitHeight: 122,
    motion: "crawler",
  },
  {
    id: "ENM_ELT_001",
    source: "prd/character_handdrawn_crops/model_only/029_ENM_ELT_001_model.png",
    out: `${refinedSheetDir}/ENM_ELT_001_grave_gargoyle_idle_refined_8f.png`,
    actionPrefix: `${actionSheetDir}/ENM_ELT_001_grave_gargoyle`,
    frame: [192, 192],
    fitHeight: 150,
    motion: "heavy",
  },
  {
    id: "BOSS_001",
    source: "prd/character_handdrawn_crops/model_only/041_BOSS_001_model.png",
    out: `${refinedSheetDir}/BOSS_001_crystal_guardian_idle_refined_8f.png`,
    actionPrefix: `${actionSheetDir}/BOSS_001_crystal_guardian`,
    frame: [256, 256],
    fitHeight: 212,
    motion: "heavy",
  },
];

const signature = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);

function ensure(dir) {
  fs.mkdirSync(dir, { recursive: true });
}

function idx(width, x, y) {
  return (y * width + x) * 4;
}

function clamp(value, min = 0, max = 255) {
  return Math.max(min, Math.min(max, Math.round(value)));
}

function crc32(buffer) {
  let c = 0xffffffff;
  for (const byte of buffer) c = crcTable[(c ^ byte) & 0xff] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}

const crcTable = (() => {
  const table = new Uint32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    table[n] = c >>> 0;
  }
  return table;
})();

function chunk(type, data) {
  const typeBuffer = Buffer.from(type, "ascii");
  const length = Buffer.alloc(4);
  length.writeUInt32BE(data.length, 0);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(Buffer.concat([typeBuffer, data])), 0);
  return Buffer.concat([length, typeBuffer, data, crc]);
}

function encodePng(width, height, pixels) {
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8;
  ihdr[9] = 6;

  const raw = Buffer.alloc((width * 4 + 1) * height);
  for (let y = 0; y < height; y++) {
    const rowStart = y * (width * 4 + 1);
    raw[rowStart] = 0;
    pixels.copy(raw, rowStart + 1, y * width * 4, (y + 1) * width * 4);
  }

  return Buffer.concat([
    signature,
    chunk("IHDR", ihdr),
    chunk("IDAT", zlib.deflateSync(raw, { level: 9 })),
    chunk("IEND", Buffer.alloc(0)),
  ]);
}

function paeth(a, b, c) {
  const p = a + b - c;
  const pa = Math.abs(p - a);
  const pb = Math.abs(p - b);
  const pc = Math.abs(p - c);
  if (pa <= pb && pa <= pc) return a;
  if (pb <= pc) return b;
  return c;
}

function decodePng(file) {
  const buffer = fs.readFileSync(file);
  if (!buffer.subarray(0, 8).equals(signature)) throw new Error(`Not a PNG: ${file}`);

  let offset = 8;
  let width = 0;
  let height = 0;
  let bitDepth = 0;
  let colorType = 0;
  let interlace = 0;
  const idat = [];
  while (offset < buffer.length) {
    const length = buffer.readUInt32BE(offset);
    const type = buffer.toString("ascii", offset + 4, offset + 8);
    const data = buffer.subarray(offset + 8, offset + 8 + length);
    offset += 12 + length;
    if (type === "IHDR") {
      width = data.readUInt32BE(0);
      height = data.readUInt32BE(4);
      bitDepth = data[8];
      colorType = data[9];
      interlace = data[12];
    } else if (type === "IDAT") {
      idat.push(data);
    } else if (type === "IEND") {
      break;
    }
  }

  if (bitDepth !== 8 || interlace !== 0 || (colorType !== 2 && colorType !== 6)) {
    throw new Error(`Unsupported PNG format for ${file}: bitDepth=${bitDepth}, colorType=${colorType}, interlace=${interlace}`);
  }

  const bpp = colorType === 6 ? 4 : 3;
  const stride = width * bpp;
  const inflated = zlib.inflateSync(Buffer.concat(idat));
  const decoded = Buffer.alloc(width * height * bpp);
  let srcOffset = 0;
  for (let y = 0; y < height; y++) {
    const filter = inflated[srcOffset++];
    const row = inflated.subarray(srcOffset, srcOffset + stride);
    srcOffset += stride;
    const outStart = y * stride;
    const prevStart = (y - 1) * stride;
    for (let x = 0; x < stride; x++) {
      const left = x >= bpp ? decoded[outStart + x - bpp] : 0;
      const up = y > 0 ? decoded[prevStart + x] : 0;
      const upLeft = y > 0 && x >= bpp ? decoded[prevStart + x - bpp] : 0;
      let value = row[x];
      if (filter === 1) value = (value + left) & 255;
      else if (filter === 2) value = (value + up) & 255;
      else if (filter === 3) value = (value + Math.floor((left + up) / 2)) & 255;
      else if (filter === 4) value = (value + paeth(left, up, upLeft)) & 255;
      else if (filter !== 0) throw new Error(`Unsupported PNG filter ${filter} in ${file}`);
      decoded[outStart + x] = value;
    }
  }

  const pixels = Buffer.alloc(width * height * 4);
  for (let i = 0, j = 0; i < width * height; i++, j += bpp) {
    const out = i * 4;
    pixels[out] = decoded[j];
    pixels[out + 1] = decoded[j + 1];
    pixels[out + 2] = decoded[j + 2];
    pixels[out + 3] = colorType === 6 ? decoded[j + 3] : 255;
  }

  return { width, height, pixels };
}

function alphaForSketchPixel(r, g, b, a) {
  if (a === 0) return 0;
  const luma = r * 0.299 + g * 0.587 + b * 0.114;
  if (luma >= 252) return 0;
  if (luma >= 230) return clamp((252 - luma) * 7, 0, 155);
  if (luma >= 206) return clamp(120 + (230 - luma) * 4, 110, 230);
  return 255;
}

function normalizeSource(source) {
  const pixels = Buffer.alloc(source.width * source.height * 4);
  for (let y = 0; y < source.height; y++) {
    for (let x = 0; x < source.width; x++) {
      const i = idx(source.width, x, y);
      const a = alphaForSketchPixel(source.pixels[i], source.pixels[i + 1], source.pixels[i + 2], source.pixels[i + 3]);
      pixels[i] = clamp(source.pixels[i] * 0.55);
      pixels[i + 1] = clamp(source.pixels[i + 1] * 0.55);
      pixels[i + 2] = clamp(source.pixels[i + 2] * 0.60 + 8);
      pixels[i + 3] = a;
    }
  }
  return { ...source, pixels };
}

function sampleNearest(source, x, y) {
  const sx = Math.round(x);
  const sy = Math.round(y);
  if (sx < 0 || sy < 0 || sx >= source.width || sy >= source.height) return [0, 0, 0, 0];
  const i = idx(source.width, sx, sy);
  return [source.pixels[i], source.pixels[i + 1], source.pixels[i + 2], source.pixels[i + 3]];
}

function sampleBilinear(source, x, y) {
  if (x < 0 || y < 0 || x >= source.width - 1 || y >= source.height - 1) {
    return sampleNearest(source, x, y);
  }

  const x0 = Math.floor(x);
  const y0 = Math.floor(y);
  const tx = x - x0;
  const ty = y - y0;
  const samples = [
    [x0, y0, (1 - tx) * (1 - ty)],
    [x0 + 1, y0, tx * (1 - ty)],
    [x0, y0 + 1, (1 - tx) * ty],
    [x0 + 1, y0 + 1, tx * ty],
  ];

  let premulR = 0;
  let premulG = 0;
  let premulB = 0;
  let alpha = 0;
  for (const [sx, sy, weight] of samples) {
    const i = idx(source.width, sx, sy);
    const a = (source.pixels[i + 3] / 255) * weight;
    alpha += a;
    premulR += source.pixels[i] * a;
    premulG += source.pixels[i + 1] * a;
    premulB += source.pixels[i + 2] * a;
  }

  if (alpha <= 0) return [0, 0, 0, 0];
  return [clamp(premulR / alpha), clamp(premulG / alpha), clamp(premulB / alpha), clamp(alpha * 255)];
}

function putBlend(dst, width, height, x, y, rgba) {
  x = Math.round(x);
  y = Math.round(y);
  if (x < 0 || y < 0 || x >= width || y >= height || rgba[3] <= 0) return;
  const i = idx(width, x, y);
  if (i < 0 || i + 3 >= dst.length) return;
  const sa = rgba[3] / 255;
  const da = dst[i + 3] / 255;
  const oa = sa + da * (1 - sa);
  if (oa <= 0) return;
  dst[i] = clamp((rgba[0] * sa + dst[i] * da * (1 - sa)) / oa);
  dst[i + 1] = clamp((rgba[1] * sa + dst[i + 1] * da * (1 - sa)) / oa);
  dst[i + 2] = clamp((rgba[2] * sa + dst[i + 2] * da * (1 - sa)) / oa);
  dst[i + 3] = clamp(oa * 255);
}

function frameMotion(actor, frameIndex, totalFrames, actionName = "idle") {
  const phase = Math.sin((Math.PI * 2 * frameIndex) / totalFrames);
  const wing = Math.sin((Math.PI * 4 * frameIndex) / totalFrames);
  const progress = totalFrames <= 1 ? 0 : frameIndex / (totalFrames - 1);
  const values = {
    scaleX: 1,
    scaleY: 1,
    offsetX: 0,
    offsetY: 0,
    shear: 0,
  };

  if (actionName === "move") {
    values.offsetX = Math.round(phase * 1.0);
    values.offsetY = actor.motion === "hover" ? Math.round(-Math.abs(phase) * 1.6) : 0;
    values.shear = wing * 0.004;
  } else if (actionName === "attack") {
    values.offsetX = Math.round((progress - 0.35) * 4.0);
    values.shear = Math.sin(Math.PI * progress) * 0.014;
  } else if (actionName === "hurt") {
    values.offsetX = frameIndex % 2 === 0 ? -2 : 2;
    values.shear = (frameIndex % 2 === 0 ? -1 : 1) * 0.006;
  } else if (actionName === "death") {
    values.offsetY = Math.round(progress * 5.0);
    values.scaleX = 1.0 + progress * 0.04;
    values.scaleY = 1.0 - progress * 0.08;
  } else if (actor.motion === "hover") {
    values.offsetY = 0;
    values.offsetX = 0;
  } else if (actor.motion === "crawler") {
    values.offsetX = 0;
    values.offsetY = 0;
  } else if (actor.motion === "cloak") {
    values.shear = 0;
  }
  return values;
}

function renderFrame(source, actor, frameIndex, actionName = "idle", totalFrames = frameCount) {
  const [frameW, frameH] = actor.frame;
  const frame = Buffer.alloc(frameW * frameH * 4);
  const baseScale = actor.fitHeight / source.height;
  const motion = frameMotion(actor, frameIndex, totalFrames, actionName);
  const scaleX = baseScale * motion.scaleX;
  const scaleY = baseScale * motion.scaleY;
  const dstW = source.width * scaleX;
  const dstH = source.height * scaleY;
  const anchorX = frameW / 2 + motion.offsetX;
  const anchorY = frameH - Math.max(8, Math.floor(frameH * 0.08)) + motion.offsetY;
  const left = anchorX - dstW / 2;
  const top = anchorY - dstH;

  for (let y = 0; y < Math.ceil(dstH); y++) {
    for (let x = 0; x < Math.ceil(dstW); x++) {
      const localY = y / scaleY;
      const shearOffset = (localY / source.height - 0.5) * motion.shear * source.width;
      const localX = x / scaleX - shearOffset;
      const rgba = sampleBilinear(source, localX, localY);
      if (rgba[3] === 0) continue;
      putBlend(frame, frameW, frameH, left + x, top + y, rgba);
    }
  }

  addSubtleRuntimeAccents(frame, frameW, frameH, actor, frameIndex, totalFrames, actionName);
  addHanddrawnSurfaceNoise(frame, frameW, frameH, actor, frameIndex);
  refineTransparentEdges(frame, frameW, frameH);
  addActionAlphaPulse(frame, frameW, frameH, actor, frameIndex, totalFrames, actionName);
  applyActionTone(frame, frameW, frameH, actor, frameIndex, totalFrames, actionName);
  addActionStrokeAccent(frame, frameW, frameH, actor, frameIndex, totalFrames, actionName);
  return frame;
}

function addSubtleRuntimeAccents(frame, width, height, actor, frameIndex, totalFrames, actionName = "idle") {
  const phase = (Math.sin((Math.PI * 2 * frameIndex) / totalFrames) + 1) * 0.5;
  const cx = Math.floor(width / 2);
  const cy = Math.floor(height * (actor.id === "CHR_PLR_001" ? 0.48 : 0.54));
  const glowBoost = actionName === "attack" ? 52 : 0;
  const glow = actor.id === "CHR_PLR_001" || actor.id.includes("004") ? [95, 166, 205, 110 + phase * 55 + glowBoost] : [226, 126, 34, 80 + phase * 40 + glowBoost];
  const radius = (actor.id === "CHR_PLR_001" ? 7 : 5) + (actionName === "attack" ? 2 : 0);
  for (let y = -radius; y <= radius; y++) {
    for (let x = -radius; x <= radius; x++) {
      const d = Math.sqrt(x * x + y * y);
      if (d > radius) continue;
      const a = clamp(glow[3] * (1 - d / radius));
      putBlend(frame, width, height, cx + x, cy + y, [glow[0], glow[1], glow[2], a]);
    }
  }
}

function hasOpaqueNeighbor(buffer, width, height, x, y, threshold = 64) {
  for (let oy = -1; oy <= 1; oy++) {
    for (let ox = -1; ox <= 1; ox++) {
      if (ox === 0 && oy === 0) continue;
      const nx = x + ox;
      const ny = y + oy;
      if (nx < 0 || ny < 0 || nx >= width || ny >= height) continue;
      if (buffer[idx(width, nx, ny) + 3] > threshold) return true;
    }
  }
  return false;
}

function hasTransparentNeighbor(buffer, width, height, x, y, threshold = 48) {
  for (let oy = -1; oy <= 1; oy++) {
    for (let ox = -1; ox <= 1; ox++) {
      if (ox === 0 && oy === 0) continue;
      const nx = x + ox;
      const ny = y + oy;
      if (nx < 0 || ny < 0 || nx >= width || ny >= height) return true;
      if (buffer[idx(width, nx, ny) + 3] <= threshold) return true;
    }
  }
  return false;
}

function addHanddrawnSurfaceNoise(frame, width, height, actor, frameIndex) {
  const seed = actor.id.length * 17 + frameIndex * 13;
  for (let y = 5; y < height - 5; y++) {
    for (let x = 5; x < width - 5; x++) {
      const i = idx(width, x, y);
      if (frame[i + 3] < 130) continue;
      const pattern = (x * 11 + y * 7 + seed) % 31;
      if (pattern !== 0 && pattern !== 1) continue;
      const shade = pattern === 0 ? 0.83 : 1.09;
      frame[i] = clamp(frame[i] * shade);
      frame[i + 1] = clamp(frame[i + 1] * shade);
      frame[i + 2] = clamp(frame[i + 2] * (pattern === 0 ? 0.88 : 1.12));
    }
  }
}

function refineTransparentEdges(frame, width, height) {
  const original = Buffer.from(frame);

  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      const i = idx(width, x, y);
      if (x < 4 || y < 4 || x >= width - 4 || y >= height - 4) {
        frame[i + 3] = 0;
        continue;
      }

      const a = original[i + 3];
      if (a === 0) {
        if (hasOpaqueNeighbor(original, width, height, x, y, 150)) {
          frame[i] = 24;
          frame[i + 1] = 27;
          frame[i + 2] = 32;
          frame[i + 3] = 66;
        }
        continue;
      }

      if (hasTransparentNeighbor(original, width, height, x, y)) {
        frame[i] = clamp(original[i] * 0.72 + 10);
        frame[i + 1] = clamp(original[i + 1] * 0.72 + 10);
        frame[i + 2] = clamp(original[i + 2] * 0.76 + 14);
        frame[i + 3] = clamp(Math.min(a, 196));
      } else if (a < 255) {
        frame[i] = clamp(original[i] * 0.82 + 8);
        frame[i + 1] = clamp(original[i + 1] * 0.82 + 8);
        frame[i + 2] = clamp(original[i + 2] * 0.86 + 10);
      }
    }
  }
}

function addActionAlphaPulse(frame, width, height, actor, frameIndex, totalFrames, actionName) {
  const phase = (Math.sin((Math.PI * 2 * frameIndex) / totalFrames) + 1) * 0.5;
  const seed = actor.id.length * 23 + frameIndex * 5;
  const baseFactor = actionName === "idle" ? 0.86 : 0.80;
  const factor = baseFactor + phase * 0.18;

  for (let y = 5; y < height - 5; y++) {
    for (let x = 5; x < width - 5; x++) {
      const i = idx(width, x, y);
      if (frame[i + 3] < 170) continue;
      if ((x * 5 + y * 13 + seed) % 19 !== 0) continue;
      frame[i + 3] = clamp(frame[i + 3] * factor);
    }
  }
}

function applyActionTone(frame, width, height, actor, frameIndex, totalFrames, actionName) {
  const progress = totalFrames <= 1 ? 0 : frameIndex / (totalFrames - 1);
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      const i = idx(width, x, y);
      if (frame[i + 3] <= 0) continue;
      if (actionName === "hurt") {
        frame[i] = clamp(frame[i] * 1.20 + 34);
        frame[i + 1] = clamp(frame[i + 1] * 0.82);
        frame[i + 2] = clamp(frame[i + 2] * 0.78);
      } else if (actionName === "death") {
        const fade = 1.0 - progress * 0.58;
        const ash = (frame[i] + frame[i + 1] + frame[i + 2]) / 3;
        frame[i] = clamp(ash * 0.75);
        frame[i + 1] = clamp(ash * 0.75);
        frame[i + 2] = clamp(ash * 0.82 + 8);
        frame[i + 3] = clamp(frame[i + 3] * fade);
      } else if (actionName === "attack") {
        frame[i] = clamp(frame[i] * 1.05);
        frame[i + 2] = clamp(frame[i + 2] * 1.10 + 4);
      } else if (actionName === "move" && (x + y + frameIndex) % 23 === 0) {
        frame[i + 3] = clamp(frame[i + 3] * 0.88);
      }
    }
  }
}

function addActionStrokeAccent(frame, width, height, actor, frameIndex, totalFrames, actionName) {
  if (actionName !== "attack") return;

  const progress = totalFrames <= 1 ? 0 : frameIndex / (totalFrames - 1);
  const active = frameIndex === 2 || frameIndex === 3 || (actor.id !== "CHR_PLR_001" && frameIndex === 4);
  if (!active) return;

  const color = actor.id === "CHR_PLR_001" || actor.id.includes("004") ? [116, 190, 224, 170] : [232, 120, 48, 150];
  const startX = Math.floor(width * (0.26 + progress * 0.08));
  const startY = Math.floor(height * 0.48);
  const length = Math.floor(width * 0.28);
  for (let step = 0; step < length; step++) {
    const t = step / Math.max(length - 1, 1);
    const x = startX + step;
    const y = startY + Math.round(Math.sin(t * Math.PI) * -height * 0.09 + t * height * 0.10);
    putBlend(frame, width, height, x, y, color);
    putBlend(frame, width, height, x, y + 1, [color[0], color[1], color[2], 90]);
    if (step % 3 === 0) putBlend(frame, width, height, x, y - 1, [255, 255, 255, 65]);
  }
}

function blit(src, srcW, srcH, dst, dstW, x0, y0) {
  for (let y = 0; y < srcH; y++) {
    src.copy(dst, ((y0 + y) * dstW + x0) * 4, y * srcW * 4, (y + 1) * srcW * 4);
  }
}

function generateSheet(source, actor, actionName, outPath, framesDir, frameTotal) {
  const [frameW, frameH] = actor.frame;
  const sheetW = frameW * frameTotal;
  const sheetH = frameH;
  const sheet = Buffer.alloc(sheetW * sheetH * 4);
  ensure(framesDir);
  ensure(path.dirname(outPath));

  for (let i = 0; i < frameTotal; i++) {
    const frame = renderFrame(source, actor, i, actionName, frameTotal);
    fs.writeFileSync(path.join(framesDir, `${actor.id}_${actionName}_refined_${String(i + 1).padStart(3, "0")}.png`), encodePng(frameW, frameH, frame));
    blit(frame, frameW, frameH, sheet, sheetW, i * frameW, 0);
  }

  fs.writeFileSync(outPath, encodePng(sheetW, sheetH, sheet));
  return { action: actionName, out: path.relative(root, outPath).replaceAll("\\", "/"), frameSize: actor.frame, frameCount: frameTotal };
}

function generateActor(actor) {
  const sourcePath = path.join(root, actor.source);
  const source = normalizeSource(decodePng(sourcePath));
  const legacyIdle = generateSheet(
    source,
    actor,
    "idle",
    path.join(root, actor.out),
    path.join(root, refinedFrameDir, actor.id),
    frameCount
  );

  const actions = [];
  for (const [actionName, actionDef] of Object.entries(actionDefs)) {
    const frameTotal = actionDef.frameCount;
    const outPath = path.join(root, `${actor.actionPrefix}_${actionName}_refined_${frameTotal}f.png`);
    const framesDir = path.join(root, actionFrameDir, actor.id, actionName);
    actions.push(generateSheet(source, actor, actionName, outPath, framesDir, frameTotal));
  }

  return { id: actor.id, idle: legacyIdle.out, frameSize: actor.frame, actions };
}

function main() {
  const results = actors.map(generateActor);
  fs.writeFileSync(
    path.join(root, refinedSheetDir, "p0_handdrawn_spritesheets_refined_manifest.json"),
    `${JSON.stringify({ generatedAt: new Date().toISOString(), refinement: "edge_motion_collision_v1", actors: results }, null, 2)}\n`,
    "utf8"
  );
  console.log(`Generated ${results.length} refined P0 actors with idle compatibility sheets and full action sheets.`);
}

main();
