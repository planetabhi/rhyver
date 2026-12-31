// Bridges the app's theme to the page. `build.sh` compiles it and hooks it into the copied `ui.web` host.
type ThemeExports = {
  memory: WebAssembly.Memory
  blood_alloc(size: number, align: number): number
  read_theme_css(handle: bigint, ptr: number, capacity: number): number
}

const CAP = 4096
const decoder = new TextDecoder()
let ptr = 0
let last = ''
let family = ''

/** Publishes the theme's CSS variables; true when they changed. */
export function syncTheme(wasm: ThemeExports, handle: bigint): boolean {
  ptr ||= wasm.blood_alloc(CAP, 16) >>> 0
  if (!ptr) return false
  const length = wasm.read_theme_css(handle, ptr, CAP) >>> 0
  if (!length || length > CAP) return false
  const css = decoder.decode(new Uint8Array(wasm.memory.buffer, ptr, length))
  if (css === last) return false
  last = css
  document.getElementById('rhyver-theme')!.textContent = `:root{${css}}`
  family = /--rh-font:('[^']*')/.exec(css)?.[1] ?? ''
  return true
}

/** A canvas font string with the theme's family first. */
export function themedFont(font: string): string {
  return family && !font.includes('monospace') ? font.replace('system-ui', `${family},system-ui`) : font
}
