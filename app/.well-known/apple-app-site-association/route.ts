// What lets a practice link open Red Moon instead of this site (Apple's universal links; ADR 0392 on `main`). Phones ask
// Apple for it when the app is installed or updated, and then about once a week, so it has to be live before the release
// that asks for it. No redirect may stand in front of it. It answers at both of the app's addresses, `www.` and `open.`
// (ADR 0411 on `main`), because a phone asks each one for its own.
export const dynamic = 'force-static'

export function GET() {
  return Response.json({
    applinks: {
      details: [
        {
          appIDs: ['2L35PZ86GP.click.decooperations.pocket'],
          components: [
            { '/': '/r', comment: 'A practice routine' },
            { '/': '/e', comment: 'An exercise' },
            { '/': '/s', comment: 'A song’s loops and markers' },
            { '/': '/c', comment: 'A chord' },
            { '/': '/p', comment: 'A progression' },
            { '/': '/t', comment: 'A tab' },
            { '/': '/m', comment: 'A metronome preset' },
          ],
        },
      ],
    },
  })
}
