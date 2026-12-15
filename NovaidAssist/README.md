# NovaidAssist — iOS App

> Native iOS application for real-time remote assistance with AR annotations.
> Built with Swift and SwiftUI.

[![Platform](https://img.shields.io/badge/platform-iOS%2016%2B-blue)](https://developer.apple.com/ios/)
[![Swift](https://img.shields.io/badge/Swift-5.9-orange)](https://swift.org/)

← [Back to main project](../README.md)

---

## Overview

NovaidAssist enables professionals to provide real-time guidance to users through video calls with AR annotations. Users share their rear camera view while professionals draw, point, and highlight directly on the video feed.

---

## ✨ Key Features

- **One-Click Calling** — Single tap to connect, no codes or session numbers needed
- **Rear Camera Broadcasting** — High-quality video from device rear camera
- **Video Stabilization** — Kalman filter-based stabilization for smoother video
- **AR Annotations** — Real-time drawing, arrows, circles, pointers, and animations
- **Freeze Frame** — Professionals can pause video to draw precise annotations
- **Unique User IDs** — Automatic user identification without manual input

---

## 📱 Application Flow

### User Journey
1. Splash Screen → Animated app introduction
2. Role Selection → Choose "User" role
3. Home Screen → One-tap call button + demo mode
4. Video Call → Rear camera view with received AR annotations

### Professional Journey
1. Splash Screen → Animated app introduction
2. Role Selection → Choose "Professional" role
3. Home Screen → Wait for incoming calls with accept/reject
4. Video Call → View user's camera with full AR annotation tools

---

## 🗂️ Project Structure

```
NovaidAssist/
├── NovaidAssist.xcodeproj        # Xcode project
├── NovaidAssist/
│   ├── NovaidAssistApp.swift     # App entry point
│   ├── ContentView.swift         # Main navigation
│   ├── Views/
│   │   ├── SplashView.swift
│   │   ├── User/
│   │   │   ├── UserHomeView.swift
│   │   │   └── UserVideoCallView.swift
│   │   ├── Professional/
│   │   │   ├── ProfessionalHomeView.swift
│   │   │   └── ProfessionalVideoCallView.swift
│   │   ├── AnnotationOverlay.swift
│   │   ├── DrawingCanvas.swift
│   │   └── CameraPreview.swift
│   ├── Services/
│   │   ├── WebRTCService.swift
│   │   ├── SignalingService.swift
│   │   ├── VideoStabilizer.swift
│   │   ├── AnnotationService.swift
│   │   ├── UserManager.swift
│   │   └── CallManager.swift
│   ├── Models/
│   │   └── Models.swift
│   ├── Utils/
│   │   └── Extensions.swift
│   └── Assets.xcassets
├── NovaidAssistTests/             # Unit tests
└── NovaidAssistUITests/           # UI tests
```

---

## 🛠️ Technology Stack

| Framework | Purpose |
|---|---|
| SwiftUI | Declarative UI framework |
| AVFoundation | Camera and video processing |
| CoreMotion | Motion data for video stabilization |
| WebSocket | Real-time signaling communication |
| Combine | Reactive data flow |
| ARKit | Augmented reality overlays |

---

## 🚀 Quick Start

```bash
open NovaidAssist/NovaidAssist.xcodeproj
# Press Cmd+R in Xcode to run on simulator or device
```

→ See [../docs/QUICK_START.md](../docs/QUICK_START.md) for rapid setup.
→ See [../docs/INSTALLATION.md](../docs/INSTALLATION.md) for full installation guide.

---

## ⚙️ Core Services

### WebRTC Service
Manages video capture and peer-to-peer connections — camera setup, stream management, and call state.

### Video Stabilizer
Kalman filter-based stabilization using accelerometer and gyroscope data.

```swift
let stabilizer = VideoStabilizer()
stabilizer.startStabilization()
// Apply stabilizer.stabilizationTransform() to video frames
```

Configure in `Services/VideoStabilizer.swift`:
```swift
var config = VideoStabilizer.Config()
config.smoothingFactor = 0.95  // Higher = smoother but more lag
config.maxOffset = 50.0        // Maximum pixel compensation
```

### Annotation Service
Handles all AR annotation types: drawing, arrows, circles, pointers, text.

```swift
let service = AnnotationService()
service.startDrawing(at: point)
service.continueDrawing(to: nextPoint)
service.endDrawing()
```

### User Manager
Auto-generates unique user IDs without manual input.

```swift
let manager = UserManager.shared
manager.initializeUser(role: .user)
print(manager.shortId) // "ABC123"
```

---

## ⚙️ Configuration

Update signaling server URL in `Services/SignalingService.swift`:
```swift
init(userId: String, serverURL: String = "ws://your-server.com:3001")
```

---

## 🧪 Running Tests

```bash
xcodebuild test -scheme NovaidAssist -destination 'platform=iOS Simulator,name=iPhone 16'
```

---

## 📋 Requirements

- iOS 16.0+
- Xcode 15.0+
- Swift 5.9+

---

