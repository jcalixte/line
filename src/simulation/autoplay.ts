import type { Line, NextThing, TeamMember, TeamMemberView, WorkStation } from "../wire.ts"
import { isUpstream } from "../shape.ts"

/** The API of the Simulation, called as the owner of the Line. */
export type Call = (method: string, path: string, body?: unknown) => [number, string]

export type Round = {
  deployed: number
  pulled: number
  finished: number
  repaired: number
  joined: number
}

export type Defect = { piece: string; foundBy: string; madeBy: string; description: string }

const defects = [
  "The total ignores the discount",
  "The page breaks on an empty list",
  "The date shows in the wrong time zone",
  "The error message is missing",
  "The button does nothing on mobile",
  "The export drops the last row",
  "A long name overflows its column",
  "The search misses accented letters",
]

function read<T>(call: Call, path: string): T {
  const [status, text] = call("GET", path)
  if (status !== 200) throw new Error(`The Simulation answered ${status} to ${path}`)
  return JSON.parse(text) as T
}

/** A 409 asks for a Deviation: a played Team Member follows the pull rules, so it skips. */
function post(call: Call, path: string, body: unknown): boolean {
  const [status] = call("POST", path, body)
  return status >= 200 && status < 300
}

function act(call: Call, teamMember: string, next: NextThing): keyof Round | null {
  switch (next.kind) {
    case "continue":
      return next.assignment.kind === "rework"
        ? post(call, "/api/rework/repair", { rework: next.assignment.id })
          ? "repaired"
          : null
        : post(call, "/api/finish", { station: next.assignment.station, piece: next.assignment.id })
          ? "finished"
          : null
    case "take_rework":
      return post(call, "/api/assign", { kind: "rework", id: next.rework, teamMember })
        ? "joined"
        : null
    case "take_kanban":
      return post(call, "/api/pull", { station: next.station, teamMember }) ? "pulled" : null
    case "help_the_rework":
      return post(call, "/api/help", { rework: next.rework, teamMember }) ? "joined" : null
    default:
      return null
  }
}

/**
 * One round of work: the Pieces waiting at the end of the Line are deployed, then each Team Member
 * no Guest plays does their Next Thing once, the nearest to Deployment first, so a Kanban sent
 * downstream can be pulled upstream in the same round.
 */
export function playRound(call: Call, played: (teamMember: string) => boolean): Round {
  const round: Round = { deployed: 0, pulled: 0, finished: 0, repaired: 0, joined: 0 }
  const line = read<Line>(call, "/api/line")
  for (const station of line.stations) {
    const waiting = [
      ...station.blueBins.filter((bin) => bin.deploysHere && bin.id).map((bin) => bin.id),
      ...station.overflow.filter((extra) => extra.deploysHere).map((extra) => extra.id),
    ]
    for (const piece of waiting) {
      if (post(call, "/api/deploy", { piece, hold: false })) round.deployed++
    }
  }

  const position = new Map(line.stations.map((station) => [station.id, station.position]))
  const nearest = (one: TeamMember) =>
    Math.max(-1, ...one.stations.map((id) => position.get(id) ?? -1))
  const teamMembers = read<TeamMember[]>(call, "/api/team-members")
    .filter((one) => played(one.id))
    .sort((a, b) => nearest(b) - nearest(a))

  for (const one of teamMembers) {
    const view = read<TeamMemberView>(call, `/api/team-members/${encodeURIComponent(one.id)}/next`)
    const done = act(call, one.id, view.next)
    if (done) round[done]++
  }
  return round
}

export function moved(round: Round): number {
  return round.deployed + round.pulled + round.finished + round.repaired + round.joined
}

function shuffled<T>(items: T[], random: () => number): T[] {
  const copy = [...items]
  for (let i = copy.length - 1; i > 0; i--) {
    const j = Math.floor(random() * (i + 1))
    ;[copy[i], copy[j]] = [copy[j], copy[i]]
  }
  return copy
}

/**
 * A Work Station finds a defect in a Piece in its hands, made upstream. A Piece already under
 * Rework or paused is skipped, and so is one held by a Team Member `finds` leaves out; the first
 * Work Station on the Route of the Piece that the API accepts made it.
 */
export function findDefect(
  call: Call,
  random: () => number = Math.random,
  finds: (teamMember: string | null) => boolean = () => true,
): Defect | null {
  const stations = read<Line>(call, "/api/line").stations
  const nodes = stations.map((one) => ({
    id: one.id,
    position: one.position,
    branch: one.branch,
    parentBranch: one.parentBranch ?? null,
  }))
  const candidates = stations.flatMap((station) =>
    station.inProgress
      .filter((item) => !item.underRework && !item.paused && finds(item.teamMemberId))
      .map((item) => ({ station, item })),
  )
  const description = defects[Math.floor(random() * defects.length)]
  for (const { station, item } of shuffled(candidates, random)) {
    const upstream = stations.filter((one: WorkStation) => isUpstream(nodes, one.id, station.id))
    for (const madeBy of shuffled(upstream, random)) {
      const raised = post(call, "/api/rework", {
        station: station.id,
        piece: item.id,
        madeBy: madeBy.id,
        description,
      })
      if (raised) {
        return { piece: item.piece, foundBy: station.name, madeBy: madeBy.name, description }
      }
    }
  }
  return null
}

/** About one bot round in six finds a defect, enough Rework to feel without drowning the Line. */
const defectChance = 1 / 6

/**
 * A round of the bots: they do the Next Thing of each Team Member `plays` lets them have, and now
 * and then one of them finds a defect in a Piece in their hands.
 */
export function botRound(
  call: Call,
  plays: (teamMember: string) => boolean,
  random: () => number = Math.random,
): { round: Round; defect: Defect | null } {
  const round = playRound(call, plays)
  const defect =
    random() < defectChance
      ? findDefect(call, random, (teamMember) => teamMember !== null && plays(teamMember))
      : null
  return { round, defect }
}
