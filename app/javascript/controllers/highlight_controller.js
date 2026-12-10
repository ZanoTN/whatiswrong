import { Controller } from "@hotwired/stimulus"

const CDN = "https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0"

// Subresource Integrity hashes for the pinned highlight.js version.
const ASSETS = {
  themes: {
    dark: {
      url: `${CDN}/styles/a11y-dark.min.css`,
      integrity: "sha384-2QAAjX8pqaM5azX68KWI2wExF6Q13kY4kEiQFY4b/1zPe6rpgmTByNpDEllH3sb+"
    },
    light: {
      url: `${CDN}/styles/a11y-light.min.css`,
      integrity: "sha384-qdZDAN3jffvh670RHw1wxLekabidEFaNRninYgIzBvMbL6WlHdXeHS/Bt+vx33lN"
    }
  },
  core: {
    url: `${CDN}/highlight.min.js`,
    integrity: "sha384-F/bZzf7p3Joyp5psL90p/p89AZJsndkSoGwRpXcZhleCWhd8SnRuoYo4d0yirjJp"
  },
  languages: [
    {
      url: `${CDN}/languages/javascript.min.js`,
      integrity: "sha384-44q2s9jxk8W5N9gAB0yn7UYLi9E2oVw8eHyaTZLkDS3WuZM/AttkAiVj6JoZuGS4"
    },
    {
      url: `${CDN}/languages/ruby.min.js`,
      integrity: "sha384-pFZpTUpdH4YEXSenc9hfKZ4uCv2IQoJQCIlIHpA0fM2cvTVH8LuzQMNcGSRGeJG0"
    },
    {
      url: `${CDN}/languages/cpp.min.js`,
      integrity: "sha384-pF0kkJHJ7iLK/GTjymCseh94/WcMBVV6C9lKk2HdA+dut+ACEizCpQbrzWE4fpfv"
    },
    {
      url: `${CDN}/languages/bash.min.js`,
      integrity: "sha384-OqfnIfpOmAlErKRs2a525ZcwLuZ8Z1x8hPdIwBcMtHkJBbHnpJ6wX5/LVzASHkD5"
    }
  ]
}

export default class extends Controller {
  async connect() {
    const theme = document.documentElement.dataset.theme === "dark" ? ASSETS.themes.dark : ASSETS.themes.light

    this.loadAsset("link", theme)
    await this.loadAsset("script", ASSETS.core)
    for (const language of ASSETS.languages) {
      await this.loadAsset("script", language)
    }

    if (typeof window.hljs === "undefined") return

    this.element.querySelectorAll("pre code").forEach(block => {
      window.hljs.highlightElement(block)
    })
  }

  loadAsset(tag, { url, integrity }) {
    return new Promise((resolve, reject) => {
      const element = document.createElement(tag)
      element.integrity = integrity
      element.crossOrigin = "anonymous"
      element.onload = resolve
      element.onerror = reject

      if (tag === "link") {
        element.rel = "stylesheet"
        element.href = url
      } else {
        element.src = url
      }

      document.head.appendChild(element)
    })
  }
}
