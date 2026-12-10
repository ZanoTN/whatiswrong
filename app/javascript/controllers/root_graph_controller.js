import { Controller } from "@hotwired/stimulus"

import "https://cdn.jsdelivr.net/npm/apexcharts"

const LEVELS = [ "error", "warning", "info" ]

// Connects to data-controller="root-graph"
// Stacked columns per hour or day (data.bucket), one series per level.
export default class extends Controller {
  static values = {
    data: Object,
    theme: String
  }

  connect() {
    // A morph refresh (auto-refresh controller) would wipe the chart's DOM:
    // keep the element and take only the new data from the server.
    this.beforeMorph = (event) => {
      if (event.target !== this.element) return

      event.preventDefault()
      const data = event.detail.newElement.getAttribute("data-root-graph-data-value")
      if (data !== this.element.getAttribute("data-root-graph-data-value")) {
        this.element.setAttribute("data-root-graph-data-value", data)
      }
    }
    this.element.addEventListener("turbo:before-morph-element", this.beforeMorph)

    if (!window.ApexCharts) return

    this.chart = new ApexCharts(this.element, this.options())
    this.chart.render()
  }

  disconnect() {
    this.element.removeEventListener("turbo:before-morph-element", this.beforeMorph)
    this.chart?.destroy()
    this.chart = null
  }

  dataValueChanged() {
    this.chart?.updateOptions(this.options())
  }

  options() {
    const data = this.dataValue

    // Read colors from the theme tokens (see application.css)
    const css = getComputedStyle(document.documentElement)
    const cssVar = (name) => css.getPropertyValue(name).trim()
    const textColor = cssVar("--muted")
    const gridColor = cssVar("--border")
    const background = cssVar("--surface")

    return {
      chart: {
        type: "bar",
        stacked: true,
        fontFamily: "inherit",
        height: 300,
        parentHeightOffset: 0,
        toolbar: { show: false },
        zoom: { enabled: false },
        animations: { enabled: false }
      },
      series: LEVELS.map((level) => ({ name: data.names[level], data: data.series[level] })),
      labels: data.labels,
      colors: [ cssVar("--color-error"), cssVar("--color-warning"), cssVar("--color-info") ],
      plotOptions: {
        bar: {
          columnWidth: "70%",
          borderRadius: 3,
          borderRadiusApplication: "end",
          borderRadiusWhenStacked: "last"
        }
      },
      // Thin gap between stacked segments, in the page background color
      stroke: { show: true, width: 1, colors: [ background ] },
      fill: { opacity: 1 },
      dataLabels: { enabled: false },
      states: { active: { filter: { type: "none" } } },
      tooltip: {
        theme: this.themeValue,
        shared: true,
        intersect: false,
        x: { format: data.bucket === "hour" ? "dd MMM yyyy HH:mm" : "dd MMM yyyy" },
        y: { formatter: (value) => value }
      },
      grid: {
        borderColor: gridColor,
        strokeDashArray: 4,
        xaxis: { lines: { show: false } },
        yaxis: { lines: { show: true } },
        padding: { top: -10, right: 8, left: 4, bottom: 0 }
      },
      xaxis: {
        type: "datetime",
        labels: { style: { colors: textColor } },
        axisBorder: { show: false },
        axisTicks: { show: false },
        tooltip: { enabled: false }
      },
      yaxis: {
        forceNiceScale: true,
        labels: {
          style: { colors: textColor },
          formatter: (value) => Math.round(value)
        }
      },
      legend: {
        position: "top",
        horizontalAlign: "right",
        labels: { colors: textColor },
        markers: { size: 5, shape: "circle" },
        itemMargin: { horizontal: 8 }
      }
    }
  }
}
