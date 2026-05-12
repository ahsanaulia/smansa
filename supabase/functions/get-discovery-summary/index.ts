import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { Client } from "https://deno.land/x/mysql/mod.ts"

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders })

  const client = new Client();
  try {
    await client.connect({
      hostname: "76.13.192.159",
      username: "admin_ifapim",
      db: "iapim_db",
      password: "@Raiz130572Zikra!",
      port: 3306,
    });

    const url = new URL(req.url);
    const category = url.searchParams.get("category");
    const search = url.searchParams.get("search") || "";
    const page = parseInt(url.searchParams.get("page") || "1");
    const limit = parseInt(url.searchParams.get("limit") || "10");
    const offset = (page - 1) * limit;

    // Helper proses metadata
    const processRows = (rows: any[]) => {
      return rows.map((item: any) => {
        let parsedMeta = item.metadata;
        if (typeof item.metadata === 'string') {
          try { parsedMeta = JSON.parse(item.metadata); } catch (e) { parsedMeta = {}; }
        }
        return { ...item, metadata: parsedMeta || {} };
      });
    };

    // --- LOGIKA FILTER KETAT (Social Media, Video, & Gov/Edu Domains) ---
    const strictFilter = `
      AND content_url NOT REGEXP '\\\\.go\\\\.id|\\\\.ac\\\\.id|youtube\\\\.com|facebook\\\\.com|instagram\\\\.com|tiktok\\\\.com|linkedin\\\\.com'
      AND platform_name NOT REGEXP 'facebook|instagram|linkedin|tiktok|youtube'
    `;

    // --- 1. MODE DETAIL (Kategori diklik) ---
    if (category) {
      let query = `SELECT * FROM iapim_discovery WHERE source_type = ?`;
      const params: any[] = [category];

      // Filter Wajib: Hanya tampilkan yang sudah diolah Groq (status_gemini = 1 / true)
      if (category === 'hunter_news') {
        query += ` AND status_gemini = 1`; 
      }

      if (search) {
        query += ` AND (title LIKE ? OR content_url LIKE ? OR full_content LIKE ?)`;
        params.push(`%${search}%`, `%${search}%`, `%${search}%`);
      }

      query += ` ORDER BY published_date DESC LIMIT ? OFFSET ?`;
      params.push(limit, offset);

      const result = await client.execute(query, params);
      
      return new Response(
        JSON.stringify({ items: processRows(result.rows || []) }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    // --- 2. MODE SUMMARY (Dashboard Utama) ---
    // Dashboard hanya menampilkan berita yang:
    // 1. Sudah diolah Groq (status_gemini = 1)
    // 2. Bukan dari domain sosmed/gov/edu (strictFilter)
    const dashboardNewsFilter = `AND status_gemini = 1 ${strictFilter}`;

    const [pdf, alumni, news, counts] = await Promise.all([
      client.execute("SELECT * FROM iapim_discovery WHERE source_type = 'hunter_pdf' ORDER BY published_date DESC LIMIT 10"),
      client.execute("SELECT * FROM iapim_discovery WHERE source_type = 'hunter_alumni' ORDER BY id ASC LIMIT 10"),
      
      // News di Dashboard: Paling Ketat
      client.execute(`
        SELECT * FROM iapim_discovery 
        WHERE source_type = 'hunter_news' 
        ${dashboardNewsFilter}
        ORDER BY published_date DESC 
        LIMIT 10
      `),

      // Hitung total untuk dashboard
      client.execute(`
        SELECT 
          COUNT(CASE WHEN source_type = 'hunter_pdf' THEN 1 END) as total_pdf,
          COUNT(CASE WHEN source_type = 'hunter_alumni' THEN 1 END) as total_alumni,
          COUNT(CASE WHEN source_type = 'hunter_news' ${dashboardNewsFilter} THEN 1 END) as total_news
        FROM iapim_discovery
      `)
    ]);

    const stats = counts.rows?.[0] || {};

    return new Response(
      JSON.stringify({
        pdf_list: processRows(pdf.rows || []),
        total_pdf: Number(stats.total_pdf || 0),
        alumni_list: processRows(alumni.rows || []),
        total_alumni: Number(stats.total_alumni || 0),
        news_list: processRows(news.rows || []),
        total_news: Number(stats.total_news || 0),
      }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );

  } catch (error) {
    return new Response(JSON.stringify({ error: error.message }), { 
      status: 500, 
      headers: { ...corsHeaders, "Content-Type": "application/json" } 
    });
  } finally {
    await client.close();
  }
})