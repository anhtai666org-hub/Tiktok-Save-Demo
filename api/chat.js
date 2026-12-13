const MODEL = 'gemini-3.5-flash-lite';
const MAX_MESSAGES = 20;
const MAX_MESSAGE_LENGTH = 6000;

export default async function handler(request, response) {
  if (request.method !== 'POST') {
    response.setHeader('Allow', 'POST');
    return response.status(405).json({ error: 'Method not allowed.' });
  }

  const apiKey = process.env.GEMINI_API_KEY;
  if (!apiKey) {
    return response.status(503).json({
      error: 'AI chưa được cấu hình. Hãy thêm GEMINI_API_KEY trong Environment Variables của Vercel.',
    });
  }

  const messages = request.body?.messages;
  if (!Array.isArray(messages) || messages.length === 0 || messages.length > MAX_MESSAGES) {
    return response.status(400).json({ error: 'Invalid conversation.' });
  }

  const contents = [];
  for (const message of messages) {
    const role = message?.role;
    const text = typeof message?.text === 'string' ? message.text.trim() : '';
    if (!['user', 'assistant'].includes(role) || !text || text.length > MAX_MESSAGE_LENGTH) {
      return response.status(400).json({ error: 'Invalid message content.' });
    }
    contents.push({
      role: role === 'assistant' ? 'model' : 'user',
      parts: [{ text }],
    });
  }

  if (contents[contents.length - 1].role !== 'user') {
    return response.status(400).json({ error: 'The latest message must be from the user.' });
  }

  try {
    const upstream = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent`,
      {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': apiKey,
        },
        body: JSON.stringify({
          systemInstruction: {
            parts: [{
              text: 'You are the helpful AI assistant inside the TIKTOK SAVE - BY:NINA website. Reply clearly and naturally. Prefer the language used by the user. Be concise unless detail is requested.',
            }],
          },
          contents,
          generationConfig: {
            temperature: 0.7,
            maxOutputTokens: 2048,
          },
        }),
        signal: AbortSignal.timeout(55000),
      },
    );

    const result = await upstream.json();
    if (!upstream.ok) {
      console.error('Gemini API error:', result?.error?.message || upstream.status);
      return response.status(502).json({
        error: 'Gemini đang gặp lỗi hoặc API key chưa hợp lệ. Hãy kiểm tra cấu hình trên Vercel.',
      });
    }

    const reply = result?.candidates?.[0]?.content?.parts
      ?.map((part) => part.text || '')
      .join('')
      .trim();

    if (!reply) {
      return response.status(502).json({ error: 'Gemini không trả về câu trả lời.' });
    }

    response.setHeader('Cache-Control', 'no-store');
    return response.status(200).json({ reply, model: MODEL });
  } catch (error) {
    console.error('Gemini request failed:', error);
    return response.status(504).json({ error: 'AI phản hồi quá lâu. Hãy thử lại nhé.' });
  }
}
