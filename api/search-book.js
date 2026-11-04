// Vercel 서버리스 함수: 브라우저가 아니라 서버에서 카카오 도서 검색 API를 대신 호출합니다.
// 그래서 REST API 키가 방문자에게 절대 노출되지 않아요.

export default async function handler(req, res) {
  const q = req.query.q;
  if (!q) {
    return res.status(400).json({ error: '검색어(q)가 필요해요.' });
  }

  const key = (process.env.KAKAO_REST_API_KEY || '').trim();

  if (!key) {
    return res.status(500).json({ error: 'Vercel 환경변수(KAKAO_REST_API_KEY)가 설정되지 않았어요.' });
  }

  try {
    const url = `https://dapi.kakao.com/v3/search/book?query=${encodeURIComponent(q)}&size=8`;
    const kakaoRes = await fetch(url, { headers: { Authorization: `KakaoAK ${key}` } });

    if (!kakaoRes.ok) {
      const errText = await kakaoRes.text();
      return res.status(kakaoRes.status).json({ error: '카카오 API 오류', detail: errText });
    }

    const data = await kakaoRes.json();

    const items = (data.documents || []).map(it => ({
      title: it.title || '',
      author: (it.authors || []).join(', '),
      publisher: it.publisher || '',
      thumbnail: it.thumbnail || '',
      isbn: (it.isbn || '').split(' ').pop(),
      description: it.contents || '',
      url: it.url || ''
    }));

    res.status(200).json({ items });
  } catch (e) {
    res.status(500).json({ error: '검색 중 오류가 발생했어요.', detail: String(e) });
  }
}
