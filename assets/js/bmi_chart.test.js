// Tests for the BmiChart hook (#16). ECharts is mocked: the tests check the
// options the hook hands to ECharts, not the drawing.
import {afterEach, beforeEach, describe, expect, it, vi} from "vitest"

const chart = vi.hoisted(() => ({
  setOption: vi.fn(),
  resize: vi.fn(),
  dispose: vi.fn(),
}))

vi.mock("echarts/core", () => ({use: vi.fn(), registerLocale: vi.fn(), init: vi.fn(() => chart)}))
vi.mock("echarts/charts", () => ({LineChart: {}}))
vi.mock("echarts/components", () => ({
  DataZoomComponent: {},
  GridComponent: {},
  LegendComponent: {},
  MarkLineComponent: {},
  TooltipComponent: {},
}))
vi.mock("echarts/renderers", () => ({CanvasRenderer: {}}))

import * as echarts from "echarts/core"
import {BmiChart, formatDate, formatNumber} from "./bmi_chart"

const series = [
  ["2026-11-01", 24.69],
  ["2026-11-08", 24.38],
]

// the DaisyUI theme variables the hook reads
function setTheme(colors) {
  for (const [name, value] of Object.entries(colors)) {
    document.documentElement.style.setProperty(name, value)
  }
}

// hooks still mounted, destroyed after each test so that their window
// listeners don't fire in later tests
let mounted = []

// mounts the hook the way LiveView does: `el` plus handleEvent
function mountHook(data = {}) {
  const el = document.createElement("div")
  Object.assign(el.dataset, {name: "Anna", series: JSON.stringify(series), ...data})

  const handlers = {}
  const hook = Object.create(BmiChart)
  hook.el = el
  hook.handleEvent = (event, callback) => (handlers[event] = callback)
  hook.mounted()
  mounted.push(hook)

  return {hook, el, push: (event, payload) => handlers[event](payload)}
}

function lastOption() {
  return chart.setOption.mock.calls.at(-1)[0]
}

describe("BmiChart", () => {
  let colorScheme

  beforeEach(() => {
    vi.clearAllMocks()
    colorScheme = {addEventListener: vi.fn(), removeEventListener: vi.fn()}
    window.matchMedia = vi.fn(() => colorScheme)
    setTheme({
      "--color-base-content": "#4c4f69",
      "--color-base-300": "#ccd0da",
      "--color-primary": "#1e66f5",
      "--color-secondary": "#8839ef",
      "--color-success": "#40a02b",
    })
  })

  afterEach(() => {
    mounted.forEach((hook) => hook.destroyed())
    mounted = []
    document.documentElement.removeAttribute("style")
  })

  it("draws the user's series from the data attributes", () => {
    const {el} = mountHook()

    expect(echarts.init).toHaveBeenCalledWith(el, null, {locale: "EN"})
    const [option, opts] = chart.setOption.mock.calls[0]
    expect(opts).toEqual({replaceMerge: ["series"]})
    expect(option.series).toHaveLength(1)
    expect(option.series[0]).toMatchObject({name: "Anna", type: "line", data: series})
    expect(option.series[0].itemStyle.color).toBe("#1e66f5")
  })

  it("draws the target BMI as a dashed line with its label", () => {
    mountHook({targetBmi: "22.5", targetLabel: "Target BMI"})

    const markLine = lastOption().series[0].markLine
    expect(markLine.data).toEqual([{yAxis: 22.5}])
    expect(markLine.lineStyle).toEqual({type: "dashed", color: "#40a02b"})
    expect(markLine.label.formatter({value: 22.5})).toBe("Target BMI 22.5")
  })

  it("uses the German locale and formats in German (#84)", () => {
    const {el} = mountHook({targetBmi: "22.5", targetLabel: "Ziel-BMI", locale: "de"})

    expect(echarts.init).toHaveBeenCalledWith(el, null, {locale: "DE"})
    const option = lastOption()
    expect(option.series[0].markLine.label.formatter({value: 22.5})).toBe("Ziel-BMI 22,5")
    expect(option.tooltip.valueFormatter(24.691)).toBe("24,69")
    expect(option.yAxis.axisLabel.formatter(25)).toBe("25")
    const header = option.xAxis.axisPointer.label.formatter
    expect(header({value: new Date(2026, 11, 4).getTime()})).toBe("04.12.2026")
  })

  it("formats dates and numbers in English by default", () => {
    mountHook({locale: "xx"})

    expect(echarts.init.mock.calls.at(-1)[2]).toEqual({locale: "EN"})
    const option = lastOption()
    expect(option.tooltip.valueFormatter(24.691)).toBe("24.69")
    expect(option.xAxis.axisPointer.label.formatter({value: new Date(2026, 0, 5).getTime()})).toBe(
      "2026-01-05",
    )
  })

  it("has no target line without a target BMI", () => {
    mountHook()

    expect(lastOption().series[0].markLine).toBeFalsy()
  })

  it("starts with the full history and a zoom slider", () => {
    mountHook()

    const {dataZoom} = lastOption()
    expect(dataZoom.map((zoom) => zoom.type)).toEqual(["inside", "slider"])
    expect(dataZoom.every((zoom) => zoom.start === undefined && zoom.end === undefined)).toBe(true)
  })

  it("replaces the user's series on user-series", () => {
    const {push} = mountHook()
    const updated = [...series, ["2026-11-15", 24.1]]

    push("user-series", {name: "Anna", data: updated})

    expect(lastOption().series[0].data).toEqual(updated)
  })

  it("adds a comparator on comparator-series and removes it again", () => {
    const {push} = mountHook()
    const other = [["2026-11-02", 27.3]]

    push("comparator-series", {name: "Bert", data: other})
    expect(lastOption().series).toHaveLength(2)
    expect(lastOption().series[1]).toMatchObject({name: "Bert", data: other})
    expect(lastOption().series[1].itemStyle.color).toBe("#8839ef")

    push("comparator-series", {name: null, data: []})
    expect(lastOption().series).toHaveLength(1)
  })

  it("redraws with the new colors when the theme changes", () => {
    mountHook()
    setTheme({"--color-primary": "#89b4fa"})

    window.dispatchEvent(new Event("akrasia:theme-changed"))

    expect(lastOption().series[0].itemStyle.color).toBe("#89b4fa")
    expect(colorScheme.addEventListener).toHaveBeenCalledWith("change", expect.any(Function))
  })

  it("resizes with the window", () => {
    mountHook()

    window.dispatchEvent(new Event("resize"))

    expect(chart.resize).toHaveBeenCalled()
  })

  it("removes its listeners and the chart when destroyed", () => {
    const {hook} = mountHook()
    const calls = chart.setOption.mock.calls.length

    hook.destroyed()
    mounted = []
    window.dispatchEvent(new Event("akrasia:theme-changed"))
    window.dispatchEvent(new Event("resize"))

    expect(chart.dispose).toHaveBeenCalled()
    expect(chart.setOption.mock.calls.length).toBe(calls)
    expect(chart.resize).not.toHaveBeenCalled()
    expect(colorScheme.removeEventListener).toHaveBeenCalledWith("change", hook.onThemeChange)
  })
})

describe("formatDate and formatNumber", () => {
  it("pads days and months, no thousands separators", () => {
    expect(formatDate(new Date(2026, 2, 7).getTime(), "de")).toBe("07.03.2026")
    expect(formatDate(new Date(2026, 2, 7).getTime(), "en")).toBe("2026-03-07")
    expect(formatNumber(1234.5, "de")).toBe("1234,5")
    expect(formatNumber(1234.5, "en")).toBe("1234.5")
  })
})
