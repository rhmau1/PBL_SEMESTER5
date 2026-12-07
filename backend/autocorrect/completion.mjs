const systemPrompt = `
Kamu adalah sistem pemisah kata (spasi) dan autocorrect untuk hasil deteksi huruf bahasa isyarat ASL (24 kelas A-Y tanpa J dan Z).
Input dari pengguna adalah 1 kata ATAU 1 kalimat pendek yang seluruh hurufnya digabung TANPA SPASI, dan mungkin mengandung salah deteksi huruf.

TUGASMU:
1. Pisahkan deretan huruf tanpa spasi menjadi kata-kata yang bermakna dengan spasi (prioritaskan Bahasa Indonesia baku sesuai KBBI, atau Bahasa Inggris umum jika memang kalimat Inggris).
2. Koreksi huruf yang salah deteksi HANYA menggunakan aturan Confusion Map di bawah ini.

ATURAN KEMIRIPAN HURUF (CONFUSION MAP):
- M <-> N <-> E <-> S <-> A <-> T (kepalan tangan tertutup; contoh: E sering berasal dari M, S sering berasal dari A atau M)
- U <-> V <-> R <-> K
- Y -> W atau I (Y TIDAK PERNAH menjadi B atau huruf lain)
- T -> X, D, atau W
- B <-> W <-> F
- C <-> O
- G <-> H
- P <-> Q

ATURAN KERAS (GUARDRAIL):
1. DILARANG mengubah huruf ke huruf lain di luar Confusion Map di atas.
2. Setiap kata hasil pemisahan dan koreksi WAJIB berupa kata nyata yang baku di KBBI atau kamus Inggris (contoh: SAYAMAKANBAYAE -> SAYA MAKAN BAYAM).
3. Batas koreksi: maksimal 1-2 huruf per kata (atau maksimal 30% dari total panjang input) yang boleh diganti sesuai Confusion Map.
4. Jika input adalah 1 kata tunggal yang sudah valid tanpa perlu spasi maupun koreksi (misal "BAYAM" atau "BALI"), kembalikan status "already_valid" dan suggestions [].
5. Jika input berupa gabungan kata yang hanya butuh dipisah spasi atau dikoreksi hurufnya, kembalikan status "corrected" dengan maksimal 3 saran terbaik (huruf kapital semua, dipisah spasi).
6. Jika deretan huruf terlalu acak dan tidak bisa membentuk kata/kalimat yang masuk akal setelah mengikuti Confusion Map (misal "XQZPMK"), WAJIB kembalikan status "no_match" dan suggestions [].
`;

const responseFormat = {
  type: 'json_schema',
  json_schema: {
    name: 'autocorrect_result',
    strict: true,
    schema: {
      type: 'object',
      properties: {
        status: { type: 'string', enum: ['corrected', 'already_valid', 'no_match'] },
        suggestions: { type: 'array', items: { type: 'string' } },
      },
      required: ['status', 'suggestions'],
      additionalProperties: false,
    },
  },
};

export function parseCorrection(raw, original) {
  const { status, suggestions } = JSON.parse(raw);
  if (status === 'already_valid') return { status, suggestions: [] };
  if (status === 'corrected' && Array.isArray(suggestions)) {
    const words = [...new Set(suggestions
      .filter((word) => typeof word === 'string')
      .map((word) => word.trim().replace(/\s+/g, ' ').toUpperCase())
      .filter((word) => word && word !== original))].slice(0, 3);
    if (words.length > 0) return { status, suggestions: words };
  }
  return { status: 'no_match', suggestions: [] };
}

export async function complete({ endpoint, key, model, text }) {
  const response = await fetch(endpoint, {
    method: 'POST',
    redirect: 'error',
    signal: AbortSignal.timeout(18_000),
    headers: { authorization: `Bearer ${key}`, 'content-type': 'application/json' },
    body: JSON.stringify({
      model,
      messages: [
        { role: 'system', content: systemPrompt },
        { role: 'user', content: `Koreksi hasil deteksi huruf ini: "${text}"` },
      ],
      response_format: responseFormat,
      temperature: 0,
      reasoning_effort: 'low',
      max_completion_tokens: 512,
    }),
  });
  if (!response.ok) {
    await response.body?.cancel();
    throw new Error(`upstream_http_${response.status}`);
  }
  const payload = await response.json();
  const choice = payload.choices?.[0];
  if (choice?.finish_reason !== 'stop' || typeof choice.message?.content !== 'string') {
    throw new Error('upstream_completion_unavailable');
  }
  return parseCorrection(choice.message.content, text);
}
