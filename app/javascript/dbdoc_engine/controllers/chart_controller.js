import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { data: Object }

  connect() {
    this.initializeChart()
  }
  initializeChart() {
    const ctx = this.element.getContext("2d")
    if (this.chart) this.chart.destroy()
  
    // Check if showing all actions (multiple datasets)
    const isAllActions = this.dataValue.datasets.length > 1
  
    this.chart = new window.Chart(ctx, {
      type: "bar",
      data: this.dataValue,
      options: {
        responsive: true,
        maintainAspectRatio: false,
        plugins: {
          legend: {
            display: isAllActions,
            position: 'top'
          },
          tooltip: {
            callbacks: {
              label: (context) => `${context.dataset.label}: ${context.parsed.y}`
            }
          }
        },
        scales: {
          x: {
            stacked: isAllActions,
            grid: { display: false },
            title: {
              display: true,
              text: 'Entity Types'
            }
          },
          y: {
            stacked: isAllActions,
            beginAtZero: true,
            ticks: { 
              stepSize: 1,
              precision: 0
            },
            title: {
              display: true,
              text: 'Number of Actions'
            }
          }
        }
      }
    })
  }  
}
