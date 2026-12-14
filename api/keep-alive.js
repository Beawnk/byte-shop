// Vercel Function called once an hour by the "keep-alive" schedule in vercel.json.
//
// Why: the Supabase Free plan pauses a project after 7 days without enough user
// API activity ("a few requests per day"). The GitHub Actions cron asks for 6 runs
// a day but GitHub only fired ~1, and the project got the pause warning again on
// 2026-12-13. Vercel Schedules run on time (Hobby: up to every 15 min, 5,000 runs
// per period, no charge: over the limit it just skips runs).
//
// keep_alive() updates a single row (see supabase/09-keep-alive-heartbeat.sql), so
// this route exposes no app data even though the path is public.
export default async function handler(req, res) {
	const supabaseUrl = process.env.VITE_SUPABASE_URL
	const supabaseKey = process.env.VITE_SUPABASE_ANON_KEY

	if (!supabaseUrl || !supabaseKey) {
		return res
			.status(500)
			.json({ ok: false, error: 'Supabase env vars are missing' })
	}

	try {
		const response = await fetch(`${supabaseUrl}/rest/v1/rpc/keep_alive`, {
			method: 'POST',
			headers: {
				apikey: supabaseKey,
				Authorization: `Bearer ${supabaseKey}`,
				'Content-Type': 'application/json',
			},
			body: '{}',
		})
		const body = await response.text()

		// 502 when Supabase answers with an error, so a failed run shows in the Vercel logs
		return res
			.status(response.ok ? 200 : 502)
			.json({ ok: response.ok, supabaseStatus: response.status, body })
	} catch (error) {
		return res.status(502).json({ ok: false, error: error.message })
	}
}
