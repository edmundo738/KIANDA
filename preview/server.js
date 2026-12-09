import { WebSocketServer, WebSocket } from 'ws';
import { createServer } from 'node:http';
import { randomUUID } from 'node:crypto';

const PORT = Number(process.env.COOP_PORT || 3001);
const http = createServer((_req, res) => {
  res.writeHead(200, { 'content-type': 'application/json', 'access-control-allow-origin': '*' });
  res.end(JSON.stringify({ name: 'Terra Viva coop room', status: 'ready', room: 'vale-01' }));
});
const wss = new WebSocketServer({ noServer: true });
const players = new Map();
const plots = new Map();
const DAY_MS = 90_000;
const startedAt = Date.now();

function packet(type, payload = {}) { return JSON.stringify({ type, ...payload }); }
function broadcast(message, except = null) {
  for (const socket of wss.clients) if (socket.readyState === WebSocket.OPEN && socket !== except) socket.send(message);
}
function snapshot() {
  return { players: [...players.values()], plots: [...plots.values()], day: 1 + Math.floor((Date.now() - startedAt) / DAY_MS) };
}
http.on('upgrade', (request, socket, head) => {
  if (request.url !== '/multiplayer') { socket.destroy(); return; }
  wss.handleUpgrade(request, socket, head, ws => wss.emit('connection', ws, request));
});
wss.on('connection', ws => {
  const id = randomUUID().slice(0, 8);
  const player = { id, name: `Viajante-${id.slice(0, 3)}`, x: 0, z: 3, color: ['#dfab57','#78aeb0','#c98772','#9da96a'][players.size % 4] };
  players.set(id, player);
  ws.playerId = id;
  ws.send(packet('welcome', { id, state: snapshot() }));
  broadcast(packet('player_joined', { player }), ws);
  ws.on('message', raw => {
    let msg;
    try { msg = JSON.parse(raw.toString()); } catch { return; }
    if (msg.type === 'join' && typeof msg.name === 'string') {
      player.name = msg.name.trim().slice(0, 18) || player.name;
      ws.send(packet('welcome', { id, state: snapshot() }));
      broadcast(packet('player_updated', { player }), ws);
    } else if (msg.type === 'move') {
      player.x = Math.max(-10, Math.min(10, Number(msg.x) || 0));
      player.z = Math.max(-10, Math.min(10, Number(msg.z) || 0));
      player.facing = Number(msg.facing) || 0;
      broadcast(packet('move', { player }), ws);
    } else if (msg.type === 'plot' && typeof msg.key === 'string' && msg.key.length < 16) {
      const plot = { key: msg.key, state: msg.state, crop: msg.crop || 'millet', wateredAt: msg.state === 'watered' ? Date.now() : null, updatedAt: Date.now() };
      if (!['tilled','seeded','watered','growing','ripe','grass'].includes(plot.state)) return;
      plots.set(plot.key, plot);
      broadcast(packet('plot', { plot }));
    } else if (msg.type === 'chat' && typeof msg.text === 'string') {
      const text = msg.text.trim().slice(0, 100);
      if (text) broadcast(packet('chat', { id, name: player.name, text, at: Date.now() }));
    }
  });
  ws.on('close', () => {
    players.delete(id);
    broadcast(packet('player_left', { id }));
  });
});
setInterval(() => {
  for (const [key, plot] of plots) {
    if (plot.state === 'watered' && Date.now() - plot.wateredAt > 15_000) {
      plot.state = 'growing'; plot.wateredAt = null; plot.updatedAt = Date.now();
      broadcast(packet('plot', { plot }));
    } else if (plot.state === 'growing' && Date.now() - plot.updatedAt > 20_000) {
      plot.state = 'ripe'; plot.updatedAt = Date.now();
      broadcast(packet('plot', { plot }));
    }
  }
}, 1000).unref();
http.listen(PORT, '0.0.0.0', () => console.log(`Terra Viva co-op websocket listening on 0.0.0.0:${PORT}`));
