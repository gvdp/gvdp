// Pandoc template that renders site/resume.md with the grotesk-cv Typst package
// (https://typst.app/universe/package/grotesk-cv). The content comes from the
// Lua filter in pdf/resume.lua; this file only holds layout settings.
// Build with: pnpm pdf

#import "@preview/grotesk-cv:1.0.5": cv, experience-entry, education-entry

#let base-meta(first-name: "", last-name: "", subtitle: "", info: (:)) = (
  personal: (
    first_name: first-name,
    last_name: last-name,
    language: "en",
    include_icons: false,
    info: info,
    icon: (address: "house", email: "envelope", linkedin: "linkedin", github: "github", homepage: "globe"),
    ia: (inject_ai_prompt: false, inject_keywords: false, keywords_list: ()),
  ),
  layout: (
    fill_color: "#f4f1eb",
    paper_size: "a4",
    accent_color: "#d4d2cc",
    left_pane_width: "66%",
    text: (
      font: ("Hanken Grotesk", "Helvetica Neue"),
      size: "10pt",
      color: (light: "#ededef", medium: "#78787e", dark: "#3c3c42"),
    ),
  ),
  language: (
    en: (subtitle: subtitle, ai_prompt: "", cv_document_name: "Resume"),
  ),
)

// Skill tags that flow and wrap naturally (grotesk-cv's own skill-entry forces
// a two-column grid, which breaks on longer skills).
#let skill-tags(color, ..skills) = par(leading: 1.1em, skills.pos().map(skill => box(
  inset: (x: 0.35em),
  outset: (y: 0.25em),
  fill: rgb(color),
  radius: 3pt,
  text(weight: "bold", skill),
)).join(h(5pt)))

// Language name with proficiency right-aligned, without forcing equal columns.
#let language-entry(language: "", proficiency: "") = grid(
  columns: (auto, 1fr),
  column-gutter: 0.8em,
  text(weight: "bold", language),
  align(right, text(size: 9pt, fill: rgb("#78787e"), proficiency)),
)

// Keeps a section together instead of splitting it across a page break.
#let section(body) = block(breakable: false, width: 100%, above: 1.8em, body)

// Emojis are for the website; they render inconsistently in PDFs.
#show regex("[\p{Extended_Pictographic}\u{FE0F}\u{200D}]+\s*"): none

#set par(leading: 0.65em, spacing: 0.85em)
#set list(spacing: 0.7em)
#show heading.where(level: 1): set block(above: 1.6em, below: 0.6em)

// grotesk-cv draws a small yellow placeholder when no photo is used.
#show box.where(fill: yellow): none
#show heading.where(level: 3): set block(above: 1em, below: 0.8em)

$body$
