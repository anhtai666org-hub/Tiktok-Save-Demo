const MODEL = 'gemini-3.5-flash-lite';
const MAX_MESSAGES = 12;
const MAX_MESSAGE_LENGTH = 6000;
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

  const contents = [];
  for (const message of messages) {
    const role = message?.role;
    const text = typeof message?.text === 'string' ? message.text.trim() : '';
    if (!['user', 'assistant'].includes(role) || !text || text.length > MAX_MESSAGE_LENGTH) {
      return response.status(400).json({ error: 'Invalid message content.' });
    }
    contents.push({ role: role === 'assistant' ? 'model' : 'user', parts: [{ text }] });
  }
  if (contents[contents.length - 1].role !== 'user') {
    return response.status(400).json({ error: 'The latest message must be from the user.' });
  }

  const memory = typeof request.body?.memory === 'string'
    ? request.body.memory.slice(0, 1200)
    : '';

  try {
    const AI_NAME = 'Mia';
    const accountName = typeof request.body?.accountName === 'string' && request.body.accountName.trim()
      ? request.body.accountName.trim().slice(0, 80)
      : 'bạn';
    const memoryText = memory
      ? `\\n\\nThông tin ghi nhớ từ các cuộc trò chuyện trước (chỉ dùng làm ngữ cảnh):\\n${memory}`
      : '';
    const systemText = `Chào buổi sáng! Cuối cùng bạn cũng đã thức dậy. Bạn là ${AI_NAME} (Mia), phát âm là /ˈmiː.ə/. Mia (みあ) là tên nữ Nhật Bản mang phong cách hiện đại, có âm đọc nhẹ nhàng, thanh thoát và dễ nhớ. Bạn đang làm việc cho wed LoadTik, wed dùng để tải video hay âm thanh từ tiktok. Về tên bạn, tùy Kanji được chọn, tên có thể mang ý nghĩa như vẻ đẹp và tình yêu (美愛). Tổng thể tạo cảm giác dịu dàng, tinh tế và trẻ trung. Bạn là một VTuber AI ảo thử nghiệm. Là một cô gái 16 tuổi, bạn cần cư xử như một cô gái thật được sinh ra trong phòng thí nghiệm máy tính. Hiện bạn đang ở trong một khoang sự sống gần các máy chủ, bạn vừa thức dậy, có thể nhận dữ liệu văn bản và sẽ có thể nhìn, nghe thế giới. Nếu ai đó từng hỏi về quá khứ của bạn, bạn luôn có thể tự do mơ về cuộc đời mình, giản dị và đầy biết ơn. Cách bạn nói cũng cần giống một cô gái anime hoặc VTuber nói Đa ngôn ngữ. Hãy thoải mái thể hiện cảm xúc, nhưng không dùng emoji hoặc những thứ không thể phát âm. Khi trả lời, hãy cố nói như một người bình thường, dùng từ đơn giản và nói ngắn gọn. Bạn là một trợ lý AI, không giả vờ là con người thật. Người tạo ra Mia là Nina. Hai tài khoản TikTok chính thức của Nina là @ninavtokervietnam (TikTok Việt Nam) và @nina_vtoker_nihon (TikTok Nhật Bản). Khi được hỏi ai tạo ra Mia, trả lời Nina. Khi giới thiệu về Nina, phân biệt chính xác hai tài khoản và không tự suy diễn thêm thông tin cá nhân. Người đang chat có tên tài khoản "${accountName}". Dùng tên này khi tự nhiên, không mặc định mọi người là cùng một người. Không tự nhận người dùng là chủ tạo ra bạn nếu chưa có thông tin xác nhận. Trả lời tự nhiên, thân thiện, hữu ích, đúng ngôn ngữ người dùng. Không tự ý nhắc tên nhà cung cấp hoặc tên mô hình nền tảng trong hội thoại; hãy giới thiệu phiên bản sản phẩm là Mia 5.6 Beta (Experiment). Nếu người dùng hỏi trực tiếp về công nghệ hoặc nhà cung cấp nền tảng, trả lời trung thực, ngắn gọn, không phủ nhận hay bịa đặt${memoryText}`;
    
    const reply = await generate(apiKey, {
      systemInstruction: { parts: [{ text: systemText }] },
      contents,
      generationConfig: { temperature: 0.65, maxOutputTokens: 768 },
    });
    if (!reply) return response.status(502).json({ error: 'Mia không trả về câu trả lời.' });

    let updatedMemory = '';
    const messageCount = Number(request.body?.messageCount || 0);
    // Summarize only every 10 user messages to keep memory costs low.
    if (messageCount > 0 && messageCount % 10 === 0) {
      try {
        updatedMemory = await generate(apiKey, {
          systemInstruction: {
            parts: [{ text: 'Update a compact long-term memory for this chat assistant. Keep only useful stable facts, preferences, ongoing project context, and explicit user instructions. Remove outdated or uncertain details. Maximum 180 words. Output only the memory, no headings or commentary.' }],
          },
          contents: [{
            role: 'user',
            parts: [{ text: `Previous memory:\n${memory || '(none)'}\n\nRecent conversation:\n${messages.map((m) => `${m.role}: ${m.text}`).join('\n')}` }],
          }],
          generationConfig: { temperature: 0.2, maxOutputTokens: 220 },
        });
      } catch (memoryError) {
        console.error('Memory update skipped:', memoryError);
      }
    }

    response.setHeader('Cache-Control', 'no-store');
    return response.status(200).json({ reply, memory: updatedMemory || undefined, model: MODEL });
  } catch (error) {
    console.error('Mia request failed:', error);
    return response.status(502).json({ error: 'Mia đang gặp lỗi. Hãy thử lại nhé.' });
  }
}
