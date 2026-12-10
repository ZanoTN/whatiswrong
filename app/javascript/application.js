// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"

// Turbo Drive does not update <html> attributes on navigation:
// keep data-theme in sync with the saved theme from the <meta name="theme"> tag.
document.addEventListener("turbo:render", () => {
  const theme = document.querySelector('meta[name="theme"]')?.content
  if (theme) document.documentElement.dataset.theme = theme
})
