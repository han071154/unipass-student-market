const { createClient } = require('@supabase/supabase-js');

const supabaseUrl = process.env.SUPABASE_URL;
const supabaseServiceKey = process.env.SUPABASE_SERVICE_ROLE_KEY;
const STORAGE_BUCKET = process.env.SUPABASE_STORAGE_BUCKET || 'textbook-images';

let supabase = null;

if (supabaseUrl && supabaseServiceKey) {
  supabase = createClient(supabaseUrl, supabaseServiceKey, {
    auth: {
      autoRefreshToken: false,
      persistSession: false,
    },
  });
} else {
  console.warn(
    '[Supabase] SUPABASE_URL hoặc SUPABASE_SERVICE_ROLE_KEY chưa được cấu hình trong .env'
  );
}

/**
 * Đảm bảo Supabase client đã sẵn sàng trước khi truy vấn.
 */
function getSupabaseClient() {
  if (!supabase) {
    const error = new Error(
      'Supabase chưa được cấu hình. Vui lòng kiểm tra SUPABASE_URL và SUPABASE_SERVICE_ROLE_KEY trong .env.'
    );
    error.statusCode = 503;
    throw error;
  }
  return supabase;
}

/**
 * Upload danh sách file từ Multer memoryStorage lên Supabase Storage.
 * @param {Express.Multer.File[]} files
 * @param {string} folderPrefix
 * @returns {Promise<string[]>} Danh sách public URL
 */
async function uploadImagesToStorage(files = [], folderPrefix = 'books') {
  if (!files || files.length === 0) return [];

  const client = getSupabaseClient();
  const uploadedUrls = [];

  for (const file of files) {
    const ext = file.originalname.split('.').pop() || 'jpg';
    const safeExt = ext.replace(/[^a-zA-Z0-9]/g, '').toLowerCase() || 'jpg';
    const fileName = `${folderPrefix}/${Date.now()}-${Math.random()
      .toString(36)
      .slice(2, 10)}.${safeExt}`;

    const { error } = await client.storage
      .from(STORAGE_BUCKET)
      .upload(fileName, file.buffer, {
        contentType: file.mimetype,
        upsert: false,
      });

    if (error) {
      const uploadErr = new Error(`Lỗi upload ảnh lên Supabase Storage: ${error.message}`);
      uploadErr.statusCode = 500;
      throw uploadErr;
    }

    const { data: publicData } = client.storage
      .from(STORAGE_BUCKET)
      .getPublicUrl(fileName);

    if (publicData && publicData.publicUrl) {
      uploadedUrls.push(publicData.publicUrl);
    }
  }

  return uploadedUrls;
}

module.exports = {
  supabase,
  STORAGE_BUCKET,
  getSupabaseClient,
  uploadImagesToStorage,
};
