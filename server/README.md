# Server — Novaid Signaling & Backend

> Node.js WebSocket signaling server for Novaid remote assistance.

← [Back to main project](../README.md)

---

## Overview

The Novaid server handles real-time WebSocket signaling between users and professionals during video calls. It manages room creation, WebRTC offer/answer exchange, ICE candidate relay, and AR annotation broadcasting.

---

## ✨ Features

- **WebSocket Signaling** — Manages WebRTC offer/answer/ICE candidate exchange
- **Room Management** — Creates and tracks active call sessions
- **Annotation Relay** — Broadcasts AR annotation data in real time
- **Unique ID Assignment** — Validates and tracks user IDs
- **Auto-cleanup** — Removes sessions when users disconnect

---

## 🗂️ Project Structure

```
server/
├── index.js           # Server entry point
├── package.json       # Node.js dependencies
├── package-lock.json
└── README.md          # You are here
```

---

## 🚀 Quick Start

```bash
# Install dependencies
npm install

# Start server (development)
npm start

# Server runs on http://localhost:3001
```

---

## ⚙️ Configuration

The server defaults to port **3001**. To change it, set the environment variable:

```bash
PORT=8080 npm start
```

Update the client to match in `NovaidAssist/Services/SignalingService.swift`:
```swift
init(userId: String, serverURL: String = "ws://your-server.com:3001")
```

---

## 📡 WebSocket Events

| Event | Direction | Description |
|---|---|---|
| `join` | Client → Server | User joins a room with their ID |
| `offer` | Client → Server | WebRTC offer from caller |
| `answer` | Client → Server | WebRTC answer from callee |
| `ice-candidate` | Client → Server | ICE candidate exchange |
| `annotation` | Client → Server | AR annotation data broadcast |
| `freeze-frame` | Client → Server | Freeze frame signal |
| `leave` | Client → Server | User leaves the session |
| `user-joined` | Server → Client | Notifies when a peer connects |
| `user-left` | Server → Client | Notifies when a peer disconnects |

---

## 📋 Requirements

- Node.js 18+
- npm 9+

---


## 🔒 Security Notes

- Never expose this server publicly without authentication in production
- Add JWT validation before deploying to production
- Use WSS (WebSocket Secure) in production — never plain WS
