# `LunulaKit` — Swift 6 SDK for Lunula

Drive the [Lunula](https://lunula.kutluhangil.dev) macOS notch island from any Swift macOS app or CLI tool — zero third-party dependencies, `Sendable` async/await API, and automatic `agent-bridge.json` discovery.

## Swift Package Manager

```swift
dependencies: [
    .package(path: "sdk/LunulaKit")
]
```

## Quick Start

```swift
import LunulaKit

let lunula = LunulaClient()
if try await lunula.health() {
    try await lunula.showStatus(
        LunulaStatusPayload(id: "swift-build", title: "Swift Build", progress: 0.8)
    )
    let answer = try await lunula.askQuestion(
        LunulaQuestionPayload(id: "q1", agent: "ReleaseTool", question: "Upload?", options: ["Yes", "Cancel"])
    )
    print(answer.choice ?? "Cancelled")
    try await lunula.endStatus(id: "swift-build")
}
```

## Run Tests

```bash
swift test --package-path sdk/LunulaKit
```
