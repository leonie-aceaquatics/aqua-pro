import { NextRequest, NextResponse } from 'next/server'
import { getSession } from '@/lib/auth'
import { todayLocal } from '@/lib/local-time'
import { sendMissedVisitReports } from '@/lib/site-visit-report'

// End of day: a visit report for every site tested today where nobody tapped Finish shift.
// An admin can also open this while signed in, with ?day=YYYY-MM-DD, to send a past day's.
export async function GET(req: NextRequest) {
  const isCron = req.headers.get('authorization') === `Bearer ${process.env.CRON_SECRET}`
  if (!isCron) {
    const user = await getSession()
    if (!user || user.role !== 'admin') return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })
  }

  const day = req.nextUrl.searchParams.get('day') ?? todayLocal()
  if (!/^\d{4}-\d{2}-\d{2}$/.test(day)) return NextResponse.json({ error: 'day must be YYYY-MM-DD' }, { status: 400 })

  const sent = await sendMissedVisitReports(day)
  return NextResponse.json({ ok: true, day, sent })
}
