import { expect, test } from "@playwright/test"

test("Turkish landing renders with zero errors, zero broken images, and interactive live tour", async ({ page }) => {
  const errors: string[] = []
  page.on("pageerror", (err) => errors.push(err.message))
  page.on("console", (msg) => {
    if (msg.type() === "error") errors.push(msg.text())
  })

  await page.goto("/", { waitUntil: "networkidle" })
  await page.waitForTimeout(400)

  await expect(page.locator("h1.ea-h1")).toContainText("Çentiğinizde yaşayan")
  await expect(page.locator(".ea-deck .ea-c1")).toHaveCount(8)

  // Verify no broken images anywhere on the page
  const brokenImages = await page.evaluate(() =>
    Array.from(document.querySelectorAll("img")).filter((img) => !img.complete || img.naturalWidth === 0).length,
  )
  expect(brokenImages).toBe(0)

  // Cycle seasonal atmosphere canvas (Snow -> Rain -> Stardust -> Off -> Snow)
  await page.getByRole("button", { name: /Atmosfer: Kar/i }).click()
  await expect(page.getByRole("button", { name: /Atmosfer: Yağmur/i })).toBeVisible()
  await page.getByRole("button", { name: /Atmosfer: Yağmur/i }).click()
  await page.getByRole("button", { name: /Atmosfer: Yıldız Tozu/i }).click()
  await page.getByRole("button", { name: /Atmosfer: Kapalı/i }).click()
  await expect(page.getByRole("button", { name: /Atmosfer: Kar/i })).toBeVisible()

  // Switch theme to dark and back
  const themeBtn = page.getByRole("button", { name: /Karanlık tema/i })
  await themeBtn.click()
  await expect(page.locator(".ea-root")).toHaveClass(/ea-dark/)
  await page.getByRole("button", { name: /Aydınlık tema/i }).click()

  // Interact with Perde-style live notch tour: jump to Burnrate AI chapter, toggle currency and allow approval
  await page.locator("#canli-tur").scrollIntoViewIfNeeded()
  await page.getByRole("button", { name: /2\. Burnrate AI/i }).click()
  await expect(page.locator("#canli-tur")).toContainText("$14.20")
  await page.getByRole("button", { name: "₺", exact: true }).click()
  await expect(page.locator("#canli-tur")).toContainText("₺511")
  await page.getByRole("button", { name: /İzin Ver/i }).click()
  await expect(page.locator("#canli-tur")).toContainText("İzin verildi")

  // Switch surface to Liquid Glass and Pill Mode
  await page.getByRole("radio", { name: /Liquid Glass/i }).click()
  await page.getByRole("radio", { name: /Hap Modu/i }).click()

  // Verify direct DMG download card & install instructions
  await expect(page.locator("#kurulum")).toContainText("Lunula-4.4.0.dmg")
  await expect(page.locator("#kurulum")).toContainText("macOS 15")
  await expect(page.locator("#kurulum")).toContainText("xattr -cr /Applications/Lunula.app")

  // Verify contact address & privacy link in footer
  await expect(page.locator("footer")).toContainText("destek@kutluhangil.dev")
  expect(errors).toEqual([])
})

test("Privacy policy route /privacy/ renders cleanly for App Store Review", async ({ page }) => {
  await page.goto("/privacy/", { waitUntil: "networkidle" })
  await expect(page.locator("h1").first()).toContainText("Gizlilik Politikası")
  await expect(page.locator("#en")).toContainText("Privacy Policy")
})

test("English route /en/ renders cleanly on mobile viewport", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 })
  await page.goto("/en/", { waitUntil: "networkidle" })
  await expect(page.locator("h1.ea-h1")).toContainText("The little moon")
  await expect(page.locator("#canli-tur")).toContainText("Try the island")
})
