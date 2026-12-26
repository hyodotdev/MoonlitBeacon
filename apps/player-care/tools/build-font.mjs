// Cut the game's handwriting down to the letters the site needs, as WOFF2. No dependencies.
//
//   node apps/player-care/tools/build-font.mjs    # write art/hand.woff2
//
// The letters come from the English and Korean pages; the hand has no Chinese characters, so
// Japanese and Chinese headings use a font of the reader's device. Glyph numbers stay as they
// are and unused outlines become empty, which keeps every other table valid. Licence and makers
// stay in the name table (SIL Open Font License 1.1, see the game's asset manifest).
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { brotliCompressSync, brotliDecompressSync, constants } from 'node:zlib';
import { renderPages } from '../build.mjs';

const APP_DIR = join(dirname(fileURLToPath(import.meta.url)), '..');
const SOURCE = join(APP_DIR, '..', 'game', 'assets', 'third_party', 'fonts', 'MoonlitBeaconHand.ttf');
export const FONT_PATH = join(APP_DIR, 'art', 'hand.woff2');

// Known-table numbers of the WOFF2 format, in the order the tables are written.
const TABLES = [
  ['cmap', 0], ['head', 1], ['hhea', 2], ['hmtx', 3], ['maxp', 4], ['name', 5], ['OS/2', 6],
  ['post', 7], ['glyf', 10], ['loca', 11], ['GPOS', 27], ['GSUB', 28],
];

function readTables(font) {
  const tables = {};
  for (let index = 0; index < font.readUInt16BE(4); index += 1) {
    const at = 12 + 16 * index;
    const start = font.readUInt32BE(at + 8);
    tables[font.toString('latin1', at, at + 4)] = font.subarray(start, start + font.readUInt32BE(at + 12));
  }
  return tables;
}

// Character -> glyph from the format 4 or format 12 table.
function glyphOf(cmap, code) {
  for (let index = 0; index < cmap.readUInt16BE(2); index += 1) {
    const table = cmap.subarray(cmap.readUInt32BE(8 + 8 * index));
    const format = table.readUInt16BE(0);
    if (format === 12) {
      for (let group = 0; group < table.readUInt32BE(12); group += 1) {
        const at = 16 + 12 * group;
        const first = table.readUInt32BE(at);
        if (code >= first && code <= table.readUInt32BE(at + 4)) return table.readUInt32BE(at + 8) + code - first;
      }
    } else if (format === 4) {
      const double = table.readUInt16BE(6);
      for (let at = 0; at < double; at += 2) {
        if (code > table.readUInt16BE(14 + at)) continue;
        const first = table.readUInt16BE(16 + double + at);
        if (code < first) break;
        const delta = table.readUInt16BE(16 + 2 * double + at);
        const rangeAt = 16 + 3 * double + at;
        const range = table.readUInt16BE(rangeAt);
        if (range === 0) return (code + delta) & 0xffff;
        const glyph = table.readUInt16BE(rangeAt + range + 2 * (code - first));
        return glyph === 0 ? 0 : (glyph + delta) & 0xffff;
      }
    }
  }
  return 0;
}

export async function neededLetters() {
  const { pages } = await renderPages();
  const letters = new Set();
  for (const [route, { body }] of pages) {
    if (/^\/(ja|zh)/u.test(route)) continue;
    for (const letter of body.replace(/<[^>]*>/gu, ' ')) letters.add(letter);
  }
  return [...letters].sort();
}

