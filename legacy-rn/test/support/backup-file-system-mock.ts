/**
 * `expo-file-system` (SDK 54+ class API) test shim over real `node:fs`.
 *
 * WHY REAL FILES INSTEAD OF AN IN-MEMORY FAKE
 * -------------------------------------------
 * `File` / `Directory` are thin wrappers that dispatch to a native module. The
 * behaviour `src/backup/index.ts` depends on is all filesystem behaviour:
 * `create({overwrite:true})` replacing a stale file, `write` then `text`
 * round-tripping UTF-8 JSON, `list()` returning only real entries, and
 * `modificationTime` ordering. A fake would have to re-implement all of that
 * to be worth anything, and would be testing the fake rather than the backup
 * code.
 *
 * So this shim writes to a real per-suite temp directory. The surface is
 * deliberately limited to what `src/backup/index.ts` actually calls, verified
 * by grep -- see `listBackups`, `exportBackup`, `createSafetyBackup` and
 * `restoreBackup`. Anything else throws, so a future caller cannot silently
 * depend on unimplemented behaviour.
 */
import * as fs from 'node:fs';
import * as os from 'node:os';
import * as path from 'node:path';

type CreateOptions = {
  overwrite?: boolean;
  intermediates?: boolean;
  idempotent?: boolean;
};

const ROOT = fs.mkdtempSync(path.join(os.tmpdir(), 'vehico-backup-'));

/** Turns any accepted constructor part into an absolute host path. */
function toPath(part: unknown): string {
  if (typeof part === 'string') {
    return part.startsWith('file://')
      ? decodeURIComponent(new URL(part).pathname).replace(
          /^\/([A-Za-z]:)/,
          '$1',
        )
      : part;
  }
  if (part && typeof part === 'object' && 'uri' in part) {
    return toPath((part as { uri: string }).uri);
  }
  throw new TypeError('Unsupported path part passed to File/Directory');
}

function toUri(hostPath: string): string {
  const normalised = hostPath.replace(/\\/g, '/');
  const prefixed = /^[A-Za-z]:/.test(normalised)
    ? `/${normalised}`
    : normalised;
  return `file://${prefixed.split('/').map(encodeURIComponent).join('/').replace(/^%2F/, '/')}`;
}

function basenameOf(hostPath: string): string {
  return path.basename(hostPath.replace(/[\\/]+$/, ''));
}

export class Directory {
  readonly uri: string;
  readonly name: string;

  constructor(...parts: unknown[]) {
    const host = path.resolve(parts.map(toPath).join('/'));
    this.uri = toUri(host);
    this.name = basenameOf(host);
  }

  get exists(): boolean {
    try {
      return fs.statSync(toPath(this.uri)).isDirectory();
    } catch {
      return false;
    }
  }

  get size(): number {
    try {
      return fs.statSync(toPath(this.uri)).size;
    } catch {
      return 0;
    }
  }

  create(options: CreateOptions = {}): void {
    const host = toPath(this.uri);
    if (fs.existsSync(host)) {
      if (options.idempotent) {
        return;
      }
      throw new Error(`Directory already exists: ${host}`);
    }
    if (options.intermediates) {
      fs.mkdirSync(host, { recursive: true });
      return;
    }
    fs.mkdirSync(host);
  }

  delete(): void {
    fs.rmSync(toPath(this.uri), { recursive: true, force: true });
  }

  /** Only immediate children, mirroring the native `list()`. */
  list(): (File | Directory)[] {
    const host = toPath(this.uri);
    if (!fs.existsSync(host)) {
      throw new Error(`Directory does not exist: ${host}`);
    }
    return fs
      .readdirSync(host, { withFileTypes: true })
      .map((entry) =>
        entry.isDirectory()
          ? new Directory(path.join(host, entry.name))
          : new File(path.join(host, entry.name)),
      );
  }
}

export class File {
  readonly uri: string;
  readonly name: string;

  constructor(...parts: unknown[]) {
    const host = path.resolve(parts.map(toPath).join('/'));
    this.uri = toUri(host);
    this.name = basenameOf(host);
  }

  private get host(): string {
    return toPath(this.uri);
  }

  get exists(): boolean {
    try {
      return fs.statSync(this.host).isFile();
    } catch {
      return false;
    }
  }

  get size(): number {
    try {
      return fs.statSync(this.host).size;
    } catch {
      return 0;
    }
  }

  get modificationTime(): number | null {
    try {
      return fs.statSync(this.host).mtimeMs;
    } catch {
      return null;
    }
  }

  create(options: CreateOptions = {}): void {
    const host = this.host;
    if (fs.existsSync(host)) {
      if (options.overwrite) {
        fs.writeFileSync(host, '');
        return;
      }
      throw new Error(`File already exists: ${host}`);
    }
    if (options.intermediates) {
      fs.mkdirSync(path.dirname(host), { recursive: true });
    }
    fs.writeFileSync(host, '');
  }

  write(content: string | Uint8Array): void {
    fs.writeFileSync(this.host, content);
  }

  textSync(): string {
    return fs.readFileSync(this.host, 'utf8');
  }

  async text(): Promise<string> {
    return this.textSync();
  }

  base64Sync(): string {
    return fs.readFileSync(this.host).toString('base64');
  }

  async base64(): Promise<string> {
    return this.base64Sync();
  }

  bytesSync(): Uint8Array {
    const buffer = fs.readFileSync(this.host);
    return new Uint8Array(buffer);
  }

  async bytes(): Promise<Uint8Array> {
    return this.bytesSync();
  }

  delete(): void {
    fs.rmSync(this.host, { force: true });
  }

  /**
   * The picker cannot be driven from a test, and no backup test needs one --
   * `pickBackupFile` is only the thin `File.pickFileAsync` wrapper.
   */
  static pickFileAsync(_options?: unknown): Promise<never> {
    throw new Error('File.pickFileAsync is not available in tests');
  }
}

export const Paths = {
  document: new Directory(ROOT),
  cache: new Directory(path.join(ROOT, 'cache')),
} as const;
