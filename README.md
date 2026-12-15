# Novaid AR and Communication

Open source code for Novaid's remote first aid assistance: a live video call where a trained responder sees the caller's camera and guides them with AR annotations drawn on the video.

## What's in here

- [`NovaidAssist/`](NovaidAssist/README.md): the iOS app (Swift, SwiftUI). Video calling, rear camera streaming, video stabilization, and AR annotations (drawing, arrows, pointers, freeze frame).
- [`server/`](server/README.md): the Node.js WebSocket signaling server. Room management, WebRTC offer/answer and ICE relay, and real-time annotation relay.

## License

MIT. See [LICENSE](LICENSE).