function subsetTables(letters) {
  const tables = readTables(readFileSync(SOURCE));
  const long = tables.head.readInt16BE(50) === 1;
  const count = tables.maxp.readUInt16BE(4);
  const place = (glyph) => (long ? tables.loca.readUInt32BE(4 * glyph) : 2 * tables.loca.readUInt16BE(2 * glyph));
  const keep = new Set([0]);
  const add = (glyph) => {
    if (keep.has(glyph)) return;
    keep.add(glyph);
    const outline = tables.glyf.subarray(place(glyph), place(glyph + 1));
    if (outline.length === 0 || outline.readInt16BE(0) >= 0) return;
    // A composite is made of other glyphs; keep those too.
    let at = 10;
    let flags;
    do {
      flags = outline.readUInt16BE(at);
      add(outline.readUInt16BE(at + 2));
      at += 4 + (flags & 1 ? 4 : 2);
      if (flags & 8) at += 2;
      else if (flags & 0x40) at += 4;
      else if (flags & 0x80) at += 8;
    } while (flags & 0x20);
  };
  for (const letter of letters) add(glyphOf(tables.cmap, letter.codePointAt(0)));

  const outlines = [];
  const loca = Buffer.alloc(4 * (count + 1));
  let size = 0;
  for (let glyph = 0; glyph < count; glyph += 1) {
    loca.writeUInt32BE(size, 4 * glyph);
    if (!keep.has(glyph)) continue;
    const outline = tables.glyf.subarray(place(glyph), place(glyph + 1));
    const padded = Buffer.alloc(Math.ceil(outline.length / 4) * 4);
    outline.copy(padded);
    outlines.push(padded);
    size += padded.length;
  }
  loca.writeUInt32BE(size, 4 * count);
  const head = Buffer.from(tables.head);
  head.writeInt16BE(1, 50);
  head.writeUInt16BE(head.readUInt16BE(16) | 0x0800, 16);
  // Glyph names are only for tools: version 3 of the table leaves them out.
  const post = Buffer.from(tables.post.subarray(0, 32));
  post.writeUInt32BE(0x00030000, 0);
  return { ...tables, glyf: Buffer.concat(outlines), loca, head, post };
}

function base128(value) {
  const bytes = [value & 0x7f];
  for (let rest = value >>> 7; rest > 0; rest >>>= 7) bytes.unshift((rest & 0x7f) | 0x80);
  return Buffer.from(bytes);
}

export async function subsetBody() {
  const tables = subsetTables(await neededLetters());
  const written = TABLES.filter(([tag]) => tables[tag] !== undefined);
  return { tables, written, body: Buffer.concat(written.map(([tag]) => tables[tag])) };
}

// The tables inside a font this file wrote. Compared instead of the packed bytes, because
// another version of Node may pack the same letters a little differently.
export function unpackBody(font) {
  let at = 48;
  for (let table = 0; table < font.readUInt16BE(12); table += 1) {
    at += 1;
    while (font[at] & 0x80) at += 1;
    at += 1;
  }
  return brotliDecompressSync(font.subarray(at, at + font.readUInt32BE(20)));
}

async function main() {
  const { tables, written, body } = await subsetBody();
  const packed = brotliCompressSync(body, {
    params: { [constants.BROTLI_PARAM_QUALITY]: 11, [constants.BROTLI_PARAM_MODE]: constants.BROTLI_MODE_FONT },
  });
  // Outlines are stored as they are (transform 3), so no part of a letter is re-encoded.
  const directory = Buffer.concat(written.map(([tag, number]) => Buffer.concat([
    Buffer.from([tag === 'glyf' || tag === 'loca' ? number | 0xc0 : number]), base128(tables[tag].length),
  ])));
  const end = 48 + directory.length + packed.length;
  const font = Buffer.alloc(Math.ceil(end / 4) * 4);
  font.write('wOF2', 0, 'latin1');
  font.writeUInt32BE(0x00010000, 4);
  font.writeUInt32BE(font.length, 8);
  font.writeUInt16BE(written.length, 12);
  font.writeUInt32BE(
    12 + 16 * written.length + written.reduce((sum, [tag]) => sum + Math.ceil(tables[tag].length / 4) * 4, 0), 16,
  );
  font.writeUInt32BE(packed.length, 20);
  font.writeUInt16BE(1, 24);
  directory.copy(font, 48);
  packed.copy(font, 48 + directory.length);
  writeFileSync(FONT_PATH, font);
  process.stdout.write(`hand.woff2 — ${font.length} bytes\n`);
}

if (process.argv[1] !== undefined && pathToFileURL(process.argv[1]).href === import.meta.url) {
  main().catch((error) => {
    process.stderr.write(`${error instanceof Error ? error.message : String(error)}\n`);
    process.exitCode = 1;
  });
}
