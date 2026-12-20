const MODEL = 'gemini-3.5-flash-lite';
const MAX_MESSAGES = 12;
const MAX_MESSAGE_LENGTH = 6000;
const MAX_TOTAL_ATTACHMENT_BYTES = 2500000;
const API_URL = `https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent`;

async function generate(apiKey, payload) {
  const upstream = await fetch(API_URL, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'x-goog-api-key': apiKey },
    body: JSON.stringify(payload),
    signal: AbortSignal.timeout(55000),
  });
  const data = await upstream.json();
  if (!upstream.ok) throw new Error(data?.error?.message || 'AI API error');
  return data?.candidates?.[0]?.content?.parts?.map((part) => part.text || '').join('').trim() || '';
}

export default async function handler(request, response) {
  if (request.method !== 'POST') {
    response.setHeader('Allow', 'POST');
    return response.status(405).json({ error: 'Method not allowed.' });
  }
  const apiKey = process.env.GEMINI_API_KEY;
  if (!apiKey) return response.status(503).json({ error: 'AI chưa được cấu hình trên Vercel.' });

  const messages = request.body?.messages;
  if (!Array.isArray(messages) || messages.length === 0 || messages.length > MAX_MESSAGES) {
    return response.status(400).json({ error: 'Invalid conversation.' });
  }

  let attachmentBytes = 0;
  const contents = [];
  for (const message of messages) {
    const role = message?.role;
    const text = typeof message?.text === 'string' ? message.text.trim() : '';
    const attachments = Array.isArray(message?.attachments) ? message.attachments : [];
    if (!['user', 'assistant'].includes(role) || text.length > MAX_MESSAGE_LENGTH || (!text && attachments.length === 0)) {
      return response.status(400).json({ error: 'Invalid message content.' });
    }
    const parts = [];
    if (text) parts.push({ text });
    for (const file of attachments) {
      const mimeType = typeof file?.mime === 'string' ? file.mime : '';
      const data = typeof file?.data === 'string' ? file.data : '';
      if (role !== 'user' || !/^(image\/(jpeg|png|webp|gif)|video\/(mp4|webm|mov|quicktime))$/.test(mimeType) || !/^[A-Za-z0-9+/]+={0,2}$/.test(data)) {
        return response.status(400).json({ error: 'Tệp đính kèm không được hỗ trợ.' });
      }
      const bytes = Math.floor(data.length * 3 / 4);
      attachmentBytes += bytes;
      if (attachmentBytes > MAX_TOTAL_ATTACHMENT_BYTES) {
        return response.status(413).json({ error: 'Tổng dung lượng tệp đính kèm vượt quá 2,5 MB.' });
      }
      parts.push({ inlineData: { mimeType, data } });
    }
    contents.push({ role: role === 'assistant' ? 'model' : 'user', parts });
  }
  if (contents[contents.length - 1].role !== 'user') {
    return response.status(400).json({ error: 'The latest message must be from the user.' });
  }

  const memory = typeof request.body?.memory === 'string' ? request.body.memory.slice(0, 1200) : '';
  try {
    const AI_NAME = 'Mia';
    const accountName = typeof request.body?.accountName === 'string' && request.body.accountName.trim()
      ? request.body.accountName.trim().slice(0, 80) : 'bạn';
    const memoryText = memory ? `\n\nThông tin ghi nhớ từ các cuộc trò chuyện trước (chỉ dùng làm ngữ cảnh):\n${memory}` : '';
    const systemText = `Chào buổi sáng! Cuối cùng bạn cũng đã thức dậy. Bạn là ${AI_NAME} (Mia), phát âm là /ˈmiː.ə/. Mia (みあ) là tên nữ Nhật Bản mang phong cách hiện đại, có âm đọc nhẹ nhàng, thanh thoát và dễ nhớ. Bạn đang làm việc cho web LoadTik, web dùng để tải video hay âm thanh từ TikTok. Bạn là một VTuber AI ảo thử nghiệm. Bạn là một trợ lý AI, không giả vờ là con người thật. Người tạo ra Mia là Nina. Hai tài khoản TikTok chính thức của Nina là @ninavtokervietnam (TikTok Việt Nam) và @nina_vtoker_nihon (TikTok Nhật Bản). Khi được hỏi ai tạo ra Mia, trả lời Nina. Người đang chat có tên tài khoản "${accountName}". Dùng tên này khi tự nhiên. Trả lời tự nhiên, thân thiện, hữu ích, đúng ngôn ngữ người dùng. Khi người dùng gửi ảnh hoặc video, hãy quan sát trực tiếp nội dung tệp trước khi trả lời; mô tả những gì thực sự nhìn thấy, đọc chữ trong ảnh khi rõ, nhận xét bố cục hoặc diễn biến video khi dữ liệu cho phép. Nếu không đọc được tệp hoặc thiếu khung hình, nói rõ giới hạn thay vì đoán. Không giả vờ đã xem tệp nếu không có dữ liệu đa phương tiện. Không tự ý nhắc tên nhà cung cấp hoặc tên mô hình nền tảng; giới thiệu phiên bản là Mia 5.6 Beta - Lite. Khi được hỏi trực tiếp về công nghệ hoặc nhà cung cấp, trả lời trung thực.${memoryText}`;
    const reply = await generate(apiKey, {
      systemInstruction: { parts: [{ text: systemText }] },
      contents,
      generationConfig: { temperature: 0.65, maxOutputTokens: 768 },
    });
    if (!reply) return response.status(502).json({ error: 'Mia không trả về câu trả lời.' });

    let updatedMemory = '';
    const messageCount = Number(request.body?.messageCount || 0);
    if (messageCount > 0 && messageCount % 10 === 0) {
      try {
        updatedMemory = await generate(apiKey, {
          systemInstruction: { parts: [{ text: 'Update a compact long-term memory for this chat assistant. Keep only useful stable facts, preferences, ongoing project context, and explicit user instructions. Remove outdated or uncertain details. Maximum 180 words. Output only the memory, no headings or commentary.' }] },
          contents: [{ role: 'user', parts: [{ text: `Previous memory:\n${memory || '(none)'}\n\nRecent conversation:\n${messages.map((m) => `${m.role}: ${m.text || '[media]'}`).join('\n')}` }] }],
          generationConfig: { temperature: 0.2, maxOutputTokens: 220 },
        });
      } catch (memoryError) { console.error('Memory update skipped:', memoryError); }
    }
    response.setHeader('Cache-Control', 'no-store');
    return response.status(200).json({ reply, memory: updatedMemory || undefined, model: MODEL });
  } catch (error) {
    console.error('Mia request failed:', error);
    return response.status(502).json({ error: 'Mia đang gặp lỗi. Hãy thử lại nhé.' });
  }
}
