// EN / DE switch in the navbar (AkrasiaWeb.Layouts.language_toggle, #80), like
// pan. POST /locale sets the "locale" cookie and, for logged-in users, their
// setting (AkrasiaWeb.LocaleController); then the page is reloaded to render
// in the new language. Listening on the document needs no inline script
// (Content-Security-Policy) and survives LiveView re-renders.
document.addEventListener("click", async (event) => {
  const button = event.target.closest("[data-locale-choice]")

  if (button && !button.classList.contains("btn-active")) {
    const csrfToken = document.querySelector("meta[name='csrf-token']").getAttribute("content")

    const response = await fetch("/locale", {
      method: "POST",
      headers: {"x-csrf-token": csrfToken},
      body: new URLSearchParams({locale: button.dataset.localeChoice}),
    })

    if (response.ok) {
      window.location.reload()
    }
  }
})
