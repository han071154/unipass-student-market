const { GoogleGenerativeAI } = require('@google/generative-ai');

function getGeminiModel() {
  const apiKey = process.env.GEMINI_API_KEY;
  if (!apiKey) return null;
  const genAI = new GoogleGenerativeAI(apiKey);
  const modelName = process.env.GEMINI_MODEL || 'gemini-3.5-flash-lite';
  return genAI.getGenerativeModel({ model: modelName });
}

/**
 * POST /api/ai/suggest-post
 * Gợi ý giá bán hợp lý & mô tả hấp dẫn cho giáo trình / đồ cũ sinh viên
 */
async function suggestPostDetails(req, res, next) {
  try {
    const {
      title,
      subject,
      original_price,
      condition_percent = 85,
      category = 'textbook',
    } = req.body;

    if (!title) {
      return res.status(400).json({
        success: false,
        message: 'Vui lòng nhập tên sách hoặc sản phẩm để AI gợi ý.',
      });
    }

    const model = getGeminiModel();
    const orig = Number(original_price) || 100000;
    const cond = Number(condition_percent) || 85;

    if (!model) {
      const suggestedPrice = Math.round((orig * (cond / 100) * 0.65) / 1000) * 1000;
      return res.json({
        success: true,
        source: 'fallback',
        data: {
          suggested_price: Math.max(10000, suggestedPrice),
          suggested_description: `${title}${subject ? ` (Môn: ${subject})` : ''}. Tình trạng còn mới ${cond}%, giữ gìn cẩn thận, phù hợp cho sinh viên tiết kiệm chi phí.`,
          tips: 'Chụp rõ bìa và các trang bên trong để tăng độ tin cậy khi giao dịch.',
        },
      });
    }

    const prompt = `
Bạn là trợ lý cho ứng dụng chợ đồ cũ và giáo trình sinh viên UniPass tại Việt Nam.
Hãy trả về JSON thuần (không markdown, không \`\`\`json) với 3 trường:
- "suggested_price": số nguyên VNĐ hợp lý cho sinh viên (bội số 1000)
- "suggested_description": mô tả ngắn gọn, thân thiện bằng tiếng Việt (2-3 câu)
- "tips": 1 mẹo ngắn để bán nhanh

Thông tin sản phẩm:
- Tên: ${title}
- Môn học: ${subject || 'Không rõ'}
- Danh mục: ${category}
- Giá mới tham khảo: ${orig} VNĐ
- Độ mới: ${cond}%
`;

    const result = await model.generateContent(prompt);
    const rawText = result.response.text().trim();
    const cleaned = rawText.replace(/^```json\s*/i, '').replace(/```$/, '').trim();
    const parsed = JSON.parse(cleaned);

    return res.json({
      success: true,
      source: 'gemini',
      data: parsed,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * POST /api/ai/recommend
 * Gợi ý giáo trình/đồ dùng theo ngành học hoặc nhu cầu
 */
async function recommendForStudent(req, res, next) {
  try {
    const { major, year, query } = req.body;
    const model = getGeminiModel();

    if (!model) {
      return res.json({
        success: true,
        source: 'fallback',
        data: {
          keywords: [major || 'Giáo trình đại cương', 'Giải tích', 'Kỹ năng mềm'],
          advice: 'Nên ưu tiên tìm sách có độ mới từ 80% trở lên và hẹn giao dịch trực tiếp tại khuôn viên trường.',
        },
      });
    }

    const prompt = `
Bạn là cố vấn học tập & mua sắm tiết kiệm cho sinh viên Việt Nam.
Trả về JSON thuần (không markdown) gồm:
- "keywords": mảng 3-5 từ khóa tên giáo trình/đồ dùng nên tìm mua cũ
- "advice": 1 lời khuyên ngắn gọn (1-2 câu) bằng tiếng Việt

Thông tin sinh viên:
- Ngành: ${major || 'Chưa rõ'}
- Năm học: ${year || 'Chưa rõ'}
- Nhu cầu: ${query || 'Tìm giáo trình phù hợp'}
`;

    const result = await model.generateContent(prompt);
    const rawText = result.response.text().trim();
    const cleaned = rawText.replace(/^```json\s*/i, '').replace(/```$/, '').trim();
    const parsed = JSON.parse(cleaned);

    return res.json({
      success: true,
      source: 'gemini',
      data: parsed,
    });
  } catch (err) {
    return next(err);
  }
}

module.exports = {
  suggestPostDetails,
  recommendForStudent,
};
