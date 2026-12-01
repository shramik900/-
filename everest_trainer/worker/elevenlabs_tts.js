// Cloudflare Worker: ElevenLabs proxy for the Everest Flutter app.
// Set ELEVENLABS_API_KEY as a Worker secret. Never put it in the Android app.
const VOICE_ID = 'WA9l6LqLKri3VXFq5TSj'; // Alisa — Warm & Calm Storyteller
const MODEL_ID = 'eleven_multilingual_v2';

export default {
  async fetch(request, env) {
    const cors = {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'POST, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type',
    };
    if (request.method === 'OPTIONS') return new Response(null, { headers: cors });
    const url = new URL(request.url);
    if (url.pathname !== '/api/tts' || request.method !== 'POST') {
      return new Response('Not found', { status: 404, headers: cors });
    }
    if (!env.ELEVENLABS_API_KEY) {
      return new Response('TTS is not configured', { status: 503, headers: cors });
    }
    let body;
    try { body = await request.json(); } catch (_) {
      return new Response('Invalid JSON', { status: 400, headers: cors });
    }
    const text = typeof body.text === 'string' ? body.text.trim() : '';
    if (!text || text.length > 1500) {
      return new Response('Text must contain 1–1500 characters', { status: 400, headers: cors });
    }
    const upstream = await fetch(
      `https://api.elevenlabs.io/v1/text-to-speech/${VOICE_ID}?output_format=mp3_44100_128`,
      {
        method: 'POST',
        headers: {
          'xi-api-key': env.ELEVENLABS_API_KEY,
          'Content-Type': 'application/json',
          'Accept': 'audio/mpeg',
        },
        body: JSON.stringify({
          text,
          model_id: MODEL_ID,
          voice_settings: { stability: 0.68, similarity_boost: 0.82, style: 0.18, use_speaker_boost: true },
        }),
      },
    );
    if (!upstream.ok) {
      const detail = await upstream.text();
      return new Response(detail.slice(0, 500), { status: upstream.status, headers: cors });
    }
    return new Response(upstream.body, {
      status: 200,
      headers: { ...cors, 'Content-Type': 'audio/mpeg', 'Cache-Control': 'no-store' },
    });
  },
};
