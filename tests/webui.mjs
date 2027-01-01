import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';

const source = process.argv[2];
assert(source, 'Usage: node tests/webui.mjs /path/to/AriaNg');
const index = readFileSync(join(source, 'index.html'), 'utf8');
assert.match(index, /ng-app="ariaNg"/);
assert.match(index, /<body[ >]/);
console.log('AriaNg asset check passed. Enter the RPC secret in the UI.');
