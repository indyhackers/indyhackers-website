// Rebuilds the site whenever something under src/ changes (npm run watch).
import { spawn } from 'node:child_process'
import { watch } from 'node:fs'

let building = false
let changed = false
let timer

function build() {
  if (building) {
    changed = true
    return
  }
  building = true
  changed = false
  spawn('npm', ['run', 'build'], { stdio: 'inherit' }).on('close', () => {
    building = false
    if (changed) build()
  })
}

// Editors often write a file several times per save, so wait for a quiet moment.
watch('src', { recursive: true }, () => {
  clearTimeout(timer)
  timer = setTimeout(build, 200)
})
build()
