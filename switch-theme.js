const fallbackTheme = 'theme-matrix'
const arrowSteps = { ArrowLeft: -1, ArrowRight: 1 }

// Mission elapsed time since data-since (YYYY-MM), e.g. "T+ 08Y 11M"
const showTelemetry = () => {
  const telemetry = document.getElementById('telemetry')
  const [startYear, startMonth] = telemetry.dataset.since.split('-').map(Number)
  const now = new Date()
  const months = Math.max(0, (now.getFullYear() - startYear) * 12 + now.getMonth() + 1 - startMonth)
  const pad = (value) => String(value).padStart(2, '0')
  telemetry.textContent = `T+ ${pad(Math.floor(months / 12))}Y ${pad(months % 12)}M`
}

window.onload = function () {
  showTelemetry()

  const switcher = document.getElementById('theme-switcher')
  const toggle = document.getElementById('theme-toggle')
  const picker = document.getElementById('theme-picker')
  const options = [...picker.querySelectorAll('[data-theme-option]')]
  const themes = options.map((option) => option.dataset.themeOption)

  const currentTheme = () => document.body.getAttribute('data-theme')
  const currentOption = () => options[themes.indexOf(currentTheme())]

  const setTheme = (theme) => {
    document.body.classList.remove(currentTheme())
    document.body.setAttribute('data-theme', theme)
    document.body.classList.add(theme)

    options.forEach((option) => option.setAttribute('aria-pressed', option.dataset.themeOption === theme))
    document.getElementById('theme-name').textContent = currentOption().getAttribute('aria-label')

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
    if (open) currentOption().focus()
  }

  const close = () => {
    // Don't lose the keyboard position when the focused element gets hidden
    if (picker.contains(document.activeElement)) toggle.focus()
    setOpen(false)
  }

  const storedTheme = localStorage.getItem('theme')
  setTheme(themes.includes(storedTheme) ? storedTheme : fallbackTheme)

  toggle.addEventListener('click', () => (isOpen() ? close() : setOpen(true)))
  document.getElementById('theme-shuffle').addEventListener('click', shuffle)
  options.forEach((option) => option.addEventListener('click', () => setTheme(option.dataset.themeOption)))

  document.addEventListener('click', (event) => {
    if (isOpen() && !switcher.contains(event.target)) setOpen(false)
  })

  document.addEventListener('keydown', (event) => {
    const isTyping = event.target.isContentEditable || event.target.matches?.('input, textarea, select')
    if (isTyping || event.ctrlKey || event.metaKey || event.altKey) return

    if (event.shiftKey && event.key.toLowerCase() === 't') {
      if (event.repeat) return
      event.preventDefault()
      shuffle()
    } else if (isOpen() && event.key === 'Escape') {
      close()
    } else if (isOpen() && !event.shiftKey && event.key in arrowSteps) {
      event.preventDefault()
      step(arrowSteps[event.key])
      currentOption().focus()
    }
  })
}
