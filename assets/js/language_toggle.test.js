// Tests for the EN/DE switcher (#80): it posts the choice to /locale with the
// CSRF token and reloads the page once the server took it.
import {afterEach, beforeEach, describe, expect, it, vi} from "vitest"
import "./language_toggle"

const reload = vi.fn()

beforeEach(() => {
  document.head.innerHTML = `<meta name="csrf-token" content="token-123">`
  document.body.innerHTML = `
    <div class="join">
      <button class="btn btn-active" data-locale-choice="en">EN</button>
      <button class="btn" data-locale-choice="de"><span>DE</span></button>
    </div>`
  Object.defineProperty(window, "location", {value: {reload}, configurable: true})
})

afterEach(() => {
  vi.unstubAllGlobals()
  reload.mockReset()
})

// clicks inside the button (the span, if any), as closest() has to find it
function click(locale) {
  const button = document.querySelector(`[data-locale-choice="${locale}"]`)
  ;(button.querySelector("span") || button).click()
}

describe("language toggle", () => {
  it("posts the chosen locale with the CSRF token and reloads", async () => {
    const fetch = vi.fn(() => Promise.resolve({ok: true}))
    vi.stubGlobal("fetch", fetch)

    click("de")

    await vi.waitFor(() => expect(reload).toHaveBeenCalled())
    const [url, options] = fetch.mock.calls[0]
    expect(url).toBe("/locale")
    expect(options.method).toBe("POST")
    expect(options.headers).toEqual({"x-csrf-token": "token-123"})
    expect(options.body.get("locale")).toBe("de")
  })

  it("does nothing for the active language", () => {
    const fetch = vi.fn()
    vi.stubGlobal("fetch", fetch)

    click("en")

    expect(fetch).not.toHaveBeenCalled()
  })

  it("doesn't reload when the server refuses", async () => {
    const fetch = vi.fn(() => Promise.resolve({ok: false}))
    vi.stubGlobal("fetch", fetch)

    click("de")

    await vi.waitFor(() => expect(fetch).toHaveBeenCalled())
    await Promise.resolve()
    expect(reload).not.toHaveBeenCalled()
  })
})
