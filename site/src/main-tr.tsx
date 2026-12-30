import "@fontsource/inter/400.css"
import "@fontsource/inter/500.css"
import "@fontsource/inter/600.css"
import "@fontsource/inter/700.css"
import "@fontsource/inter-tight/500.css"
import "@fontsource/inter-tight/600.css"
import { StrictMode } from "react"
import { createRoot } from "react-dom/client"
import "./styles/easel.css"
import { App } from "./App"

createRoot(document.getElementById("root")!).render(
  <StrictMode>
    <App initialLang="tr" />
  </StrictMode>,
)
