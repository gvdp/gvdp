const fallbackTheme = 'theme-matrix'

window.onload = function () {
  const switcher = document.getElementById('theme-switcher')
  const toggle = document.getElementById('theme-toggle')
  const picker = document.getElementById('theme-picker')
  const swatches = [...picker.querySelectorAll('[data-theme-option]')]
  const themes = swatches.map((swatch) => swatch.dataset.themeOption)

  const currentTheme = () => document.body.getAttribute('data-theme')
  const currentSwatch = () => swatches[themes.indexOf(currentTheme())]

  const setTheme = (theme) => {
    document.body.classList.remove(currentTheme())
    document.body.setAttribute('data-theme', theme)
    document.body.classList.add(theme)

    swatches.forEach((swatch) => swatch.setAttribute('aria-pressed', swatch.dataset.themeOption === theme))
    document.getElementById('theme-name').textContent = currentSwatch().dataset.themeName

    // Save the theme preference in localStorage
    localStorage.setItem('theme', theme)
  }

  const step = (offset) => setTheme(themes[(themes.indexOf(currentTheme()) + offset + themes.length) % themes.length])

  const shuffle = () => {
    const others = themes.filter((theme) => theme !== currentTheme())
    setTheme(others[Math.floor(Math.random() * others.length)])
  }

  const isOpen = () => !picker.hidden

  const setOpen = (open) => {
    picker.hidden = !open
    toggle.setAttribute('aria-expanded', open)
    if (open) currentSwatch().focus()
  }

  const close = () => {
    // Don't lose the keyboard position when the focused element gets hidden
    if (picker.contains(document.activeElement)) toggle.focus()
    setOpen(false)
  }

  const storedTheme = localStorage.getItem('theme')
  setTheme(themes.includes(storedTheme) ? storedTheme : fallbackTheme)

  toggle.addEventListener('click', () => (isOpen() ? close() : setOpen(true)))
  document.getElementById('theme-previous').addEventListener('click', () => step(-1))
  document.getElementById('theme-next').addEventListener('click', () => step(1))
  document.getElementById('theme-shuffle').addEventListener('click', shuffle)
  swatches.forEach((swatch) => swatch.addEventListener('click', () => setTheme(swatch.dataset.themeOption)))

  document.addEventListener('click', (event) => {
    if (isOpen() && !switcher.contains(event.target)) setOpen(false)
  })

  document.addEventListener('keydown', (event) => {
    const isTyping = event.target.isContentEditable || event.target.matches?.('input, textarea, select')
    if (isTyping || event.ctrlKey || event.metaKey || event.altKey) return

    if (event.key.toLowerCase() === 't') {
      if (event.repeat) return
      event.preventDefault()
      if (event.shiftKey) shuffle()
      else if (isOpen()) close()
      else setOpen(true)
    } else if (isOpen() && event.key === 'Escape') {
      close()
    } else if (isOpen() && !event.shiftKey && (event.key === 'ArrowLeft' || event.key === 'ArrowRight')) {
      event.preventDefault()
      step(event.key === 'ArrowLeft' ? -1 : 1)
      currentSwatch().focus()
    }
  })
}
