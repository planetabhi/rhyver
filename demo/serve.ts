// Serves dist/ to this machine only. Runs on Node.js or Bun.
import { createServer } from 'node:http'
import { readFile } from 'node:fs/promises'
import { basename, extname, join } from 'node:path'

const root = join(import.meta.dirname, 'dist')
const port = Number(process.env.PORT ?? 8080)
const types: Record<string, string> = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript',
  '.wasm': 'application/wasm',
}

createServer(async (req, res) => {
  try {
    // dist/ is flat, so keeping only the last segment blocks path traversal.
    const name = basename(new URL(req.url ?? '/', 'http://localhost').pathname) || 'index.html'
    const body = await readFile(join(root, name))
    res.writeHead(200, { 'content-type': types[extname(name)] ?? 'application/octet-stream' })
    res.end(body)
  } catch {
    res.writeHead(404)
    res.end()
  }
}).listen(port, '127.0.0.1', () => console.log(`http://localhost:${port}`))
