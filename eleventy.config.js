import { HtmlBasePlugin } from '@11ty/eleventy'

export default async function (eleventyConfig) {
  eleventyConfig.addPassthroughCopy('switch-theme.js')
  eleventyConfig.addPassthroughCopy({ 'public/favicon.svg': 'favicon.svg' })
  eleventyConfig.addPlugin(HtmlBasePlugin)

  // Whole years between a 'YYYY-MM' start month and the build date.
  // pdf/resume.lua mirrors this for the PDF.
  eleventyConfig.addFilter('yearsSince', (since) => {
    const [year, month] = String(since).split('-').map(Number)
    const now = new Date()
    return now.getFullYear() - year - (now.getMonth() + 1 < month ? 1 : 0)
  })

  return {
    dir: {
      input: 'site',
      layouts: '../_layouts',
    },
  }
}
