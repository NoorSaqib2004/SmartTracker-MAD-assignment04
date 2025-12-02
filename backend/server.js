const express = require('express');
const bodyParser = require('body-parser');
const cors = require('cors');
const fs = require('fs-extra');
const path = require('path');
const ShortUniqueId = require('short-unique-id');

const app = express();
const uid = new ShortUniqueId();
const STORAGE = path.join(__dirname, 'storage.json');

app.use(cors());
app.use(bodyParser.json({ limit: '50mb' }));

async function readStorage() {
  try {
    const data = await fs.readFile(STORAGE, 'utf8');
    return JSON.parse(data || '[]');
  } catch (e) {
    return [];
  }
}

async function writeStorage(data) {
  await fs.writeFile(STORAGE, JSON.stringify(data, null, 2), 'utf8');
}

app.get('/activities', async (req, res) => {
  // Support structured query params: q, from, to, lat, lng, radius
  const q = (req.query.q || '').toLowerCase();
  const from = req.query.from; // expected ISO date string or YYYY-MM-DD
  const to = req.query.to;
  const lat = req.query.lat ? parseFloat(req.query.lat) : null;
  const lng = req.query.lng ? parseFloat(req.query.lng) : null;
  const radius = req.query.radius ? parseFloat(req.query.radius) : null; // meters

  const data = await readStorage();
  let filtered = data;

  if (q) {
    filtered = filtered.filter(item => {
      const ts = (item.timestamp || '').toLowerCase();
      const latlng = `${item.latitude} ${item.longitude}`.toLowerCase();
      const id = (item.id || '').toLowerCase();
      return ts.includes(q) || latlng.includes(q) || id.includes(q) || (item.title || '').toLowerCase().includes(q);
    });
  }

  if (from || to) {
    const fromMs = from ? new Date(from).getTime() : null;
    const toMs = to ? new Date(to).getTime() : null;
    filtered = filtered.filter(item => {
      const t = new Date(item.timestamp).getTime();
      if (fromMs != null && t < fromMs) return false;
      if (toMs != null && t > toMs) return false;
      return true;
    });
  }

  if (lat != null && lng != null && radius != null) {
    // Haversine formula
    function toRad(x) { return x * Math.PI / 180; }
    filtered = filtered.filter(item => {
      const R = 6371000; // meters
      const dLat = toRad(item.latitude - lat);
      const dLon = toRad(item.longitude - lng);
      const a = Math.sin(dLat/2) * Math.sin(dLat/2) +
                Math.cos(toRad(lat)) * Math.cos(toRad(item.latitude)) *
                Math.sin(dLon/2) * Math.sin(dLon/2);
      const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1-a));
      const d = R * c;
      return d <= radius;
    });
  }

  res.json(filtered);
});

app.post('/activities', async (req, res) => {
  const { latitude, longitude, timestamp, imageBase64, title } = req.body;
  if (!latitude || !longitude || !timestamp) {
    return res.status(400).json({ error: 'Missing fields' });
  }

  const data = await readStorage();
  const id = uid();
  const item = { id, latitude, longitude, timestamp, title: title || '', imageBase64: imageBase64 || '' };
  data.push(item);
  await writeStorage(data);
  res.status(201).json(item);
});

app.delete('/activities/:id', async (req, res) => {
  const id = req.params.id;
  const data = await readStorage();
  const idx = data.findIndex(x => x.id === id);
  if (idx === -1) return res.status(404).json({ error: 'Not found' });
  const removed = data.splice(idx, 1)[0];
  await writeStorage(data);
  res.json({ success: true, removed });
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => console.log(`Server listening on ${PORT}`));
